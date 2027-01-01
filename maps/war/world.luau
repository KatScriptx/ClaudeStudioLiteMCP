-- Builds the big island. what: "land" (from strip a to b) or "things" (trees and rocks). Progress is in Workspace.Terrain's attribute World
local get, base, what, from, to = ...
assert(game.Name == "Nations of Warfare", game.Name)
local D = loadstring(get(base .. "WorldData.luau"))()
local AT = Vector3.new(400, 0, 0) -- the middle of the trench
local T = workspace.Terrain
local N, HALF, SEA = D.size, D.size * 2, D.sea
local run = {} _G.WorldRun = run -- a newer run stops this one
local function say(s) T:SetAttribute("World", s) end
local byte = string.byte
local function lines(s) local t = {} for l in s:gmatch("[^\n]+") do table.insert(t, l) end return t end
local function land(file, started)
	local L = lines(get(base .. "world/land" .. file .. ".txt"))
	local cols = #L / 3
	local H, M, W = {}, {}, {}
	local function column(i)
		local a, h, last, k = L[i * 3 + 1], table.create(N), 0, 1
		for j = 1, N do
			local c = byte(a, k) - 33
			if c == 92 then last = (byte(a, k + 1) - 33) * 90 + byte(a, k + 2) - 33 - 4000 k += 3 else last += c - 45 k += 1 end
			h[j] = last / 10
		end
		local b, m, j = L[i * 3 + 2], table.create(N), 1
		for q = 1, #b, 2 do local v, n = byte(b, q) - 32, byte(b, q + 1) - 33 for _ = 1, n do m[j] = v j += 1 end end
		local c, w = L[i * 3 + 3], table.create(N)
		j = 1
		for q = 1, #c, 3 do local v, n = ((byte(c, q) - 33) * 90 + byte(c, q + 1) - 33 - 4000) / 2, byte(c, q + 2) - 33 for _ = 1, n do w[j] = v j += 1 end end
		H[i], M[i], W[i] = h, m, w
	end
	local mats = {} for i, n in D.mats do mats[i] = Enum.Material[n] end
	local AIR, floor, ceil, clamp = Enum.Material.Air, math.floor, math.ceil, math.clamp
	local clock = os.clock()
	for i = 0, cols - 1 do column(i) if os.clock() - clock > 0.02 then task.wait() clock = os.clock() end end
	for cx = 0, cols - 1, 32 do
		local nx = math.min(32, cols - cx)
		for cz = 0, N - 1, 160 do -- few big writes: every write costs more when there is more land
			local nz = math.min(160, N - cz)
			local lo, hi = math.huge, -math.huge
			for x = cx, cx + nx - 1 do local h, w = H[x], W[x] for z = cz + 1, cz + nz do local v = h[z] if v < lo then lo = v end if v > hi then hi = v end if w[z] > hi then hi = w[z] end end end
			if lo > -900 and hi <= SEA and lo < SEA - 58 and hi <= SEA then hi = SEA end
			-- a shell: some ground under the surface, the rest stays empty
			local y0, y1 = floor((lo - 9) / 4), ceil((hi + 0.5) / 4)
			local ny = y1 - y0
			local S, O, Q = table.create(nx), table.create(nx), table.create(nx)
			for x = 1, nx do
				local h, m, w = H[cx + x - 1], M[cx + x - 1], W[cx + x - 1]
				local sx, ox, qx = table.create(ny), table.create(ny), table.create(ny)
				for y = 1, ny do
					local b = (y0 + y - 1) * 4 + 2 -- Roblox draws the surface half a cell higher than it is filled
					local sy, oy, qy = table.create(nz), table.create(nz), table.create(nz)
					for z = 1, nz do
						local top = h[cz + z]
						local o = clamp((top - b) / 4, 0, 1)
						if o > 0.004 then sy[z], oy[z] = mats[m[cz + z]], o else sy[z], oy[z] = AIR, 0 end
						local l = w[cz + z]
						qy[z] = (l > top and o < 1) and clamp((l - b) / 4, 0, 1) or 0
					end
					sx[y], ox[y], qx[y] = sy, oy, qy
				end
				S[x], O[x], Q[x] = sx, ox, qx
			end
			local a = Vector3.new(AT.X - HALF + (file * 192 + cx) * 4, y0 * 4, AT.Z - HALF + cz * 4)
			T:WriteVoxelChannels(Region3.new(a, a + Vector3.new(nx * 4, ny * 4, nz * 4)), 4, {SolidMaterial = S, SolidOccupancy = O, LiquidOccupancy = Q})
			if os.clock() - clock > 0.02 then task.wait() clock = os.clock() end
		end
		if _G.WorldRun ~= run then return end
		say(string.format("land %d, %d of %d columns, %.0f s", file, cx + nx, cols, os.clock() - started))
	end
