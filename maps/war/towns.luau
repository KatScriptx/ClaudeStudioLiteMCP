-- Puts Port Ashford, Grauwald and Steinfels on the island, and the log road over the front line. Made from town.luau.
-- ids: the uploaded pieces. only: a list of names, or nothing for all. Progress: Terrain's attribute Town
-- Everything is in Folders, not Models: the server thinks a Model that was shot is a soldier
local get, base, ids, only = ...
assert(game.Name == "Nations of Warfare", game.Name)
local OLD, NEW, K = loadstring(get(base .. "TownData.luau"))(), loadstring(get(base .. "TownsData.luau"))(), loadstring(get(base .. "TreeData.luau"))()
local KINDS = OLD.kinds
for k, d in NEW.kinds do KINDS[k] = d end
local T, M = workspace.Terrain, Enum.Material
local run = {} _G.TownRun = run
local function say(s) T:SetAttribute("Town", s) end
local v = function(t) return Vector3.new(t[1], t[2], t[3]) end
local function new(class, props, parent) local o = Instance.new(class) for k, x in props do o[k] = x end o.Parent = parent return o end
-- material, colour (the Roblox materials are darker than Blender's colours, so these are corrected), and more
local LOOK = {
	brick = {M.Brick, {120, 72, 58}}, brickD = {M.Brick, {96, 62, 52}}, stone = {M.Limestone, {106, 109, 112}}, stoneD = {M.Cobblestone, {100, 98, 93}}, plaster = {M.Concrete, {140, 138, 128}},
	roof = {M.ClayRoofTiles, {112, 64, 52}}, slate = {M.RoofShingles, {82, 88, 98}}, wood = {M.WoodPlanks, {108, 90, 72}}, woodD = {M.Wood, {70, 57, 47}}, woodL = {M.WoodPlanks, {132, 110, 84}}, green = {M.Wood, {62, 82, 70}},
	pane = {M.Glass, {70, 88, 100}, 0.35}, iron = {M.Metal, {70, 72, 76}}, hay = {M.Fabric, {142, 120, 80}}, cloth = {M.Fabric, {110, 58, 50}}, clothL = {M.Fabric, {150, 144, 128}}, bag = {M.Fabric, {108, 114, 98}}, bagD = {M.Fabric, {92, 98, 84}},
	white = {M.Concrete, {168, 166, 156}}, redp = {M.Concrete, {118, 52, 44}}, blueP = {M.Wood, {58, 80, 98}}, rope = {M.Fabric, {116, 98, 72}},
	glow = {M.Neon, {255, 190, 110}}, earth = {M.Ground, {84, 69, 54}}, gold = {M.Metal, {140, 114, 64}},
}
-- more lanterns: x, y, z in the building, length of its rope, how far it shines
local EXTRA = {
	Church = {{0, 15, 12, 20, 34}, {0, 15, -9, 20, 34}, {0, 15, 34.5, 4.5, 24}, {0, 35, 34.5, 4.5, 22}, {5, 50, 38, 6, 22}},
	Mill = {{3.5, 7.4, 2, 1.4, 20}, {-2, 17, 2, 3.8, 20}, {2, 29, 2, 4.5, 20}},
	HouseB = {{3, 9, 4, 1.8, 20}}, HouseD = {{3, 9, 4, 1.8, 20}}, HouseE = {{3, 9, 4, 1.8, 20}}, HouseC = {{-2, 9, 2, 1.8, 20}}, HouseA = {{0, 19.5, 3, 2, 20}}, Bakery = {{1, 9, 1, 1.8, 20}}, Cottage = {{2, 9, 0, 2, 20}},
}
local HARD = {Quay = M.Cobblestone, Pier = M.WoodPlanks, Boat = M.WoodPlanks, Cabin = M.Wood, Mast = M.Wood, Crane = M.Metal, Jib = M.Metal, Rail = M.Wood, Logs = M.Wood, Log = M.Wood, Leg = M.Wood, Planks = M.Wood, Bench = M.Wood, LogRoad = M.Wood, CWall = M.Limestone, Merlon = M.Limestone, Roof = M.RoofShingles, Base = M.Cobblestone, FloorUp = M.WoodPlanks, Ramp = M.WoodPlanks, Bags = M.Fabric, Hay = M.Fabric, Barrel = M.Wood, Crate = M.Wood, Cart = M.Wood, Table = M.Wood, Bed = M.Wood, Pew = M.Wood, Shelf = M.Wood, Lamp = M.Metal, Bell = M.Metal}
local BIG = {HouseD = true, HouseE = true, Warehouse = true, Sawmill = true, Keep = true, Lighthouse = true, Hall = true, Inn = true, Church = true, Bakery = true, HouseA = true, HouseB = true, HouseC = true, Cottage = true, RuinA = true, RuinB = true, Barn = true, Mill = true}
local history = game:GetService("ChangeHistoryService")
local function build()
	local clock = os.clock()
	local function rest() if os.clock() - clock > 0.03 then task.wait() clock = os.clock() assert(_G.TownRun == run, "stopped") end end
	local front = workspace.Trench.Pass -- rays go through everything in there: also the fences and ladders of the towns
	local bad = {}
	-- the pieces
	local piece = {}
	local want = {}
	for k, d in KINDS do for _, m in d.meshes do want[m[1]] = {v(m[2]), v(m[3]), k} end end
	for i, id in ids do
		say("pieces " .. i)
		for _, p in game:GetObjects("rbxassetid://" .. id)[1]:GetDescendants() do
			local d = p:IsA("MeshPart") and want[p.Name]
			if d then
				if (p.Size - d[2]).Magnitude > 0.5 then table.insert(bad, p.Name .. " " .. tostring(p.Size)) end
				local tone = p.Name:match("^%w+_(%a+)_")
				local l = LOOK[tone]
				p:ClearAllChildren()
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
				p.Material, p.Color, p.Transparency = l[1], Color3.fromRGB(table.unpack(l[2])), l[3] or 0
				p.Name = tone
				p.CastShadow = not (tone == "pane" or tone == "glow" or tone == "gold")
				p.RenderFidelity = Enum.RenderFidelity.Automatic
				p.Size = d[2]
				p.Parent = nil
				piece[d[3]] = piece[d[3]] or {}
				table.insert(piece[d[3]], {p, CFrame.new(d[1])})
			elseif p:IsA("MeshPart") and p.Name:sub(1, 5) ~= "Sails" then table.insert(bad, "? " .. p.Name) end
		end
	end
	local tree = {}
	local TL = {trunk = {112, 104, 94}, oak = {128, 148, 92}, oakD = {112, 132, 82}, birch = {160, 168, 104}, white = {214, 210, 200}, dead = {88, 84, 80}, pine = 1, pineL = 1, rock = 1}
	-- copied from the trees that already stand on the island: the shape tells which one it is
	local found = {}
	for _, land in workspace.World:GetChildren() do for _, p in land:GetChildren() do if p:IsA("MeshPart") and TL[p.Name] and not found[p.MeshId] then found[p.MeshId] = p end end rest() end
	for full, d in K do
		local kind, part = full:match("^(%w+)_(%a+)_")
		local name = kind:sub(1, 5) == "birch" and "birch" or kind:match("^%a+%d?")
		if not TL[part] then continue end
		for _, o in found do
			if o.Name == part and math.abs(o.Size.X / o.Size.Y - d[4] / d[5]) < 0.004 and math.abs(o.Size.Z / o.Size.Y - d[6] / d[5]) < 0.004 then
				local p = o:Clone()
				p.Parent = nil
				tree[name] = tree[name] or {}
				table.insert(tree[name], {p, Vector3.new(d[1], d[2], d[3]), Vector3.new(d[4], d[5], d[6])})
				break
			end
		end
	end
	for _, n in {"oak1", "oak2", "birch", "pine1", "pine2", "rock1", "rock2"} do if not tree[n] then table.insert(bad, "no tree " .. n) end end
	-- the ground, without trees and houses
	local ground = RaycastParams.new()
	ground.FilterType, ground.FilterDescendantsInstances, ground.IgnoreWater = Enum.RaycastFilterType.Include, {T}, true
	local function floor(p, y) local h = workspace:Raycast(Vector3.new(p.X, y + 60, p.Z), Vector3.new(0, -140, 0), ground) return h and h.Position.Y or y end
	local function one(where, D)
	local AT = Vector3.new(400 + D.at[1], 0, D.at[3])
	for _, o in {workspace:FindFirstChild(where), front:FindFirstChild(where)} do o:Destroy() end
	local pass = new("Folder", {Name = where}, front)
	say(where .. " streets")
	local GREEN = {M.Grass, M.LeafyGrass, M.Ground, M.Mud}
	for _, s in D.streets do
		for x = s[1], s[2] - 1, 64 do for z = s[3], s[4] - 1, 64 do
			local r = Region3.new(AT + Vector3.new(x, -30, z), AT + Vector3.new(math.min(x + 64, s[2]), 60, math.min(z + 64, s[4]))):ExpandToGrid(4)
			for _, m in GREEN do T:ReplaceMaterial(r, 4, m, M.Cobblestone) end
			rest()
		end end
	end
	local town = Instance.new("Folder") town.Name = where
	local posts = new("Folder", {Name = "Posts"}, town)
	local count, parts, boxes, off = {}, 0, 0, 0
	local spots = {}
	for i, q in D.places do
		local k, x, y, z, turn, tint, fixed = table.unpack(q)
		local at = AT + Vector3.new(x, y, z)
		count[k] = (count[k] or 0) + 1
		local f = new("Folder", {Name = k:gsub("@", "") .. " " .. count[k]}, town)
		if k:sub(1, 1) == "@" then
			local cf = CFrame.new(at.X, floor(at, y) - 0.25, at.Z) * CFrame.Angles(0, math.rad(turn), 0)
			for _, t in tree[k:sub(2)] do local c = t[1]:Clone() c.Size = t[3] * tint c.CFrame = cf * CFrame.new(t[2] * tint) c.Parent = f parts += 1 end
			continue
		end
		local d = KINDS[k]
		local cf = CFrame.new(at) * CFrame.Angles(0, math.rad(turn), 0)
		if fixed then -- over the water: it stays at its height
		elseif BIG[k] then
			-- a house stands so high that no grass comes through its floor
			local hx, lz, hz, top = 0, 0, 0, -1e9
			for _, s in d.solids do if s[1] == "Base" then hx = math.max(hx, s[2][1] / 2) lz = math.min(lz, s[3][3] - s[2][3] / 2) hz = math.max(hz, s[3][3] + s[2][3] / 2) end end
			for a = -1, 1, 0.25 do for b = 0, 1, 0.125 do top = math.max(top, floor((cf * CFrame.new(hx * a, 0, lz + (hz - lz) * b)).Position, y)) end end
			off = math.max(off, math.abs(top - 0.3 - y))
			cf += Vector3.new(0, top - 0.3 - y, 0)
			table.insert(spots, {cf, math.max(hx, 12), math.max(hz, -lz)})
			if k == "Mill" then run.mill = cf * CFrame.new(0, 36.5, 9) end
		elseif k == "Sails" then cf = run.mill f.Name = "Sails"
		else
			cf += Vector3.new(0, floor(at, y) - y, 0)
			if k == "Gate" or k:sub(1, 5) == "CWall" then table.insert(spots, {cf, 10, 4}) end
		end
		for _, p in piece[k] or {} do
			local c = p[1]:Clone()
			c.CFrame = cf * p[2]
			if k == "Sails" then c:SetAttribute("Axle", cf) end -- the script Town turns them
			if tint ~= 1 and c.Name ~= "glow" and c.Name ~= "pane" then local o = c.Color c.Color = Color3.new(math.min(o.R * tint, 1), math.min(o.G * tint, 1), math.min(o.B * tint, 1)) end
			c.Parent = f
			parts += 1
		end
		for _, s in d.solids do
			local more = s[#s][1] and {} or s[#s]
			local X, Y = s[4] and s[4][1] and v(s[4]) or Vector3.xAxis, s[5] and s[5][1] and v(s[5]) or Vector3.yAxis
			local p = new(more.Truss and "TrussPart" or more.Wedge and "WedgePart" or "Part", {Name = s[1], Size = v(s[2]), CFrame = cf * CFrame.fromMatrix(v(s[3]), X, Y, X:Cross(Y)), Anchored = true, Transparency = 1, CastShadow = false, CanTouch = false}, (more.Truss or more.Wire) and pass or f)
			p.Material = HARD[s[1]] or M.Brick
			if more.Cover or s[1] == "LowWall" and s[2][1] == 8 then p:SetAttribute("Cover", true) end
			boxes += 1
		end
		for _, l in d.lights do
			local p = new("Part", {Name = "Light", Size = Vector3.one * 0.2, CFrame = cf * CFrame.new(v(l[1])), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false}, f)
			new("PointLight", {Color = Color3.fromRGB(255, 178, 100), Range = l[2] * 1.3, Brightness = l[3] * 0.4, Shadows = k == "Lamp"}, p)
		end
		for _, l in EXTRA[k] or {} do
			local at = cf * CFrame.new(l[1], l[2], l[3])
			for _, b in {{0, 0.7, 0.5, "glow"}, {0.45, 0.2, 0.75, "iron"}, {-0.42, 0.16, 0.7, "iron"}, {0.5 + l[4] / 2, l[4], 0.08, "iron"}} do
				new("Part", {Name = "Lantern", Size = Vector3.new(b[3], b[2], b[3]), CFrame = at * CFrame.new(0, b[1], 0), Material = LOOK[b[4]][1], Color = Color3.fromRGB(table.unpack(LOOK[b[4]][2])), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false}, f)
			end
			local p = new("Part", {Name = "Light", Size = Vector3.one * 0.2, CFrame = at, Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false}, f)
			new("PointLight", {Color = Color3.fromRGB(255, 178, 100), Range = l[5], Brightness = 0.45}, p)
		end
		for _, w in d.posts do -- where somebody can shoot out of a window. It looks outside
			local p, o = cf * v(w[1]), cf:VectorToWorldSpace(v(w[2]))
			local b = new("Part", {Name = f.Name, Size = Vector3.new(1, 0.2, 1), CFrame = CFrame.lookAt(p, p + o), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false}, posts)
			b:SetAttribute("Floor", w[3])
		end
		if k == "Sign" then
			for _, side in {1, -1} do
				local b = new("Part", {Name = "Board", Size = Vector3.new(7, 1.9, 0.05), CFrame = cf * CFrame.new(1.2, 6.4, side == 1 and 0.53 or 0.17) * CFrame.Angles(0, side == 1 and math.pi or 0, 0), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false}, f)
				local g = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 1}, b)
				new("TextLabel", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = where:upper(), TextScaled = true, FontFace = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold), TextColor3 = Color3.fromRGB(44, 34, 26)}, g)
			end
		end
		if i % 10 == 0 then say(where .. " places " .. i .. " of " .. #D.places) end
		rest()
	end
	-- wild trees that stand in a house
	local gone = 0
	for _, land in workspace.World:GetChildren() do
		for _, p in land:GetChildren() do
			for _, s in spots do
				local o = s[1]:PointToObjectSpace(p.Position)
				if math.abs(o.X) < s[2] + 7 and math.abs(o.Z) < s[3] + 7 then p:Destroy() gone += 1 break end
			end
			local x, z = p.Position.X - AT.X, p.Position.Z - AT.Z
			if p.Parent and math.abs(x) < 330 and math.abs(z) < 330 then for _, s in D.streets do if x > s[1] - 5 and x < s[2] + 5 and z > s[3] - 5 and z < s[4] + 5 then p:Destroy() gone += 1 break end end end
		end
		rest()
	end
	-- the flag on the square: theirs is up, yours waits at the bottom
	local pole = AT + Vector3.new(D.flag[1], 0, D.flag[2])
	pole = Vector3.new(pole.X, floor(pole, D.places[1][3]), pole.Z)
	local flag = new("Folder", {Name = "Flag"}, town)
	new("Part", {Name = "Pole", Shape = Enum.PartType.Cylinder, Size = Vector3.new(30, 0.5, 0.5), CFrame = CFrame.new(pole + Vector3.new(0, 14, 0)) * CFrame.Angles(0, 0, math.pi / 2), Color = Color3.fromRGB(96, 92, 84), Material = M.Metal, Anchored = true}, flag)
	new("Part", {Name = "Foot", Size = Vector3.new(3, 1.4, 3), CFrame = CFrame.new(pole + Vector3.new(0, 0.3, 0)), Color = Color3.fromRGB(106, 109, 112), Material = M.Limestone, Anchored = true}, flag)
	for _, c in {{"Enemy", 25.5, {104, 34, 34}, {30, 26, 26}}, {"Yours", 5, {44, 72, 104}, {196, 192, 178}}} do
		local at = CFrame.new(pole + Vector3.new(3.6, c[2], 0))
		local cloth = new("Part", {Name = c[1], Size = Vector3.new(6.6, 4, 0.12), CFrame = at, Color = Color3.fromRGB(table.unpack(c[3])), Material = M.Fabric, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = c[1] == "Yours" and 1 or 0}, flag)
		new("Part", {Name = c[1], Size = Vector3.new(6.6, 1, 0.16), CFrame = at, Color = Color3.fromRGB(table.unpack(c[4])), Material = M.Fabric, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = cloth.Transparency}, flag)
	end
	local start = AT + Vector3.new(D.start[1], 0, D.start[2])
	start = Vector3.new(start.X, floor(start, D.places[1][3]) + 0.1, start.Z)
	new("Part", {Name = "PlayerStart", Size = Vector3.new(4, 0.1, 2), CFrame = CFrame.lookAt(start, start + Vector3.new(D.look[1], 0, D.look[2])), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false}, town)
	town.Parent = workspace
	table.insert(run, where .. ": " .. #D.places .. " places, " .. parts .. " meshes, " .. boxes .. " boxes, moved up to " .. math.floor(off * 100) / 100 .. ", trees gone " .. gone)
	end
	for where, D in NEW.towns do if not only or table.find(only, where) then one(where, D) end end
	-- the log road over the front line, so the truck can reach the north
	if not only or table.find(only, "road") then
		local o = workspace:FindFirstChild("LogRoad") if o then o:Destroy() end
		local f = new("Folder", {Name = "LogRoad"}, workspace)
		for i, q in NEW.road do
			local a, b = NEW.road[math.max(i - 1, 1)], NEW.road[math.min(i + 1, #NEW.road)]
			local here = Vector3.new(400 + q[1], q[2], q[3])
			local cf = CFrame.lookAt(here, here + Vector3.new(0, a[2] - b[2], a[3] - b[3]))
			for _, p in piece.LogRoad do local c = p[1]:Clone() c.CFrame = cf * p[2] c.Parent = f end
			for _, s in KINDS.LogRoad.solids do new("Part", {Name = s[1], Size = v(s[2]), CFrame = cf * CFrame.new(v(s[3])), Anchored = true, Transparency = 1, CastShadow = false, CanTouch = false, Material = M.Wood}, f) end
		end
	end
	say("done. " .. table.concat(run, " | ") .. " | wrong: " .. table.concat(bad, "; "):sub(1, 400))
end
task.spawn(function()
	local undo = pcall(function() history:SetEnabled(false) end)
	local ok, e = pcall(build)
	if undo then history:ResetWaypoints() history:SetEnabled(true) end
	if not ok then say("ERROR " .. tostring(e)) end
end)
return "started"
