-- Moves the blocky bodies of every soldier on this screen. How they move is in War/Pose, this tells it what each one is doing
local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
local S, Pose = require(War:WaitForChild("Settings")), require(War:WaitForChild("Pose"))
local Players = game:GetService("Players")
local me = Players.LocalPlayer
local list = {}
local floor = RaycastParams.new()

local function add(c)
	if list[c] or not c:IsA("Model") then return end
	local root, torso, rifle, human = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChild("Torso"), c:FindFirstChild("Rifle"), c:FindFirstChildOfClass("Humanoid")
	local j = root and torso and rifle and {R = root:FindFirstChild("RootJoint"), N = torso:FindFirstChild("Neck"), RS = torso:FindFirstChild("Right Shoulder"), LS = torso:FindFirstChild("Left Shoulder"), RH = torso:FindFirstChild("Right Hip"), LH = torso:FindFirstChild("Left Hip"), G = rifle:FindFirstChild("RifleJoint", true)}
	if not (j and human and j.R and j.N and j.RS and j.LS and j.RH and j.LH and j.G) then return end
	local e = {j = j, root = root, s = Pose.new(math.random() * 9), before = human.Health, shut = {}, open = {}, steps = 0}
	if c ~= me.Character then -- you can hear others coming
		local d = S.Sounds.step
		e.sound = Instance.new("Sound")
		e.sound.SoundId, e.sound.PlaybackSpeed, e.sound.RollOffMinDistance, e.sound.RollOffMaxDistance = d[1], d[3], 12, 110
		e.sound.Parent = root
	end
	local glow = c:FindFirstChild("FaceLight")
	e.glow = glow and glow:FindFirstChildOfClass("PointLight")
	for _, d in c:GetChildren() do if d.Name == "MouthShut" then table.insert(e.shut, d) elseif d.Name == "MouthOpen" then table.insert(e.open, d) end end
	human.HealthChanged:Connect(function(h) if h < e.before - 5 then e.hit, e.s.side = os.clock(), math.random() < 0.5 and -1 or 1 end e.before = h end)
	list[c] = e
end

game:GetService("RunService").PreSimulation:Connect(function(dt)
	local now = os.clock()
	dt = math.min(dt, 1 / 20)
	for c, e in list do
		if not c.Parent then list[c] = nil continue end
		local root, dead = e.root, c:GetAttribute("Dead") == true
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local hit = not dead and workspace:Raycast(root.Position, Vector3.new(0, -5, 0), floor)
		local charging = c:GetAttribute("Charging") == true
		local stab = c:GetAttribute("Stab")
		if stab ~= e.stab then e.stab, e.stabAt = stab, now end
		local function since(t) return t and now - t or nil end
		Pose.step(e.s, dt, {cf = root.CFrame, vel = v, ground = hit and hit.Position.Y or root.Position.Y - 3, look = c:GetAttribute("Look"), glance = c:GetAttribute("Glance"),
			stance = c:GetAttribute("Stance"), aiming = c:GetAttribute("Aiming"), charging = charging, dead = dead, pitch = c:GetAttribute("Pitch"),
			shot = since(e.shot), load = since(e.load), loadTime = S.ReloadTime, stab = since(e.stabAt), hit = since(e.hit)})
		for name, cf in Pose.solve(e.s) do e.j[name].Transform = cf end
		-- you hear a step exactly when a foot lands
		if e.s.steps ~= e.steps then
			e.steps = e.s.steps
			if e.sound and not dead then
				e.sound.Volume = math.clamp(speed / 15, 0.12, 1) * 0.8
				e.sound.TimePosition = 0
				e.sound:Play()
			end
		end
		-- he shouts while he charges
		local shout = charging or (e.yell ~= nil and now - e.yell < 1.2)
		if shout ~= e.shout then
			e.shout = shout
			if e.glow then e.glow.Enabled = shout end
			for _, p in e.shut do p.Transparency = shout and 1 or 0 end
			for _, p in e.open do p.Transparency = shout and 0 or 1 end
		end
	end
end)
War:WaitForChild("Shown").OnClientEvent:Connect(function(who) if list[who] then list[who].shot = os.clock() end end)
War:WaitForChild("Noise").OnClientEvent:Connect(function(name, who)
	local e = list[who]
	if e and name == "clip" then e.load = os.clock() elseif e and name == "yell" then e.yell = os.clock() end
end)
while true do
	local skip = {workspace.CurrentCamera}
	for _, p in Players:GetPlayers() do if p.Character then add(p.Character) table.insert(skip, p.Character) end end
	local enemies = workspace:FindFirstChild("Enemies")
	if enemies then table.insert(skip, enemies) for _, m in enemies:GetChildren() do add(m) end end
	floor.FilterDescendantsInstances = skip
	task.wait(0.3)
end
