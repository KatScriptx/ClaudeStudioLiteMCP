-- Builds ServerStorage.WarTruck from the Blender pieces, and the piece of road from the town to the big road
local base, id, paint = ...
assert(game.Name == "Nations of Warfare", game.Name)
local Http = game:GetService("HttpService")
local D = loadstring(Http:GetAsync(base .. "TruckData.luau"))()
local M = Enum.Material
local v = function(t) return Vector3.new(t[1], t[2], t[3]) end
local function new(class, props, parent) local o = Instance.new(class) for k, x in props do o[k] = x end o.Parent = parent return o end
local LOOK = {olive = {M.Metal, {74, 82, 56}}, oliveD = {M.Metal, {55, 62, 42}}, canvas = {M.Fabric, {122, 110, 84}}, tyre = {M.Rubber, {30, 29, 28}}, brass = {M.Metal, {128, 100, 54}}, glass = {M.Glass, {150, 170, 176}, 0.72}, lamp = {M.Neon, {255, 226, 170}},
	seat = {M.Leather, {78, 52, 38}}, white = {M.SmoothPlastic, {176, 172, 158}}, iron = {M.Metal, {56, 58, 60}}, wood = {M.WoodPlanks, {98, 80, 62}}, woodL = {M.WoodPlanks, {122, 100, 74}}, woodD = {M.Wood, {64, 51, 41}}, cloth = {M.Neon, {120, 20, 14}}}
local old = game.ServerStorage:FindFirstChild("WarTruck") if old then old:Destroy() end
local loose = workspace:FindFirstChild("WarTruck") if loose then loose:Destroy() end
local m = new("Model", {Name = "WarTruck"}, nil)
pcall(function() m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent end)
local BODY = CFrame.new(0, 3.15, 0.2)
local body
local function weld(p, to) new("WeldConstraint", {Part0 = to or body, Part1 = p}, p) end
table.sort(D.TruckBody.solids, function(a, b) return (a[1] == "Frame" and 1 or 0) > (b[1] == "Frame" and 1 or 0) end) -- the heavy body first
for i, s in D.TruckBody.solids do
	local p = new("Part", {Name = i == 1 and "Body" or s[1], Size = v(s[2]), CFrame = CFrame.new(v(s[3])), Transparency = 1, CastShadow = false, CanTouch = false, Material = i == 1 and M.Metal or (s[1] == "Side" or s[1] == "Tail") and M.Wood or M.Metal, Massless = i > 1,
		CustomPhysicalProperties = PhysicalProperties.new(i == 1 and 3 or 0.1, 0.15, 0, 100, 1)}, m)
	if i == 1 then body = p p.RootPriority = 100 else weld(p) end
end
m.PrimaryPart = body
local piece, bad = {}, {}
for _, p in game:GetObjects("rbxassetid://" .. id)[1]:GetDescendants() do
	if not p:IsA("MeshPart") then continue end
	local kind, tone = p.Name:match("^(%w+)_(%a+)_")
	local d = kind and D[kind] and D[kind].meshes[p.Name]
	if not d or not LOOK[tone] then table.insert(bad, p.Name) continue end
	local l = LOOK[tone]
	p:ClearAllChildren()
	p.Parent = nil
	p.Name, p.Size, p.Material, p.Color, p.Transparency = tone, v(d[2]), l[1], Color3.fromRGB(table.unpack(l[2])), l[3] or 0
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.Massless, p.CastShadow = false, false, false, false, true, tone ~= "glass" and tone ~= "lamp"
	piece[kind] = piece[kind] or {}
	table.insert(piece[kind], {p, CFrame.new(v(d[1]))})
end
for _, q in piece.TruckBody do local p = q[1] p.CFrame = q[2] p.Parent = m weld(p) end
-- something that turns: the tyre hangs on an axle, and the rest is welded to it
local function turning(kind, name, at)
	local main
	for _, q in piece[kind] do if q[1].Name == "tyre" then main = q[1]:Clone() main.CFrame = at * q[2] end end
	main.Name = name
	main.Parent = m
	new("Motor6D", {Name = "Axle", Part0 = body, Part1 = main, C0 = body.CFrame:ToObjectSpace(at), C1 = main.CFrame:ToObjectSpace(at)}, main)
	for _, q in piece[kind] do if q[1].Name ~= "tyre" then local p = q[1]:Clone() p.CFrame = at * q[2] p.Parent = main weld(p, main) end end
