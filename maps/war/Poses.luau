-- Moves the blocky bodies of every soldier on this screen. How they stand is in War/Pose, this decides when
local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
local S, Pose = require(War:WaitForChild("Settings")), require(War:WaitForChild("Pose"))
local me = game:GetService("Players").LocalPlayer
local list = {}
local sin, exp, clamp, pi = math.sin, math.exp, math.clamp, math.pi
local function hump(x) return x > 0 and x < 1 and sin(x * pi) or 0 end -- up and down again
local function flat(x) return x > 0 and x < 1 and clamp(math.min(x, 1 - x) * 5, 0, 1) or 0 end -- quickly up, stays, down

-- a damped spring: eases in and out. loose below 1 goes a bit too far and comes back
local function spring(e, name, want, fast, loose, dt)
	local v = e.speeds[name] or 0
	for _ = 1, 2 do
		local h = dt / 2
		v += ((want - e.s[name]) * fast * fast - v * 2 * loose * fast) * h
		e.s[name] += v * h
	end
	e.speeds[name] = v
end
local function wrap(a) return (a + pi) % (2 * pi) - pi end

local function add(c)
	if list[c] or not c:IsA("Model") then return end
	local root, torso, rifle, human = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChild("Torso"), c:FindFirstChild("Rifle"), c:FindFirstChildOfClass("Humanoid")
	local j = root and torso and rifle and {R = root:FindFirstChild("RootJoint"), N = torso:FindFirstChild("Neck"), RS = torso:FindFirstChild("Right Shoulder"), LS = torso:FindFirstChild("Left Shoulder"), RH = torso:FindFirstChild("Right Hip"), LH = torso:FindFirstChild("Left Hip"), G = rifle:FindFirstChild("RifleJoint", true)}
	if not (j and human and j.R and j.N and j.RS and j.LS and j.RH and j.LH and j.G) then return end
	local e = {j = j, root = root, s = Pose.rest(), hitAt = 0, before = human.Health, speeds = {}, rate = 0, shut = {}, open = {}}
	e.s.t = math.random() * 9
	if c ~= me.Character then -- you can hear others coming
		local d = S.Sounds.step
		e.sound = Instance.new("Sound")
		e.sound.SoundId, e.sound.PlaybackSpeed, e.sound.RollOffMinDistance, e.sound.RollOffMaxDistance = d[1], d[3], 12, 110
		e.sound.Parent = root
	end
	local glow = c:FindFirstChild("FaceLight")
	e.glow = glow and glow:FindFirstChildOfClass("PointLight")
	for _, d in c:GetChildren() do if d.Name == "MouthShut" then table.insert(e.shut, d) elseif d.Name == "MouthOpen" then table.insert(e.open, d) end end
	human.HealthChanged:Connect(function(h) if h < e.before - 5 then e.hitAt, e.s.side = os.clock(), math.random() < 0.5 and -1 or 1 end e.before = h end)
	list[c] = e
end

