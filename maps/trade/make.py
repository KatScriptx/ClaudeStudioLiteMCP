# builds TrapServer and TrapHud and GameSounds for this round from the last ones
import re
t=open('../sounds/TrapServer.luau').read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a[:100]); t=t.replace(a,b)
# --- special pets
one('local PetModels = require(RS:WaitForChild("Modules"):WaitForChild("PetModels"))\n','local PetModels = require(RS:WaitForChild("Modules"):WaitForChild("PetModels"))\nlocal Kinds = require(RS.Modules:WaitForChild("PetKinds")) -- Shiny, Gold and Rainbow\n')
one('local function makePet(tier, pos, name)','-- kind: nil, or "Shiny", "Gold", "Rainbow"\nlocal function makePet(tier, pos, name, kind)')
one('''	tag(m.PrimaryPart, info.name .. " " .. m.Name .. "  $" .. info.value .. "/s", info.color)
''','''	if kind then
		Kinds.Paint(m, kind)
		Kinds.Sparkle(m.PrimaryPart, kind)
		m:SetAttribute("Kind", kind)
	end
	tag(m.PrimaryPart, Kinds.Name(kind, info.name .. " " .. m.Name) .. "  $" .. info.value * Kinds.Mult(kind) .. "/s", kind and Kinds.List[kind].Color or info.color)
''')
one('	local model = makePet(tier, Vector3.zero, animalFor(zone, tier))\n	local w = {model = model, zone = zone, tier = tier,','''	local kind = Kinds.Roll(rng)
	local model = makePet(tier, Vector3.zero, animalFor(zone, tier), kind)
	if kind == "Rainbow" then remote:FireAllClients("msg", "A RAINBOW " .. model.Name .. " is in the " .. zone.biome .. " world!") end
	local w = {model = model, zone = zone, tier = tier, kind = kind,''')
