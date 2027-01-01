import re
def load(n): return open(f'/home/claude/bait_old_{n}.luau').read()
class Ed:
    def __init__(s,n): s.t=load(n)
    def one(s,a,b):
        assert s.t.count(a)==1,(s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def cut(s,a,b,new=''):
        assert s.t.count(a)==1,(s.t.count(a),a[:90]); i=s.t.index(a); j=s.t.index(b,i); s.t=s.t[:i]+new+s.t[j:]
S=Ed('TrapServer')
S.one('''local function spawnWild(zone)
	local tier = zone.odds[rng:NextInteger(1, #zone.odds)]
	local model = makePet(tier, Vector3.zero, animalFor(zone, tier))
	local w = {model = model, zone = zone, tier = tier, pos = randomPoint(zone), goal = randomPoint(zone), rest = 0}
''','''-- luck: somebody with a Golden Berry is in this world. The best of a few rolls comes, close to that player
local function spawnWild(zone, luck)
	local tier = 0
	for _ = 1, luck and luck.rolls or 1 do tier = math.max(tier, zone.odds[rng:NextInteger(1, #zone.odds)]) end
	local model = makePet(tier, Vector3.zero, animalFor(zone, tier))
	local w = {model = model, zone = zone, tier = tier, pos = randomPoint(zone), goal = randomPoint(zone), rest = 0}
	if luck then
		local a, far = rng:NextNumber(0, math.pi * 2), rng:NextNumber(16, 32)
		w.pos = Vector3.new(math.clamp(luck.at.X + math.cos(a) * far, -HALF, HALF), TOP, math.clamp(luck.at.Z + math.sin(a) * far, zone.start + 20, zone.start + zone.length - 20))
	end
''')
S.one('''				if n < zone.count then spawnWild(zone) end
''','''				local luck = zone.luck
				if luck and os.clock() - luck.time > 1 then luck = nil end
				if n < zone.count + (luck and 1 or 0) then spawnWild(zone, luck) end
''')
S.one('''local Baits = require(RS.Modules.ShopItems).Baits
''','''local Baits = require(RS.Modules:WaitForChild("Baits"))
-- the bait this player uses and its level
local function usedBait(d)
	local bait = d.using and Baits.List[d.using]
	local level = bait and Baits.Level(d.lures[d.using]) or 0
	if level > 0 then return bait, level end
end
''')
S.one('baits = table.clone(d.baits), rescues','lures = table.clone(d.lures), crates = table.clone(d.crates), using = d.using, rescues')
S.one('''local function chase(zone, player)
''','''local function chase(zone, player)
	local bait, level = nil, nil
	if data[player] then bait, level = usedBait(data[player]) end
''')
S.one('		task.wait(WAKE_TIME)\n','		task.wait(WAKE_TIME + (bait and bait.Wake and bait.Wake[level] or 0))\n')
S.one('''	t.cage:Destroy()
	t.pet:Destroy()
	t.zone.busy = false
''','''	t.cage:Destroy()
	t.pet:Destroy()
	if t.bait then t.bait:Destroy() end
	t.zone.busy = false
''')
S.one('''local function setTrap(player, d, index)
''','''-- the bait under the trap, made of blocks
local function placeBait(bait, at)
	local m = Instance.new("Model")
	m.Name = "TrapBait"
	for _, b in ipairs(bait.Model) do
		part(m, Vector3.new(b[4], b[5], b[6]), at + Vector3.new(b[1], b[2] + b[5] / 2, b[3]), Color3.fromHex(b[7]), {CanCollide = false, CanQuery = false, CanTouch = false,
			FrontSurface = Enum.SurfaceType.Studs, BackSurface = Enum.SurfaceType.Studs, LeftSurface = Enum.SurfaceType.Studs, RightSurface = Enum.SurfaceType.Studs})
	end
	m.Parent = map
	return m
end

local function setTrap(player, d, index)
''')
S.one('	local eating = w.owner and w.rest > 0 -- still busy with the bait: it stands still under the trap\n','''	local eating = w.owner and w.rest > 0 -- a Kitsune that just came: it stands still under the trap
	local bait, level = usedBait(d)
	local stop = bait and bait.Stop and ((not bait.Worlds or bait.Worlds[w.zone.biome]) and bait.Stop[level] or bait.Else) or 0
''')
S.one('time = 0, wake = 0, step = 1, eat = eating and math.max(w.rest, 2.5) or nil,','time = 0, wake = 0, step = 1,\n		phase = eating and math.pi / 2 or 0, hold = eating and math.max(w.rest, 2.5) or stop, -- it runs around the middle, and stops there once for hold seconds\n		slow = bait and bait.Slow and bait.Slow[level] or 1, quiet = bait and bait.Quiet and bait.Quiet[level] or 1,\n		bait = bait and placeBait(bait, spot),')
S.one('''	local zone = t.zone
	t.cage:SetAttribute("Owner", player.UserId)
''','''	local zone = t.zone
	if t.bait then t.bait:Destroy() end
	t.cage:SetAttribute("Owner", player.UserId)
''')
S.one('	if item.Bait then d.baits[item.Bait] = (d.baits[item.Bait] or 0) + item.Amount end\n','	if item.Crate then d.crates[item.Crate] = (d.crates[item.Crate] or 0) + item.Amount end\n')
S.cut('-- Bait: it lands in front of the player','remote.OnServerEvent:Connect(function(player, action)','''-- Opens a crate: first one you already have, otherwise you pay. The script CrateShow lets it look good
local function openCrate(player, d, kind)
	local crate = Baits.Crates[kind]
	if not (crate and d.ready) or os.clock() - (d.openedAt or 0) < 0.5 then return end
	if (d.crates[kind] or 0) > 0 then
		d.crates[kind] -= 1
	elseif crate.Cash and d.cash.Value >= crate.Cash then
		d.cash.Value -= crate.Cash
	else
		return crate.Cash and "Not enough cash yet." or "Get a " .. crate.Name .. " in the Shop first."
	end
	d.openedAt = os.clock()
	local roll, key = rng:NextNumber() * 100, crate.Secret[1]
	for _, item in ipairs(crate.Items) do
		if roll < item[2] then key = item[1] break end
		roll -= item[2]
	end
	local bait, before = Baits.List[key], d.lures[key] or 0
	local most = Baits.NEED[#Baits.NEED]
	local spare = before >= most and Baits.SPARE[bait.Tier] or nil
	if spare then d.cash.Value += spare else d.lures[key] = before + 1 end
	if not d.using then d.using = key end
	remote:FireClient(player, "opened", {crate = kind, key = key, before = before, count = d.lures[key], spare = spare, left = d.crates[kind] or 0})
	if bait.Tier >= 5 then
		task.delay(4, function() for other in pairs(data) do say(other, player.DisplayName .. " got a " .. bait.Name:upper() .. " from a crate!") end end)
	end
end

-- the Kitsune comes to somebody with a Moon Berry
local function kitsuneVisit(player, root)
	local zone
	for _, z in ipairs(zones) do if root.Position.Z >= z.start and root.Position.Z < z.start + z.length then zone = z end end
	if not zone or zone.chasing or zone.state == "return" then return end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local at = root.Position + (look.Magnitude > 0.1 and look.Unit or Vector3.zAxis) * 14
	at = Vector3.new(math.clamp(at.X, -26, 26), TOP, math.clamp(at.Z, zone.start + 14, zone.start + zone.length - 14))
	if ((zone.guard:GetPivot().Position - at) * Vector3.new(1, 0, 1)).Magnitude < 14 + zone.reach then return end
	local name, tier = "Moonfire Kitsune", 7
	remote:FireAllClients("visit", at)
	local model = makePet(tier, Vector3.zero, name)
	local up = at + Vector3.new(0, 2.4 * TIERS[tier].size, 0)
	local face = Vector3.new(root.Position.X, up.Y, root.Position.Z)
	model:PivotTo((face - up).Magnitude > 1 and CFrame.lookAt(up, face) or CFrame.new(up))
	local now = os.clock()
	table.insert(wild, {model = model, zone = zone, tier = tier, pos = at, goal = at, rest = 8, owner = player, mineUntil = now + 12, leaves = now + 45})
	for other in pairs(data) do say(other, "The KITSUNE came to " .. player.DisplayName .. "'s Moon Berry!") end
end

''')
S.one('	if action == "bait" then return throwBait(player, d, root) end\n','')
S.one('receipts = {}, baits = {}}','receipts = {}, lures = {}, crates = {}}')
S.one('		for kind, n in pairs(saved and saved.baits or {berry = 1}) do d.baits[kind] = (d.baits[kind] or 0) + n end -- the first bait is free\n','''		for key, n in pairs(saved and saved.lures or {}) do if Baits.List[key] then d.lures[key] = n end end
		for kind, n in pairs(saved and saved.crates or {wood = 1}) do d.crates[kind] = (d.crates[kind] or 0) + n end -- the first crate is free
		d.using = saved and saved.using and d.lures[saved.using] and saved.using or nil
''')
S.one('''		checkPasses(player, d)
''','''		checkPasses(player, d)
		-- some players may not buy random things with Robux. If we can't find out, they can't either
		local known, policy = pcall(function() return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(player) end)
		d.noRandom = not known or policy.ArePaidRandomItemsRestricted == true
''')
S.one('''		local root = rootOf(player)
		local button, meter
''','''		local root = rootOf(player)
		local button, meter
		if root and root.Position.Z > SAFE_Z and (ui or pay) then
			local bait, level = usedBait(d)
			if bait and bait.Luck and ui then
				for _, z in ipairs(zones) do if root.Position.Z >= z.start and root.Position.Z < z.start + z.length then z.luck = {rolls = bait.Luck[level], at = root.Position, time = os.clock()} end end
			end
			if bait and bait.Visit and pay and not d.trap and not d.carry and rng:NextNumber() < 1 / (bait.Visit[level] * 60) then kitsuneVisit(player, root) end
		end
''')
S.one('makeNoise(home, player, dt * (0.04 + math.random() * 0.08))','makeNoise(home, player, dt * (0.04 + math.random() * 0.08) * t.quiet)')
S.one('''			local fast = 1.6 + math.min(t.tier, 4) * 0.35
			local x = math.cos(t.eat and math.pi / 2 + math.max(0, t.time - t.eat) * fast or t.time * fast) * 14
''','''			if t.hold > 0 and t.phase == math.pi / 2 then
				t.hold -= dt -- eats
			else
				local from = t.phase
				t.phase += dt * (1.6 + math.min(t.tier, 4) * 0.35) * t.slow
				if t.hold > 0 and from < math.pi / 2 and t.phase >= math.pi / 2 then t.phase = math.pi / 2 end
			end
			local x = math.cos(t.phase) * 14
''')
S.one('{baits = d.baits, button = button,','{crates = d.crates, button = button,')
S.one('''			d.cash.Value -= item.Cash
			give(player, d, item)
		end
		action = "state"
	end
''','''			d.cash.Value -= item.Cash
			give(player, d, item)
		end
		action = "state"
	elseif action:sub(1, 5) == "open:" then
		note = openCrate(player, d, action:sub(6))
		action = "state"
	elseif action:sub(1, 6) == "equip:" then
		local key = action:sub(7)
		if d.ready and d.lures[key] and Baits.List[key] then d.using = d.using ~= key and key or nil end
		action = "state"
	end
''')
S.one('	return {shop = {test = STUDIO,','	return {lures = d.lures, crates = d.crates, using = d.using, shop = {noRandom = d.noRandom, test = STUDIO,')
assert 'd.baits' not in S.t and 'throwBait' not in S.t
open('TrapServer.luau','w').write(S.t)

H=Ed('TrapHud')
H.one('local baitButton = sideButton("Bait", 1, 1, "rbxassetid://93330456124994", pink, red)\nlocal myBaits, toBaits = {}, nil -- how many baits you have, and the function that slides the shop to them\n','local baitButton = sideButton("Baits", 1, 1, "rbxassetid://99965089651229", pink, red)\nlocal myCrates, toBaits = {}, nil -- crates you can still open, and the function that slides the shop to them\n')
H.one('rail(baitButton, "Bait", "rbxassetid://93330456124994",','rail(baitButton, "Baits", "rbxassetid://99965089651229",')
H.one('''			if kind ~= "ui" or not data.baits then return end
			myBaits = data.baits
			local n = (myBaits.berry or 0) + (myBaits.gold or 0)
''','''			if kind ~= "ui" or not data.crates then return end
			myCrates = data.crates
			local n = (myCrates.wood or 0) + (myCrates.gold or 0)
''')
H.one('		local Shop = require(RS.Modules:WaitForChild("ShopItems"))\n','		local Shop = require(RS.Modules:WaitForChild("ShopItems"))\n		local Baits = require(RS.Modules:WaitForChild("Baits"))\n')
H.one('full += page.Baits and CRATES','full += page.Crates and CRATES')
H.one('and of the baits\n','and of the crates\n')
H.one('''				paint(b, owned and {"FFE36B", "FF9F14"} or soon and {"8C9BB8", "4C5A78"} or {"C9FF92", "66E63C", "2FB21F"})
				if item.Cash then
					t.Text = os.clock() < poor and "Not enough cash!" or "$" .. commas(item.Cash)
					return
				end
''','''				local have = item.Crate and item.Amount == 1 and myCrates[item.Crate] or 0
				if item.Crate and not item.Cash and state and state.shop.noRandom then soon = true end -- this player may not buy random things
				if have > 0 then soon = false end
				paint(b, owned and {"FFE36B", "FF9F14"} or soon and {"8C9BB8", "4C5A78"} or {"C9FF92", "66E63C", "2FB21F"})
				if have > 0 then t.Text = item.Cash and "OPEN FREE!" or "OPEN (" .. have .. ")" return end
				if item.Cash then
					t.Text = os.clock() < poor and "Not enough cash!" or "$" .. commas(item.Cash)
					return
				end
''')
H.one('''				if item.Cash then
					if cashValue.Value < item.Cash then poor = os.clock() + 1.5 t.Text = "Not enough cash!" else call("buy:" .. key) end
''','''				if item.Crate and item.Amount == 1 and (myCrates[item.Crate] or 0) > 0 then
					call("open:" .. item.Crate)
				elseif item.Cash then
					if cashValue.Value < item.Cash then poor = os.clock() + 1.5 t.Text = "Not enough cash!" else call("open:" .. item.Crate) end
''')
H.cut('		-- a bait with the pets it can bring.','			local big = block("Frame", card, 424, 12, 102, 134','''		-- a crate with the baits you could get. The last one is bigger, black and ???
		local function crateCard(key, y, look, rayColor, part)
			local crate = Baits.Crates[key]
			local card = block("Frame", scroll, 14, y, 538, 204, "FFFFFF", "FFFFFF", 14)
			paint(card, look)
			card.ClipsDescendants = true
			rays(card, 58, 100, 900, rayColor)
			studded(card, 538, 204, 0.8)
			label(card, crate.Name, 27, 14, 8, 300, 34, true)
			table.insert(sway, {icon(card, crate.Icon, 92, 12, 54, 0, 16), 5, part})
			for i, item in ipairs(crate.Items) do
				local bait = Baits.List[item[1]]
				local tier = TIERS[bait.Tier]
				local tile = block("Frame", card, 116 + (i - 1) * 76, 54, 70, 92, tier[3], tier[4], 15)
				studded(tile, 70, 92, 0.85)
				icon(tile, bait.Icon, 46, 12, 21, 0, 17)
				local name = label(tile, bait.Short or bait.Name, 12, 2, 3, 66, 16, false, 20)
				name.TextScaled = true
				make("UITextSizeConstraint", {MaxTextSize = 13}, name)
				label(tile, item[2] .. "%", 16, 0, 69, 70, 22, false, 20)
			end
''')
H.one('			if PetIcon.add(big, crate.Secret[1], false, UDim2.fromOffset(108, 104), UDim2.fromOffset(-3, 2)) then big.Icon.ZIndex = 17 end\n','''			for _, o in ipairs(icon(big, Baits.List[crate.Secret[1]].Icon, 84, 9, 13, 0, 17):GetChildren()) do if o:IsA("ImageLabel") then o.ImageColor3 = INK end end
''')
H.one('			if page.Baits then\n','			if page.Crates then\n')
H.one('ipairs(page.Baits) do crateCard','ipairs(page.Crates) do crateCard')
H.one('			if not page.Baits then\n','			if not page.Crates then\n')
H.one('''	local mine = {Index = {index, fillIndex}, Rebirth = {rebirth, fillRebirth}, Shop = {robux, fillShop}}
''','''	-- your baits: one card for each, tap to use it
	local bag = window("Baits", "rbxassetid://99965089651229", "FFC98A", "E8641A")
	local fillBag
	do
		local Baits = require(RS.Modules:WaitForChild("Baits"))
		local get = block("TextButton", bag.header, 318, 17, 170, 48, "B6F57C", "2FA81F", 18)
		studded(get, 170, 48, 0.8)
		shine(get)
		label(get, "GET MORE", 20, 0, -1, 170, 48, false, 20)
		press(get)
		get.Activated:Connect(function()
			show("Shop")
			task.wait(0.5)
			toBaits()
		end)
		local cards = {}
		for i, key in ipairs(Baits.Order) do
			local bait = Baits.List[key]
			local look = TIERS[bait.Tier] or {"Secret", nil, "FFE07A", "EE7A14"}
			local c = block("Frame", bag.content, 12 + (i - 1) % 3 * 189, 10 + math.floor((i - 1) / 3) * 148, 178, 138, "FFFFFF", "FFFFFF", 14)
			studded(c, 178, 138, 0.82)
			local name = label(c, "", 15, 6, 4, 166, 20)
			local pic = icon(c, bait.Icon, 54, 9, 28, 0, 16)
			local text = label(c, "", 12, 70, 26, 102, 58, true)
			text.TextWrapped = true
			local level = label(c, "", 13, 0, 85, 178, 16)
			local use = block("TextButton", c, 10, 104, 158, 27, "FFFFFF", "FFFFFF", 16)
			shine(use)
			local useText = label(use, "", 15, 0, -1, 158, 27, false, 20)
			press(use)
			use.Activated:Connect(function() if state and (state.lures[key] or 0) > 0 then call("equip:" .. key) end end)
			cards[key] = function()
				local n = state.lures[key] or 0
				local l = Baits.Level(n)
				local using = state.using == key
				c.UIGradient.Color = ColorSequence.new(hex(l > 0 and look[3] or "3A4A86"), hex(l > 0 and look[4] or "18234F"))
				for k, o in ipairs(pic:GetChildren()) do if o:IsA("ImageLabel") then o.ImageColor3 = l > 0 and k == 1 and WHITE or INK end end
				name.Text = l > 0 and bait.Name or "???"
				text.Text = l > 0 and bait.Text(bait, l) or "Open crates to find it"
				local need = Baits.NEED[l + 1]
				level.Text = l == 0 and "" or need and "Level " .. l .. "  (" .. n .. "/" .. need .. ")" or "Level " .. l .. "  MAX"
				use.Visible = l > 0
				use.UIGradient.Color = ColorSequence.new(hex(using and "FFE36B" or "B6F57C"), hex(using and "F29A12" or "2FA81F"))
				useText.Text = using and "USING" or "USE"
			end
		end
		fillBag = function() if state then for _, f in pairs(cards) do f() end end end
		RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind) if kind == "opened" then task.delay(0.2, call, "state") end end)
	end

	local mine = {Index = {index, fillIndex}, Rebirth = {rebirth, fillRebirth}, Shop = {robux, fillShop}, Baits = {bag, fillBag}}
''')
H.cut('baitButton.Activated:Connect(function()\n','local sellArmed = 0','baitButton.Activated:Connect(function() openPanel("Baits") end)\n')
assert 'myBaits' not in H.t
open('TrapHud.luau','w').write(H.t)

I=Ed('ShopItems')
I.cut('		-- bait bought with cash\n','	},\n	Tabs','''		-- crates with baits. What is in them: the module Baits
		wood1 = {Kind = "crate", Cash = 500, Name = "Bait Crate", Crate = "wood", Amount = 1},
		gold1 = {Kind = "product", Id = 0, Price = 49, Count = 1, Name = "Golden Crate", Crate = "gold", Amount = 1},
		gold5 = {Kind = "product", Id = 0, Price = 199, Count = 5, Name = "5 Golden Crates", Crate = "gold", Amount = 5},
''')
I.one('{Name = "Baits", Icon = img(93330456124994), Baits = {"gold", "berry"}},','{Name = "Baits", Icon = img(108533308198130), Crates = {"gold", "wood"}},')
I.cut('	-- the pets each bait can bring','}\n\0' if False else '	Baits = {','')
i=I.t.index('	Baits = {'); I.t=I.t[:i]+'}\n'
open('ShopItems.luau','w').write(I.t)
