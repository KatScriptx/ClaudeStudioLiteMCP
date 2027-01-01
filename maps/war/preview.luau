-- editor only: soldiers in every pose next to each other
local get, base = ...
local function mod(f) local m = Instance.new("ModuleScript") m.Source = get(base .. f .. ".luau") return require(m) end
local Pose, Rifle = mod("Pose"), mod("Rifle")
local function put(i, x, z, turn, set)
	local m = game.ServerStorage.EnemySoldier:Clone() m.Name = "LookTest" .. i
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.Anchored = d.Name == "HumanoidRootPart" end end
	local s = Pose.rest() for k, v in set do s[k] = v end
	m:PivotTo(CFrame.new(x, 3 - 1.6 * s.crouch, z) * (s.dead > 0 and CFrame.new(0, -2.4, 0) * CFrame.Angles(math.rad(88), 0, 0) or CFrame.identity) * CFrame.Angles(0, math.rad(turn), 0))
	Rifle.give(m, true)
	local t, j = m.Torso, {}
	j.R, j.N, j.RS, j.LS, j.RH, j.LH, j.G = m.HumanoidRootPart.RootJoint, t.Neck, t["Right Shoulder"], t["Left Shoulder"], t["Right Hip"], t["Left Hip"], m.Rifle.Receiver.RifleJoint
	for k, cf in Pose.solve(s) do j[k].C0 = j[k].C0 * cf end
	if set.charge then m.FaceLight.PointLight.Enabled = true for _, p in m:GetChildren() do if p.Name == "MouthShut" then p.Transparency = 1 elseif p.Name == "MouthOpen" then p.Transparency = 0 end end end
	m.Parent = workspace
end
for _, c in workspace:GetChildren() do if c.Name:sub(1, 8) == "LookTest" then c:Destroy() end end
local all = {{}, {walk = 1, phase = 1.2}, {walk = 1, run = 1, phase = 1.3}, {crouch = 1}, {aim = 1}, {walk = 1, run = 1, charge = 1, phase = 1.3}, {charge = 1, push = 1}, {dead = 1}}
for i, s in all do put(i, (i - 4.5) * 5.5, 22, 180 - (TURN or 0), s) end
return "ok"