end
for i, w in {{-3.35, 1.75, -6.2}, {3.35, 1.75, -6.2}, {-3.3, 1.75, 5.6}, {3.3, 1.75, 5.6}} do
	turning(i <= 2 and "WheelF" or "WheelB", "Wheel" .. i, CFrame.new(v(w)))
	local a = new("Attachment", {Name = "Spring" .. i, Position = BODY:PointToObjectSpace(Vector3.new(w[1], 3.6, w[3]))}, body)
	new("VectorForce", {Name = "Push" .. i, Attachment0 = a, Force = Vector3.zero, RelativeTo = Enum.ActuatorRelativeTo.World, ApplyAtCenterOfMass = false}, body)
end
turning("SteerW", "SteerWheel", CFrame.new(-2, 6.05, -2.85) * CFrame.Angles(math.rad(57), 0, 0))
-- seats: the driver, one next to him, four in the back
for i, s in {{-2, 4.25, -0.8, 0}, {2, 4.25, -0.8, 0}, {-3.25, 4.9, 5.6, -90}, {3.25, 4.9, 5.6, 90}, {-3.25, 4.9, 8.6, -90}, {3.25, 4.9, 8.6, 90}} do
	local p = new("Seat", {Name = "Seat" .. i, Size = Vector3.new(2, 0.4, 2), CFrame = CFrame.new(s[1], s[2], s[3]) * CFrame.Angles(0, math.rad(s[4]), 0), Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true, CastShadow = false}, m)
	weld(p)
end
for _, x in {-2.75, 2.75} do
	local p = new("Part", {Name = "Headlight", Size = Vector3.one * 0.2, CFrame = CFrame.new(x, 4.9, -9.5) * CFrame.Angles(math.rad(-9), 0, 0), Transparency = 1, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true}, m)
	weld(p)
	new("SpotLight", {Face = Enum.NormalId.Front, Color = Color3.fromRGB(255, 224, 170), Range = 60, Angle = 78, Brightness = 9, Shadows = false, Enabled = false}, p)
end
m.Parent = game.ServerStorage
-- the road from the end of the town street to the big road
local gone = 0
if paint then
	local T = workspace.Terrain
	local P = {{224, -10}, {238, -11}, {255, -15}, {272, -26}, {288, -40}, {303, -54}, {320, -70}, {337, -88}}
	local MID = Vector3.new(-500, 0, 1150)
	local line = {}
	for i = 1, #P - 1 do for k = 0, 1, 0.2 do table.insert(line, MID + Vector3.new(P[i][1] + (P[i + 1][1] - P[i][1]) * k, 9, P[i][2] + (P[i + 1][2] - P[i][2]) * k)) end end
	for _, p in line do
		local r = Region3.new(p - Vector3.new(6, 24, 6), p + Vector3.new(6, 24, 6)):ExpandToGrid(4)
		for _, g in {M.Grass, M.LeafyGrass} do T:ReplaceMaterial(r, 4, g, M.Ground) end
	end
	for _, root in {workspace.World, workspace.Town} do
		for _, f in root:GetChildren() do
			for _, p in f:GetChildren() do
				if p:IsA("MeshPart") and (p.Name == "trunk" or p.Name == "white" or p.Name == "oak" or p.Name == "oakD" or p.Name == "birch" or p.Name == "pine" or p.Name == "pineL" or p.Name == "rock" or p.Name == "dead") then
					for _, q in line do if ((p.Position - q) * Vector3.new(1, 0, 1)).Magnitude < 11 then p:Destroy() gone += 1 break end end
				end
			end
		end
	end
end
return "truck " .. #m:GetDescendants() .. " parts, mass " .. math.floor(body.Mass) .. ", trees gone " .. gone .. ", wrong: " .. table.concat(bad, "; ")
