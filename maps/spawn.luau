-- A test copy of the lobby in a fuller stud style. Everything is in Workspace/SpawnTest, 500 studs to the side. The real map isn't touched
local old = workspace:FindFirstChild("SpawnTest")
if old then old:Destroy() end
local root = Instance.new("Folder")
root.Name = "SpawnTest"
local O = CFrame.new(500, 0, 0)
local rng = Random.new(7)
local function rgb(...) return Color3.fromRGB(...) end
local C = {
	slate = rgb(112, 119, 136), slateL = rgb(138, 146, 163), slateD = rgb(86, 92, 110), slateX = rgb(62, 66, 82),
	grass = rgb(122, 198, 50), grassL = rgb(152, 218, 66), grassD = rgb(92, 168, 46), moss = rgb(74, 140, 44),
	path = rgb(214, 190, 142), pathD = rgb(188, 160, 112), pathL = rgb(228, 208, 166), sand = rgb(222, 190, 136), sandD = rgb(206, 170, 116),
	wood = rgb(134, 82, 48), woodL = rgb(190, 130, 72), woodD = rgb(88, 52, 36),
	pink = rgb(240, 138, 184), pinkL = rgb(252, 180, 212), pinkD = rgb(212, 100, 154),
	leaf = rgb(84, 172, 58), leafL = rgb(126, 206, 74), leafD = rgb(56, 132, 52),
	water = rgb(62, 164, 236), waterL = rgb(140, 212, 250), foam = rgb(236, 248, 255),
	cream = rgb(250, 240, 216), red = rgb(222, 66, 58), teal = rgb(38, 170, 160), gold = rgb(250, 194, 52), glow = rgb(255, 214, 96), iron = rgb(58, 60, 74), orange = rgb(250, 140, 44),
}
local into
local function group(name) into = Instance.new("Folder") into.Name = name into.Parent = root return into end
local FACES = {"TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface"}
-- cf is in the lobby's own coordinates. small: only looks, no collision or shadow
local function part(size, cf, color, small, plain)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = O * cf
	p.Color = color
	p.Material = Enum.Material.Plastic
	if not plain then for _, f in FACES do p[f] = Enum.SurfaceType.Studs end end
	if small then p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false end
	p.Parent = into
	return p
