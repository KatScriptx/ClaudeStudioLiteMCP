-- A test copy of the lobby in a fuller stud style. Everything is in Workspace/SpawnTest, 500 studs to the side. The real map isn't touched
local old = workspace:FindFirstChild("SpawnTest")
local root = Instance.new("Folder")
root.Name = "SpawnTest"
local O = CFrame.new(500, 0, 0)
local rng = Random.new(7)
local function rgb(...) return Color3.fromRGB(...) end
local C = {
	slate = rgb(112, 119, 136), slateL = rgb(138, 146, 163), slateD = rgb(86, 92, 110), slateX = rgb(62, 66, 82),
	grass = rgb(142, 200, 48), grassL = rgb(158, 212, 60), grassD = rgb(112, 174, 44), moss = rgb(74, 140, 44),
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
-- cf: where the vine starts, its front looks along +Z. Thin leaves, each tilted its own way
local function vine(cf, length, k)
	k = k or 1
	local x = 0
	for i = 0, length * 2 - 1 do
		x = math.clamp(x + rng:NextNumber(-0.6, 0.6), -1.5, 1.5)
		local side = i % 2 * 2 - 1
		part(Vector3.new(1.5 * k, 2.1 * k, 0.5), cf * CFrame.new((x + side * 0.7) * k, (-i * 1.25 - 0.6) * k, 0.35 + rng:NextNumber(0, 0.3)) * CFrame.Angles(rad(rng:NextInteger(-18, 6)), 0, rad(side * rng:NextInteger(22, 58))), pick({C.leaf, C.grass, C.grass, C.leafD}), true)
	end
end
-- A plant: leaves that open outward, with blossoms in the middle
local function plant(x, y, z, k, tone)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, rad(rng:NextInteger(0, 90)), 0)
	for i = 0, 5 do
		part(Vector3.new(1.2, 3.4, 0.5) * k, cf * CFrame.Angles(0, rad(i * 60), 0) * CFrame.new(0, 1.3 * k, 0.9 * k) * CFrame.Angles(rad(38), 0, 0), i % 2 == 0 and C.leaf or C.grass, true)
	end
	for i = 0, 3 do part(Vector3.new(1.1, 1.8, 0.6) * k, cf * CFrame.Angles(0, rad(i * 90 + 30), 0) * CFrame.new(0, 2.9 * k, 0.5 * k) * CFrame.Angles(rad(28), 0, 0), i % 2 == 0 and tone or C.gold, true) end
end
-- A panel on a wall: a slab, a smaller slab on it, and sometimes a mossy ledge
local function panel(f, u, y, d, w, h)
	part(Vector3.new(w, h, 1.6), f * CFrame.new(u, y, d + 0.3), pick({C.slateL, C.slateD}), true)
	if w >= 4 and h >= 4 then part(Vector3.new(w - 1.6, h - 1.6, 1), f * CFrame.new(u + 0.3, y - 0.3, d + 1.2), pick({C.slate, C.slateL}), true) end
	if rng:NextNumber() < 0.45 then
		part(Vector3.new(w + 1, 0.8, 2.2), f * CFrame.new(u, y + h / 2 + 0.4, d + 0.7), C.grass, true)
		part(Vector3.new(1.2, 1.4, 0.6), f * CFrame.new(u + w / 4, y + h / 2 - 0.5, d + 1.7), C.grassD, true)
	end
end
local function between(a, b, w, d, color, small)
	return part(Vector3.new(w, d, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis), color, small)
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
			for j = 1, i == 1 and 3 or 1 do
				local pw, ph = math.min(even(4, 8), w - 2), even(4, 6)
				local low1 = (i == 1 and 25 or y0 + 3) + ph / 2
				local high1 = math.max(low1, top - 4 - ph / 2)
				local py = i == 1 and low1 + (high1 - low1) * (j - rng:NextNumber(0.6, 1)) / 2.6 or rng:NextNumber(low1, high1)
				panel(f, u + math.clamp((j - 2) * w / 3 * (i == 1 and 1 or 0) + rng:NextNumber(-1.5, 1.5), -w / 2 + pw / 2 + 0.5, w / 2 - pw / 2 - 0.5), py, -d, pw, ph)
			end
			-- stones and plants where the wall meets the ground
			if i == 1 then
				local a, b = u + rng:NextNumber(-w / 2 + 2, 0), u + rng:NextNumber(0, math.max(0.1, w / 2 - 2))
				part(Vector3.new(4, 3, 3), f * CFrame.new(a, 21.4, -d + 2) * CFrame.Angles(0, rad(rng:NextInteger(-25, 25)), 0), C.slateL, true)
				part(Vector3.new(2.4, 1.8, 2.4), f * CFrame.new(a + 2.6, 20.8, -d + 2.8) * CFrame.Angles(0, rad(30), 0), C.slateD, true)
				if n % 2 == 0 then local p = (f * CFrame.new(b, 0, -d + 2)).Position plant(p.X, 20, p.Z, 1, pick({C.pink, C.orange, C.red})) end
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
				if rng:NextNumber() < 0.45 then vine(f * CFrame.new(u + rng:NextNumber(-w / 3, w / 3), top - 1, -(d - 1)), i == 1 and rng:NextInteger(3, 6) or 2) end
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
for _ = 1, 12 do
	local x, z = rng:NextNumber(-98, 98), rng:NextNumber(-52, 34)
	box(x, 20.05, z, even(8, 18), 0.2 + rng:NextNumber(0, 0.06), even(6, 14), C.grassL, true)
