-- Trap a Pet: put this Script in ServerScriptService
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")

local remote = Instance.new("RemoteEvent")
remote.Name = "TrapEvent"
remote.Parent = RS
local map = workspace:FindFirstChild("TrapMap") or Instance.new("Folder")
map.Name = "TrapMap"
map.Parent = workspace
local showcase = workspace:FindFirstChild("PetShowcase")
if showcase then showcase:Destroy() end
local PetModels = require(RS:WaitForChild("Modules"):WaitForChild("PetModels"))
local Kinds = require(RS.Modules:WaitForChild("PetKinds")) -- Shiny, Gold and Rainbow

local TOP = 20 -- floor height
local SAFE_Z = 40 -- past this z is dangerous
local WALK_SPEED = 26 -- normal player speed
local GUARD_SPEED = 24 -- guardian chase speed
local HARD = {0, 1.5, 3, 5, 7, 9} -- how much faster the guardian of each world is. Train on a treadmill to keep up
local TIERS = {
	{name = "Common", value = 2, color = Color3.fromRGB(235, 235, 240), size = 1},
	{name = "Rare", value = 8, color = Color3.fromRGB(70, 160, 255), size = 1.2},
	{name = "Epic", value = 30, color = Color3.fromRGB(175, 90, 255), size = 1.35},
	{name = "Golden", value = 120, color = Color3.fromRGB(255, 200, 40), size = 1.5},
	{name = "Mythic", value = 500, color = Color3.fromRGB(255, 70, 90), size = 1.6},
	{name = "Celestial", value = 2000, color = Color3.fromRGB(90, 250, 255), size = 1.7},
	{name = "Secret", value = 3000, color = Color3.fromRGB(190, 140, 255), size = 1.6}, -- only comes to bait
}
local CAGES = {
	{name = "Wood", color = Color3.fromRGB(150, 100, 55), reach = 2.5, cost = 0},
	{name = "Iron", color = Color3.fromRGB(150, 155, 170), reach = 3, cost = 200},
	{name = "Gold", color = Color3.fromRGB(255, 200, 40), reach = 3.5, cost = 1500},
	{name = "Crystal", color = Color3.fromRGB(100, 235, 255), reach = 4.2, cost = 8000},
}

local function part(parent, size, pos, color, props)
	local p = Instance.new("Part")
	p.Size, p.Position, p.Color = size, pos, color
	p.Anchored = true
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Studs
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent
	return p
end

local function tag(adornee, text, color)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(160, 36)
	b.StudsOffset = Vector3.new(0, 3, 0)
	b.MaxDistance = 90
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextStrokeTransparency = 0
	t.TextColor3 = color
	t.Text = text
	t.Parent = b
	b.Parent = adornee
	return t
end

-- the Kitsune has its own model and its own animation (KitsuneAnimator)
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

-- kind: nil, or "Shiny", "Gold", "Rainbow"
local function makePet(tier, pos, name, kind)
	local info = TIERS[tier]
	local m = tier == 7 and makeSecret(pos, name, info.size) or PetModels.Build(tier, pos, info.size, name, true)
	if kind then
		Kinds.Paint(m, kind)
		Kinds.Sparkle(m.PrimaryPart, kind)
		m:SetAttribute("Kind", kind)
	end
	tag(m.PrimaryPart, Kinds.Name(kind, info.name .. " " .. m.Name) .. "  $" .. info.value * Kinds.Mult(kind) .. "/s", Kinds.Color(kind) or info.color)
	m.PrimaryPart:FindFirstChildOfClass("BillboardGui").StudsOffset = Vector3.new(0, 4.2 * info.size, 0)
	m.Parent = map
	return m
end

-- the cage models are in ServerStorage/CageMeshes. Their pivot is on the ground. Big pets get a bigger cage
local function makeCage(level, pos, size)
	local m = game:GetService("ServerStorage").CageMeshes[CAGES[level].name]:Clone()
	m.Name = "Cage"
	local k = math.max(1, size * 0.8)
	m:ScaleTo(k)
	m:SetAttribute("K", k)
	m:SetAttribute("Metal", level > 1)
	m:PivotTo(CFrame.new(pos))
	m.Parent = map
	return m
end

-- the cage falls, bounces once and throws up dust
local function slamCage(cage, pos)
	local from = cage:GetPivot().Position.Y - pos.Y
	local k = cage:GetAttribute("K") or 1
	task.spawn(function()
		local t = 0
		while t < 0.36 and cage.Parent do
			t += Run.Heartbeat:Wait()
			local y = t < 0.16 and from * (1 - (t / 0.16) ^ 2) or math.max(0, math.sin((t - 0.16) / 0.2 * math.pi)) * 0.7
			if t >= 0.36 then y = 0 end
			cage:PivotTo(CFrame.new(pos + Vector3.new(0, y, 0)))
		end
	end)
	task.delay(0.15, function()
		local p = part(nil, Vector3.new(12 * k, 0.4, 12 * k), pos + Vector3.new(0, 0.4, 0), Color3.new(1, 1, 1), {Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false})
		p.Name = "CageDust" -- the script GameSounds makes the noise
		p:SetAttribute("Metal", cage:GetAttribute("Metal"))
		p.Parent = map
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(226, 212, 184))
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 5)})
		e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1)})
		e.Lifetime, e.Speed, e.SpreadAngle = NumberRange.new(0.5, 0.9), NumberRange.new(5, 11), Vector2.new(75, 75)
		e.Drag, e.Rate, e.RotSpeed = 3, 150, NumberRange.new(-60, 60)
		e.Parent = p
		task.wait(0.2)
		e.Enabled = false
		task.wait(1)
		p:Destroy()
	end)
end

-- Zones: wild pets walk around and any of them can be trapped
local zones, wild = {}, {}
local names = {"Grass", "Jungle", "Desert", "Swamp", "Ice", "Lava"}
local odds = {{1,1,1,1,2,2,3}, {2,2,2,2,3,3,4}, {2,2,2,3,3,4}, {3,3,3,3,4,4,5}, {2,3,3,3,4,4,5}, {4,5,5,6,6}} -- only rarities this world has an animal for
local WILD_SPEED = 3.4 -- how fast wild pets stroll around
local HALF = 40 -- how far pets wander from the middle
local rng = Random.new()

local function randomPoint(zone)
	return Vector3.new(rng:NextNumber(-HALF, HALF), TOP, zone.start + rng:NextNumber(20, (zone.length or 200) - 20))
end

-- the animal of this world with this rarity
local function animalFor(zone, tier)
	for _, sp in ipairs(PetModels.Species) do
		if sp[9] == zone.biome and sp[2] == tier then return sp[1] end
	end
end

