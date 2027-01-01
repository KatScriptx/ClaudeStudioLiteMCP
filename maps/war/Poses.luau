-- Moves the blocky bodies of every soldier on this screen: walking, crouching, lying down and aiming. No uploaded animations needed
local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
local S = require(War:WaitForChild("Settings"))
local list = {}
local sin, rad = math.sin, math.rad
local function add(c)
	if list[c] or not c:IsA("Model") then return end
	local root, torso = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChild("Torso")
	local j = root and torso and {R = root:FindFirstChild("RootJoint"), N = torso:FindFirstChild("Neck"), RS = torso:FindFirstChild("Right Shoulder"), LS = torso:FindFirstChild("Left Shoulder"), RH = torso:FindFirstChild("Right Hip"), LH = torso:FindFirstChild("Left Hip")}
	if not (j and j.R and j.N and j.RS and j.LS and j.RH and j.LH) then return end
	local sound
	if c ~= game:GetService("Players").LocalPlayer.Character then -- you can hear others coming
		local d = S.Sounds.step
		sound = Instance.new("Sound")
		sound.SoundId, sound.PlaybackSpeed, sound.RollOffMinDistance, sound.RollOffMaxDistance = d[1], d[3], 12, 110
		sound.Parent = root
	end
	list[c] = {bend = rad(c.Name:sub(1, 5) == "Enemy" and 78 or 65), sound = sound, j = j, root = root, step = 0, walk = 0, crouch = 0, prone = 0, aim = 0, t = math.random() * 5}
end
game:GetService("RunService").PreSimulation:Connect(function(dt)
	for c, e in list do
		if not c.Parent then list[c] = nil continue end
		e.t += dt
		local v = e.root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local stance = c:GetAttribute("Stance")
		local k = 1 - math.exp(-dt * 10)
		e.walk += (math.clamp(speed / 12, 0, 1.3) - e.walk) * k
		if c:GetAttribute("Dead") then e.walk, speed = 0, 0 end
		e.crouch += ((stance == "Crouch" and 1 or 0) - e.crouch) * k
		e.prone += ((stance == "Prone" and 1 or 0) - e.prone) * k
		e.aim += ((c:GetAttribute("Aiming") and 1 or 0) - e.aim) * k
		local before = math.floor(e.step * 2 / math.pi)
		e.step += speed * dt * ((stance == "Crouch" or stance == "Prone") and 0.43 or 0.28)
		if e.sound and speed > 2 and math.floor(e.step * 2 / math.pi) ~= before then
			e.sound.Volume = math.clamp(speed / 15, 0.25, 1) * 0.8
			e.sound.TimePosition = 0
			e.sound:Play()
		end
		local s, w = sin(e.step * 2), math.min(e.walk, 1)
		local pitch = c:GetAttribute("Pitch") or 0
		local up = (1 - e.prone)
		local lean = rad(8) * w * (1 - e.aim) + rad(16) * e.crouch
		e.j.R.Transform = CFrame.new(0, 0, -0.35 * e.prone + math.abs(s) * 0.08 * w * up) * CFrame.Angles((lean * up + rad(86) * e.prone), 0, 0)
		e.j.N.Transform = CFrame.Angles(lean * up * -0.7 - rad(70) * e.prone - pitch * 0.6 * up, 0, 0)
		local leg = s * rad(38 * w) * up + s * rad(14 * w) * e.prone
		e.j.RH.Transform = CFrame.Angles(0, 0, leg + e.bend * e.crouch * up)
		e.j.LH.Transform = CFrame.Angles(0, 0, leg + e.bend * 0.9 * e.crouch * up)
		if c:GetAttribute("Dead") then
			e.j.RS.Transform, e.j.LS.Transform = CFrame.Angles(0, 0, rad(35)) * CFrame.Angles(rad(40), 0, 0), CFrame.Angles(0, 0, rad(-20)) * CFrame.Angles(rad(-50), 0, 0)
			e.j.N.Transform = CFrame.Angles(0, 0, rad(25))
		elseif c:FindFirstChild("Rifle") then
			-- both hands on the rifle: low when walking, up when aiming
			local bolt = e.bolt and (os.clock() - e.bolt - 0.25) / 0.75 or 2 -- working the bolt: the rifle dips
			local dip = bolt > 0 and bolt < 1 and sin(bolt * math.pi) or 0
			local more = pitch * e.aim + sin(e.t * 1.6) * rad(1.5) + rad(80) * e.prone + lean * up - rad(22) * dip + s * rad(4) * w
			-- charging: the rifle low and forward, then a hard push
			local stab = c:GetAttribute("Stab")
			if stab ~= e.stabbed then e.stabbed, e.stabAt = stab, os.clock() end
			local push = e.stabAt and math.max(0, 1 - math.abs((os.clock() - e.stabAt) / 0.18 - 1)) or 0
			e.charge = (e.charge or 0) + ((c:GetAttribute("Charging") and 1 or 0) - (e.charge or 0)) * k
			more += rad(26) * e.charge * (1 - e.aim) + rad(14) * push
			if push > 0 then e.j.R.Transform *= CFrame.new(0, -1.3 * push, 0) * CFrame.Angles(rad(14 * push), 0, 0) end
			e.j.RS.Transform = CFrame.Angles(0, rad(25 - 3 * e.aim), 0) * CFrame.Angles(0, 0, rad(48 + 42 * e.aim) + more)
			e.j.LS.Transform = CFrame.Angles(0, rad(-50 + 2 * e.aim), 0) * CFrame.Angles(0, 0, -rad(62 + 22 * e.aim) - more)
		else
			e.j.RS.Transform = CFrame.Angles(0, 0, -s * rad(32 * w) + sin(e.t * 1.6) * rad(2))
			e.j.LS.Transform = CFrame.Angles(0, 0, -s * rad(32 * w) - sin(e.t * 1.6) * rad(2))
		end
	end
end)
War:WaitForChild("Shown").OnClientEvent:Connect(function(who) if list[who] then list[who].bolt = os.clock() end end)
while true do
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then add(p.Character) end end
	local enemies = workspace:FindFirstChild("Enemies")
	for _, m in enemies and enemies:GetChildren() or {} do add(m) end
	task.wait(0.5)
end