end
for _ = 1, 10 do box(rng:NextNumber(-45, 45), 20.05, rng:NextNumber(48, 135), even(8, 18), 0.2 + rng:NextNumber(0, 0.06), even(6, 14), C.grassL, true) end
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
	-- the pool, with a wooden rim that has posts and a lighter top
	box(x - 14, 20.4, z, 30, 0.8, 30, C.water, true, true)
	for _ = 1, 9 do box(x - rng:NextNumber(4, 26), 20.86, z + rng:NextNumber(-12, 12), even(2, 6), 0.12, 0.8, C.waterL, true, true) end
	for _, t in {{x - 14, z - 16, 34, 3}, {x - 14, z + 16, 34, 3}, {x - 30, z, 3, 35}} do
		box(t[1], 20.7, t[2], t[3] + 1.4, 1.4, t[4] + 1.4, C.slateD) box(t[1], 22, t[2], t[3], 1.6, t[4], C.wood) box(t[1], 23.1, t[2], t[3] + 0.8, 0.7, t[4] + 0.8, C.woodL)
		for q = -4, 4 do
			local long = t[3] > t[4]
			box(t[1] + (long and q * 3.8 or 0), 21.9, t[2] + (long and 0 or q * 3.8), long and 1 or t[3] + 1, 2, long and t[4] + 1 or 1, q % 3 == 0 and C.grassD or C.woodD, true)
		end
	end
	for _, t in {{x - 30, z - 16}, {x - 30, z + 16}} do box(t[1], 22.4, t[2], 4.6, 5, 4.6, C.slate) box(t[1], 25.2, t[2], 5.4, 0.8, 5.4, C.slateL) lantern(CFrame.new(t[1], 27.2, t[2]), true) end
	for _, t in {{-24, -9}, {-26, 8}, {-22, 11}} do part(Vector3.new(3, 0.4, 2.6), CFrame.new(x + t[1], 21, z + t[2]) * CFrame.Angles(0, rad(25 * t[1]), 0), C.leaf, true) part(Vector3.new(1.1, 0.8, 1.1), CFrame.new(x + t[1], 21.6, z + t[2]) * CFrame.Angles(0, rad(45), 0), C.pinkL, true) end
	-- the wheel turns around the X axis. It is its own model, so it can spin later
	local home = into
	local wheel = Instance.new("Model") wheel.Name = "Wheel" wheel.Parent = home into = wheel
	local center = CFrame.new(x - 16, 35, z)
	local axle = part(Vector3.new(15, 2, 2), center, C.woodD) wheel.PrimaryPart = axle
	local R, N = 11.5, 16
	for i = 0, N - 1 do
		local spin = center * CFrame.Angles(math.pi * 2 * i / N, 0, 0)
		for _, t in {-1, 1} do
			part(Vector3.new(1.4, 2.2, 4.5), spin * CFrame.new(t * 3.4, R, 0), i % 2 == 0 and C.woodL or C.path)
			part(Vector3.new(1.9, 2.9, 1.3), spin * CFrame.Angles(math.pi / N, 0, 0) * CFrame.new(t * 3.4, R - 0.1, 0), C.wood, true)
			part(Vector3.new(0.5, 0.8, 0.8), spin * CFrame.new(t * 4.3, R, 0), C.gold, true, true)
			if i % 2 == 0 then
				part(Vector3.new(1.1, R - 2, 1.5), spin * CFrame.new(t * 3.4, R / 2 + 0.4, 0), C.woodL)
				part(Vector3.new(1.5, 1.2, 2.2), spin * CFrame.new(t * 3.4, R - 2.4, 0), C.woodD, true)
				part(Vector3.new(0.9, 0.9, 4.6), spin * CFrame.Angles(math.pi / 8, 0, 0) * CFrame.new(t * 3.4, 6, 0), C.wood, true)
			end
		end
		part(Vector3.new(6, 3.4, 0.7), spin * CFrame.new(0, R + 0.4, 0) * CFrame.Angles(rad(18), 0, 0), i % 2 == 0 and C.woodL or C.wood, true)
	end
	for _, t in {-1, 1} do
		part(Vector3.new(1.8, 5, 5), center * CFrame.new(t * 3.5, 0, 0), C.woodD) part(Vector3.new(1.8, 5, 5), center * CFrame.new(t * 3.6, 0, 0) * CFrame.Angles(rad(45), 0, 0), C.wood)
	end
	into = home
	-- what holds it: a leaning frame on both sides, with feet and braces
	for _, t in {-1, 1} do
		local px = x - 16 + t * 6.6
		for _, q in {-1, 1} do
			between(Vector3.new(px, 21, z + q * 8), Vector3.new(px, 36.6, z + q * 0.6), 1.8, 1.8, C.wood)
			box(px, 21.6, z + q * 8.4, 4, 3, 4, C.slateD) box(px, 23.3, z + q * 8.2, 3, 0.8, 3, C.slateL, true)
			box(px + t * 1.1, 28.4, z + q * 4.6, 0.5, 0.9, 0.9, C.gold, true, true)
		end
		box(px, 27.2, z, 1.4, 1.4, 12.5, C.woodD) box(px, 35, z, 2.6, 3.4, 3.4, C.woodD) box(px, 37.1, z, 3.2, 0.8, 4.2, C.woodL)
		part(Vector3.new(0.8, 3, 3), CFrame.new(px + t * 1.6, 35, z) * CFrame.Angles(rad(45), 0, 0), C.gold, true) part(Vector3.new(0.7, 1.4, 1.4), CFrame.new(px + t * 2.1, 35, z) * CFrame.Angles(rad(45), 0, 0), C.woodL, true)
	end
	-- the wooden channel that brings water from the cliff
	local cy = 49.6
	box(x - 9.5, cy, z, 17, 0.9, 5, C.wood) box(x - 9.5, cy + 0.8, z, 17.4, 0.8, 3, C.water, true, true)
	for _, t in {-1, 1} do
		box(x - 9.5, cy + 1.1, z + t * 2.3, 17, 1.8, 0.8, C.woodL)
		for q = 0, 4 do box(x - 2.5 - q * 3.6, cy + 0.6, z + t * 2.8, 0.9, 2.8, 0.7, C.woodD, true) end
		between(Vector3.new(x - 2, 40, z + t * 1.8), Vector3.new(x - 11, cy - 0.4, z + t * 1.8), 1.1, 1.1, C.woodD, true)
	end
	for _, t in {-0.9, 0.9} do box(x - 18.4, cy - 0.8, z + t, 1, 3, 1.6, t < 0 and C.water or C.waterL, true, true) end
	for q = 0, 6 do part(Vector3.new(1.6, 1, 1.6), CFrame.new(x - 16 + rng:NextNumber(-3, 3), 21.2, z + rng:NextNumber(-5, 5)) * CFrame.Angles(0, rad(q * 40), 0), C.foam, true, true) end
	for _, t in {{-32.6, -12}, {-33, 3}, {-32.6, 12}} do plant(x + t[1], 20, z + t[2], 1, pick({C.pink, C.orange})) end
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
		-- crate: slats that get wider to the top, with straps
		local crate = cf * CFrame.new(px, 1.2, 10.8) * CFrame.Angles(rad(-9), 0, 0)
		for j = 0, 3 do part(Vector3.new(5 + j * 0.45, 0.85, 3.6 + j * 0.35), crate * CFrame.new(0, 0.45 + j * 0.88, 0), j % 2 == 0 and C.woodL or C.wood, j > 0) end
		for _, t in {-1, 1} do
			part(Vector3.new(0.6, 3.9, 0.5), crate * CFrame.new(t * 1.9, 1.8, 2.35) * CFrame.Angles(rad(7), 0, rad(-t * 5)), C.pathL, true, true)
			part(Vector3.new(0.5, 0.5, 0.3), crate * CFrame.new(t * 1.95, 3, 2.8), C.iron, true, true)
		end
		for j = 0, 5 do
			local g = crate * CFrame.new(-1.9 + j % 3 * 1.9, 4 + rng:NextNumber(0, 0.4), -0.9 + math.floor(j / 3) * 1.8) * CFrame.Angles(rad(rng:NextInteger(-18, 18)), rad(rng:NextInteger(0, 80)), rad(rng:NextInteger(-12, 12)))
			local tone = goods[(i + j) % #goods + 1]
			if words == "SELL" and tone == C.gold then
				part(Vector3.new(2.2, 0.8, 1.2), g, tone, true) part(Vector3.new(1.7, 0.7, 0.9), g * CFrame.new(0, 0.7, 0), C.glow, true, true)
			else
				part(Vector3.new(1.6, 1.5, 1.6), g, tone, true) part(Vector3.new(1, 0.4, 1), g * CFrame.new(0, 0.9, 0), words == "SELL" and C.leaf or C.iron, true, true)
			end
		end
		-- what hangs from the roof
		b3(px, 14.2, 5.6, 0.3, 3, 0.3, C.woodD, nil, true, true)
		if words == "SELL" then
			b3(px, 11.6, 5.6, 1.8, 2.6, 1.8, C.orange, nil, true) b3(px, 10, 5.6, 1.1, 0.8, 1.1, C.gold, nil, true, true)
			for _, t in {-1, 1} do b3(px + t * 0.8, 13.1, 5.6, 1.6, 0.6, 0.9, C.leaf, CFrame.Angles(0, 0, rad(-t * 25)), true, true) end
		else
			b3(px, 12.8, 5.6, 3, 0.5, 3, C.iron, nil, true, true) b3(px, 9.6, 5.6, 3, 0.5, 3, C.iron, nil, true, true) b3(px, 13.2, 5.6, 1.2, 0.5, 1.2, C.gold, nil, true, true)
			for q = -1, 1 do for _, t in {-1, 1} do b3(px + q * 1.25, 11.2, 5.6 + t * 1.25, 0.35, 2.8, 0.35, C.slateL, nil, true, true) end end
		end
	end
	-- trim: collars and pegs on the posts, rafter ends, a barrel and a sack
	for _, t in {{-12, 6}, {12, 6}, {-12, -8}, {12, -8}} do
		b3(t[1], 4.4, t[2], 2.8, 0.9, 2.8, C.wood, nil, true) b3(t[1], 15.6, t[2], 2.8, 0.9, 2.8, C.wood, nil, true)
		b3(t[1], 5.8, t[2] + 1.1, 0.8, 0.8, 0.4, C.gold, nil, true, true)
	end
	for q = -3, 3 do b3(q * 4, 17.4, 8.6, 0.9, 1, 3.6, C.woodD, CFrame.Angles(rad(13), 0, 0), true) end
	for q = 0, 6 do b3(-9 + q * 3, 6.7, 4.2, 2.7, 0.4, 5, q % 2 == 0 and C.wood or C.woodL, nil, true) end
	for q = 0, 1 do b3(0, 8.2 + q * 4.4, -7.4, 20, 0.6, 2.4, C.woodD, nil, true) for w = 0, 5 do b3(-8 + w * 3.2, 9.3 + q * 4.4, -7.3, 1.5, 1.6, 1.5, goods[(w + q) % #goods + 1], CFrame.Angles(0, rad(w * 25), 0), true) end end
	for _, t in {-1, 1} do
		local bx = t * 16.4
		for q = 0, 3 do b3(bx, 2 + q * 1.3, 3, (q == 0 or q == 3) and 3.6 or 4.2, 1.2, (q == 0 or q == 3) and 3.6 or 4.2, q % 2 == 0 and C.woodL or C.wood, nil, q > 0) end
		for q = 0, 1 do b3(bx, 2.7 + q * 2.6, 3, 4.5, 0.4, 4.5, C.iron, nil, true, true) end
	end
	lantern(cf * CFrame.new(-12, 12.6, 8.6), true) lantern(cf * CFrame.new(12, 12.6, 8.6), true)
	-- sign
	for _, s in {-6, 6} do b3(s, 24.5, 4, 1.2, 7, 1.2, C.woodD, nil, true) end
	b3(0, 28, 4, 20, 6.6, 1.4, C.woodD)
	local board = b3(0, 28, 4.6, 18, 5, 1, C.cream, nil, false, true)
	local gui = Instance.new("SurfaceGui") gui.Face = Enum.NormalId.Back gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud gui.PixelsPerStud = 30 gui.LightInfluence = 1 gui.Parent = board
	local label = Instance.new("TextLabel") label.Size = UDim2.fromScale(1, 1) label.BackgroundTransparency = 1 label.Font = Enum.Font.FredokaOne label.TextScaled = true label.Text = words label.TextColor3 = C.woodD label.Parent = gui
	b3(0, 31.7, 4, 21, 1, 2.4, C.grass, nil, true)
	for _, s in {-15.5, 15.5} do b3(s, 2.4, 9, 3.6, 2.4, 3.6, C.slateD) b3(s, 3.8, 9, 4.4, 0.6, 4.4, C.slateL, nil, true) b3(s, 4.2, 9, 3, 0.4, 3, C.woodD, nil, true) local p = (cf * CFrame.new(s, 4, 9)).Position plant(p.X, p.Y, p.Z, 1, pick({C.pink, C.orange})) end
	vine(cf * CFrame.new(-15.4, 18, 11.1), 2, 0.7) vine(cf * CFrame.new(15.4, 18, 11.1), 3, 0.7)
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
tree(-94, 20, 20, 1.5, PINK) tree(-66, 20, 27, 1.05, GREEN) tree(38, 20, 31, 0.95, PINK)
tree(-92, 20, -47, 1.1, GREEN) tree(92, 20, -48, 1.2, PINK)
for _, z in {-22, 8, 32} do lampPost(-14, z, 0) lampPost(14, z, 180) end
lampPost(-24, -52, 45) lampPost(24, -52, 135)
for _ = 1, 26 do
	local s = pick({-1, 1})
	local x, z = s * rng:NextNumber(20, 68), pick({rng:NextNumber(-48, -26), rng:NextNumber(-4, 34)})
	if rng:NextNumber() < 0.4 then
		local cf = CFrame.new(x, 20, z) * CFrame.Angles(0, rad(rng:NextInteger(0, 90)), 0)
		for _, t in {{0, 1.5, 0, 3.4, 3, 3.2, C.leaf}, {2, 1, 0.6, 2.6, 2, 2.4, C.leafD}, {-1.8, 1.1, -0.5, 2.6, 2.2, 2.6, C.grassD}, {0.3, 3.1, 0.2, 2.2, 1, 2, C.leafL}, {-0.6, 1, 1.9, 2.2, 2, 1.8, C.leafL}} do
			part(Vector3.new(t[4], t[5], t[6]), cf * CFrame.new(t[1], t[2], t[3]) * CFrame.Angles(0, rad(rng:NextInteger(-20, 20)), rad(rng:NextInteger(-8, 8))), t[7], true)
		end
		for q = 0, 2 do part(Vector3.new(0.8, 0.8, 0.8), cf * CFrame.new(q * 1.4 - 1.5, 2.8 - q % 2, 1.4 - q * 0.5) * CFrame.Angles(0, rad(45), rad(30)), pick({C.pinkL, C.orange, C.cream}), true, true) end
	else
		for i = 0, 2 do
			local px, pz = x + i * 1.9, z + i % 2 * 1.8
			box(px, 21, pz, 0.6, 2, 0.6, C.leafD, true, true)
			part(Vector3.new(1.7, 0.7, 1.7), CFrame.new(px, 22.2, pz) * CFrame.Angles(0, rad(i * 30), 0), pick({C.pinkL, C.orange, C.cream}), true, true)
			box(px, 22.7, pz, 0.7, 0.5, 0.7, C.gold, true, true)
		end
	end
end

for _, p in {{-20, -30}, {20, -30}, {-21, 0}, {22, 2}, {-22, 30}, {-46, 12}, {48, 8}, {-70, 8}, {-40, -40}, {42, -42}} do plant(p[1], 20, p[2], 1.1, pick({C.pink, C.orange, C.red})) end
for _ = 1, 24 do
	local x, z = pick({-1, 1}) * rng:NextNumber(14, 66), rng:NextNumber(-50, 34)
	for i = -1, 1 do part(Vector3.new(0.5, 1.8, 0.5), CFrame.new(x + i * 0.6, 20.8, z) * CFrame.Angles(0, 0, rad(-i * 22)), i == 0 and C.grassL or C.grassD, true, true) end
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
if old then old:Destroy() end
root.Parent = workspace
local n = 0
for _, d in root:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
workspace.CurrentCamera.CFrame = O * CFrame.lookAt(Vector3.new(38, 30, 0), Vector3.new(92, 34, 24))
error("INFO parts " .. n, 0)