-- luck: somebody with a Golden Berry is in this world. The best of a few rolls comes, close to that player
local function spawnWild(zone, luck)
	local tier = 0
	for _ = 1, luck and luck.rolls or 1 do tier = math.max(tier, zone.odds[rng:NextInteger(1, #zone.odds)]) end
	local kind = Kinds.Roll(rng)
	local model = makePet(tier, Vector3.zero, animalFor(zone, tier), kind)
	if kind == "Rainbow" then remote:FireAllClients("msg", "A RAINBOW " .. model.Name .. " is in the " .. zone.biome .. " world!") end
	local w = {model = model, zone = zone, tier = tier, kind = kind, pos = randomPoint(zone), goal = randomPoint(zone), rest = 0}
	if luck then
		local a, far = rng:NextNumber(0, math.pi * 2), rng:NextNumber(16, 32)
		w.pos = Vector3.new(math.clamp(luck.at.X + math.cos(a) * far, -HALF, HALF), TOP, math.clamp(luck.at.Z + math.sin(a) * far, zone.start + 20, zone.start + zone.length - 20))
	end
	model:PivotTo(CFrame.new(w.pos + Vector3.new(0, 2.4 * TIERS[tier].size, 0)))
	table.insert(wild, w)
end

-- an event changes a pet that walks around
local function mutate(w, mut)
	local base = Kinds.Split(w.kind)
	w.kind = Kinds.Join(base, mut)
	local m, info = w.model, TIERS[w.tier]
	Kinds.Paint(m, mut)
	Kinds.Sparkle(m.PrimaryPart, mut)
	m:SetAttribute("Kind", w.kind)
	local label = m.PrimaryPart:FindFirstChildOfClass("BillboardGui").TextLabel
	label.Text = Kinds.Name(w.kind, info.name .. " " .. m.Name) .. "  $" .. info.value * Kinds.Mult(w.kind) .. "/s"
	label.TextColor3 = Kinds.Color(w.kind)
end
-- an extra pet from the admin panel. It leaves after 10 minutes, and the world keeps its own pets
local function spawnPet(zone, tier, name, kind)
	local model = makePet(tier, Vector3.zero, name, kind)
	local w = {model = model, zone = zone, tier = tier, kind = kind, pos = randomPoint(zone), goal = randomPoint(zone), rest = 0, leaves = os.clock() + 600}
	model:PivotTo(CFrame.new(w.pos + Vector3.new(0, 2.4 * TIERS[tier].size, 0)))
	table.insert(wild, w)
end

local function nearestWild(position, player)
	local best, dist = nil, 18
	for i, w in ipairs(wild) do
		local m = (Vector3.new(position.X, TOP, position.Z) - w.pos).Magnitude
		local mine = w.owner and os.clock() < w.mineUntil -- a pet that came to somebody's bait is only his for a few seconds
		if m < 18 and mine and w.owner == player then m -= 18 end
		if m < dist and not w.zone.chasing and not (mine and w.owner ~= player) then best, dist = i, m end
	end
	return best
end

for i, name in ipairs(names) do
	local start = SAFE_Z + (i - 1) * 200
	local lava = i == #names -- the lava world is one long zone, guarded by the Ember Dragon
	local home = lava and Vector3.new(0, TOP, start + 330) or Vector3.new(24, TOP, start + 150)
	local guard = Instance.new("Model")
	local torso = part(guard, Vector3.new(6, 7, 4), home + Vector3.new(0, 5, 0), Color3.fromRGB(90, 70, 90), {CanCollide = false})
	part(guard, Vector3.new(4, 3, 4), home + Vector3.new(0, 10, 0), Color3.fromRGB(110, 85, 110), {CanCollide = false})
	for _, x in ipairs({-1, 1}) do
		part(guard, Vector3.new(1, 0.6, 0.2), home + Vector3.new(x, 10.3, -2.1), Color3.fromRGB(255, 60, 60), {Material = Enum.Material.Neon, CanCollide = false})
		part(guard, Vector3.new(2, 6, 2), home + Vector3.new(x * 4, 5, 0), Color3.fromRGB(110, 85, 110), {CanCollide = false})
	end
	guard.PrimaryPart = torso
	guard.Parent = map
	local zone = {start = start, biome = name, odds = odds[i], guard = guard, label = tag(torso, "", Color3.fromRGB(255, 90, 70)), state = "sleep", noise = 0, rest = guard:GetPivot(), count = lava and 4 or 3, length = lava and 400 or 200, reach = lava and 12 or name == "Swamp" and 9 or 6, hard = HARD[i]}
	table.insert(zones, zone)
	for _ = 1, zone.count do spawnWild(zone) end
end

-- wandering and respawning
task.spawn(function()
	local respawn = 0
	while true do
		local dt = task.wait(0.05)
		for i = #wild, 1, -1 do
			if wild[i].leaves and os.clock() > wild[i].leaves then wild[i].model:Destroy() table.remove(wild, i) end
		end
		for _, w in ipairs(wild) do
			if w.rest > 0 then
				w.rest -= dt
			else
				local gap = w.goal - w.pos
				if gap.Magnitude < 1 then
					w.goal, w.rest = randomPoint(w.zone), rng:NextNumber(0.5, 2.5)
				else
					w.pos += gap.Unit * math.min(WILD_SPEED * dt, gap.Magnitude)
					local at = w.pos + Vector3.new(0, 2.4 * TIERS[w.tier].size, 0)
					local cf = CFrame.lookAt(at, at + gap.Unit)
					if w.model:GetAttribute("Rig") then w.model:PivotTo(cf) else w.model.PrimaryPart.CFrame = cf end
				end
			end
		end
		respawn += dt
		if respawn >= 4 then
			respawn = 0
			for _, zone in ipairs(zones) do
				local n = 0
				for _, w in ipairs(wild) do if w.zone == zone and not w.leaves then n += 1 end end
				local luck = zone.luck
				if luck and os.clock() - luck.time > 1 then luck = nil end
				if n < zone.count + (luck and 1 or 0) then spawnWild(zone, luck) end
			end
		end
	end
end)

local spawnPad = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if spawnPad then
	spawnPad.Anchored = true
	spawnPad.Position = Vector3.new(0, TOP + 0.5, -10)
end

local data = {} -- per player
local Market = game:GetService("MarketplaceService")
local ShopItems = require(RS.Modules:WaitForChild("ShopItems")).Items
local Baits = require(RS.Modules:WaitForChild("Baits"))
-- the bait this player uses and its level
local function usedBait(d)
	local bait = d.using and Baits.List[d.using]
	local level = bait and Baits.Level(d.lures[d.using]) or 0
	if level > 0 then return bait, level end
end
local STUDIO = Run:IsStudio()
local potionUntil = 0 -- guardians can't wake up before this time
local PEN_X = {-123, -41, 41, 123} -- the middle of each pen

-- the picture and name above a pen belong to the player who has it
local function showPen(slot)
	local number = slot % 4 + 1
	local pen = map:FindFirstChild("Pens") and map.Pens:FindFirstChild("Pen" .. number)
	local sign = pen and pen:FindFirstChild("PenName")
	local gui = sign and sign:FindFirstChildOfClass("BillboardGui")
	if not gui then return end
	local owner
	for player, d in pairs(data) do if d.slot % 4 + 1 == number and (not owner or d.slot < data[owner].slot) then owner = player end end
	gui.Owner.Text = owner and owner.DisplayName or "Empty"
	gui.Picture.Visible = owner ~= nil
	gui.Picture.Image = owner and "rbxthumb://type=AvatarHeadShot&id=" .. owner.UserId .. "&w=150&h=150" or ""
end

-- saving: cash, cage, rebirths, the Index and the pets in the pen
local DataStoreService = game:GetService("DataStoreService")
local gotStore, store = pcall(function() return DataStoreService:GetDataStore("TrapAPet_1") end)
if not gotStore then warn("[Save] not available:", store) store = nil end
local LOCK_TIME = 150 -- seconds after which a save that was never closed may be opened by another server

local function saveKey(player) return "player_" .. player.UserId end

local function snapshot(d)
	local pets, found = {}, {}
	for _, pet in ipairs(d.pets) do table.insert(pets, {pet.name, pet.tier, pet.kind}) end
	for name in pairs(d.found or {}) do table.insert(found, name) end
	return {cash = d.cash.Value, cage = d.cage, rebirths = d.rebirths or 0, found = found, pets = pets,
		lures = table.clone(d.lures), crates = table.clone(d.crates), using = d.using, rescues = d.rescues, shield = math.floor(d.shield), receipts = table.clone(d.receipts),
		daily = d.daily, tut = d.tut, tradesOpen = table.clone(d.tradesOpen), tradesDone = table.clone(d.tradesDone),
		speed = math.floor(d.speed * 1000) / 1000, mill = d.mill}
end

-- leaving = true also opens the save for the next server
local function save(player, d, leaving)
	if not (store and d.canSave) then return end
	for try = 1, 3 do
		local done
		local ok, problem = pcall(function()
			done = store:UpdateAsync(saveKey(player), function(old)
				if old and old.job and old.job ~= game.JobId and os.time() - (old.time or 0) < LOCK_TIME then return nil end
				local new = snapshot(d) -- the newest state, so a slow save never puts something old back
				new.time, new.job = os.time(), not leaving and game.JobId or nil
				return new
			end)
		end)
		if ok then return done ~= nil end -- nil: another server has this save open
		warn("[Save]", player.Name, problem)
		task.wait(try * 2)
	end
end

-- gives back what was saved, or nil and false when it couldn't be read
local function load(player)
	if not store then return nil, false end
	for try = 1, 6 do
		local busy = false
		local result
		local ok, problem = pcall(function()
			store:UpdateAsync(saveKey(player), function(old)
				busy = old ~= nil and old.job ~= nil and old.job ~= game.JobId and os.time() - (old.time or 0) < LOCK_TIME and try < 6
				if busy then return nil end
				result = old or {}
				local new = table.clone(result)
				new.time, new.job = os.time(), game.JobId
				return new
			end)
		end)
		if ok and not busy then return result or {}, true end
		if not ok then warn("[Save] can't load", player.Name, problem) end
		if not player.Parent then return nil, false end
		task.wait(busy and 5 or try * 1.5)
	end
	return nil, false
end

local function rootOf(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and hum and hum.Health > 0 then return root, hum end
end

local function say(player, text)
	remote:FireClient(player, "msg", text)
end

-- a sound that only this player hears. The names are in the script GameSounds
local function sfx(player, name)
	remote:FireClient(player, "sfx", name)
end

local function setSpeed(player, speed)
	local _, hum = rootOf(player)
	local d = data[player]
	if hum then hum.WalkSpeed = speed + (d and d.fast and 4 or 0) + (d and d.speed or 0) end
end

-- Guardians sleep until it gets too loud near them: an open trap, or somebody running close by.
-- A cage that catches a pet always wakes the guardian of that place. Then it chases that player until he leaves its land
local WAKE_TIME = 1.6 -- seconds it needs to get up and roar: your head start
local CHASE_TIME = 25 -- it gives up after this many seconds
local CARRY_CHASE = 5 -- how much faster it is than somebody who drags a cage
local LAND = 25 -- studs it follows you outside its own land

local function setState(zone, state, text)
	zone.state = state
	zone.guard.PrimaryPart:SetAttribute("State", state)
	zone.label.Text = text or ""
end
for _, zone in ipairs(zones) do setState(zone, "sleep") end

local function walkTo(zone, goal, step)
	local from = zone.guard:GetPivot().Position
	local gap = Vector3.new(goal.X - from.X, 0, goal.Z - from.Z)
	if gap.Magnitude < 0.1 then return 0 end
	local at = from + gap.Unit * math.min(step, gap.Magnitude)
	zone.guard:PivotTo(CFrame.lookAt(at, at + gap))
	return gap.Magnitude
end

local function chase(zone, player)
	local bait, level = nil, nil
	if data[player] then bait, level = usedBait(data[player]) end
	if zone.chasing or os.clock() < potionUntil then return end
	local run = {}
	zone.run, zone.chasing, zone.noise, zone.prey = run, true, 0, player
	setState(zone, "wake", "!")
	task.spawn(function()
		task.wait(WAKE_TIME + (bait and bait.Wake and bait.Wake[level] or 0) + (data[player] and data[player].tut and 3 or 0)) -- your very first catch gets a bigger head start
		setState(zone, "chase", "RAAAH!")
		local time = 0
		while time < CHASE_TIME and os.clock() >= potionUntil do
			local dt = task.wait()
			time += dt
			local root, hum = rootOf(player)
			if not root or root.Position.Z < SAFE_Z then break end
			if root.Position.Z < zone.start - LAND or root.Position.Z > zone.start + zone.length + LAND then
				say(player, "You got away!")
				sfx(player, "away")
				break
			end
			local d = data[player]
			-- faster than somebody without training who drags this cage
			local top = d and d.carry and math.max(16, WALK_SPEED - d.carry.tier * 2.4) + CARRY_CHASE + zone.hard or GUARD_SPEED + zone.hard * 1.2
			if walkTo(zone, root.Position, math.min(top, 16 + time * 10) * dt) < zone.reach then
				hum.Health = 0
				sfx(player, "caught")
				if d and d.speed < zone.hard then say(player, "Too slow! Train on your treadmill.") end
				break
			end
		end
		zone.chasing = false
		setState(zone, "return")
		while zone.run == run and walkTo(zone, zone.rest.Position, 16 * task.wait()) > 0.5 do end
		if zone.run ~= run then return end -- somebody woke it again
		zone.guard:PivotTo(zone.rest)
		setState(zone, "sleep")
	end)
end

-- makes noise near a sleeping guardian
local function makeNoise(zone, player, amount)
	if zone.chasing or zone.state == "return" or os.clock() < potionUntil then return end
	zone.noise = math.clamp(zone.noise + amount, 0, 1)
	zone.heard = os.clock()
	if zone.noise >= 1 then
		say(player, "The guardian woke up. RUN!")
		chase(zone, player)
	elseif zone.state == "sleep" and zone.noise > 0.6 then
		setState(zone, "stir", "?")
	end
end

local function listen(player, root, dt)
	for _, zone in ipairs(zones) do
		local gap = (root.Position - zone.guard:GetPivot().Position) * Vector3.new(1, 0, 1)
		if gap.Magnitude < 22 + zone.reach * 1.5 and root.AssemblyLinearVelocity.Magnitude > 6 then makeNoise(zone, player, dt * 0.16) end
	end
end

local function endTrap(d)
	local t = d.trap
	if not t then return end
	t.cage:Destroy()
	t.pet:Destroy()
	if t.bait then t.bait:Destroy() end
	t.zone.busy = false
	d.trap = nil
end

local function dropCarry(player, d, text)
	local c = d.carry
	if not c then return end
	c.cage:Destroy()
	c.pet:Destroy()
	d.carry = nil
	setSpeed(player, WALK_SPEED)
	say(player, text)
	sfx(player, "lost")
end

-- the bait under the trap, made of blocks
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
	local w = table.remove(wild, index)
	local eating = w.owner and w.rest > 0 -- a Kitsune that just came: it stands still under the trap
	local bait, level = usedBait(d)
	local stop = bait and bait.Stop and ((not bait.Worlds or bait.Worlds[w.zone.biome]) and bait.Stop[level] or bait.Else) or 0
	local spot = Vector3.new(eating and w.pos.X or math.clamp(w.pos.X, -14, 14), TOP, w.pos.Z)
	local home = w.zone
	w.model:PivotTo(CFrame.new(spot + Vector3.new(eating and 0 or 14, 2.4 * TIERS[w.tier].size, 0)))
	w.model:SetAttribute("Place", "trap") -- PetAnimator looks at this
	d.trap = {
		zone = {spot = spot, label = home.label, home = home},
		time = 0, wake = 0, step = 1,
		phase = eating and math.pi / 2 or 0, hold = eating and math.max(w.rest, 2.5) or stop, -- it runs around the middle, and stops there once for hold seconds
		slow = bait and bait.Slow and bait.Slow[level] or 1, quiet = bait and bait.Quiet and bait.Quiet[level] or 1,
		bait = bait and placeBait(bait, spot),
		cage = makeCage(d.cage, spot, TIERS[w.tier].size),
		pet = w.model,
		tier = w.tier, kind = w.kind,
	}
	d.trap.cage:PivotTo(CFrame.new(spot + Vector3.new(0, 5.5 * TIERS[w.tier].size + 1, 0))) -- hangs above the pet
	say(player, "Tap DROP when it's inside the trap!")
end

local function drop(player, d)
	local t = d.trap
	local petPos = t.pet:GetPivot().Position
	slamCage(t.cage, t.zone.spot)
	if math.abs(petPos.X - t.zone.spot.X) > CAGES[d.cage].reach then
		local cage = t.cage
		t.cage = Instance.new("Model")
		task.delay(0.6, function() cage:Destroy() end)
		endTrap(d)
		say(player, "Missed! It ran away.")
		sfx(player, "miss")
		makeNoise(t.zone.home, player, 0.5) -- that was loud
		return
	end
	local zone = t.zone
	if t.bait then t.bait:Destroy() end
	t.cage:SetAttribute("Owner", player.UserId)
	t.pet:SetAttribute("Place", "cage")
	d.carry = {cage = t.cage, pet = t.pet, tier = t.tier, kind = t.kind, calmIn = 4, calmLeft = nil, slam = 0.6}
	d.trap = nil
	zone.busy = false
	setSpeed(player, math.max(16, WALK_SPEED - d.carry.tier * 2.4))
	say(player, os.clock() < potionUntil and "Gotcha! The guardian is fast asleep." or "Gotcha! The guardian woke up. RUN!")
	sfx(player, "catch")
	chase(zone.home, player)
end

-- the pets stroll around in their pen. They keep out of each other's way, and stand still and look at you when you come close
local PEN_W, PEN_BACK, PEN_FRONT = 28, -110, -73 -- where they can walk, from the middle of the pen
local ROOM = 3.6 -- studs around a pet of size 1: big ones get more
local function petHeight(tier) return TOP + 2.4 * TIERS[tier].size end
-- a place in the pen with as much room as possible
local function freeSpot(d, me, tries)
	local x = PEN_X[d.slot % 4 + 1]
	local best, most = nil, -1
	for _ = 1, tries or 12 do
		local at = Vector3.new(x + rng:NextNumber(-PEN_W, PEN_W), TOP, rng:NextNumber(PEN_BACK, PEN_FRONT))
		local room = 100
		for _, pet in ipairs(d.pets) do
			if pet ~= me and pet ~= d.hold then
				room = math.min(room, ((pet.model:GetPivot().Position - at) * Vector3.new(1, 0, 1)).Magnitude, pet.goal and (pet.goal - at).Magnitude or 100)
			end
		end
		if room > most then best, most = at, room end
	end
	return best
end
-- pets that are not on the ground of their pen get a place in it
local function tidyPen(d)
	local x = PEN_X[d.slot % 4 + 1]
	for _, pet in ipairs(d.pets) do
		if pet ~= d.hold then
			local at = pet.model:GetPivot()
			local p, y = at.Position, petHeight(pet.tier)
			if math.abs(p.X - x) > PEN_W + 2 or p.Z < PEN_BACK - 2 or p.Z > PEN_FRONT + 2 or math.abs(p.Y - y) > 0.5 then
				local to = freeSpot(d, pet, 20)
				pet.goal, pet.rest = nil, rng:NextNumber(1, 3)
				pet.model:PivotTo(CFrame.new(to.X, y, to.Z) * at.Rotation)
			end
		end
	end
end
task.spawn(function()
	local odd = false
	while true do
		local dt = task.wait(0.05)
		odd = not odd
		for player, d in pairs(data) do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			for _, pet in ipairs(d.pets) do
				local rig = pet.model:GetAttribute("Rig") -- the Kitsune is not smoothed on the screen, so it moves twice as often
				pet.owed = (pet.owed or 0) + dt
				if pet == d.hold or not pet.model.Parent or not (rig or odd) then continue end
				local time = math.min(pet.owed, 0.3)
				pet.owed = 0
				local pos = pet.model:GetPivot().Position
				local you = root and (root.Position - pos) * Vector3.new(1, 0, 1)
				if you and you.Magnitude < 11 then
					pet.goal, pet.rest = nil, rng:NextNumber(0.6, 2)
					if not pet.looks and you.Magnitude > 1 then
						pet.looks = true
						pet.model:PivotTo(CFrame.lookAt(pos, pos + you))
					end
					continue
				end
				pet.looks = nil
				pet.rest = (pet.rest or rng:NextNumber(0, 4)) - time
				if pet.rest > 0 then continue end
				if not pet.goal then pet.goal = freeSpot(d, pet, 5) end
				local gap = (pet.goal - pos) * Vector3.new(1, 0, 1)
				local stop = gap.Magnitude < 1
				if not stop then
					local step = gap.Unit * math.min(WILD_SPEED * time, gap.Magnitude)
					for _, other in ipairs(d.pets) do
						if other ~= pet and other ~= d.hold then
							local o = (other.model:GetPivot().Position - pos) * Vector3.new(1, 0, 1)
							if o.Magnitude < ROOM * (TIERS[pet.tier].size + TIERS[other.tier].size) and (o - step).Magnitude < o.Magnitude then stop = true break end -- somebody is in the way
						end
					end
					if not stop then
						local at = Vector3.new(pos.X + step.X, petHeight(pet.tier), pos.Z + step.Z)
						local cf = CFrame.lookAt(at, at + gap)
						if rig then pet.model:PivotTo(cf) else pet.model.PrimaryPart.CFrame = cf end
					end
				end
				if stop then pet.goal, pet.rest = nil, rng:NextNumber(1.5, 6) end
			end
		end
	end
end)

-- puts a pet in the player's pen
local function addPet(d, model, tier, name, kind)
	model:SetAttribute("Place", nil)
	local to = freeSpot(d, nil, 20)
	model:PivotTo(CFrame.new(to.X, petHeight(tier), to.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	table.insert(d.pets, {model = model, value = TIERS[tier].value * Kinds.Mult(kind), tier = tier, name = name, kind = kind})
end

-- Picking up one of your own pets: it sits on your head until you sell it at the SELL stand or put it back.
-- It stays in d.pets the whole time, so it keeps earning and it is always saved
local SELL_AT = Vector3.new(-46, TOP, 6) -- the SELL stand
local function flat(a, b) return ((a - b) * Vector3.new(1, 0, 1)).Magnitude end
local function pickUp(player, d, pet)
	local root = rootOf(player)
	local body = pet.model.PrimaryPart
	d.hold, d.holdRot = pet, pet.model:GetPivot().Rotation
	pet.model:SetAttribute("Place", "hold")
	pet.model:PivotTo(root.CFrame * CFrame.new(0, 2.6 + 2.4 * TIERS[pet.tier].size, 0))
	if not pet.model:GetAttribute("Rig") then -- the Kitsune is moved by the loop at the bottom instead
		local weld = Instance.new("WeldConstraint")
		weld.Name, weld.Part0, weld.Part1 = "HoldWeld", root, body
		weld.Parent = body
		body.Massless = true
		body.Anchored = false
	end
	say(player, "Carry it to the SELL stand, or put it back.")
	sfx(player, "set")
end
local function putBack(d)
	local pet = d.hold
	if not pet then return end
	d.hold = nil
	local body = pet.model.PrimaryPart
	if not (body and pet.model.Parent) then return end
	body.Anchored = true
	local weld = body:FindFirstChild("HoldWeld")
	if weld then weld:Destroy() end
	pet.model:SetAttribute("Place", nil)
	pet.model:PivotTo(CFrame.new(body.Position) * d.holdRot)
	tidyPen(d)
end
local function sellHeld(player, d)
	local pet = d.hold
	local k = pet and table.find(d.pets, pet)
	if not k then return end
	putBack(d)
	table.remove(d.pets, k)
	pet.model:Destroy()
	tidyPen(d)
	local cash = pet.value * 30
	d.cash.Value += cash
	sfx(player, "cash")
	return "Sold " .. Kinds.Name(pet.kind, pet.name) .. " for $" .. cash
end
-- your own pet that stands next to you
local function nearestOwn(d, position)
	local best, dist = nil, 10
	for _, pet in ipairs(d.pets) do
		local m = flat(pet.model:GetPivot().Position, position)
		if m < dist then best, dist = pet, m end
	end
	return best
end
local function shortCash(n)
	for _, u in ipairs({{1e9, "B"}, {1e6, "M"}, {1e4, "K"}}) do
		local by = u[2] == "K" and 1e3 or u[1]
		if n >= u[1] then return "$" .. math.floor(n / by * 10) / 10 .. u[2] end
	end
	return "$" .. n
end

local function bank(player, d)
	local c = d.carry
	d.found = d.found or {}
	d.found[c.pet.Name] = true
	d.carry = nil
	c.cage:Destroy()
	setSpeed(player, WALK_SPEED)
	if #d.pets >= (d.big and 20 or 12) then
		c.pet:Destroy()
		d.cash.Value += TIERS[c.tier].value * Kinds.Mult(c.kind) * 30
		say(player, "Pen full, so the pet was sold!")
		sfx(player, "cash")
		return
	end
	if d.tut then d.tut, d.tutEnd = 2, os.clock() + 30 end
	addPet(d, c.pet, c.tier, c.pet.Name, c.kind)
	say(player, Kinds.Name(c.kind, TIERS[c.tier].name) .. " pet saved!")
	sfx(player, "home")
end

local function findThief(player, root)
	for other, od in pairs(data) do
		local r = rootOf(other)
		if other ~= player and od.carry and od.shield <= 0 and r and r.Position.Z > SAFE_Z and (r.Position - root.Position).Magnitude < 8 then
			return other, od
		end
	end
end

-- the Robux shop
local function give(player, d, item)
	if item.Rescues then d.rescues += item.Rescues end
	if item.Shield then d.shield += item.Shield end
	if item.Potion then
		potionUntil = math.max(os.clock(), potionUntil) + item.Potion
		for _, zone in ipairs(zones) do
			zone.noise = 0
			if zone.state == "stir" then setState(zone, "sleep") end
		end
		for other in pairs(data) do say(other, player.DisplayName .. " used a Sleep Potion! Shhh...") sfx(other, "potion") end
	elseif d.ready then -- not for what you already own when you join
		sfx(player, "buy")
	end
	if item.Crate then d.crates[item.Crate] = (d.crates[item.Crate] or 0) + item.Amount end
	if item.Flag and not d[item.Flag] then
		d[item.Flag] = true
		if item.Flag == "big" then tidyPen(d) end
		if item.Flag == "fast" then
			local _, hum = rootOf(player)
			if hum then hum.WalkSpeed += 4 end
		end
	end
end

-- Roblox calls this after somebody paid. It only counts as done once it is saved, so nobody pays for nothing
Market.ProcessReceipt = function(info)
	local wait = Enum.ProductPurchaseDecision.NotProcessedYet
	local item
	for _, i in pairs(ShopItems) do if i.Kind == "product" and i.Id ~= 0 and i.Id == info.ProductId then item = i end end
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not (item and player) then return wait end
	local d = data[player]
	for _ = 1, 40 do
		if d and d.ready then break end
		task.wait(0.5)
		d = data[player]
	end
	if not (d and d.ready and d.canSave) then return wait end
	if not table.find(d.receipts, info.PurchaseId) then
		table.insert(d.receipts, info.PurchaseId)
		if #d.receipts > 50 then table.remove(d.receipts, 1) end
		give(player, d, item)
	end
	return save(player, d) and Enum.ProductPurchaseDecision.PurchaseGranted or wait
end
Market.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	local d = data[player]
	if not (bought and d) then return end
	for _, item in pairs(ShopItems) do if item.Kind == "pass" and item.Id ~= 0 and item.Id == id then give(player, d, item) end end
end)
local function checkPasses(player, d)
	for _, item in pairs(ShopItems) do
		if item.Kind == "pass" and item.Id ~= 0 then
			local ok, owns = pcall(function() return Market:UserOwnsGamePassAsync(player.UserId, item.Id) end)
			if ok and owns then give(player, d, item) end
		end
	end
end

-- Places on the floor where crates stand right now, so new ones land next to them. {mid, dir, w, d, player, till}
local crateSpots = {}
local function spotsTouch(a, b)
	local gap = b.mid - a.mid
	local ar, br = a.dir:Cross(Vector3.yAxis), b.dir:Cross(Vector3.yAxis)
	for _, axis in ipairs({a.dir, ar, b.dir, br}) do
		local reach = (a.w * math.abs(ar:Dot(axis)) + a.d * math.abs(a.dir:Dot(axis)) + b.w * math.abs(br:Dot(axis)) + b.d * math.abs(b.dir:Dot(axis))) / 2
		if math.abs(gap:Dot(axis)) >= reach - 0.1 then return false end
	end
	return true
end

-- a free place on the floor: in front of the player, else behind the crates that are there, else next to him. Gives the spot and how many rows it is back
local function crateSpot(root, n)
	local cols = n <= 3 and n or 5
	local rows = math.ceil(n / cols)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	local from = Vector3.new(root.Position.X, TOP, root.Position.Z)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local chars = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(chars, p.Character) end end
	params.FilterDescendantsInstances = chars
	local now = os.clock()
	for i = #crateSpots, 1, -1 do if crateSpots[i].till < now then table.remove(crateSpots, i) end end
	for pass = 1, 2 do -- first a really empty place, then one with only things you can walk through
		for _, turn in ipairs({0, 40, -40, 80, -80, 125, -125, 180}) do
			local dir = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(look)
			for back = 0, turn == 0 and 5 or 2 do
				local spot = {mid = from + dir * (11 + back * 7 + (rows - 1) * 3.5), dir = dir, w = cols * 6.2, d = rows * 7}
				local free = true
				for _, other in ipairs(crateSpots) do if spotsTouch(spot, other) then free = false break end end
				if free then
					local box = spot.mid + Vector3.new(0, 4.5, 0)
					for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.lookAt(box, box + dir), Vector3.new(spot.w + 3, 6, spot.d), params)) do
						if p.CanCollide or pass == 1 and p.Transparency < 1 then free = false break end
					end
				end
				if free then return spot, back end
			end
		end
	end
	return {mid = from + look * (11 + (rows - 1) * 3.5), dir = look, w = cols * 6.2, d = rows * 7}, 0
end
local function crateSpotsGone(player)
	local had = false
	for i = #crateSpots, 1, -1 do if crateSpots[i].player == player then table.remove(crateSpots, i) had = true end end
	return had
end

-- Opens 1 to 10 crates: first the ones you already have, for the others you pay. The script CrateShow lets it look good
local function openCrates(player, d, root, kind, n)
	local crate = Baits.Crates[kind]
	n = tonumber(n)
	if not (crate and d.ready and root and n and n >= 1 and n <= 10 and n % 1 == 0) or os.clock() - (d.openedAt or 0) < 1 then return end
	if d.trap or d.carry then return "Finish catching your pet first!" end
	local have = math.min(d.crates[kind] or 0, n)
	local cost = (n - have) * (crate.Cash or 0)
	if have < n and not crate.Cash then return "Get a " .. crate.Name .. " in the Shop first." end
	if d.cash.Value < cost then return "Not enough cash yet." end
	d.crates[kind] = (d.crates[kind] or 0) - have
	d.cash.Value -= cost
	d.openedAt = os.clock()
	if d.tut == 2 then d.tut = nil end -- the tutorial is done
	local got, best = {}, nil
	local most = Baits.NEED[#Baits.NEED]
	for i = 1, n do
		local roll, key = rng:NextNumber() * 100, crate.Secret[1]
		for _, item in ipairs(crate.Items) do
			if roll < item[2] then key = item[1] break end
			roll -= item[2]
		end
		local bait, before = Baits.List[key], d.lures[key] or 0
		local spare = before >= most and Baits.SPARE[bait.Tier] or nil
		if spare then d.cash.Value += spare else d.lures[key] = before + 1 end
		if not d.using then d.using = key end
		got[i] = {key = key, before = before, count = d.lures[key], spare = spare}
		if not best or bait.Tier > best.Tier then best = bait end
	end
	local spot, back = crateSpot(root, n)
	spot.player, spot.till = player, os.clock() + 15 + n * 0.6
	table.insert(crateSpots, spot)
	for _, s in ipairs(crateSpots) do if s.player == player then s.till = math.max(s.till, spot.till) end end -- they stay until the last ones are done
	local safe = true -- with a guardian running around you need your own camera
	for _, z in ipairs(zones) do if z.chasing and root.Position.Z > z.start - LAND and root.Position.Z < z.start + z.length + LAND then safe = false end end
	remote:FireAllClients("opened", {player = player.UserId, crate = kind, got = got, left = d.crates[kind], at = spot.mid - spot.dir * (spot.d - 7) / 2, dir = spot.dir, back = back, camera = safe})
	if best.Tier >= 5 then
		task.delay(3 + n * 0.3, function() for other in pairs(data) do say(other, player.DisplayName .. " got a " .. best.Name:upper() .. " from a crate!") end end)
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

local mills -- the treadmills, see below
remote.OnServerEvent:Connect(function(player, action)
	local d = data[player]
	local root = rootOf(player)
	if not (d and root and d.ready) then return end
	if action == "collected" then
		-- he picked up his crates: everybody sees that
		if crateSpotsGone(player) then remote:FireAllClients("collected", player.UserId) end
		return
	end
	if action == "upgrade" then
		if d.committing then return end
		local nextCage = CAGES[d.cage + 1]
		if nextCage and root.Position.Z < SAFE_Z and d.cash.Value >= nextCage.cost and not d.trap and not d.carry then
			d.cash.Value -= nextCage.cost
			d.cage += 1
			say(player, nextCage.name .. " Trap unlocked!")
			sfx(player, "upgrade")
		else
			say(player, "Earn more cash, and upgrade in the safe zone.")
		end
		return
	end
	if action == "treadmill" then
		if not d.committing then mills.upgrade(player, d) end
		return
	end
	if action ~= "main" then return end
	if d.committing then return end
	if d.hold then
		if flat(root.Position, SELL_AT) < 20 then say(player, sellHeld(player, d) or "") else putBack(d) end
		return
	end
	if root.Position.Z < SAFE_Z and not d.trap and not d.carry then
		local pet = not d.trade and nearestOwn(d, root.Position)
		if pet then pickUp(player, d, pet) end
		return
	end
	if d.trap then
		drop(player, d)
	elseif d.carry then
		if d.carry.calmLeft then
			d.carry.calmLeft = nil
			d.carry.calmIn = math.random(3, 6)
			sfx(player, "calmed")
		end
	else
		local victim, vd = findThief(player, root)
		if victim and os.clock() >= d.stealAt then
			d.stealAt = os.clock() + 4
			d.carry, vd.carry = vd.carry, nil
			d.carry.calmLeft, d.carry.calmIn = nil, 4
			setSpeed(victim, WALK_SPEED)
			setSpeed(player, math.max(16, WALK_SPEED - d.carry.tier * 2.4))
			say(victim, player.Name .. " stole your pet!")
			say(player, "Stolen! Run!")
			sfx(victim, "stolen")
			sfx(player, "steal")
			return
		end
		local w = nearestWild(root.Position, player)
		if w then setTrap(player, d, w) end
	end
end)

-- trading (the script TradeServer, the screen is in the script TradeHub)
local trade = require(game:GetService("ServerScriptService"):WaitForChild("TradeServer"))({
	data = data, store = store, say = say, sfx = sfx, save = save, addPet = addPet, tidyPen = tidyPen, makePet = makePet,
	Baits = Baits, TIERS = TIERS, Kinds = Kinds, send = function(event, player, ...) event:FireClient(player, ...) end,
})

-- events (the script EventServer, what everybody sees is in the script EventShow) and the admin panel
local SSS = game:GetService("ServerScriptService")
local Events = require(RS.Modules:WaitForChild("GameEvents"))
local function sayAll(text) for player in pairs(data) do say(player, text) end end
local events = require(SSS:WaitForChild("EventServer"))({
	Events = Events, Kinds = Kinds, wild = wild, mutate = mutate, sayAll = sayAll, all = function(...) remote:FireAllClients(...) end,
	places = function() local out = {} for player in pairs(data) do local root = rootOf(player) if root then table.insert(out, root.Position) end end return out end,
	near = function(zone, text)
		for player in pairs(data) do
			local root = rootOf(player)
			if root and root.Position.Z >= zone.start and root.Position.Z < zone.start + zone.length then say(player, text) end
		end
	end,
})
local admin = require(SSS:WaitForChild("AdminServer"))({
	data = data, Kinds = Kinds, Events = Events, TIERS = TIERS, Species = PetModels.Species, zones = zones, wild = wild, events = events, say = say, sayAll = sayAll, sfx = sfx, save = save,
	addPet = addPet, makePet = makePet, spawnPet = spawnPet, pushAll = trade.pushAll,
	speed = function(player, d, n) return mills.give(player, d, n) end, WALK_SPEED = WALK_SPEED,
	commas = function(n)
		local str, k = string.format("%d", n), nil
		repeat str, k = str:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
		return str
	end,
})

-- the treadmills (the script TreadmillServer)
mills = require(SSS:WaitForChild("TreadmillServer"))({data = data, map = map, TOP = TOP, PEN_X = PEN_X, say = say, sfx = sfx, rootOf = rootOf, retune = function(player) setSpeed(player, WALK_SPEED) end})

local DAILY = 20 * 3600 -- seconds between two free crates
local function dailyLeft(d) return math.max(0, (d.daily or 0) + DAILY - os.time()) end

local function join(player)
	if data[player] then return end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Parent = stats
	stats.Parent = player
	local used = {}
	for _, d in pairs(data) do used[d.slot] = true end
	local slot = 0
	while used[slot] do slot += 1 end
	data[player] = {cash = cash, cage = 1, pets = {}, slot = slot, stealAt = 0, rescues = 0, shield = 0, receipts = {}, lures = {}, crates = {}, tradesOpen = {}, tradesDone = {}, speed = 0, mill = 1}
	showPen(slot)
	mills.show(slot)
	local function toSpawn(char)
		local root = char:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.2)
		if root then root.CFrame = CFrame.new(0, TOP + 5, -10) end
		setSpeed(player, WALK_SPEED)
	end
	player.CharacterAdded:Connect(toSpawn)
	if player.Character then task.spawn(toSpawn, player.Character) end
	local d = data[player]
	task.spawn(function()
		checkPasses(player, d)
		-- some players may not buy random things with Robux. If we can't find out, they can't either
		local known, policy = pcall(function() return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(player) end)
		d.noRandom = not known or policy.ArePaidRandomItemsRestricted == true
		d.paidTrade = STUDIO or known and policy.IsPaidItemTradingAllowed == true -- baits come from crates you can also buy
		local saved, canSave = load(player)
		if data[player] ~= d then return end
		if saved then
			trade.recover(player.UserId, saved) -- a trade that was cut off by a crash
			if data[player] ~= d then return end
			d.tradesOpen, d.tradesDone, d.daily = saved.tradesOpen, saved.tradesDone, saved.daily
			if saved.cash == nil or saved.tut then d.tut = 1 end -- only somebody new gets the tutorial
			cash.Value = saved.cash or 0
			d.cage = math.clamp(saved.cage or 1, 1, #CAGES)
			mills.loaded(player, d, saved)
			setSpeed(player, WALK_SPEED)
			d.rebirths, d.found = saved.rebirths or 0, {}
			d.rescues, d.shield, d.receipts = d.rescues + (saved.rescues or 0), d.shield + (saved.shield or 0), saved.receipts or {}
			d.wide = #(saved.pets or {}) > 12
			for _, name in ipairs(saved.found or {}) do d.found[name] = true end
			for _, pet in ipairs(saved.pets or {}) do
				local ok, model = pcall(makePet, pet[2], Vector3.zero, pet[1], pet[3])
				if ok and model then addPet(d, model, pet[2], pet[1], pet[3]) end
			end
		end
		for key, n in pairs(saved and saved.lures or {}) do if Baits.List[key] then d.lures[key] = n end end
		for kind, n in pairs(saved and saved.crates or {wood = 1}) do d.crates[kind] = (d.crates[kind] or 0) + n end -- the first crate is free
		d.using = saved and saved.using and d.lures[saved.using] and saved.using or nil
		d.canSave, d.ready = canSave, true
		trade.pushAll()
		task.spawn(admin.welcome, player)
		if not canSave then task.wait(3) say(player, "Your progress can't be saved right now.") end
	end)
end
Players.PlayerAdded:Connect(join)
for _, p in ipairs(Players:GetPlayers()) do join(p) end

-- saves everybody every minute, and when the server closes
task.spawn(function()
	while true do
		task.wait(60)
		for player, d in pairs(table.clone(data)) do task.spawn(save, player, d) end
	end
end)
game:BindToClose(function()
	local left = 0
	for player, d in pairs(table.clone(data)) do
		left += 1
		task.spawn(function() save(player, d, true) left -= 1 end)
	end
	local till = os.clock() + 20
	while left > 0 and os.clock() < till do task.wait(0.1) end
end)

Players.PlayerRemoving:Connect(function(player)
	local d = data[player]
	if not d then return end
	trade.left(player)
	data[player] = nil
	crateSpotsGone(player)
	showPen(d.slot)
	mills.show(d.slot)
	endTrap(d)
	if d.carry then d.carry.cage:Destroy() d.carry.pet:Destroy() d.carry = nil end
	for _, pet in ipairs(d.pets) do pet.model:Destroy() end
	save(player, d, true)
end)

local function lesson(player, d, root, button)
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
Run.Heartbeat:Connect(function(dt)
	payTimer += dt
	uiTimer += dt
	local pay = payTimer >= 1
	if pay then payTimer -= 1 end
	local ui = uiTimer >= 0.1
	if ui then uiTimer = 0 end
	for _, zone in ipairs(zones) do
		if zone.noise > 0 and os.clock() - (zone.heard or 0) > 0.3 then zone.noise = math.max(0, zone.noise - dt * 0.08) end
		if zone.state == "stir" and zone.noise < 0.5 then setState(zone, "sleep") end
	end
	for player, d in pairs(data) do
		if d.shield > 0 then d.shield = math.max(0, d.shield - dt) end
		if pay then
			for _, pet in ipairs(d.pets) do d.cash.Value += math.floor(pet.value * (1 + 0.5 * (d.rebirths or 0)) * (d.double and 2 or 1)) end
		end
		local root = rootOf(player)
		local button, meter
		if root and root.Position.Z > SAFE_Z and (ui or pay) then
			local bait, level = usedBait(d)
			if bait and bait.Luck and ui then
				for _, z in ipairs(zones) do if root.Position.Z >= z.start and root.Position.Z < z.start + z.length then z.luck = {rolls = bait.Luck[level], at = root.Position, time = os.clock()} end end
			end
			if bait and bait.Visit and pay and not d.trap and not d.carry and rng:NextNumber() < 1 / (bait.Visit[level] * 60) then kitsuneVisit(player, root) end
		end
		if d.hold then
			if not root or d.trade or d.trap or d.carry or not table.find(d.pets, d.hold) then
				putBack(d)
			elseif root.Position.Z > SAFE_Z then
				putBack(d)
				say(player, "Your pet stays in the safe zone.")
			elseif d.hold.model:GetAttribute("Rig") then
				d.hold.model:PivotTo(root.CFrame * CFrame.new(0, 2.6 + 2.4 * TIERS[d.hold.tier].size, 0))
			end
		end
		if root then listen(player, root, dt) end
		if ui then mills.tick(player, d, root) end
		if d.trap then
			local t = d.trap
			t.time += dt
			local home = t.zone.home
			makeNoise(home, player, dt * (0.04 + math.random() * 0.08) * t.quiet)
			local step = math.min(1 + math.floor(t.time / 3), 4)
			if false then
				t.step = step
				t.tier = t.zone.odds[step]
				t.pet:Destroy()
				t.pet = makePet(t.tier, t.zone.spot + Vector3.new(14, 0, 0))
			end
			if t.hold > 0 and t.phase == math.pi / 2 then
				t.hold -= dt -- eats
			else
				local from = t.phase
				t.phase += dt * (1.6 + math.min(t.tier, 4) * 0.35) * t.slow
				if t.hold > 0 and from < math.pi / 2 and t.phase >= math.pi / 2 then t.phase = math.pi / 2 end
			end
			local x = math.cos(t.phase) * 14
			local petPos = t.pet:GetPivot().Position
			local to = Vector3.new(t.zone.spot.X + x, petPos.Y, petPos.Z)
			if math.abs(to.X - petPos.X) > 0.01 then t.pet:PivotTo(CFrame.lookAt(to, to + Vector3.new(to.X - petPos.X, 0, 0))) end -- it runs the way it looks
			button, meter = "DROP!", home.chasing and 1 or home.noise
			if not root or (root.Position - t.zone.spot).Magnitude > 35 then
				endTrap(d)
				say(player, "You left the trap.")
			elseif home.chasing then
				endTrap(d)
			end
		elseif d.carry then
			local c = d.carry
			if root and c.slam and c.slam > 0 then
				c.slam -= dt
			elseif not root and d.rescues > 0 then
				d.rescues -= 1
				bank(player, d)
				say(player, "Pet Rescue! Your pet is home. " .. d.rescues .. " left.")
			elseif not root then
				dropCarry(player, d, "Your pet escaped!")
			else
				local behind = root.Position - root.CFrame.LookVector * (1 + 6 * (c.cage:GetAttribute("K") or 1))
				local at = Vector3.new(behind.X, root.Position.Y - 3, behind.Z)
				c.cage:PivotTo(CFrame.new(at))
				c.pet:PivotTo(CFrame.new(at + Vector3.new(0, 2.4 * TIERS[c.tier].size, 0)))
				if root.Position.Z < SAFE_Z then
					bank(player, d)
				elseif c.calmLeft then
					c.calmLeft -= dt
					button = "CALM IT!"
					if c.calmLeft <= 0 then dropCarry(player, d, "It broke free!") end
				else
					c.calmIn -= dt
					if c.calmIn <= 0 then c.calmLeft = 1.5 + d.cage * 0.4 end
				end
			end
		elseif d.hold then
			button = flat(root.Position, SELL_AT) < 20 and "SELL " .. shortCash(d.hold.value * 30) or "PUT BACK"
		elseif root and root.Position.Z < SAFE_Z then
			if not d.trade and nearestOwn(d, root.Position) then button = "PICK UP" end
		elseif root then
			if findThief(player, root) and os.clock() >= d.stealAt then
				button = "STEAL!"
			else
				if nearestWild(root.Position, player) then button = "SET TRAP" end
			end
		end
		if ui then
			local nextCage = CAGES[d.cage + 1]
			local chased = false
			for _, zone in ipairs(zones) do if zone.chasing and zone.prey == player then chased = true end end
			local upgrade = nextCage and root and root.Position.Z < SAFE_Z and (nextCage.name .. " Trap $" .. nextCage.cost) or nil
			remote:FireClient(player, "ui", {crates = d.crates, button = button, meter = meter, upgrade = upgrade, cash = d.cash.Value,
				daily = d.ready and dailyLeft(d) or nil, chased = chased, hold = d.hold ~= nil,
				tut = d.ready and (d.tut and lesson(player, d, root, button) or d.hold and {step = "sell", at = SELL_AT, tall = 14}) or nil})
		end
	end
end)

--HUD
local hud = Instance.new("RemoteFunction")
hud.Name = "HudFunction"
hud.Parent = RS
local last = {}
hud.OnServerInvoke = function(player, action)
	local d = data[player]
	if not d then return end
	d.rebirths = d.rebirths or 0
	d.found = d.found or {}
	local root = rootOf(player)
	local cost = 5000 * 3 ^ d.rebirths
	local note
	if type(action) ~= "string" then return end
	if d.committing then action = "state" end -- a trade is being written down right now
	if action:sub(1, 5) == "test:" then
		-- only in Studio: try something that isn't for sale yet
		local item = ShopItems[action:sub(6)]
		if STUDIO and d.ready and item and item.Id == 0 and not item.Soon then give(player, d, item) end
		action = "state"
	elseif action:sub(1, 4) == "buy:" then
		-- things that cost cash
		local item = ShopItems[action:sub(5)]
		if d.ready and item and item.Kind == "cash" and d.cash.Value >= item.Cash then
			d.cash.Value -= item.Cash
			give(player, d, item)
		end
		action = "state"
	elseif action:sub(1, 5) == "open:" then
		local kind, n = action:match("^open:(%a+):(%d+)$")
		if kind then note = openCrates(player, d, root, kind, n) end
		action = "state"
	elseif action == "daily" then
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
		local key = action:sub(7)
		if d.ready and d.lures[key] and Baits.List[key] then d.using = d.using ~= key and key or nil end
		action = "state"
	end
	if action ~= "state" and d.ready then
		if os.clock() - (last[player] or 0) < 0.3 then return end
		last[player] = os.clock()
		if not root then
			note = "Wait until you respawn."
		elseif d.trap or d.carry then
			note = "Finish catching your pet first!"
		elseif action == "base" then
			local x = PEN_X[d.slot % 4 + 1]
			root.CFrame = CFrame.new(x, TOP + 5, -60)
		elseif root.Position.Z > SAFE_Z then
			note = "Go back to the safe zone first."
		elseif action == "sell" then
			if d.hold then -- only the one you carry
				note = sellHeld(player, d)
			else
				local total = 0
				for _, pet in ipairs(d.pets) do
					total += pet.value * 30
					pet.model:Destroy()
				end
				d.pets = {}
				d.cash.Value += total
				note = total > 0 and ("Sold for $" .. total) or "No pets to sell."
				sfx(player, total > 0 and "cash" or "no")
			end
		elseif action == "rebirth" then
			if d.cash.Value >= cost then
				d.rebirths += 1
				d.cash.Value = 0
				d.cage = 1
				cost = 5000 * 3 ^ d.rebirths
				note = "Rebirth complete!"
				sfx(player, "rebirth")
			else
				note = "Not enough cash yet."
				sfx(player, "no")
			end
		elseif action == "cage" then
			local nextCage = CAGES[d.cage + 1]
			if nextCage and d.cash.Value >= nextCage.cost then
				d.cash.Value -= nextCage.cost
				d.cage += 1
				note = nextCage.name .. " Trap unlocked!"
				sfx(player, "upgrade")
			else
				note = nextCage and "Not enough cash yet." or "You have the best trap."
				sfx(player, "no")
			end
		end
	end
	local species = {}
	for _, sp in ipairs(PetModels.Species) do
		-- pets that no longer live in the wild only show when you had already found them
		if sp[9] or d.found[sp[1]] then
			table.insert(species, {name = sp[1], tier = sp[2], found = d.found[sp[1]] == true})
		end
	end
	local nextCage = CAGES[d.cage + 1]
	return {lures = d.lures, crates = d.crates, using = d.using, shop = {noRandom = d.noRandom, test = STUDIO, rescues = d.rescues, shield = d.shield, potion = math.max(0, potionUntil - os.clock()), double = d.double, big = d.big, fast = d.fast},
		note = note, cash = d.cash.Value, rebirths = d.rebirths, cost = cost, species = species,
		cage = CAGES[d.cage].name, nextName = nextCage and nextCage.name, nextCost = nextCage and nextCage.cost}
end
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