one('		tier = w.tier,\n	}\n','		tier = w.tier, kind = w.kind,\n	}\n')
one('d.carry = {cage = t.cage, pet = t.pet, tier = t.tier,','d.carry = {cage = t.cage, pet = t.pet, tier = t.tier, kind = t.kind,')
one('''local function addPet(d, model, tier, name)''','''local function addPet(d, model, tier, name, kind)''')
one('value = TIERS[tier].value, tier = tier, name = name})','value = TIERS[tier].value * Kinds.Mult(kind), tier = tier, name = name, kind = kind})')
one('		d.cash.Value += TIERS[c.tier].value * 30\n','		d.cash.Value += TIERS[c.tier].value * Kinds.Mult(c.kind) * 30\n')
one('	addPet(d, c.pet, c.tier, c.pet.Name)\n	say(player, TIERS[c.tier].name .. " pet saved!")\n','	addPet(d, c.pet, c.tier, c.pet.Name, c.kind)\n	say(player, Kinds.Name(c.kind, TIERS[c.tier].name) .. " pet saved!")\n')
one('table.insert(pets, {pet.name, pet.tier}) end','table.insert(pets, {pet.name, pet.tier, pet.kind}) end')
one('pcall(makePet, pet[2], Vector3.zero, pet[1])\n				if ok and model then addPet(d, model, pet[2], pet[1]) end','pcall(makePet, pet[2], Vector3.zero, pet[1], pet[3])\n				if ok and model then addPet(d, model, pet[2], pet[1], pet[3]) end')
# --- saving: the newest state is taken at the moment it is written
one('receipts = table.clone(d.receipts)}\nend','receipts = table.clone(d.receipts),\n		daily = d.daily, tut = d.tut, tradesOpen = table.clone(d.tradesOpen), tradesDone = table.clone(d.tradesDone)}\nend')
one('	local new = snapshot(d)\n	for try','	for try')
one('				new.time, new.job = os.time(), not leaving and game.JobId or nil\n','				local new = snapshot(d) -- the newest state, so a slow save never puts something old back\n				new.time, new.job = os.time(), not leaving and game.JobId or nil\n')
one('receipts = {}, lures = {}, crates = {}}\n	showPen','receipts = {}, lures = {}, crates = {}, tradesOpen = {}, tradesDone = {}}\n	showPen')
# --- trading
one('local function join(player)\n','''-- trading (the script TradeServer, the screen is in the script TradeHub)
local trade = require(game:GetService("ServerScriptService"):WaitForChild("TradeServer"))({
	data = data, store = store, say = say, sfx = sfx, save = save, addPet = addPet, tidyPen = tidyPen, makePet = makePet,
	Baits = Baits, TIERS = TIERS, Kinds = Kinds, send = function(event, player, ...) event:FireClient(player, ...) end,
})

local DAILY = 20 * 3600 -- seconds between two free crates
local function dailyLeft(d) return math.max(0, (d.daily or 0) + DAILY - os.time()) end

local function join(player)
''')
one('		d.noRandom = not known or policy.ArePaidRandomItemsRestricted == true\n','		d.noRandom = not known or policy.ArePaidRandomItemsRestricted == true\n		d.paidTrade = STUDIO or known and policy.IsPaidItemTradingAllowed == true -- baits come from crates you can also buy\n')
one('		if data[player] ~= d then return end\n		if saved then\n','''		if data[player] ~= d then return end
		if saved then
			trade.recover(player.UserId, saved) -- a trade that was cut off by a crash
			if data[player] ~= d then return end
			d.tradesOpen, d.tradesDone, d.daily = saved.tradesOpen, saved.tradesDone, saved.daily
			if saved.cash == nil or saved.tut then d.tut = 1 end -- only somebody new gets the tutorial
''')
one('		d.canSave, d.ready = canSave, true\n','		d.canSave, d.ready = canSave, true\n		trade.pushAll()\n')
one('	if not d then return end\n	data[player] = nil\n	crateSpotsGone(player)\n','	if not d then return end\n	trade.left(player)\n	data[player] = nil\n	crateSpotsGone(player)\n')
# while a trade is written down nothing of yours may change
one('	if action ~= "main" then return end\n','	if action ~= "main" then return end\n') 
one('	if action == "upgrade" then\n		local nextCage','	if action == "upgrade" then\n		if d.committing then return end\n		local nextCage')
one('	if type(action) ~= "string" then return end\n','	if type(action) ~= "string" then return end\n	if d.committing then action = "state" end -- a trade is being written down right now\n')
# --- daily crate
one('	elseif action:sub(1, 6) == "equip:" then\n','''	elseif action == "daily" then
		local left = dailyLeft(d)
		if not d.ready then
			note = nil
		elseif left > 0 then
			note = left >= 3600 and ("Next free crate in " .. math.ceil(left / 3600) .. " hours") or ("Next free crate in " .. math.ceil(left / 60) .. " min")
		elseif not root or d.trap or d.carry then
			note = "Finish catching your pet first!"
		else
			d.daily = os.time()
			d.crates.wood = (d.crates.wood or 0) + 1
			note = openCrates(player, d, root, "wood", 1)
			task.spawn(save, player, d)
		end
		action = "state"
	elseif action:sub(1, 6) == "equip:" then
''')
# --- tutorial: what the new player has to do now. 1: catch one, 2: open the free crate
one('''		if d.trap or d.carry then return "Finish catching your pet first!" end
''' if False else '	d.openedAt = os.clock()\n','	d.openedAt = os.clock()\n	if d.tut == 2 then d.tut = nil end -- the tutorial is done\n')
one('local payTimer, uiTimer = 0, 0\n','''local function lesson(player, d, root, button)
	if d.tut == 2 then
		if os.clock() > d.tutEnd then d.tut = nil end
		return {step = "done"}
	end
	if not root then return end
	if d.trap then
		local away = math.abs(d.trap.pet:GetPivot().Position.X - d.trap.zone.spot.X)
		return {step = "drop", now = away < CAGES[d.cage].reach * 0.85, at = d.trap.zone.spot, tall = 9}
	elseif d.carry then
		return {step = button == "CALM IT!" and "calm" or "run", at = Vector3.new(math.clamp(root.Position.X, -20, 20), TOP, SAFE_Z - 12), tall = 8}
	end
	local best, dist
	for _, w in ipairs(wild) do
		if w.zone == zones[1] then
			local m = (w.pos - root.Position).Magnitude
			if not dist or m < dist then best, dist = w, m end
		end
	end
	return {step = button == "SET TRAP" and "set" or "go", at = best and best.pos, tall = best and 5 * TIERS[best.tier].size + 3}
end

local payTimer, uiTimer = 0, 0
''')
one('	addPet(d, c.pet, c.tier, c.pet.Name, c.kind)\n','	if d.tut then d.tut, d.tutEnd = 2, os.clock() + 30 end\n	addPet(d, c.pet, c.tier, c.pet.Name, c.kind)\n')
one('bait and bait.Wake and bait.Wake[level] or 0))\n','bait and bait.Wake and bait.Wake[level] or 0) + (data[player] and data[player].tut and 3 or 0)) -- your very first catch gets a bigger head start\n')
# --- music: is a guardian after you?
one('	zone.run, zone.chasing, zone.noise = run, true, 0\n','	zone.run, zone.chasing, zone.noise, zone.prey = run, true, 0, player\n')
one('{crates = d.crates, button = button, meter = meter, upgrade = upgrade, cash = d.cash.Value})','''{crates = d.crates, button = button, meter = meter, upgrade = upgrade, cash = d.cash.Value,
				daily = d.ready and dailyLeft(d) or nil, chased = chased, tut = d.ready and d.tut and lesson(player, d, root, button) or nil})''')
