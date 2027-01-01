-- Puts bait in Trap A Pet: changes TrapServer, TrapHud, ShopItems, PetModels, KitsuneRig and KitsuneAnimator, and adds BaitShow
local get, base = ...
assert(game.Name == "Trap A Pet", game.Name)
assert(not game:GetService("RunService"):IsRunning(), "INFO playing")
local SP, SS, RS = game.StarterPlayer.StarterPlayerScripts, game.ServerStorage, game.ReplicatedStorage
local M, TS, HUD = RS.Modules, game.ServerScriptService.TrapServer, SP.TrapHud
assert(not SP:FindFirstChild("BaitShow"), "INFO done already")
local function edit(name, src, list)
	for k, e in list do
		local i, j = src:find(e[1], 1, true)
		assert(i, "INFO " .. name .. " missing " .. k .. " " .. e[1]:sub(1, 60)) assert(not src:find(e[1], j + 1, true), "INFO " .. name .. " two of " .. k .. " " .. e[1]:sub(1, 60))
		src = src:sub(1, i - 1) .. e[2] .. src:sub(j + 1)
	end
	local ok, er = loadstring(src) assert(ok, "INFO " .. name .. " broken " .. tostring(er)) return src
end

local it = M.ShopItems.Source
local a = it:find("		-- the crates don't exist in the game yet", 1, true) assert(a, "INFO items a")
it = it:sub(1, a - 1) .. get(base .. "items_end.luau")
assert(loadstring(it), "INFO items broken")

local models = edit("models", M.PetModels.Source, {{[[	{"Flamingo",5,"bird",pink,white,pink,orange,"","Swamp"},
]], [[	{"Flamingo",5,"bird",pink,white,pink,orange,"","Swamp"},
	-- only comes to bait. Its model is in ReplicatedStorage/SecretPets
	{"Moonfire Kitsune",7,"beast",navy,purple,cyan,cyan,"","Bait"},
]]}})
local rig = edit("rig", M.KitsuneRig.Source, {{"{name, root.CFrame:ToObjectSpace(p.CFrame)}", "{name, p:GetAttribute(\"Rest\") or root.CFrame:ToObjectSpace(p.CFrame)}"}})
local anim = edit("anim", SP.KitsuneAnimator.Source, {
	{"e.rig:pose(root.CFrame, e.t,", "e.rig:pose(root.CFrame * CFrame.new(0, -(model:GetAttribute(\"Lift\") or 0), 0), e.t,"},
	{"while true do\n", [[-- a Kitsune that came to bait. Lift: how high its Root is above the ground
workspace:WaitForChild("TrapMap").ChildAdded:Connect(function(m) if m:IsA("Model") and m:GetAttribute("Rig") == "Kitsune" then add(m) end end)
while true do
]]},
})

