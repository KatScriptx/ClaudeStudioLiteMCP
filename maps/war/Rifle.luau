-- A simple WW1 bolt-action rifle from parts. The sights are on the line y = 0, x = 0, and the barrel points to -Z
local WOOD, WOOD2, STEEL, DARK = Color3.fromRGB(92, 58, 36), Color3.fromRGB(74, 46, 29), Color3.fromRGB(70, 74, 80), Color3.fromRGB(38, 40, 44)
local W, M = Enum.Material.Wood, Enum.Material.Metal
-- name, size, position, turn in degrees, color, material, shape. Names with Bolt move with the bolt
local PARTS = {
	{"Barrel", Vector3.new(1.75, 0.1, 0.1), Vector3.new(0, -0.13, -1.95), Vector3.new(0, 90, 0), DARK, M, "Cylinder"},
	{"Muzzle", Vector3.new(0.12, 0.13, 0.13), Vector3.new(0, -0.13, -2.8), Vector3.new(0, 90, 0), STEEL, M, "Cylinder"},
	{"Forestock", Vector3.new(0.17, 0.16, 1.95), Vector3.new(0, -0.23, -1.3), Vector3.zero, WOOD, W},
	{"Handguard", Vector3.new(0.14, 0.1, 1.25), Vector3.new(0, -0.11, -1.2), Vector3.zero, WOOD2, W},
	{"Band1", Vector3.new(0.2, 0.25, 0.07), Vector3.new(0, -0.19, -1.45), Vector3.zero, STEEL, M},
	{"Band2", Vector3.new(0.19, 0.22, 0.09), Vector3.new(0, -0.2, -2.24), Vector3.zero, STEEL, M},
	{"Receiver", Vector3.new(0.16, 0.14, 0.8), Vector3.new(0, -0.15, -0.15), Vector3.zero, STEEL, M},
	{"Bed", Vector3.new(0.18, 0.16, 0.85), Vector3.new(0, -0.27, -0.12), Vector3.zero, WOOD, W},
	{"Magazine", Vector3.new(0.12, 0.16, 0.4), Vector3.new(0, -0.41, -0.22), Vector3.zero, DARK, M},
	{"Guard", Vector3.new(0.05, 0.03, 0.3), Vector3.new(0, -0.47, 0.13), Vector3.zero, DARK, M},
	{"Trigger", Vector3.new(0.03, 0.12, 0.03), Vector3.new(0, -0.4, 0.12), Vector3.new(-15, 0, 0), DARK, M},
	{"Wrist", Vector3.new(0.14, 0.18, 0.55), Vector3.new(0, -0.3, 0.5), Vector3.new(-14, 0, 0), WOOD, W},
	{"Butt", Vector3.new(0.16, 0.34, 0.85), Vector3.new(0, -0.45, 1.08), Vector3.new(-7, 0, 0), WOOD, W},
	{"Plate", Vector3.new(0.17, 0.37, 0.05), Vector3.new(0, -0.5, 1.51), Vector3.new(-7, 0, 0), STEEL, M},
	{"RearBase", Vector3.new(0.13, 0.05, 0.24), Vector3.new(0, -0.075, -0.68), Vector3.zero, DARK, M},
	{"RearL", Vector3.new(0.03, 0.05, 0.035), Vector3.new(-0.05, -0.025, -0.6), Vector3.zero, DARK, M},
	{"RearR", Vector3.new(0.03, 0.05, 0.035), Vector3.new(0.05, -0.025, -0.6), Vector3.zero, DARK, M},
	{"FrontBase", Vector3.new(0.07, 0.05, 0.12), Vector3.new(0, -0.07, -2.68), Vector3.zero, DARK, M},
	{"FrontPost", Vector3.new(0.034, 0.07, 0.03), Vector3.new(0, -0.03, -2.68), Vector3.zero, Color3.fromRGB(225, 222, 205), Enum.Material.SmoothPlastic},
	{"BoltBody", Vector3.new(0.5, 0.09, 0.09), Vector3.new(0, -0.11, 0.2), Vector3.new(0, 90, 0), Color3.fromRGB(150, 154, 160), M, "Cylinder"},
	{"BoltArm", Vector3.new(0.2, 0.045, 0.045), Vector3.new(0.13, -0.15, 0.24), Vector3.new(0, 0, -22), Color3.fromRGB(150, 154, 160), M},
	{"BoltKnob", Vector3.new(0.1, 0.1, 0.1), Vector3.new(0.235, -0.19, 0.24), Vector3.zero, Color3.fromRGB(160, 164, 170), M, "Ball"},
	{"Clip", Vector3.new(0.09, 0.2, 0.34), Vector3.new(0, -0.02, -0.22), Vector3.zero, Color3.fromRGB(176, 136, 60), M},
}
local Rifle = {}
-- Gives back the model and where each part goes: {part, CFrame from the sight line, moves with the bolt}
function Rifle.make()
	local model = Instance.new("Model") model.Name = "Rifle"
	local list = {}
	for _, d in PARTS do
		local p = Instance.new("Part")
		p.Name, p.Size, p.Color, p.Material = d[1], d[2], d[5], d[6]
		if d[7] then p.Shape = Enum.PartType[d[7]] end
		p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, true, false
		p.TopSurface, p.BottomSurface = "Smooth", "Smooth"
		p.Parent = model
		table.insert(list, {p, CFrame.new(d[3]) * CFrame.fromEulerAnglesYXZ(math.rad(d[4].X), math.rad(d[4].Y), math.rad(d[4].Z)), d[1]:sub(1, 4) == "Bolt"})
	end
	return model, list