end
local function sea()
	local W = Enum.Material.Water
	for _, b in {{0, -4000, 10000, 2000}, {0, 4000, 10000, 2000}, {-4000, 0, 2000, 6000}, {4000, 0, 2000, 6000}} do
		for x = b[1] - b[3] / 2 + 500, b[1] + b[3] / 2 - 1, 1000 do for z = b[2] - b[4] / 2 + 500, b[2] + b[4] / 2 - 1, 1000 do
			T:FillBlock(CFrame.new(AT + Vector3.new(x, SEA - 8, z)), Vector3.new(1000, 16, 1000), W)
			task.wait()
		end end
	end
	local old = workspace:FindFirstChild("SeaFloor") if old then old:Destroy() end
	local f = Instance.new("Folder") f.Name = "SeaFloor" f.Parent = workspace
	for x = -4, 4 do for z = -4, 4 do if math.abs(x) > 2 or math.abs(z) > 2 then
		local p = Instance.new("Part") p.Name = "Floor" p.Size = Vector3.new(1200, 8, 1200) p.Position = AT + Vector3.new(x * 1200, SEA - 70, z * 1200) p.Color = Color3.fromRGB(34, 46, 56) p.Material = Enum.Material.Sand p.Anchored = true p.CastShadow = false p.CanTouch = false p.Parent = f
	end end end
	T.WaterColor, T.WaterReflectance, T.WaterTransparency, T.WaterWaveSize, T.WaterWaveSpeed = Color3.fromRGB(44, 74, 86), 0.5, 0.35, 0.3, 12
	T:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(128, 112, 96))
	T:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(92, 108, 66))
	T:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(84, 104, 60))
	T:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(112, 94, 74))
	local c = T:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
	c.Cover, c.Density, c.Color, c.Enabled = 0.92, 0.75, Color3.fromRGB(150, 156, 164), true
	c.Parent = T
	say("sea done")
end
local function things()
	local K = loadstring(get(base .. "TreeData.luau"))()
	local old = workspace:FindFirstChild("World") if old then old:Destroy() end
	local world = Instance.new("Folder") world.Name = "World" world.Parent = workspace
	local LOOK = {trunk = {112, 104, 94}, pine = {96, 118, 92}, pineL = {110, 134, 98}, oak = {128, 148, 92}, oakD = {112, 132, 82}, birch = {160, 168, 104}, white = {214, 210, 200}, dead = {88, 84, 80}, rock = {138, 138, 136}}
	local MAT = {trunk = "Wood", white = "Wood", dead = "Wood", rock = "Slate"}
	local parts = {}
	for _, p in game:GetObjects("rbxassetid://" .. from)[1]:GetDescendants() do
		local d = p:IsA("MeshPart") and K[p.Name]
		if d then
			local kind, part = p.Name:match("^(%w+)_(%a+)_")
			local name = kind:match("^%a+%d?")
			if kind:sub(1, 5) == "birch" then name = "birch" end
			p:ClearAllChildren()
			p.Name = part
			p.Anchored, p.CanTouch = true, false
			p.Color, p.Material = Color3.fromRGB(table.unpack(LOOK[part])), Enum.Material[MAT[part] or "Grass"]
			local solid = part == "rock" or (kind == name and (part == "trunk" or part == "white" or part == "dead"))
			p.CanCollide, p.CanQuery = solid, solid
			p.CastShadow = not (kind ~= name)
			if part == "rock" then p.CollisionFidelity = Enum.CollisionFidelity.Hull end
			parts[name] = parts[name] or {}
			table.insert(parts[name], {p, Vector3.new(d[1], d[2], d[3]), Vector3.new(d[4], d[5], d[6])})
		end
	end
	local folders, n, clock, count = {}, 0, os.clock(), 0
	for _, l in lines(get(base .. "world/things.txt")) do
		local k, x, y, z, s, yaw = l:match("(%S+) (%S+) (%S+) (%S+) (%S+) (%S+)")
		x, y, z, s = tonumber(x), tonumber(y), tonumber(z), tonumber(s)
		local key = math.floor(x / 500) .. "," .. math.floor(z / 500)
		local f = folders[key]
		if not f then f = Instance.new("Folder") f.Name = "Land " .. key f.Parent = world folders[key] = f end
		local at = CFrame.new(AT + Vector3.new(x, y - 0.25, z)) * CFrame.Angles(0, math.rad(tonumber(yaw)), 0)
		for _, t in parts[k] do
			local c = t[1]:Clone()
			c.Size = t[3] * s
			c.CFrame = at * CFrame.new(t[2] * s)
			c.Parent = f
			n += 1
		end
		count += 1
		if os.clock() - clock > 0.02 then task.wait() clock = os.clock() if count % 50 == 0 then say("things " .. count) end end
	end
	say("things done: " .. count .. " with " .. n .. " parts")
end
task.spawn(function()
	local ok, e = pcall(function()
		if what == "things" then things() return end
		if what == "sea" then sea() return end
		local t = os.clock()
		if what == "land" and from == 0 then T:Clear() end
		for f = from, to do if _G.WorldRun ~= run then return end land(f, t) task.wait(0.3) end
		say(string.format("land done %d-%d in %.0f s", from, to, os.clock() - t))
	end)
	if not ok then say("ERROR " .. tostring(e)) end
end)
return "started"
