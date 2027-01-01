-- The server: checks every shot, hurts what was hit, and tells the other players
local RS, Players, Tween = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("TweenService")
local War = RS:WaitForChild("War")
local S, Rifle = require(War.Settings), require(War.Rifle)
local Shoot, Shown, Hit, Act = War.Shoot, War.Shown, War.Hit, War.Act
local WarShot = game:GetService("ServerStorage"):WaitForChild("WarShot") -- the enemies listen to this
local guns = {}
local pass = workspace:FindFirstChild("Trench") and workspace.Trench:FindFirstChild("Pass") -- bullets go through barbed wire
-- where you start: in the trench, or in the gray practice room
local begin = S.Map == "Trench" and workspace:FindFirstChild("Trench") and workspace.Trench:FindFirstChild("PlayerStart")
if begin and S.Start == "Town" and workspace:FindFirstChild("Town") then begin = workspace.Town:FindFirstChild("PlayerStart") or begin end
local pad = workspace:FindFirstChildOfClass("SpawnLocation")
if pad then pad.CFrame = begin and begin.CFrame or CFrame.new(0, 1500.1, 14) if begin then pad.Size = Vector3.new(3, 0.2, 2) end end

-- you died in or near a town: you come back on the road into that town
local back = {}
local function entrance(at)
	for _, B in require(War.Battles) do
		local f = workspace:FindFirstChild(B.folder)
		local s = f and f:FindFirstChild("PlayerStart")
		if s and (Vector3.new(B.at[1], at.Y, B.at[2]) - at).Magnitude < 420 then return s.CFrame end
	end