end
-- A rifle for a soldier's right hand, welded to the arm. Others see this one
function Rifle.give(character, bayonet)
	local torso = character:FindFirstChild("Torso")
	if not torso or character:FindFirstChild("Rifle") then return end
	local model, list = Rifle.make()
	local main, mainAt = model.Receiver, nil
	for _, v in list do
		v[1].Size *= 1.25 -- chunky, like the soldiers
		v[2] = v[2].Rotation + v[2].Position * 1.25
		v[1].CastShadow = true
		if v[1] == main then mainAt = v[2] end
	end
	for _, v in list do
		if v[1].Name == "Clip" then v[1]:Destroy() continue end
		if v[1] == main then continue end
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = main, v[1], mainAt:Inverse() * v[2], v[1]
	end
	-- War/Pose moves this joint, and the arms follow the rifle
	local j = Instance.new("Motor6D")
	j.Name, j.Part0, j.Part1, j.C0, j.C1, j.Parent = "RifleJoint", torso, main, CFrame.new(0, 0, -0.9), mainAt:Inverse(), main
	if bayonet then
		local b = Instance.new("Part")
		b.Name, b.Size, b.Color, b.Material, b.Reflectance = "Bayonet", Vector3.new(0.07, 0.13, 1.7), Color3.fromRGB(196, 200, 205), M, 0.25
		b.CanCollide, b.CanTouch, b.CanQuery, b.Massless = false, false, false, true
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0, w.Parent = model.Muzzle, b, CFrame.new(0.85, 0.05, 0) * CFrame.Angles(0, math.rad(-90), 0), b
		b.Parent = model
	end
	model.Parent = character
end
-- Which part of a soldier a bullet hits, and how far away. On the server rays don't find players who walked away from where
-- they spawned (seen in RuStudio 0.744), so this looks at the body parts itself
function Rifle.strike(from, way, character)
	local best, part = math.huge, nil
	for _, name in {"Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg"} do
		local p = character:FindFirstChild(name)
		if not p then continue end
		local o, d = p.CFrame:PointToObjectSpace(from), p.CFrame:VectorToObjectSpace(way)
		local half = (name == "Head" and Vector3.new(1.25, 1.25, 1.25) or p.Size) / 2
		local near, far = 0, math.huge
		for _, axis in {"X", "Y", "Z"} do
			if math.abs(d[axis]) < 1e-6 then
				if math.abs(o[axis]) > half[axis] then near, far = 1, 0 end
			else
				local a, b = (-half[axis] - o[axis]) / d[axis], (half[axis] - o[axis]) / d[axis]
				near, far = math.max(near, math.min(a, b)), math.min(far, math.max(a, b))
			end
		end
		if near <= far and near < best then best, part = near, p end
	end
	return part, best
end
return Rifle
