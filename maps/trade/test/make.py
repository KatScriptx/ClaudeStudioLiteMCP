t=open('../TrapServer.luau').read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a[:100]); t=t.replace(a,b)
one('GetDataStore("TrapAPet_1")','GetDataStore("TrapAPet_Test12")')
t=t.replace('remote:FireClient(','TESTFIRE(')
one('local map = workspace:FindFirstChild("TrapMap")','local function TESTFIRE(p, ...) if typeof(p) == "Instance" then remote:FireClient(p, ...) end end\nlocal map = workspace:FindFirstChild("TrapMap")')
one('send = function(event, player, ...) event:FireClient(player, ...) end','send = function(event, player, ...) if typeof(player) == "Instance" then event:FireClient(player, ...) end end')
one('	if action:sub(1, 5) == "test:" then\n','''	if action == "T" then
		local out, fails = {}, 0
		local function ok(name, good) table.insert(out, (good and "ok " or "FAIL ") .. name) if not good then fails += 1 end player:SetAttribute("Test", fails .. " fails / " .. #out .. "\\n" .. table.concat(out, "\\n")) end
		local bot = {UserId = -5, DisplayName = "Nova", Name = "NovaBot", Parent = true}
		local cash = Instance.new("IntValue") cash.Value = 5000
		local b = {cash = cash, cage = 1, pets = {}, slot = 1, stealAt = 0, rescues = 0, shield = 0, receipts = {}, lures = {honey = 3}, crates = {}, tradesOpen = {}, tradesDone = {}, canSave = true, ready = true, paidTrade = true}
		data[bot] = b
		local function pet(e, tier, name, kind) addPet(e, makePet(tier, Vector3.zero, name, kind), tier, name, kind) end
		local function animal(biome, tier) for _, z in ipairs(zones) do if z.biome == biome then return animalFor(z, tier) end end end
		pet(d, 1, animal("Grass", 1), "Rainbow") pet(d, 2, animal("Jungle", 2), "Gold") pet(d, 3, animal("Ice", 3), "Shiny") pet(d, 2, animal("Jungle", 2))
		pet(b, 4, animal("Ice", 4), "Shiny") pet(b, 3, animal("Desert", 3)) 
		d.lures.apple, d.using = 5, "apple"
		d.cash.Value = 10000
		local function state() return d.trade and d.trade.offer[player], d.trade and d.trade.offer[bot] end
		task.wait(1)
		trade.act(bot, "ask", player.UserId)
		task.wait(4)
		trade.act(player, "accept", -5)
		ok("trade open", d.trade ~= nil and d.trade == b.trade)
		task.wait(14)
		trade.act(player, "add", d.pets[1].id) trade.act(player, "add", d.pets[2].id) trade.act(player, "add", d.pets[3].id)
		local m, o = state()
		task.wait(4) ok("2 pets is the most", #m.pets == 2)
		trade.act(player, "bait", "apple", 99)
		ok("only baits you have", m.n == 5)
		trade.act(player, "cash", 1e12)
		ok("only cash you have", m.cash <= d.cash.Value)
		trade.act(player, "cash", -50)
		ok("no minus cash", m.cash == 0)
		trade.act(player, "cash", 2500)
		task.wait(1.1)
		trade.act(bot, "add", b.pets[1].id) trade.act(bot, "bait", "honey", 2) trade.act(bot, "cash", 300)
		task.wait(1)
		local v = d.trade.version
		trade.act(player, "ready", v) trade.act(bot, "ready", v)
		ok("both ready", m.ready and o.ready and d.trade.ends ~= nil)
		trade.act(player, "confirm", v)
		ok("no confirm before 3s", not m.confirm)
		task.wait(1.1)
		trade.act(bot, "cash", 400)
		ok("a change takes ready away", not m.ready and not o.ready and d.trade.ends == nil)
		trade.act(player, "ready", v)
		ok("old version refused", not m.ready)
		v = d.trade.version
		trade.act(player, "ready", v) trade.act(bot, "ready", v)
		task.wait(4)
		local c1, c2, n1, n2 = d.cash.Value, b.cash.Value, #d.pets, #b.pets
		local name1, name2 = m.pets[1].name, o.pets[1].name
		trade.act(bot, "confirm", v)
		trade.act(player, "confirm", v)
		local till = os.clock() + 25
		while d.trade and os.clock() < till do task.wait(0.1) end
		ok("trade closed", d.trade == nil and b.trade == nil)
		ok("pet counts " .. #d.pets .. "," .. #b.pets, #d.pets == n1 - 1 and #b.pets == n2 + 1)
		ok("pet with kind came", d.pets[#d.pets].name == name2 and d.pets[#d.pets].kind == "Shiny")
		ok("Rainbow went", b.pets[2].name == name1 and b.pets[2].kind == "Rainbow" and b.pets[2].value == 20)
		ok("baits", d.lures.apple == nil and d.lures.honey == 2 and b.lures.apple == 5 and b.lures.honey == 1)
		ok("bait in use gone", d.using == nil)
		ok("cash " .. d.cash.Value - c1, math.abs(d.cash.Value - c1 + 2100) < 2000 and b.cash.Value - c2 > 2000)
		ok("found", d.found[name2] == true)
		task.wait(3)
		local saved = store:GetAsync(saveKey(player))
		local id = saved.tradesDone[1]
		ok("saved", #saved.pets == #d.pets and #saved.tradesDone == 1 and #saved.tradesOpen == 0)
		ok("record closed", store:GetAsync(id) == nil)
		-- a crash after the trade was written down
		store:SetAsync("trade_testcrash", {A = player.UserId, B = -5, fromA = {pets = {{"Frog", 1, "Gold"}}, bait = "apple", n = 2, cash = 100}, fromB = {pets = {{"Walrus", 3}}, n = 0, cash = 50}})
		local old = {pets = {{"Frog", 1}, {"Frog", 1, "Gold"}}, lures = {apple = 3}, cash = 1000, tradesOpen = {"trade_testcrash", "trade_neverhappened"}}
		trade.recover(player.UserId, old)
		ok("crash repaired", #old.pets == 2 and old.pets[1][3] == nil and old.pets[2][1] == "Walrus" and old.lures.apple == 1 and old.cash == 950 and #old.tradesOpen == 0)
		trade.recover(player.UserId, old)
		ok("only once", #old.pets == 2 and old.cash == 950)
		-- selling during a trade
		task.wait(1)
		trade.act(player, "ask", -5) trade.act(bot, "accept", player.UserId)
		ok("second trade", d.trade ~= nil)
		trade.act(player, "add", d.pets[1].id)
		for _, p in ipairs(d.pets) do p.model:Destroy() end
		d.pets = {}
		task.wait(2.2)
		ok("sold: trade stops", d.trade == nil)
		trade.act(player, "ask", -5)
		trade.act(bot, "decline", player.UserId)
		task.wait(1)
		pet(d, 1, animal("Grass", 1), "Rainbow") pet(d, 2, animal("Jungle", 2), "Gold") pet(d, 3, animal("Ice", 3), "Shiny") pet(d, 1, animal("Grass", 1)) pet(d, 2, animal("Swamp", 2) or animal("Jungle", 2), "Shiny") pet(d, 3, animal("Desert", 3), "Gold")
		trade.left(bot) data[bot] = nil
		for _, p in ipairs(b.pets) do p.model:Destroy() end
		d.tut = 1
		ok("END", true)
		return
	elseif action:sub(1, 5) == "test:" then
''')
open('TrapServer_test.luau','w').write(t)

t=open('../TradeHub.luau').read()
t+="""
task.spawn(function()
	while not state.trade do task.wait(0.1) end
	task.wait(0.5) pick("pets") task.wait(5)
	closePicker() pick("baits") task.wait(1) send("bait", "apple", 2) task.wait(5) closePicker()
end)
"""
open('TradeHub_test.luau','w').write(t)