end
-- remembers where everybody is while alive (the Died event doesn't always come)
task.spawn(function()
	while true do
		task.wait(0.5)
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
			if h and r and h.Health > 0 then back[p] = entrance(r.Position) end
		end
	end
end)
local function ready(player)
	player.CharacterAdded:Connect(function(c)
		local to = back[player]
		back[player] = nil
		local human = c:WaitForChild("Humanoid")
		if to then
			if player.RequestStreamAroundAsync then task.spawn(pcall, player.RequestStreamAroundAsync, player, to.Position) end
			task.spawn(function() -- the game can still put you on the start pad a moment later: then again
				for _ = 1, 12 do
					local r = c:FindFirstChild("HumanoidRootPart")
					if not c.Parent or human.Health <= 0 then return end
					if r and (r.Position - to.Position).Magnitude > 60 then c:PivotTo(to + Vector3.new(0, 3.2, 0)) c:SetAttribute("Face", to.LookVector) end
					task.wait(0.15)
				end
			end)
		end
		guns[player] = {ammo = S.Magazine, last = 0}
		c:WaitForChild("Humanoid").BreakJointsOnDeath = false
		c:WaitForChild("Right Arm")
		Rifle.give(c)
	end)
end
Players.PlayerAdded:Connect(ready)
for _, p in Players:GetPlayers() do ready(p) if p.Character then guns[p] = {ammo = S.Magazine, last = 0} Rifle.give(p.Character) end end
Players.PlayerRemoving:Connect(function(p) guns[p], back[p] = nil, nil end)

local function good(v) return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z end
local function knockDown(target)
	target:SetAttribute("Down", true)
	local root = target.HumanoidRootPart
	local up = target:GetAttribute("Home") or root.CFrame
	target:SetAttribute("Home", up)
	local foot = root.CFrame * CFrame.new(0, -3, 0)
	Tween:Create(root, TweenInfo.new(0.45, Enum.EasingStyle.Bounce), {CFrame = foot * CFrame.Angles(math.rad(88), 0, 0) * CFrame.new(0, 3, 0)}):Play()
	task.delay(3, function()
		Tween:Create(root, TweenInfo.new(0.5), {CFrame = foot * CFrame.new(0, 3, 0)}):Play()
		task.wait(0.5)
		target:SetAttribute("Health", 100)
		target:SetAttribute("Down", false)
	end)
end
Shoot.OnServerEvent:Connect(function(player, from, way)
	local gun, c = guns[player], player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if not (gun and root and good(from) and good(way)) or way.Magnitude < 0.5 then return end
	if gun.ammo < 1 or os.clock() - gun.last < S.BoltTime * 0.8 or (from - root.Position).Magnitude > 7 + root.AssemblyLinearVelocity.Magnitude * 0.35 or c:GetAttribute("Seat") == "Driver" then return end
	gun.ammo -= 1
	gun.last = os.clock()
	local params = RaycastParams.new()
	local people = {}
	for _, p in Players:GetPlayers() do if p.Character then table.insert(people, p.Character) end end
	local skip = table.clone(people)
	table.insert(skip, pass)
	if c:GetAttribute("Seat") then table.insert(skip, workspace:FindFirstChild("Trucks")) end -- out of the back of the truck
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(from, way.Unit * S.Range, params)
	-- other players: see Rifle.strike
	for _, o in people do
		if o == c then continue end
		local part, at = Rifle.strike(from, way.Unit, o)
		if part and at < (hit and (hit.Position - from).Magnitude or S.Range) then hit = {Instance = part, Position = from + way.Unit * at} end
	end
	WarShot:Fire(player, from, hit and hit.Position or from + way.Unit * 600)
	for _, p in Players:GetPlayers() do if p ~= player then Shown:FireClient(p, c, from, hit and hit.Position or from + way.Unit * 300) end end
	local target = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if not target then return end
	local part = hit.Instance.Name
	local damage = (part == "Head" or hit.Instance:GetAttribute("Head")) and S.HeadDamage or (part == "Torso" or part == "HumanoidRootPart" or hit.Instance:GetAttribute("Body")) and S.BodyDamage or S.LimbDamage
	local human = target:FindFirstChildOfClass("Humanoid")
	local left
	local helmet = part == "HelmetDome" and target:GetAttribute("Helmet") == true
	if helmet then
		-- it flies off and saves him, once
		target:SetAttribute("Helmet", false)
		damage = S.Enemy.HelmetDamage
		local dome, brim = target:FindFirstChild("HelmetDome"), target:FindFirstChild("HelmetBrim")
		local fly = dome:Clone()
		for _, d in fly:GetChildren() do if d:IsA("JointInstance") then d:Destroy() end end
		fly.CFrame, fly.CanCollide, fly.CanQuery = dome.CFrame, true, false
		if brim then
			local b = brim:Clone()
			for _, d in b:GetChildren() do if d:IsA("JointInstance") then d:Destroy() end end
			local w = Instance.new("Weld") w.Part0, w.Part1, w.C0, w.Parent = fly, b, dome.CFrame:ToObjectSpace(brim.CFrame), b
			b.Parent = fly
			brim:Destroy()
		end
		dome:Destroy()
		fly.Parent = workspace
		fly.AssemblyLinearVelocity = way.Unit * 16 + Vector3.new(math.random(-6, 6), 26, math.random(-6, 6))
		fly.AssemblyAngularVelocity = Vector3.new(math.random(-20, 20), math.random(-9, 9), math.random(-20, 20))
		game:GetService("Debris"):AddItem(fly, 10)
		War.Noise:FireAllClients("metal", target)
	end
	if target:GetAttribute("Target") then
		if target:GetAttribute("Down") then return end
		left = target:GetAttribute("Health") - damage
		target:SetAttribute("Health", left)
		if left <= 0 then knockDown(target) end
	elseif human then
		if human.Health <= 0 then return end
		human:TakeDamage(damage)
		left = human.Health
	else return end
	Hit:FireClient(player, helmet and "helmet" or damage >= S.HeadDamage and "head" or "body", left <= 0, math.floor((hit.Position - from).Magnitude))
end)
Act.OnServerEvent:Connect(function(player, what, value)
	local gun, c = guns[player], player.Character
	if what == "reload" and gun then
		local mine = gun
		if c then c:SetAttribute("ReloadAt", os.clock()) end -- the enemy can use this moment
		task.delay(S.ReloadTime * 0.75, function() mine.ammo = S.Magazine end)
	elseif what == "stance" and c and (value == "Stand" or value == "Crouch" or value == "Prone") then c:SetAttribute("Stance", value)
	elseif what == "aim" and c then c:SetAttribute("Aiming", value == true)
	elseif what == "pitch" and c and type(value) == "number" and value == value then c:SetAttribute("Pitch", math.clamp(value, -1.4, 1.4)) end
end)
-- one target walks from side to side
for _, t in workspace:WaitForChild("GrayRoom").Targets:GetChildren() do
	local move = t:GetAttribute("Moves")
	if move then task.spawn(function()
		local root, side = t.HumanoidRootPart, 1
		while t.Parent do
			if not t:GetAttribute("Down") then
				root.CFrame += Vector3.new(side * 0.1 * move / 10, 0, 0)
				local x = root.Position.X - t:GetAttribute("X")
				if math.abs(x) > move then side = -math.sign(x) end
			end
			task.wait()
		end
	end) end
end