game:GetService("RunService").PreSimulation:Connect(function(dt)
	local now = os.clock()
	dt = math.min(dt, 1 / 20)
	for c, e in list do
		if not c.Parent then list[c] = nil continue end
		local s = e.s
		local v = e.root.AssemblyLinearVelocity
		local speed = c:GetAttribute("Dead") and 0 or Vector3.new(v.X, 0, v.Z).Magnitude
		local stance = c:GetAttribute("Stance")
		local function go(name, want, fast) s[name] += (want - s[name]) * (1 - exp(-dt * fast)) end
		-- which way he moves, seen from his body. Backwards the legs go the other way around
		local flatV = e.root.CFrame:VectorToObjectSpace(Vector3.new(v.X, 0, v.Z))
		local head, back = speed > 1 and math.atan2(flatV.X, -flatV.Z) or 0, 1
		if math.abs(head) > 1.75 then back, head = -1, head - math.sign(head) * pi end
		go("heading", head, 9)
		-- he leans into starting, braking and turning
		local worldV = Vector3.new(v.X, 0, v.Z)
		e.smooth = (e.smooth or worldV):Lerp(worldV, 1 - exp(-dt * 5))
		local push = e.root.CFrame:VectorToObjectSpace(worldV - e.smooth)
		spring(e, "leanF", clamp(-push.Z * 0.035, -0.3, 0.3), 9, 0.75, dt)
		spring(e, "leanR", clamp(-push.X * 0.05, -0.36, 0.36), 9, 0.7, dt)
		-- turning: the eyes go first, then the shoulders, and the feet come last
		local l = e.root.CFrame.LookVector
		local yaw = math.atan2(-l.X, -l.Z)
		e.rate += (wrap(yaw - (e.yaw or yaw)) / math.max(dt, 1 / 240) - e.rate) * (1 - exp(-dt * 12))
		e.yaw = yaw
		local aimAt = c:GetAttribute("Look")
		local lead = aimAt and -wrap(aimAt - yaw) or clamp(-e.rate * 0.12, -0.6, 0.6) -- to the right is plus
		if s.dead > 0.1 then lead = 0 end
		local big = clamp((math.abs(lead) - 0.3) / 0.5, 0, 1)
		local glance = c:GetAttribute("Glance") or 0
		spring(e, "glance", clamp(glance + (lead - glance) * big, -1.3, 1.3), 15, 0.8, dt)
		spring(e, "twist", clamp(lead * 0.6, -0.85, 0.85), 10.5, 0.75, dt)
		local charging = c:GetAttribute("Charging") and 1 or 0
		s.t += dt
		-- turning on the spot: small steps, he doesn't spin like a plate
		local shuffle = speed < 2 and clamp((math.abs(e.rate) - 0.6) / 4, 0, 0.55) or 0
		go("walk", math.max(clamp(speed / 5, 0, 1), shuffle), 10)
		go("run", clamp((speed - 8) / 6, 0, 1), 8)
		go("crouch", stance == "Crouch" and 1 or 0, 11)
		go("prone", stance == "Prone" and 1 or 0, 9)
		go("aim", c:GetAttribute("Aiming") and 1 or 0, 13)
		go("charge", charging, 9)
		go("dead", c:GetAttribute("Dead") and 1 or 0, 9)
		go("pitch", c:GetAttribute("Pitch") or 0, 14)
		-- the steps fit the speed, so the feet don't slide
		local before = math.floor(s.phase / pi)
		s.phase += back * speed * dt * (1.15 - 0.33 * s.run) + (shuffle > 0 and math.abs(e.rate) * dt * 2.2 or 0)
		if e.sound and speed > 2 and math.floor(s.phase / pi) ~= before then
			e.sound.Volume = clamp(speed / 15, 0.25, 1) * 0.8
			e.sound.TimePosition = 0
			e.sound:Play()
		end
		local b = e.bolt and (now - e.bolt - 0.3) / 0.8 or 2
		s.bolt, s.slide = flat(b), hump(b)
		local l = e.load and (now - e.load) / S.ReloadTime or 2
		s.load = flat(l)
		if s.load > 0 then s.slide = math.abs(sin(l * pi * 3)) end
		local stab = c:GetAttribute("Stab")
		if stab ~= e.stab then e.stab, e.stabAt = stab, now end
		local u = e.stabAt and now - e.stabAt or 9
		s.push = u < 0.13 and u / 0.13 or math.max(0, 1 - (u - 0.25) / 0.4)
		if u > 0.7 then s.push = 0 end
		s.flinch = math.max(0, 1 - (now - e.hitAt) / 0.38) * (1 - s.dead)
		for name, cf in Pose.solve(s) do e.j[name].Transform = cf end
		-- he shouts while he charges
		local shout = charging == 1 or (e.yell and now - e.yell < 1.2)
		if shout ~= e.shout then
			e.shout = shout
			if e.glow then e.glow.Enabled = shout end
			for _, p in e.shut do p.Transparency = shout and 1 or 0 end
			for _, p in e.open do p.Transparency = shout and 0 or 1 end
		end
	end
end)
War:WaitForChild("Shown").OnClientEvent:Connect(function(who) if list[who] then list[who].bolt = os.clock() end end)
War:WaitForChild("Noise").OnClientEvent:Connect(function(name, who)
	local e = list[who]
	if e and name == "clip" then e.load = os.clock() elseif e and name == "yell" then e.yell = os.clock() end
end)
while true do
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then add(p.Character) end end
	local enemies = workspace:FindFirstChild("Enemies")
	for _, m in enemies and enemies:GetChildren() or {} do add(m) end
	task.wait(0.3)
end