local server = edit("server", TS.Source, {
	{[[	{name = "Celestial", value = 2000, color = Color3.fromRGB(90, 250, 255), size = 1.7},
]], [[	{name = "Celestial", value = 2000, color = Color3.fromRGB(90, 250, 255), size = 1.7},
	{name = "Secret", value = 3000, color = Color3.fromRGB(190, 140, 255), size = 1.6}, -- only comes to bait
]]},
	{[[local function makePet(tier, pos, name)
	local info = TIERS[tier]
	local m = PetModels.Build(tier, pos, info.size, name, true)
]], [[-- the Kitsune has its own model and its own animation (KitsuneAnimator)
local function makeSecret(pos, name, size)
	local m = RS.SecretPets[name]:Clone()
	m:SetAttribute("Stroll", nil)
	m:ScaleTo(0.8)
	local root, lift = m.PrimaryPart, 2.4 * size
	local ground = root.CFrame
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") and p ~= root then p:SetAttribute("Rest", ground:ToObjectSpace(p.CFrame)) end end
	m:SetAttribute("Lift", lift)
	root.CFrame = ground * CFrame.new(0, lift, 0)
	m:PivotTo(CFrame.new(pos + Vector3.new(0, lift, 0)))
	return m
end

local function makePet(tier, pos, name)
	local info = TIERS[tier]
	local m = tier == 7 and makeSecret(pos, name, info.size) or PetModels.Build(tier, pos, info.size, name, true)
]]},
	{"local function nearestWild(position)\n", "local function nearestWild(position, player)\n"},
	{[[		if m < dist and not w.zone.chasing then best, dist = i, m end
]], [[		local mine = w.owner and os.clock() < w.mineUntil -- a pet that came to somebody's bait is only his for a few seconds
		if m < 18 and mine and w.owner == player then m -= 18 end
		if m < dist and not w.zone.chasing and not (mine and w.owner ~= player) then best, dist = i, m end
]]},
	{[[		for _, w in ipairs(wild) do
			if w.rest > 0 then]], [[		for i = #wild, 1, -1 do
			if wild[i].leaves and os.clock() > wild[i].leaves then wild[i].model:Destroy() table.remove(wild, i) end
		end
		for _, w in ipairs(wild) do
			if w.rest > 0 then]]},
	{[[					w.model.PrimaryPart.CFrame = CFrame.lookAt(at, at + gap.Unit)
]], [[					local cf = CFrame.lookAt(at, at + gap.Unit)
					if w.model:GetAttribute("Rig") then w.model:PivotTo(cf) else w.model.PrimaryPart.CFrame = cf end
]]},
	{"				for _, w in ipairs(wild) do if w.zone == zone then n += 1 end end", "				for _, w in ipairs(wild) do if w.zone == zone and not w.leaves then n += 1 end end"},
	{[[local ShopItems = require(RS.Modules:WaitForChild("ShopItems")).Items
]], [[local ShopItems = require(RS.Modules:WaitForChild("ShopItems")).Items
local Baits = require(RS.Modules.ShopItems).Baits
]]},
	{"		rescues = d.rescues, shield =", "		baits = table.clone(d.baits), rescues = d.rescues, shield ="},
	{[[	local spot = Vector3.new(math.clamp(w.pos.X, -14, 14), TOP, w.pos.Z)
]], [[	local eating = w.owner and w.rest > 0 -- still busy with the bait: it stands still under the trap
	local spot = Vector3.new(eating and w.pos.X or math.clamp(w.pos.X, -14, 14), TOP, w.pos.Z)
]]},
	{"	w.model:PivotTo(CFrame.new(spot + Vector3.new(14, 2.4 * TIERS[w.tier].size, 0)))\n", "	w.model:PivotTo(CFrame.new(spot + Vector3.new(eating and 0 or 14, 2.4 * TIERS[w.tier].size, 0)))\n"},
	{"		time = 0, wake = 0, step = 1,\n", "		time = 0, wake = 0, step = 1, eat = eating and math.max(w.rest, 2.5) or nil,\n"},
	{[[			local x = math.cos(t.time * (1.6 + math.min(t.tier, 4) * 0.35)) * 14
]], [[			local fast = 1.6 + math.min(t.tier, 4) * 0.35
			local x = math.cos(t.eat and math.pi / 2 + math.max(0, t.time - t.eat) * fast or t.time * fast) * 14
]]},
	{"	if item.Flag and not d[item.Flag] then", "	if item.Bait then d.baits[item.Bait] = (d.baits[item.Bait] or 0) + item.Amount end\n	if item.Flag and not d[item.Flag] then"},
	{[[remote.OnServerEvent:Connect(function(player, action)
	local d = data[player]
	local root = rootOf(player)
	if not (d and root and d.ready) then return end
]], [[-- Bait: it lands in front of the player, a wheel of pets spins above it (the script BaitShow), then the pet is there and eats
local SPIN_TIME = 2.75
local function throwBait(player, d, root)
	local kind = (d.baits.gold or 0) > 0 and "gold" or (d.baits.berry or 0) > 0 and "berry"
	if not kind then return say(player, "You need bait first. Get some in the Shop!") end
	if d.trap or d.carry then return say(player, "Finish catching your pet first!") end
	if d.throwing then return end
	if root.Position.Z < SAFE_Z + 10 then return say(player, "Go past the safe zone to throw your bait!") end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local at = root.Position + (look.Magnitude > 0.1 and look.Unit or Vector3.zAxis) * 11
	local zone
	for _, z in ipairs(zones) do if root.Position.Z >= z.start and root.Position.Z < z.start + z.length then zone = z end end
	if not zone then return say(player, "You can't throw bait here.") end
	at = Vector3.new(math.clamp(at.X, -26, 26), TOP, math.clamp(at.Z, zone.start + 14, zone.start + zone.length - 14))
	if zone.chasing or zone.state == "return" then return say(player, "Not now, the guardian is awake!") end
	if ((zone.guard:GetPivot().Position - at) * Vector3.new(1, 0, 1)).Magnitude < 14 + zone.reach then return say(player, "Too close to the guardian!") end

	local bait = Baits[kind]
	d.baits[kind] -= 1
	d.throwing = true
	local roll, pet = rng:NextNumber() * 100, bait.Secret
	for _, p in ipairs(bait.Pets) do
		if roll < p[2] then pet = p break end
		roll -= p[2]
	end
	local name, tier = pet[1], pet[3]
	remote:FireAllClients("bait", {kind = kind, from = root.Position, at = at, name = name, tier = tier, eat = bait.Eat, owner = player.UserId})
	task.delay(SPIN_TIME, function()
		d.throwing = nil
		local model = makePet(tier, Vector3.zero, name)
		local up = at + Vector3.new(0, 2.4 * TIERS[tier].size, 0)
		local r = rootOf(player)
		local face = r and Vector3.new(r.Position.X, up.Y, r.Position.Z) or up - Vector3.zAxis
		model:PivotTo((face - up).Magnitude > 1 and CFrame.lookAt(up, face) or CFrame.new(up))
		local now = os.clock()
		table.insert(wild, {model = model, zone = zone, tier = tier, pos = at, goal = at, rest = bait.Eat, owner = player, mineUntil = now + 10, leaves = now + 45})
		if tier >= 5 then
			for other in pairs(data) do say(other, player.DisplayName .. "'s bait brought a " .. TIERS[tier].name:upper() .. " " .. name .. "!") end
		else
			say(player, (tier == 3 and "An " or "A ") .. TIERS[tier].name .. " " .. name .. "! Trap it while it eats!")
		end
	end)
end

remote.OnServerEvent:Connect(function(player, action)
	local d = data[player]
	local root = rootOf(player)
	if not (d and root and d.ready) then return end
	if action == "bait" then return throwBait(player, d, root) end
]]},
	{"		local w = nearestWild(root.Position)\n", "		local w = nearestWild(root.Position, player)\n"},
	{"				if nearestWild(root.Position) then", "				if nearestWild(root.Position, player) then"},
	{"rescues = 0, shield = 0, receipts = {}}\n", "rescues = 0, shield = 0, receipts = {}, baits = {}}\n"},
	{"		d.canSave, d.ready = canSave, true\n", "		for kind, n in pairs(saved and saved.baits or {berry = 1}) do d.baits[kind] = (d.baits[kind] or 0) + n end -- the first bait is free\n		d.canSave, d.ready = canSave, true\n"},
	{"			remote:FireClient(player, \"ui\", {button = button,", "			remote:FireClient(player, \"ui\", {baits = d.baits, button = button,"},
	{[[		action = "state"
	end
]], [[		action = "state"
	elseif action:sub(1, 4) == "buy:" then
		-- things that cost cash
		local item = ShopItems[action:sub(5)]
		if d.ready and item and item.Kind == "cash" and d.cash.Value >= item.Cash then
			d.cash.Value -= item.Cash
			give(player, d, item)
		end
		action = "state"
	end
]]},
})

local hud = edit("hud", HUD.Source, {
	{[[local rebirthButton = sideButton("Rebirth", 0, 1, REBIRTH, lilac, violet)
]], [[local rebirthButton = sideButton("Rebirth", 0, 1, REBIRTH, lilac, violet)
local baitButton = sideButton("Bait", 1, 1, "rbxassetid://93330456124994", pink, red)
local myBaits, toBaits = {}, nil -- how many baits you have, and the function that slides the shop to them
]]},
	{[[	rail(rebirthButton, "Rebirth", SPIN, "E2A6FF", "7A22D8")
]], [[	rail(rebirthButton, "Rebirth", SPIN, "E2A6FF", "7A22D8")
	rail(baitButton, "Bait", "rbxassetid://93330456124994", "FFC26B", "E8701A")
	do
		local badge = block("Frame", baitButton, 56, -8, 34, 28, "FF5A48", "C81E1E", 8)
		make("UICorner", {CornerRadius = UDim.new(0, 8)}, badge)
		local count = label(badge, "0", 18, 0, 0, 34, 28, false, 9)
		badge.Visible = false
		RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data)
			if kind ~= "ui" or not data.baits then return end
			myBaits = data.baits
			local n = (myBaits.berry or 0) + (myBaits.gold or 0)
			badge.Visible = n > 0
			count.Text = n > 99 and "99+" or tostring(n)
		end)
	end
]]},
	{"page.Crates and CRATES or PART", "page.Baits and CRATES or PART"},
	{"and of the crates\n", "and of the baits\n"},
	{"		-- a crate with the pets you could get.", "		-- a bait with the pets it can bring."},
	{"			local crate = Shop.Crates[key]\n", "			local crate = Shop.Baits[key]\n"},
	{[[			label(card, crate.Name, 27, 14, 8, 300, 34, true)
]], [[			label(card, crate.Name, 27, 14, 8, 300, 34, true)
			local have = label(card, "", 16, 230, 12, 184, 28, true)
			have.TextXAlignment = Enum.TextXAlignment.Right
			table.insert(updates, function() local n = myBaits[key] or 0 have.Text = n > 0 and "You have " .. n or "" end)
]]},
	{[[			if page.Crates then
				for i, key in ipairs(page.Crates) do]], [[			if page.Baits then
				toBaits = function() tween(scroll, 0.5, {CanvasPosition = Vector2.new(0, top * pixels())}, Enum.EasingStyle.Quint) end
				for i, key in ipairs(page.Baits) do]]},
	{"			if not page.Crates then\n", "			if not page.Baits then\n"},
	{"			local owned, soon\n", "			local owned, soon\n			local poor = 0 -- until when it says that you can't pay it\n"},
	{[[				t.Text = (item.Count and item.Count .. "x   " or "") ..]], [[				if item.Cash then
					t.Text = os.clock() < poor and "Not enough cash!" or "$" .. commas(item.Cash)
					return
				end
				t.Text = (item.Count and item.Count .. "x   " or "") ..]]},
	{[[				if item.Id == 0 then
					call("test:" .. key)]], [[				if item.Cash then
					if cashValue.Value < item.Cash then poor = os.clock() + 1.5 t.Text = "Not enough cash!" else call("buy:" .. key) end
				elseif item.Id == 0 then
					call("test:" .. key)]]},
	{"				if it.Id ~= 0 then\n", "				if it.Id and it.Id ~= 0 then\n"},
	{[[base.Activated:Connect(function() call("base") end)
]], [[base.Activated:Connect(function() call("base") end)
baitButton.Activated:Connect(function()
	if (myBaits.berry or 0) + (myBaits.gold or 0) > 0 then
		RS.TrapEvent:FireServer("bait")
	else
		openPanel("Shop")
		task.wait(0.5)
		toBaits()
	end
end)
]]},
})
local show = get(base .. "BaitShow.luau")
local ok, er = loadstring(show) assert(ok, "INFO show broken " .. tostring(er))

local bf = Instance.new("Folder") bf.Name = "Backup_BeforeBait"
for _, s in {TS, HUD, SP.KitsuneAnimator, M.ShopItems, M.PetModels, M.KitsuneRig} do local c = s:Clone() if c:IsA("BaseScript") then c.Enabled = false end c.Parent = bf end
bf.Parent = SS
TS.Source, HUD.Source, SP.KitsuneAnimator.Source, M.ShopItems.Source, M.PetModels.Source, M.KitsuneRig.Source = server, hud, anim, it, models, rig
local s = Instance.new("LocalScript") s.Name = "BaitShow" s.Source = show s.Parent = SP
return "built"