end
local function box(x, y, z, sx, sy, sz, color, small, plain) return part(Vector3.new(sx, sy, sz), CFrame.new(x, y, z), color, small, plain) end
local function pick(t) return t[rng:NextInteger(1, #t)] end
local function even(a, b) return rng:NextInteger(a / 2, b / 2) * 2 end
local rad = math.rad

-- Lantern: a glow inside a cage, never a bare cube
local function lantern(cf, light)
	part(Vector3.new(1.7, 2, 1.7), cf, C.glow, true, true).Material = Enum.Material.Neon
	part(Vector3.new(3, 0.6, 3), cf * CFrame.new(0, 1.3, 0), C.iron, true, true)
	part(Vector3.new(1.8, 0.5, 1.8), cf * CFrame.new(0, 1.8, 0), C.iron, true, true)
	part(Vector3.new(2.6, 0.5, 2.6), cf * CFrame.new(0, -1.2, 0), C.iron, true, true)
	for _, s in {{1, 1}, {1, -1}, {-1, 1}, {-1, -1}} do part(Vector3.new(0.4, 2.2, 0.4), cf * CFrame.new(s[1], 0, s[2]), C.iron, true, true) end
	if light then
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = C.glow, 18, 1.2
		l.Parent = into:GetChildren()[#into:GetChildren()]
	end
end
local function lampPost(x, z, turn)
	local cf = CFrame.new(x, 20, z) * CFrame.Angles(0, rad(turn), 0)
	part(Vector3.new(4, 2, 4), cf * CFrame.new(0, 1, 0), C.slateD)
	part(Vector3.new(3, 1, 3), cf * CFrame.new(0, 2.5, 0), C.slate)
	part(Vector3.new(1.4, 12, 1.4), cf * CFrame.new(0, 9, 0), C.woodD)
	part(Vector3.new(6, 1.2, 1.2), cf * CFrame.new(1.8, 14, 0), C.wood, true)
	part(Vector3.new(3.4, 1, 1), cf * CFrame.new(1.5, 12.6, 0) * CFrame.Angles(0, 0, rad(40)), C.wood, true)
	lantern(cf * CFrame.new(4, 11.2, 0), true)
end
-- cf: where the vine starts, its front looks along +Z
local function vine(cf, length)
	local x = 0
	for i = 0, length - 1 do
		x += rng:NextNumber(-0.7, 0.7)
		part(Vector3.new(even(2, 4), 3, 1), cf * CFrame.new(x, -i * 2.4 - 1, 0.5) * CFrame.Angles(0, 0, rad((i % 2 * 2 - 1) * rng:NextInteger(12, 32))), pick({C.leaf, C.grass, C.leafD}), true)
	end
end
local PINK, GREEN = {C.pinkD, C.pink, C.pinkL}, {C.leafD, C.leaf, C.leafL}
local function tree(x, y, z, k, tones)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, rad(rng:NextInteger(0, 3) * 90 + rng:NextInteger(-12, 12)), 0)
	local function b(px, py, pz, sx, sy, sz, color, tilt, small) part(Vector3.new(sx, sy, sz) * k, cf * CFrame.new(Vector3.new(px, py, pz) * k) * (tilt or CFrame.identity), color, small) end
	b(0, 2.5, 0, 5, 5, 5, C.woodD)
	b(0.3, 8, 0, 3.6, 8, 3.6, C.wood)
	b(0.8, 14, 0.2, 2.8, 6, 2.8, C.wood)
	for _, s in {-1, 1} do b(3.2 * s, 1, 1.2 * s, 4, 2, 2, C.woodD, CFrame.Angles(0, rad(20), 0), true) end
	b(-3.2, 13, 0, 1.8, 8, 1.8, C.wood, CFrame.Angles(0, 0, rad(42)), true)
	b(4, 14.5, 0.6, 1.8, 8, 1.8, C.wood, CFrame.Angles(0, 0, rad(-42)), true)
	for i, c in {{-6.5, 16, 0, 11, 10}, {7, 18, 1, 11, 11}, {0, 17.5, 6, 12, 9}, {1, 18.5, -6, 11, 9}, {0.5, 22.5, 0, 14, 13}} do
		b(c[1], c[2], c[3], c[4] * 0.86, 2, c[5] * 0.86, tones[1], nil, true)
		b(c[1], c[2] + 2.4, c[3], c[4], 3, c[5], tones[2], nil, i < 5)
		b(c[1] - 0.6, c[2] + 4.8, c[3] + 0.4, c[4] * 0.72, 2, c[5] * 0.74, tones[3], nil, true)
	end
end

-- Cliffs. f looks away from the lobby: x runs along the wall, d is how far out
local function cliff(f, length, low, high, trees)
	local at = -length / 2
	local n = 0
	while at < length / 2 - 0.5 do
		n += 1
		local w = math.min(even(14, 24), length / 2 - at)
		if length / 2 - at - w < 8 then w = length / 2 - at end
		local u, d, top = at + w / 2, rng:NextInteger(0, 2) * 2, 0
		local layers = rng:NextNumber() < 0.6 and 3 or 2
		for i = 1, layers do
			local h = i == 1 and even(low, low + 12) or even(10, high)
			local y0 = top
			top = (i == 1 and 20 or top) + h
			local deep = 14 + (i == layers and 6 or 0)
			part(Vector3.new(w, top - y0, deep), f * CFrame.new(u, (top + y0) / 2, -(d + deep / 2)), i == 1 and pick({C.slate, C.slate, C.slateD}) or pick({C.slate, C.slateL}))
			-- a darker foot, and panels that stick out a little
			if i == 1 then part(Vector3.new(w + 0.4, 4, 2), f * CFrame.new(u, 22, -d), C.slateX, true) end
			for _ = 1, w > 15 and 2 or 1 do
				local pw, ph = even(4, 8), even(4, 8)
				local room = math.max(0, w / 2 - pw / 2 - 1)
				local py = rng:NextNumber((i == 1 and 26 or y0 + 3) + ph / 2, math.max((i == 1 and 26 or y0 + 3) + ph / 2, top - 3 - ph / 2))
				part(Vector3.new(pw, ph, 2), f * CFrame.new(u + rng:NextNumber(-room, room), py, -(d + 0.1)), pick({C.slateL, C.slateD, C.slate}), true)
			end
			-- grass on every step, hanging over the edge
			part(Vector3.new(w + 1, 2, deep + 2), f * CFrame.new(u, top + 1, -(d + deep / 2 - 0.5)), i == layers and C.grass or pick({C.grass, C.grassD}))
			local x = u - w / 2 + 1.5
			while x < u + w / 2 - 1 do
				local drip = pick({2, 2, 3, 4, 6})
				if rng:NextNumber() < 0.62 then part(Vector3.new(3, drip, 1.4), f * CFrame.new(x, top - drip / 2 + 0.2, -(d - 0.9)), pick({C.grass, C.grassD}), true) end
				x += 4
			end
			top += 2
			if i < layers then
				if rng:NextNumber() < 0.45 then vine(f * CFrame.new(u + rng:NextNumber(-w / 3, w / 3), top - 1, -(d - 1)), rng:NextInteger(4, i == 1 and 8 or 5)) end
				if rng:NextNumber() < 0.5 then part(Vector3.new(even(4, 6), 4, 4), f * CFrame.new(u + rng:NextNumber(-w / 4, w / 4), top + 2, -(d + 4)), pick({C.leaf, C.leafD, C.pink}), true) end
				d += even(6, 8)
			elseif trees and n % 2 == 0 then
				local p = (f * CFrame.new(u, top, -(d + 9))).Position
				tree(p.X, p.Y - 0.5, p.Z, rng:NextNumber(0.95, 1.35), n % 4 == 0 and PINK or GREEN)
			end
		end
		at += w
	end
end
local function facing(x, z, outX, outZ) return CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(x + outX, 0, z + outZ)) end

-- Ground
group("Ground")
box(0, 10, -60, 264, 20, 250, C.grass)
box(0, 10, 105, 130, 20, 80, C.grass)
for _ = 1, 46 do
	local x, z = rng:NextNumber(-98, 98), rng:NextNumber(-52, 34)
	box(x, 20.05, z, even(8, 18), 0.2 + rng:NextNumber(0, 0.06), even(6, 14), pick({C.grassL, C.grassD, C.grassL}), true)
end
for _ = 1, 10 do box(rng:NextNumber(-45, 45), 20.05, rng:NextNumber(48, 135), even(8, 18), 0.2 + rng:NextNumber(0, 0.06), even(6, 14), pick({C.grassL, C.grassD}), true) end
box(0, 20.1, -112, 218, 0.4, 104, C.sand)
for _ = 1, 26 do box(rng:NextNumber(-98, 98), 20.3, rng:NextNumber(-156, -68), even(8, 16), 0.2 + rng:NextNumber(0, 0.06), even(6, 12), pick({C.sandD, C.path}), true) end

-- Stone path: spawn to the gate, and one to each stall
group("Path")
local function row(along, z0, z1, across, half)
	local at = z0
	while at < z1 do
		local len, x = even(4, 8), -half + rng:NextNumber(-1.5, 1.5)
		while x < half do
			local w = even(6, 10)
			local s = Vector3.new(w - 0.5, 0.7, len - 0.5)
			local p = along == "z" and CFrame.new(across + x + w / 2, 20.25, at + len / 2) or CFrame.new(at + len / 2, 20.25, across + x + w / 2)
			part(along == "z" and s or Vector3.new(s.Z, s.Y, s.X), p, pick({C.path, C.path, C.pathD, C.pathL}))
			x += w
		end
		at += len
	end
end
row("z", -26, 62, 0, 9)
row("x", 12, 74, -15, 5)
row("x", -74, -12, -15, 5)
-- Spawn plaza (only a look, not a real spawn)
for i, r in {{36, 20}, {20, 36}, {29, 29}} do box(0, 20.35 + i * 0.02, -44, r[1], 0.9, r[2], C.slateL) end
for i, r in {{28, 14}, {14, 28}, {22, 22}} do box(0, 20.55 + i * 0.02, -44, r[1], 0.9, r[2], C.pathL) end
part(Vector3.new(13, 0.9, 13), CFrame.new(0, 20.75, -44) * CFrame.Angles(0, rad(45), 0), C.teal)
part(Vector3.new(9, 0.9, 9), CFrame.new(0, 20.95, -44) * CFrame.Angles(0, rad(45), 0), C.gold)

group("Cliffs")
cliff(facing(-110, -65, -1, 0), 214, 20, 18, true)
cliff(facing(110, -65, 1, 0), 214, 20, 18, true)
cliff(facing(0, -170, 0, -1), 224, 22, 20, true)
cliff(facing(-84, 42, 0, 1), 52, 24, 16, true)
cliff(facing(84, 42, 0, 1), 52, 24, 16, true)
cliff(facing(-57, 98, -1, 0), 90, 16, 14, true)
cliff(facing(57, 98, 1, 0), 90, 16, 14, true)
-- fill the corners, so you can't look through
for _, r in {{-120, -180, 30, 72}, {120, -180, 30, 66}, {-119, 47, 24, 60}, {120, 46, 24, 66}, {-66, 54, 18, 52}, {66, 54, 18, 56}} do
	local x, z, w, h = r[1], r[2], r[3], r[4]
	box(x, h / 2, z, w, h, w, C.slate) box(x, h + 1, z, w + 2, 2, w + 2, C.grass)
	for _, f in {facing(x - w / 2 + 0.2, z, -1, 0), facing(x + w / 2 - 0.2, z, 1, 0), facing(x, z - w / 2 + 0.2, 0, -1), facing(x, z + w / 2 - 0.2, 0, 1)} do
		for _ = 1, 2 do part(Vector3.new(even(4, 8), even(4, 8), 2), f * CFrame.new(rng:NextNumber(-w / 4, w / 4), rng:NextNumber(30, h - 8), 0), pick({C.slateL, C.slateD}), true) end
		for i = -2, 2 do part(Vector3.new(3, pick({2, 4, 6}), 1.4), f * CFrame.new(i * w / 5.2, h - 1.5, -0.6), pick({C.grass, C.grassD}), true) end
	end
end
-- far rocks: a few steps each, so there is something behind everything
for _, r in {{-168, -120, 92}, {-174, -30, 78}, {172, -100, 100}, {176, 0, 82}, {-70, -234, 96}, {40, -240, 112}, {124, -230, 86}, {-134, 110, 80}, {136, 116, 92}} do
	local x, z, h = r[1], r[2], r[3]
	local w = even(30, 40)
	for i, b in {{0, 0, 1, 1}, {0.55, 0.25, 0.7, 0.72}, {-0.5, 0.35, 0.75, 0.56}, {-0.1, -0.55, 0.8, 0.64}, {0.1, 0.1, 0.55, 1.22}} do
		local bw, bh = w * b[3], h * b[4]
		local bx, bz = x + w * b[1], z + w * b[2]
		box(bx, bh / 2, bz, bw, bh, bw, i % 2 == 0 and C.slateL or C.slate)
		box(bx, bh + 1, bz, bw + 2, 2.4, bw + 2, i % 2 == 0 and C.grassD or C.grass)
		box(bx, bh * 0.62, bz, bw + 1.2, 5, bw + 1.2, C.slateD, true)
	end
end

-- Waterfall and pool in the corner by the gate
group("Waterfall")
do
	local x, z = 106, 22
	box(x + 3, 38, z, 10, 40, 24, C.slateD)
	box(x + 2, 59, z - 11, 12, 6, 5, C.slateL) box(x + 2, 59, z + 11, 12, 6, 5, C.slateL)
	box(x + 2, 58.5, z, 10, 1, 17, C.waterL, true, true)
	for i = -2, 2 do
		box(x - 2.6 - i % 2 * 0.5, 39, z + i * 3.4, 1.6, 39, 3.4, i % 2 == 0 and C.water or C.waterL, true, true)
		box(x - 4, 21.6 + i % 2, z + i * 3.4, 3.4, 2.4, 3, C.foam, true, true)
	end
	box(x - 10, 20.3, z, 22, 0.8, 26, C.water, true, true)
	for _, s in {{-10, -14, 26, 4}, {-10, 14, 26, 4}, {-22, 0, 4, 32}} do
		box(x + s[1], 21, z + s[2], s[3], 2.4, s[4], C.slate)
		box(x + s[1], 22.5, z + s[2], s[3] - 0.6, 0.8, s[4] - 0.6, C.grass, true)
	end
	for _, s in {{-23, -14, 6}, {-23, 14, 5}, {-6, -14, 5}} do box(x + s[1], 22.5, z + s[2], s[3], 6, s[3], C.slateL) box(x + s[1], 26, z + s[2], s[3] + 0.6, 1.2, s[3] + 0.6, C.grass, true) end
	for _, s in {{-13, -5}, {-16, 6}, {-9, 8}} do part(Vector3.new(3.4, 0.4, 3.4), CFrame.new(x + s[1], 20.9, z + s[2]) * CFrame.Angles(0, rad(30 * s[1]), 0), C.leaf, true) end
	box(x - 13.4, 21.5, z - 5, 1.2, 1.2, 1.2, C.pinkL, true)
	vine(CFrame.new(x - 3, 58, z - 11) * CFrame.Angles(0, rad(-90), 0), 7)
	vine(CFrame.new(x - 3, 58, z + 11) * CFrame.Angles(0, rad(-90), 0), 9)
end

-- Market stalls, where the two shops are now. Local +Z is the front
local function stall(name, x, turn, a, b, goods, words)
	group(name)
	local cf = CFrame.new(x, 20, -15) * CFrame.Angles(0, rad(turn), 0)
	local function b3(px, py, pz, sx, sy, sz, color, tilt, small, plain) return part(Vector3.new(sx, sy, sz), cf * CFrame.new(px, py, pz) * (tilt or CFrame.identity), color, small, plain) end
	b3(0, 0.6, -1, 30, 1.2, 20, C.slate)
	b3(0, 1.3, -1, 28, 0.6, 18, C.woodL)
	for _, s in {{-12, 6}, {12, 6}, {-12, -8}, {12, -8}} do
		b3(s[1], 2.4, s[2], 4, 3, 4, C.slateD)
		b3(s[1], 10, s[2], 2, 16, 2, C.woodD)
	end
	for i = 0, 4 do b3(0, 3.4 + i * 3, -8.6, 23, 2.8, 1, i % 2 == 0 and C.wood or C.woodL) end
	b3(0, 17, 6, 28, 1.6, 1.8, C.wood) b3(0, 20.4, -8, 28, 1.6, 1.8, C.wood)
	for _, s in {-12, 12} do b3(s, 18.6, -1, 1.6, 1.6, 17, C.wood, CFrame.Angles(rad(13), 0, 0)) end
	-- striped roof with a scalloped front
	for i = 0, 7 do
		local px, tone = -14 + i * 4, i % 2 == 0 and a or b
		b3(px, 20.4, -0.6, 4, 1.2, 22, tone, CFrame.Angles(rad(13), 0, 0))
		b3(px, 16.6, 10.6, 4, 3, 1, tone, nil, true)
		b3(px, 14.7, 10.6, 2.4, 1.2, 1, tone, nil, true)
	end
	b3(0, 23.4, -11, 33, 1.6, 2, C.woodD)
	-- counter with goods
	b3(0, 3.6, 4, 20, 4, 4, C.wood) b3(0, 6, 4.2, 22, 0.8, 5.4, C.woodL)
	for i = -2, 2 do b3(i * 4, 3.6, 6.2, 0.8, 4, 0.6, C.woodD, nil, true) end
	for i = 0, 2 do
		local px = -8 + i * 8
		b3(px, 1.9, 10.5, 6.4, 3, 4.6, C.woodL, CFrame.Angles(rad(-8), 0, 0)) b3(px, 3.6, 10.5, 7, 0.7, 5.2, C.wood, CFrame.Angles(rad(-8), 0, 0))
		for j = 0, 5 do b3(px - 2 + j % 3 * 2, 4.4 + rng:NextNumber(0, 0.5), 9.6 + math.floor(j / 3) * 1.9, 1.7, 1.7, 1.7, goods[(i + j) % #goods + 1], CFrame.Angles(rad(rng:NextInteger(-20, 20)), rad(rng:NextInteger(0, 80)), 0), true) end
		b3(px, 13.6, 5.6, 0.3, 4, 0.3, C.woodD, nil, true, true)
		b3(px, 11.2, 5.6, 2, 2.4, 2, goods[i % #goods + 1], CFrame.Angles(0, rad(45), 0), true)
	end
	lantern(cf * CFrame.new(-12, 12.6, 8.6), true) lantern(cf * CFrame.new(12, 12.6, 8.6), true)
	-- sign
	for _, s in {-6, 6} do b3(s, 24.5, 4, 1.2, 7, 1.2, C.woodD, nil, true) end
	b3(0, 28, 4, 20, 6.6, 1.4, C.woodD)
	local board = b3(0, 28, 4.6, 18, 5, 1, C.cream, nil, false, true)
	local gui = Instance.new("SurfaceGui") gui.Face = Enum.NormalId.Back gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud gui.PixelsPerStud = 30 gui.LightInfluence = 1 gui.Parent = board
	local label = Instance.new("TextLabel") label.Size = UDim2.fromScale(1, 1) label.BackgroundTransparency = 1 label.Font = Enum.Font.FredokaOne label.TextScaled = true label.Text = words label.TextColor3 = C.woodD label.Parent = gui
	b3(0, 31.7, 4, 21, 1, 2.4, C.grass, nil, true)
	for _, s in {-15.5, 15.5} do b3(s, 2.4, 9, 3.6, 2.4, 3.6, C.slateD) b3(s, 4.6, 9, 4.4, 2.4, 4.4, C.leaf, nil, true) b3(s, 6.6, 9, 2.6, 1.8, 2.6, pick({C.pink, C.orange}), CFrame.Angles(0, rad(45), 0), true) end
	vine(cf * CFrame.new(-14, 21, 8.8), 3)
end
stall("SellStall", -90, 90, C.red, C.cream, {C.gold, C.orange, C.gold}, "SELL")
stall("TrapShopStall", 90, -90, C.teal, C.cream, {C.iron, C.red, C.slateL}, "TRAPS")

-- Gate to the grass lane
group("Gate")
for _, s in {-1, 1} do
	local x = s * 52
	box(x, 22, 42, 18, 4, 18, C.slateX) box(x, 25, 42, 16, 2, 16, C.slateD)
	box(x, 40, 42, 12, 28, 12, C.slate)
	for _, y in {31, 38, 45} do box(x + rng:NextNumber(-2, 2), y, 35.9, 5, 4, 1.2, C.slateL, true) end
	for _, c in {{-1, -1}, {1, -1}, {-1, 1}, {1, 1}} do box(x + c[1] * 5.6, 40, 42 + c[2] * 5.6, 2.4, 28, 2.4, C.slateD) end
	box(x, 55, 42, 16, 2.4, 16, C.slateD) box(x, 57.4, 42, 18, 2.4, 18, C.wood)
	for i = 0, 3 do box(x, 59.6 + i * 2.2, 42, 20 - i * 5, 2.2, 20 - i * 5, i % 2 == 0 and C.grass or C.grassD) end
	part(Vector3.new(1, 1, 5), CFrame.new(x - s * 1, 44, 34), C.woodD, true)
	lantern(CFrame.new(x - s * 1, 41, 32.4), true)
	vine(CFrame.new(x + s * 3, 56, 34) * CFrame.Angles(0, rad(180), 0), 7)
end
box(0, 52, 42, 94, 4, 5, C.wood) box(0, 55.4, 42, 98, 2.8, 8, C.woodD) box(0, 57.6, 42, 92, 1.8, 7, C.grass)
box(0, 59.4, 42, 52, 2.2, 5.6, C.grassD)
for _, s in {-1, 1} do
	part(Vector3.new(2.4, 20, 2.4), CFrame.new(s * 38, 45, 42) * CFrame.Angles(0, 0, rad(s * 45)), C.woodL)
	for _, x in {17, 34} do box(s * x, 49.4, 38.6, 0.8, 5, 0.8, C.iron, true, true) end
	vine(CFrame.new(s * 29, 57, 37.6) * CFrame.Angles(0, rad(180), 0), 4)
end
box(0, 44, 38.6, 46, 9.6, 1.6, C.woodD)
local sign = box(0, 44, 38, 43.4, 7.2, 1.4, C.red, false, true)
for _, face in {Enum.NormalId.Front} do
	local gui = Instance.new("SurfaceGui") gui.Face = face gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud gui.PixelsPerStud = 20 gui.LightInfluence = 1 gui.Parent = sign
	local label = Instance.new("TextLabel") label.Size = UDim2.fromScale(1, 1) label.BackgroundTransparency = 1 label.Font = Enum.Font.FredokaOne label.TextScaled = true label.Text = "SAFE ZONE" label.TextColor3 = Color3.new(1, 1, 1) label.Parent = gui
end

-- Trees, lamps, bushes and flowers on the ground
group("Nature")
tree(-94, 20, 20, 1.5, PINK) tree(-66, 20, 27, 1.05, GREEN) tree(60, 20, 26, 1.15, PINK)
tree(-92, 20, -47, 1.1, GREEN) tree(92, 20, -48, 1.2, PINK)
for _, z in {-22, 8, 32} do lampPost(-14, z, 0) lampPost(14, z, 180) end
lampPost(-24, -52, 45) lampPost(24, -52, 135)
for _ = 1, 26 do
	local s = pick({-1, 1})
	local x, z = s * rng:NextNumber(20, 68), pick({rng:NextNumber(-48, -26), rng:NextNumber(-4, 34)})
	if rng:NextNumber() < 0.4 then
		box(x, 21.4, z, 5, 3, 4.4, C.leafD, true) box(x + 0.4, 23.4, z, 3.6, 1.6, 3.2, C.leaf, true)
	else
		for i = 0, 2 do
			local px, pz = x + i * 1.9, z + i % 2 * 1.8
			box(px, 21, pz, 0.6, 2, 0.6, C.leafD, true, true)
			part(Vector3.new(1.7, 0.7, 1.7), CFrame.new(px, 22.2, pz) * CFrame.Angles(0, rad(i * 30), 0), pick({C.pinkL, C.orange, C.cream}), true, true)
			box(px, 22.7, pz, 0.7, 0.5, 0.7, C.gold, true, true)
		end
	end
end

-- The pens as they are now, without anything that does something
local pens = workspace.TrapMap.Pens:Clone()
pens.Name = "Pens"
for _, d in pens:GetDescendants() do
	if d:IsA("LuaSourceContainer") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then d:Destroy()
	else
		for _, t in game:GetService("CollectionService"):GetTags(d) do d:RemoveTag(t) end
		if d:IsA("BasePart") then d.CFrame = O * d.CFrame end
	end
end
pens.Parent = root
root.Parent = workspace
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
workspace.CurrentCamera.CFrame = O * CFrame.lookAt(Vector3.new(60, 110, -235), Vector3.new(0, 20, -20))
error("INFO parts " .. n, 0)
