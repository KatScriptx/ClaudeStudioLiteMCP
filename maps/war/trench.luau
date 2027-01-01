-- Builds Workspace.Trench from the Blender pieces and the table TrenchData
local get, base, step = ...
assert(game.Name == "Nations of Warfare", game.Name)
local D = loadstring(get(base .. "TrenchData.luau"))()
local AT = Vector3.new(400, 0, 0)
local M = Enum.Material
local v = function(t) return Vector3.new(t[1], t[2], t[3]) end
local function new(class, props, parent) local o = Instance.new(class) for k, x in props do o[k] = x end o.Parent = parent return o end
local old = workspace:FindFirstChild("Trench") if old then old:Destroy() end
local map = new("Folder", {Name = "Trench"}, workspace)
local function sub(n) return new("Folder", {Name = n}, map) end
local pass = sub("Pass") -- solid for people, but bullets and eyes go through: wire, ladders, the edge of the map
local looks, walls, spots, starts, glow, water = sub("Looks"), sub("Walls"), sub("Spots"), sub("EnemySpawns"), sub("Lights"), sub("Water")
local MAT = {mud = M.Mud, mudW = M.Mud, wood = M.Wood, woodD = M.Wood, woodL = M.Wood, bag = M.Fabric, bagD = M.Fabric, bagL = M.Fabric, steel = M.Metal, rust = M.CorrodedMetal, tree = M.Wood, rope = M.Fabric, glass = M.Neon, cloth = M.Fabric}
-- the Roblox materials are darker and redder than Blender's colors, so these are corrected for them
local TINT = {mud = {142, 124, 104}, mudW = {112, 98, 84}, wood = {112, 110, 104}, woodD = {86, 85, 82}, woodL = {136, 132, 122}, bag = {128, 136, 116}, bagD = {108, 116, 98}, bagL = {148, 152, 130}, tree = {88, 84, 80}}
local bad, n = {}, 0
for _, id in {90315996925436, 111364714498667, 80010149548970, 132141366129571, 130702468322209, 105904115913240, 99306817012402, 133775180547865, 127030079814833} do
	local m = game:GetObjects("rbxassetid://" .. id)[1]
	local parts = m:IsA("BasePart") and {m} or {}
	for _, p in m:GetDescendants() do if p:IsA("MeshPart") then table.insert(parts, p) end end
	for _, p in parts do
		local d = D.meshes[p.Name]
		if not d then table.insert(bad, p.Name) continue end
		local group, tone, r, g, b = p.Name:match("^(%w+)_(%a+)_(%d+)_(%d+)_(%d+)$")
		local size = v(d[2])
		if (p.Size - size).Magnitude > 0.6 then table.insert(bad, p.Name .. " size " .. tostring(p.Size) .. " not " .. tostring(size)) end
		for _, c in p:GetChildren() do c:Destroy() end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
		p.CFrame = CFrame.new(AT + v(d[1]))
		if TINT[tone] then r, g, b = table.unpack(TINT[tone]) end
		p.Color, p.Material = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)), MAT[tone]
		p.RenderFidelity = Enum.RenderFidelity.Automatic
		p.DoubleSided = tone == "rust"
		if tone == "rust" or tone == "glass" then p.CastShadow = false end
		if tone == "mudW" then p.Reflectance = 0.04 end
		if group:sub(1, 1) == "G" then p.CanCollide, p.CanQuery = true, true p.CollisionFidelity = Enum.CollisionFidelity.PreciseConvexDecomposition end
		p.Parent = looks
		n += 1
	end
	m:Destroy()
end
for _, s in D.solids do
	local name, size, at, x, y, more = s[1], v(s[2]), AT + v(s[3]), v(s[4]), v(s[5]), s[6]
	local p = new(more.Truss and "TrussPart" or more.Wedge and "WedgePart" or "Part", {Name = name, Size = size, CFrame = CFrame.fromMatrix(at, x, y, x:Cross(y)), Anchored = true, Transparency = 1, CastShadow = false, CanTouch = false}, (more.Wire or more.Edge or more.Truss) and pass or walls)
	p.Material = (name == "Floor" or name == "Ramp" or name == "RampWall") and M.Mud or (name == "Bags" or name == "Nest" or name == "Cover") and M.Fabric or M.Wood
	if more.Mud then p:SetAttribute("Mud", true) end
	if more.Crate then
		p.Transparency, p.Color, p.CastShadow = 0, Color3.fromRGB(104, 100, 90), true
		for _, y in {-0.38, 0.38} do new("Part", {Name = "CrateEdge", Size = Vector3.new(size.X + 0.08, 0.16, size.Z + 0.08), CFrame = p.CFrame * CFrame.new(0, y * size.Y, 0), Color = Color3.fromRGB(78, 76, 70), Material = M.Wood, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false}, looks) end
	end
	-- dark earth behind the boards of the way up
	if name == "RampWall" then new("Part", {Name = "Earth", Size = Vector3.new(0.3, size.Y - 0.2, size.Z), CFrame = p.CFrame * CFrame.new(0, -0.1, 0), Color = Color3.fromRGB(70, 62, 54), Material = M.Mud, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false}, looks) end
	if more.Cover then p:SetAttribute("Cover", true) end
end
for _, l in D.lights do
	local p = new("Part", {Name = "Lantern", Size = Vector3.one * 0.2, Position = AT + v(l[1]), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false}, glow)
	new("PointLight", {Color = Color3.fromRGB(255, 176, 96), Range = l[2], Brightness = l[3] * 0.7, Shadows = l[2] > 15}, p)
end
for _, w in D.water do
	new("Part", {Name = "Water", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.06, w[2] * 2, w[2] * 2), CFrame = CFrame.new(AT + v(w[1])) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(52, 54, 56), Material = M.SmoothPlastic, Reflectance = 0.28, Transparency = 0.12, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false}, water)
end
for i, s in D.spots do
	if s[1] == "B" then new("Part", {Name = "Spot" .. i, Size = Vector3.new(1, 0.1, 1), CFrame = CFrame.fromMatrix(AT + v(s[2]), v(s[3]), Vector3.yAxis), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false}, spots) end
end
for _, s in D.starts do new("Part", {Name = "Start", Size = Vector3.new(3, 0.1, 3), Position = AT + v(s), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false}, starts) end
local a = D.spawn
new("Part", {Name = "PlayerStart", Size = Vector3.new(4, 0.1, 2), CFrame = CFrame.lookAt(AT + v(a[1]), AT + v(a[1]) + v(a[2])), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false}, map)
for _, c in workspace:GetChildren() do if c.Name:sub(1, 10) == "TrenchPart" then c:Destroy() end end
local air = game.Lighting:FindFirstChildOfClass("Atmosphere") if air then air.Density = 0.58 end -- you can just see the other trench
-- the gray practice room floats high above the island
local gray = workspace:FindFirstChild("GrayRoom")
if gray and not gray:GetAttribute("Up") then
	gray:SetAttribute("Up", true)
	for _, p in gray:GetDescendants() do if p:IsA("BasePart") then p.CFrame += Vector3.new(0, 1500, 0) end end
end
workspace.CurrentCamera.CFrame = CFrame.lookAt(AT + Vector3.new(0, 26, 84), AT + Vector3.new(-6, 0, 0))
return n .. " meshes, " .. #D.solids .. " walls, wrong: " .. table.concat(bad, "; ")
