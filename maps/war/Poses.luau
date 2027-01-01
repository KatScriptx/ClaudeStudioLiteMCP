-- Moves the blocky bodies of every soldier on this screen: walking, crouching, lying down and aiming. No uploaded animations needed
local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
local list = {}
local sin, rad = math.sin, math.rad
local function add(c)
	if list[c] or not c:IsA("Model") then return end
	local root, torso = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChild("Torso")
	local j = root and torso and {R = root:FindFirstChild("RootJoint"), N = torso:FindFirstChild("Neck"), RS = torso:FindFirstChild("Right Shoulder"), LS = torso:FindFirstChild("Left Shoulder"), RH = torso:FindFirstChild("Right Hip"), LH = torso:FindFirstChild("Left Hip")}
	if not (j and j.R and j.N and j.RS and j.LS and j.RH and j.LH) then return end
	list[c] = {j = j, root = root, step = 0, walk = 0, crouch = 0, prone = 0, aim = 0, t = math.random() * 5}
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
		e.crouch += ((stance == "Crouch" and 1 or 0) - e.crouch) * k
		e.prone += ((stance == "Prone" and 1 or 0) - e.prone) * k
		e.aim += ((c:GetAttribute("Aiming") and 1 or 0) - e.aim) * k
		e.step += speed * dt * (stance == "Stand" and 0.55 or 0.85)
		local s, w = sin(e.step * 2), math.min(e.walk, 1)
		local pitch = c:GetAttribute("Pitch") or 0
		local up = (1 - e.prone)
		local lean = rad(8) * w * (1 - e.aim) + rad(16) * e.crouch
		e.j.R.Transform = CFrame.new(0, 0, -0.35 * e.prone + math.abs(s) * 0.08 * w * up) * CFrame.Angles((lean * up + rad(86) * e.prone), 0, 0)
		e.j.N.Transform = CFrame.Angles(lean * up * -0.7 - rad(70) * e.prone - pitch * 0.6 * up, 0, 0)
		local leg = s * rad(38 * w) * up + s * rad(14 * w) * e.prone
		e.j.RH.Transform = CFrame.Angles(0, 0, leg + rad(58) * e.crouch * up)
		e.j.LH.Transform = CFrame.Angles(0, 0, leg + rad(46) * e.crouch * up)
		if c:FindFirstChild("Rifle") then
			-- both hands on the rifle: low when walking, up when aiming
			local raise = rad(52 + 38 * e.aim) + pitch * e.aim + sin(e.t * 1.6) * rad(1.5) + rad(80) * e.prone
			e.j.RS.Transform = CFrame.Angles(0, 0, raise) * CFrame.Angles(0, rad(-8), 0)
			e.j.LS.Transform = CFrame.Angles(0, 0, -raise - rad(8)) * CFrame.Angles(rad(-28), 0, 0)
		else
			e.j.RS.Transform = CFrame.Angles(0, 0, -s * rad(32 * w) + sin(e.t * 1.6) * rad(2))
			e.j.LS.Transform = CFrame.Angles(0, 0, -s * rad(32 * w) - sin(e.t * 1.6) * rad(2))
		end
	end
end)
while true do
	for _, p in game:GetService("Players"):GetPlayers() do if p.Character then add(p.Character) end end
	task.wait(0.5)
end
