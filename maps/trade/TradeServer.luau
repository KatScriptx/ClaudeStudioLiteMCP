-- Trading between two players on the same server. TrapServer starts it and gives it what it needs (api).
-- Rules: every change takes both locks and readies away; 3 seconds of waiting before Confirm; a trade is first written in the
-- data store as one record and then done, so a crash can never copy or lose a pet (see recover).
return function(api)
	local data, say, sfx, store = api.data, api.say, api.sfx, api.store
	local Baits, TIERS, Kinds = api.Baits, api.TIERS, api.Kinds
	local RS = game:GetService("ReplicatedStorage")
	local event = Instance.new("RemoteEvent")
	event.Name = "TradeEvent"
	event.Parent = RS
	local MAX_PETS, WAIT, ASK_TIME, MAX_CASH = 2, 3, 60, 1e9
	local asks = {} -- asks[from][to] = until when
	local history, opened, count = {}, {}, {}
	local nextId = 0
	local T = {}

	local function other(t, p) return t.a == p and t.b or t.a end
	local function room(d) return d.big and 20 or 12 end
	local function listOf(offer)
		local pets = {}
		for _, pet in ipairs(offer.pets) do table.insert(pets, {id = pet.id, name = pet.name, tier = pet.tier, kind = pet.kind, value = pet.value}) end
		return {pets = pets, bait = offer.bait, n = offer.n, cash = offer.cash, lock = offer.lock, ready = offer.ready, confirm = offer.confirm}
	end

	local function push(p)
		local d = data[p]
		if not d then return end
		local out = {players = {}, history = {}, asks = 0}
		for q, e in pairs(data) do
			if q ~= p and e.ready then
				local state = e.trade and "busy" or "none"
				if asks[p] and asks[p][q] then state = "out" elseif asks[q] and asks[q][p] then state = "in" out.asks += 1 end
				table.insert(out.players, {id = q.UserId, name = q.DisplayName, user = q.Name, state = state})
			end
		end
		if opened[p] or d.trade then
			for _, h in ipairs(history[p] or {}) do table.insert(out.history, {h[1], h[2], os.time() - h[3]}) end
			out.pets, out.baits, out.cash, out.baitOk = {}, d.lures, d.cash.Value, d.paidTrade == true
			for _, pet in ipairs(d.pets) do
				if not pet.id then nextId += 1 pet.id = nextId end
				table.insert(out.pets, {id = pet.id, name = pet.name, tier = pet.tier, kind = pet.kind, value = pet.value})
			end
			local t = d.trade
			if t then
				local q = other(t, p)
				out.trade = {id = q.UserId, name = q.DisplayName, version = t.version, mine = listOf(t.offer[p]), theirs = listOf(t.offer[q]),
					left = t.ends and math.max(0, t.ends - os.clock()) or nil, busy = t.committing, baitOk = d.paidTrade and data[q].paidTrade or false}
			end
		end
		api.send(event, p, "state", out)
	end
	T.push = push
	local function pushAll() for p in pairs(data) do push(p) end end

	local function note(p, name, what)
		local h = history[p] or {}
		history[p] = h
		table.insert(h, 1, {name, what, os.time()})
		h[4] = nil
	end
	local function close(t, what, why, quiet)
		for _, p in ipairs({t.a, t.b}) do
			local d = data[p]
			if d and d.trade == t then
				d.trade = nil
				if what then note(p, other(t, p).DisplayName, what) end
				if why and p ~= quiet then say(p, why) end
			end
		end
		pushAll()
	end

	-- is everything that is offered still there?
	local function check(t)
		for _, p in ipairs({t.a, t.b}) do
			local d, o, q = data[p], t.offer[p], t.offer[other(t, p)]
			if not d or d.trade ~= t then return "The trade is over." end
			for _, pet in ipairs(o.pets) do if not table.find(d.pets, pet) then return p.DisplayName .. " doesn't have that pet anymore." end end
			if o.bait and (d.lures[o.bait] or 0) < o.n then return p.DisplayName .. " doesn't have that bait anymore." end
			if d.cash.Value < o.cash then return p.DisplayName .. " doesn't have that much cash." end
			if #d.pets - #o.pets + #q.pets > room(d) then return p.DisplayName .. "'s pen is too full." end
		end
	end

	local function giveBait(d, key, n)
		local most = Baits.NEED[#Baits.NEED]
		for _ = 1, n do
			if (d.lures[key] or 0) < most then d.lures[key] = (d.lures[key] or 0) + 1 else d.cash.Value += Baits.SPARE[Baits.List[key].Tier] end
		end
	end
	local function takeBait(d, key, n)
		d.lures[key] = math.max(0, (d.lures[key] or 0) - n)
		if d.lures[key] == 0 then d.lures[key] = nil end
		if d.using and not d.lures[d.using] then d.using = nil end
	end
	local function record(offer)
		local pets = {}
		for _, pet in ipairs(offer.pets) do table.insert(pets, {pet.name, pet.tier, pet.kind}) end
		return {pets = pets, bait = offer.bait, n = offer.n, cash = offer.cash}
	end
	local function done(d, id)
		table.insert(d.tradesDone, id)
		if #d.tradesDone > 30 then table.remove(d.tradesDone, 1) end
		local k = table.find(d.tradesOpen, id)
		if k then table.remove(d.tradesOpen, k) end
	end

	-- 1: both saves get a note that this trade is starting. 2: the trade is written down; from now on it happened. 3: it is done here and saved
	local function commit(t)
		local a, b = t.a, t.b
		local da, db = data[a], data[b]
		local why = check(t)
		if why then return close(t, "Failed", why) end
		if not (da.canSave and db.canSave and store) then return close(t, "Failed", "Trading doesn't work while saving is off.") end
		t.committing, da.committing, db.committing = true, true, true
		push(a) push(b)
		local id = "trade_" .. game:GetService("HttpService"):GenerateGUID(false)
		local function free() da.committing, db.committing = nil, nil end
		local function forget()
			for _, d in ipairs({da, db}) do local k = table.find(d.tradesOpen, id) if k then table.remove(d.tradesOpen, k) end end
		end
		table.insert(da.tradesOpen, id)
		table.insert(db.tradesOpen, id)
		local okA, okB
		task.spawn(function() okA = api.save(a, da) == true end)
		task.spawn(function() okB = api.save(b, db) == true end)
		local till = os.clock() + 20
		while (okA == nil or okB == nil) and os.clock() < till do task.wait(0.05) end
		why = not (okA and okB) and "Saving didn't work, so nothing was traded. Try again!" or check(t)
		if why then forget() free() return close(t, "Failed", why) end
		local rec = {A = a.UserId, B = b.UserId, fromA = record(t.offer[a]), fromB = record(t.offer[b]), time = os.time()}
		local wrote, problem = pcall(function() store:SetAsync(id, rec) end)
		if not wrote then
			-- did it arrive anyway?
			local read, got = pcall(function() return store:GetAsync(id) end)
			if not read or got == nil then
				warn("[Trade]", problem)
				if read then forget() end
				free()
				return close(t, "Failed", "Saving didn't work, so nothing was traded. Try again!")
			end
		end
		-- no waiting from here to the end of the swap
		local moved = {}
		for _, s in ipairs({{a, da, b}, {b, db, a}}) do
			local p, d, q = s[1], s[2], s[3]
			if data[p] == d then
				local o = t.offer[p]
				for _, pet in ipairs(o.pets) do
					local k = table.find(d.pets, pet)
					if k then table.remove(d.pets, k) end
				end
				if o.bait then takeBait(d, o.bait, o.n) end
				d.cash.Value -= o.cash
				moved[p] = o
			end
		end
		for _, s in ipairs({{a, da, b}, {b, db, a}}) do
			local p, d, q = s[1], s[2], s[3]
			if data[p] == d then
				local o = t.offer[q]
				for _, pet in ipairs(o.pets) do
					d.found = d.found or {}
					d.found[pet.name] = true
					local model = moved[q] and pet.model.Parent and pet.model or api.makePet(pet.tier, Vector3.zero, pet.name, pet.kind)
					api.addPet(d, model, pet.tier, pet.name, pet.kind)
				end
				if o.bait then giveBait(d, o.bait, o.n) end
				d.cash.Value += o.cash
				api.tidyPen(d)
				done(d, id)
			end
		end
		-- pets of somebody whose partner left go away; he gets them when he comes back (recover)
		for _, s in ipairs({{a, b, db}, {b, a, da}}) do
			if moved[s[1]] and data[s[2]] ~= s[3] then for _, pet in ipairs(t.offer[s[1]].pets) do pet.model:Destroy() end end
		end
		free()
		for _, p in ipairs({a, b}) do if data[p] then sfx(p, "traded") end end
		close(t, "Traded", "Trade done!")
		local saved = 0
		for _, s in ipairs({{a, da}, {b, db}}) do
			if data[s[1]] == s[2] then task.spawn(function() if api.save(s[1], s[2]) == true then saved += 1 if saved == 2 then pcall(function() store:RemoveAsync(id) end) end end end) end
		end
	end

	-- when somebody joins: trades that were written down but not finished for him are finished now. saved: his save, changed here
	function T.recover(userId, saved)
		local open, finished = saved.tradesOpen or {}, saved.tradesDone or {}
		local left = {}
		for _, id in ipairs(open) do
			if table.find(finished, id) then continue end
			local ok, rec = pcall(function() return store:GetAsync(id) end)
			if not ok then
				table.insert(left, id) -- can't read it now: next time
			elseif rec then
				local mine, theirs = rec.fromA, rec.fromB
				if rec.B == userId and rec.A ~= userId then mine, theirs = rec.fromB, rec.fromA end
				saved.pets, saved.lures = saved.pets or {}, saved.lures or {}
				for _, g in ipairs(mine.pets) do
					for k, pet in ipairs(saved.pets) do if pet[1] == g[1] and pet[2] == g[2] and pet[3] == g[3] then table.remove(saved.pets, k) break end end
				end
				for _, g in ipairs(theirs.pets) do table.insert(saved.pets, g) end
				if mine.bait then saved.lures[mine.bait] = math.max(0, (saved.lures[mine.bait] or 0) - mine.n) if saved.lures[mine.bait] == 0 then saved.lures[mine.bait] = nil end end
				if theirs.bait then saved.lures[theirs.bait] = math.min((saved.lures[theirs.bait] or 0) + theirs.n, Baits.NEED[#Baits.NEED]) end
				saved.cash = math.max(0, (saved.cash or 0) - mine.cash + theirs.cash)
				table.insert(finished, id)
			end
		end
		saved.tradesOpen, saved.tradesDone = left, finished
	end

	-- any change: nobody is locked or ready anymore
	local function changed(t)
		t.version += 1
		t.ends = nil
		for _, o in pairs(t.offer) do o.lock, o.ready, o.confirm = false, false, false end
		push(t.a) push(t.b)
	end
	local function newOffer() return {pets = {}, bait = nil, n = 0, cash = 0, lock = false, ready = false, confirm = false} end
	local function find(id) for q in pairs(data) do if q.UserId == id then return q end end end
	local function dropAsk(from, to) if asks[from] then asks[from][to] = nil end end

	local act = {}
	function act.open(p) opened[p] = true push(p) end
	function act.close(p)
		opened[p] = nil
		local t = data[p].trade
		if t and not t.committing then close(t, "Cancelled", p.DisplayName .. " left the trade.", p) end
	end
	function act.ask(p, id)
		local q = find(id)
		if not q or q == p or not data[q].ready then return end
		if data[p].trade or data[q].trade then return say(p, q.DisplayName .. " is trading right now.") end
		if asks[q] and asks[q][p] then return act.accept(p, id) end
		asks[p] = asks[p] or {}
		if asks[p][q] then return end
		asks[p][q] = os.clock() + ASK_TIME
		say(q, p.DisplayName .. " wants to trade! Tap Trade.")
		sfx(q, "ask")
		push(p) push(q)
	end
	function act.cancel(p, id)
		local q = find(id)
		if q then dropAsk(p, q) push(p) push(q) end
	end
	function act.decline(p, id)
		local q = find(id)
		if not (q and asks[q] and asks[q][p]) then return end
		dropAsk(q, p)
		note(q, p.DisplayName, "Declined")
		say(q, p.DisplayName .. " said no to the trade.")
		push(p) push(q)
	end
	function act.accept(p, id)
		local q = find(id)
		if not (q and asks[q] and asks[q][p]) then return end
		if data[p].trade or data[q].trade then return say(p, q.DisplayName .. " is trading right now.") end
		dropAsk(q, p) dropAsk(p, q)
		local t = {a = q, b = p, version = 1, offer = {[q] = newOffer(), [p] = newOffer()}}
		data[p].trade, data[q].trade = t, t
		api.send(event, q, "show")
		pushAll()
	end
	local function editing(p)
		local t = data[p].trade
		if t and not t.committing then return t, t.offer[p] end
	end
	function act.add(p, id)
		local t, o = editing(p)
		if not t or #o.pets >= MAX_PETS then return end
		for _, pet in ipairs(o.pets) do if pet.id == id then return end end
		for _, pet in ipairs(data[p].pets) do if pet.id == id and id then table.insert(o.pets, pet) return changed(t) end end
	end
	function act.remove(p, id)
		local t, o = editing(p)
		if not t then return end
		for k, pet in ipairs(o.pets) do if pet.id == id then table.remove(o.pets, k) return changed(t) end end
	end
	function act.bait(p, key, n)
		local t, o = editing(p)
		if not t then return end
		if key == nil or n == 0 then
			o.bait, o.n = nil, 0
			return changed(t)
		end
		if type(key) ~= "string" or not Baits.List[key] or type(n) ~= "number" or n % 1 ~= 0 or n < 0 then return end
		-- baits can come from crates that cost Robux, and some players may not trade those
		if not (data[p].paidTrade and data[other(t, p)].paidTrade) then return say(p, "Baits can't be traded with this player.") end
		n = math.min(n, data[p].lures[key] or 0)
		if n < 1 then return end
		o.bait, o.n = key, n
		changed(t)
	end
	function act.cash(p, n)
		local t, o = editing(p)
		if not t or type(n) ~= "number" or n ~= n then return end
		o.cash = math.clamp(math.floor(n), 0, math.min(MAX_CASH, data[p].cash.Value))
		changed(t)
	end
	local function start(t)
		local a, b = t.offer[t.a], t.offer[t.b]
		if not (a.ready and b.ready) then t.ends = nil return end
		t.ends = os.clock() + WAIT
		local v = t.version
		task.delay(WAIT + 0.05, function() if t.version == v and t.ends then push(t.a) push(t.b) end end)
	end
	function act.lock(p, version)
		local t, o = editing(p)
		if not t or version ~= t.version then return end
		o.lock = not o.lock
		o.ready, o.confirm = false, false
		t.offer[other(t, p)].confirm = false
		start(t)
		push(t.a) push(t.b)
	end
	function act.ready(p, version)
		local t, o = editing(p)
		if not t or version ~= t.version then return end
		o.ready = not o.ready
		o.lock, o.confirm = o.ready or o.lock, false
		t.offer[other(t, p)].confirm = false
		start(t)
		push(t.a) push(t.b)
	end
	function act.confirm(p, version)
		local t, o = editing(p)
		if not t or version ~= t.version or not t.ends or os.clock() < t.ends then return end
		o.confirm = true
		if t.offer[other(t, p)].confirm then
			local a, b = t.offer[t.a], t.offer[t.b]
			if #a.pets + #b.pets + a.n + b.n + a.cash + b.cash == 0 then return close(t, nil, "There was nothing to trade.") end
			return commit(t)
		end
		push(t.a) push(t.b)
	end

	function T.act(p, what, ...)
		local d = data[p]
		if not (d and d.ready and type(what) == "string" and act[what]) then return end
		local c = count[p] or {n = 0, at = 0}
		count[p] = c
		if os.clock() - c.at > 1 then c.at, c.n = os.clock(), 0 end
		c.n += 1
		if c.n > 15 then return end
		act[what](p, ...)
	end
	event.OnServerEvent:Connect(T.act)
	-- call it before the player's data is thrown away
	function T.left(p)
		local t = data[p] and data[p].trade
		if t and not t.committing then close(t, "Cancelled", p.DisplayName .. " left the trade.", p) end
		asks[p], history[p], opened[p], count[p] = nil, nil, nil, nil
		for _, list in pairs(asks) do list[p] = nil end
		task.defer(pushAll)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local now, change = os.clock(), false
			for from, list in pairs(asks) do for to, till in pairs(list) do if till < now then list[to] = nil change = true end end end
			for p, d in pairs(data) do
				local t = d.trade
				if t and t.a == p and not t.committing then
					local why = check(t)
					if why and not why:find("too full") then close(t, "Cancelled", why) end
				end
			end
			if change then pushAll() end
		end
	end)
	T.pushAll = pushAll
	return T
end