one('			local upgrade = nextCage and root and','			local chased = false\n			for _, zone in ipairs(zones) do if zone.chasing and zone.prey == player then chased = true end end\n			local upgrade = nextCage and root and')
open('TrapServer.luau','w').write(t)

# the screen
t=open('../bait4/TrapHud.luau').read()
one('local side = holder(UDim2.fromOffset(180, 180), Vector2.new(0, 0.5), UDim2.new(0, 12, 0.45, 0))','local side = holder(UDim2.fromOffset(180, 274), Vector2.new(0, 0.5), UDim2.new(0, 12, 0.4, 0))')
one('local myCrates, toBaits','local tradeButton = sideButton("Trade", 0, 2, "rbxassetid://79466628555036", sky, blue)\nlocal dailyButton = sideButton("Daily", 1, 2, "rbxassetid://103876842715011", gold, orange)\nlocal myCrates, toBaits')
one('	do\n		local badge = block("Frame", baitButton, 56','''	rail(tradeButton, "Trade", "rbxassetid://79466628555036", "7FD8FF", "1C6FDC")
	rail(dailyButton, "Daily", "rbxassetid://103876842715011", "FFE36B", "F08A00")
	do
		-- a red badge on Trade when somebody asks you, and on Daily when the free crate is there
		local function badge(parent, str)
			local b = block("Frame", parent, 56, -8, 34, 28, "FF5A48", "C81E1E", 8)
			make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
			b.Visible = false
			return b, label(b, str, 18, 0, 0, 34, 28, false, 9)
		end
		local asks, count = badge(tradeButton, "0")
		task.spawn(function()
			local hub = player.PlayerGui:WaitForChild("PetTradingHub", 30)
			if not hub then return end
			local function update()
				local n = hub:GetAttribute("Asks") or 0
				asks.Visible, count.Text = n > 0, tostring(n)
			end
			hub:GetAttributeChangedSignal("Asks"):Connect(update)
			update()
		end)
		local free = badge(dailyButton, "!")
		local time
		for _, o in ipairs(dailyButton:GetChildren()) do if o:IsA("TextLabel") then time = o end end
		RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data)
			if kind ~= "ui" or not data.daily then return end
			local left = data.daily
			free.Visible = left <= 0
			free.Rotation = math.sin(os.clock() * 6) * 8
			time.Text = left <= 0 and "FREE!" or left >= 3600 and math.ceil(left / 3600) .. "h" or math.ceil(left / 60) .. "m"
		end)
	end
	do
		local badge = block("Frame", baitButton, 56''')
one('baitButton.Activated:Connect(function() openPanel("Baits") end)\n','''baitButton.Activated:Connect(function() openPanel("Baits") end)
dailyButton.Activated:Connect(function() call("daily") end)
tradeButton.Activated:Connect(function()
	local hub = player.PlayerGui:FindFirstChild("PetTradingHub")
	if hub then hub.Enabled = not hub.Enabled end
end)
''')
open('TrapHud.luau','w').write(t)
t=open('../sounds/GameSounds.luau').read()
one('	potion = {','	-- trading\n	ask = {92299772821202, 0.8, 1.3, 0},\n	traded = {79265118434163, 5, 1.1, 0},\n	potion = {')
open('GameSounds.luau','w').write(t)
