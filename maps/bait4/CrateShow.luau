-- Opening crates on the floor: they drop in front of the player, shake, glow in the colour of what is inside, pop open, and the baits float out.
-- Everybody nearby sees it. The server already chose the baits (openCrates in TrapServer). Also the light when the Kitsune comes to a Moon Berry
local RS, Tween, Run = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("RunService")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local Baits = require(RS:WaitForChild("Modules"):WaitForChild("Baits"))
local hud = RS:WaitForChild("HudFunction")
local hex, V = Color3.fromHex, Vector3.new
local INK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local LOOK = {{"E4E6EC", "8D929C"}, {"5FD6FF", "1470D0"}, {"D59BFF", "7A1FE0"}, {"FFE14A", "E08A00"}, {"FF8FB0", "E0104A"}, [7] = {"C79BFF", "5A35C8"}}
local CRATE = { -- planks, frame, lid, lid frame, paw
	wood = {"B9743A", "7E4722", "CF8F50", "95582B", "F3D7A6"},
	gold = {"7C33C4", "E6AC2A", "9650D8", "F0C658", "F5E3B4"},
}
local SEE = 170 -- farther away nobody has to draw it
local SHAKE = 1.15 -- seconds

-- {sound, how loud, speed, where it starts}. All are free to use: Roblox's own, Pro Sound Effects, and SFXMint (CC0)
local SOUNDS = {
	fall = {"rbxasset://sounds/swoosh.wav", 0.3, 0.8, 0},
	land = {"rbxassetid://9120871246", 0.35, 1, 0.48}, -- a wood log
	shake = {"rbxassetid://9120921318", 1.3, 1, 0.4}, -- rattling wood
	boing = {"rbxassetid://75198513397313", 2.5, 1.15, 0}, -- the lid
	pop = {"rbxassetid://132676875202671", 0.45, 1, 0},
	rare = {"rbxassetid://91975674162777", 0.5, 1, 0},
	secret = {"rbxassetid://92299772821202", 1, 1, 0},
	magic = {"rbxassetid://111710648282134", 0.9, 1.2, 0.2},
	collect = {"rbxassetid://98938715566015", 0.3, 1, 0},
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function tween(o, t, props, style, dir)
	local tw = Tween:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
local folder = make("Folder", {Name = "CrateShow"}, workspace)
local function part(size, cf, color, props, parent)
	local p = make("Part", {Size = size, CFrame = cf, Color = color, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Plastic}, nil)
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = parent or folder
	return p
end
local SIDES = {"TopSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface"}
local function studs(p) for _, s in ipairs(SIDES) do p[s] = Enum.SurfaceType.Studs end return p end

-- plays a sound at a place in the world, so you also hear other players' crates, but softer
local function sound(name, at, loud, speed, looped)
	local s = SOUNDS[name]
	local p = part(Vector3.one, CFrame.new(at), WHITE, {Transparency = 1, Name = "Sound"})
	local o = make("Sound", {SoundId = s[1], Volume = s[2] * (loud or 1), PlaybackSpeed = s[3] * (speed or 1), RollOffMinDistance = 35, RollOffMaxDistance = 160, RollOffMode = Enum.RollOffMode.InverseTapered, Looped = looped == true}, p)
	o:Play()
	if s[4] > 0 then o.TimePosition = s[4] end
	if not looped then task.delay(5, function() p:Destroy() end) end
	return o, p
end
task.spawn(function()
	local all = {}
	for _, s in pairs(SOUNDS) do table.insert(all, make("Sound", {SoundId = s[1]}, folder)) end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(all) end)
end)

-- a list of {part, where, size}. move puts the whole list somewhere, wider or higher if you want
local function move(list, cf, wide, high)
	wide, high = wide or 1, high or wide or 1
	local k = V(wide, high, wide)
	for _, b in ipairs(list) do
		b[1].Size = b[3] * k
		b[1].CFrame = cf * CFrame.new(b[2] * k)
	end
end
local function turn(list, cf) for _, b in ipairs(list) do b[1].CFrame = cf * CFrame.new(b[2]) end end
local function clear(list) for _, b in ipairs(list) do b[1]:Destroy() end table.clear(list) end

local function makeCrate(kind)
	local c = CRATE[kind] or CRATE.wood
	local body, lid = {}, {}
	local function add(list, x, y, z, w, h, d, color, plain)
		local p = part(V(w, h, d), CFrame.new(0, -500, 0), hex(color), {CastShadow = w > 3})
		if not plain then studs(p) end
		table.insert(list, {p, V(x, y, z), V(w, h, d)})
		return p
	end
	add(body, 0, 0.9, 0, 3.4, 1, 3.4, "1B1226", true)
	for _, s in ipairs({-1, 1}) do
		add(body, s * 1.75, 1.7, 0, 0.5, 3, 3.4, c[1])
		add(body, 0, 1.7, s * 1.75, 3.4, 3, 0.5, c[1])
		add(body, s * 1.95, 3.05, 0, 0.5, 0.6, 4, c[2])
		add(body, s * 1.95, 0.3, 0, 0.5, 0.6, 4, c[2])
		add(body, 0, 3.05, s * 1.95, 4, 0.6, 0.5, c[2])
		add(body, 0, 0.3, s * 1.95, 4, 0.6, 0.5, c[2])
		for _, z in ipairs({-1, 1}) do add(body, s * 1.9, 1.7, z * 1.9, 0.7, 3.4, 0.7, c[2]) end
	end
	-- the paw on the front
	add(body, 0, 1.35, -2.03, 1, 0.7, 0.16, c[5], true)
	for _, t in ipairs({{-0.75, 1.75}, {-0.27, 2.1}, {0.27, 2.1}, {0.75, 1.75}}) do add(body, t[1], t[2], -2.03, 0.38, 0.45, 0.16, c[5], true) end
	add(lid, 0, 0.35, 0, 4.5, 0.7, 4.5, c[3])
	for _, s in ipairs({-1, 1}) do add(lid, s * 1.55, 0.45, 0, 0.8, 0.8, 4.7, c[4]) end
	local glow = part(V(3.2, 0.3, 3.2), CFrame.new(0, -500, 0), WHITE, {Material = Enum.Material.Neon, Transparency = 1})
	return body, lid, glow
end
local function makeBait(key)
	local list = {}
	for _, b in ipairs(Baits.List[key].Model) do
		table.insert(list, {studs(part(V(b[4], b[5], b[6]), CFrame.new(0, -500, 0), hex(b[7]))), V(b[1], b[2] + b[5] / 2 - 1.3, b[3]), V(b[4], b[5], b[6])})
	end
	return list
end

-- little blocks that fly away and fall
local function splash(at, colors, n, power, floor)
	local bits = {}
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.5
		local s = 0.4 + math.random() * 0.5
		bits[i] = {p = part(V(s, s, s), CFrame.new(at), colors[i % #colors + 1]), s = s, pos = at, v = V(math.cos(a), 0, math.sin(a)) * power * (0.4 + math.random() * 0.6) + V(0, power * (0.9 + math.random() * 0.8), 0)}
	end
	task.spawn(function()
		local t = 0
		while t < 0.9 do
			local dt = Run.RenderStepped:Wait()
			t += dt
			for _, b in ipairs(bits) do
				b.v -= V(0, 70 * dt, 0)
				b.pos += b.v * dt
				if b.pos.Y < floor + 0.3 then b.pos, b.v = V(b.pos.X, floor + 0.3, b.pos.Z), b.v * V(0.6, -0.35, 0.6) end
				b.p.CFrame = CFrame.new(b.pos) * CFrame.Angles(t * 7, t * 5, 0)
				b.p.Size = Vector3.one * b.s * math.clamp((0.9 - t) * 3, 0.05, 1)
			end
		end
		for _, b in ipairs(bits) do b.p:Destroy() end
	end)
end
local LIE = CFrame.Angles(0, 0, math.pi / 2)
local function ring(at, color, size, neon)
	local p = part(V(0.2, 3, 3), CFrame.new(at + V(0, 0.2, 0)) * LIE, color, {Shape = Enum.PartType.Cylinder, Material = neon and Enum.Material.Neon or Enum.Material.SmoothPlastic, Transparency = 0.45})
	tween(p, 0.45, {Size = V(0.2, size, size), Transparency = 1}).Completed:Connect(function() p:Destroy() end)
end
local function beam(at, color, time, thick)
	for _, b in ipairs({{thick, color, 0.5}, {thick * 0.4, WHITE, 0.45}}) do
		local p = part(V(400, 0.2, 0.2), CFrame.new(at + V(0, 211, 0)) * LIE, b[2], {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = b[3]})
		tween(p, 0.35, {Size = V(400, b[1], b[1])}, Enum.EasingStyle.Back)
		task.delay(time, function() tween(p, 1, {Size = V(400, 0.1, 0.1), Transparency = 1}).Completed:Connect(function() p:Destroy() end) end)
	end
end

-- the camera flies to the crates and back. Walking away gives it back at once
local cam = workspace.CurrentCamera
local held
local function takeCamera(to)
	held = {to = to, root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")}
	held.at = held.root and held.root.Position
	cam.CameraType = Enum.CameraType.Scriptable
	tween(cam, 0.55, {CFrame = to}, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
end
local function giveCamera()
	if not held then return end
	held = nil
	cam.CameraType = Enum.CameraType.Custom
end
Run.Heartbeat:Connect(function()
	if held and (not held.root or not held.root.Parent or (held.root.Position - held.at).Magnitude > 7) then giveCamera() end
end)

-- OK and AGAIN, at the bottom of the screen
local gui = make("ScreenGui", {Name = "CrateShow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local bar
local function label(p, str, size, props)
	local t = make("TextLabel", {BackgroundTransparency = 1, Text = str, FontFace = HEAVY, TextSize = size, TextColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 9}, p)
	for k, v in pairs(props or {}) do t[k] = v end
	make("UIStroke", {Thickness = math.clamp(size * 0.085, 2, 4.5), Color = INK}, t)
	return t
end
local function button(x, w, str, look)
	local b = make("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.5, 0), Size = UDim2.fromOffset(w, 54), ZIndex = 8}, bar)
	make("UIStroke", {Thickness = 5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
	make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(look[1]), hex(look[2]))}, b)
	make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://6927295847", ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(96, 96), Size = UDim2.fromScale(1, 1), ZIndex = 8}, b)
	tween(make("UIScale", {Scale = 0.5}, b), 0.3, {Scale = 1}, Enum.EasingStyle.Back)
	return b, label(b, str, 22)
end
local function noButtons() if bar then bar:Destroy() bar = nil end end

local function commas(n)
	local s = tostring(math.floor(n))
	while true do local k s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") if k == 0 then return s end end
end
local function news(r)
	if r.spare then return "+$" .. commas(r.spare) end
	local level, before = Baits.Level(r.count), Baits.Level(r.before)
	if before == 0 then return "NEW!" elseif level > before then return "LEVEL " .. level .. "!" end
	return r.count .. "/" .. Baits.NEED[level + 1]
end

local MOST = 30 -- crates of one player at the same time
local STAY = 12 -- seconds they stay after the last one opened
local keep = false -- AGAIN was tapped: the camera stays until the next crates come
local shows = {} -- for each player a list: every time he opens some, they come to the ones that are still there
local function collect(id)
	local any
	for _, s in ipairs(table.clone(shows[id] or {})) do any = s.stop() or any end
	return any
end
local function open(info)
	local mine = info.player == player.UserId
	if not mine and (cam.CFrame.Position - info.at).Magnitude > SEE then return end
	local all = shows[info.player] or {}
	shows[info.player] = all
	local me = {count = #info.got, dir = info.dir, cols = #info.got <= 3 and #info.got or 5}
	local count = me.count
	for i = #all, 1, -1 do -- too many: the oldest ones go to the player
		count += all[i].count
		if count > MOST then all[i].stop() end
	end
	table.insert(all, me)
	if mine then noButtons() end

	-- the best one opens last
	local list = table.clone(info.got)
	local rank = {} for i, r in ipairs(list) do rank[r] = i end
	table.sort(list, function(a, b)
		local x, y = Baits.List[a.key].Tier, Baits.List[b.key].Tier
		if x ~= y then return x < y end
		return rank[a] < rank[b]
	end)
	local n = #list
	local cols = n <= 3 and n or 5
	local rows = math.ceil(n / cols)
	local base = CFrame.lookAt(info.at, info.at - info.dir) -- the paws look at the player
	local many = n > 3
	local gap = many and 0.24 or 0.45
	local first = 0.45 + n * 0.07 + SHAKE
	local crates, lastOpen = {}, 0
	for i, r in ipairs(list) do
		local bait = Baits.List[r.key]
		local row = math.floor((i - 1) / cols)
		local x = ((i - 1) % cols - (cols - 1) / 2) * 6.2 + (rows > 1 and (row == 0 and -1.5 or 1.5) or 0)
		local body, lid, glow = makeCrate(info.crate)
		lastOpen = first + (i - 1) * gap + (bait.Tier >= 4 and 0.55 or 0)
		if i > 1 then lastOpen = math.max(lastOpen, crates[i - 1].open + 0.15) end
		local line = (info.back or 0) + row
		crates[i] = {
			cf = base * CFrame.new(-x, 0, row * 7), body = body, lid = lid, glow = glow, bait = bait, r = r, up = 5.6 + (line > 0 and 4.4 + math.min(line - 1, 4) * 1.5 or 0),
			drop = (i - 1) * 0.07, open = lastOpen, seed = math.random() * 9, spin = (math.random() - 0.5) * 1.6, color = hex(LOOK[bait.Tier][1]), deep = hex(LOOK[bait.Tier][2]),
		}
		crates[i].turn = i
		glow.Color = crates[i].color
	end
	if mine and info.camera then
		-- everything in the same direction has to fit
		local lines, wide = (info.back or 0) + rows, cols
		for _, s in ipairs(all) do if s.dir:Dot(info.dir) > 0.99 then wide = math.max(wide, s.cols) end end
		local front = info.at - info.dir * (info.back or 0) * 7
		local one = lines == 1 and wide == 1
		local mid = front + info.dir * ((lines - 1) * 3.5) + V(0, lines > 1 and 4.6 or one and 5.2 or 3.4, 0)
		local from = front - info.dir * (11 + wide * 2.7 + math.max(0, lines - 2) * 1.5) + V(0, lines > 1 and 19 + (lines - 2) * 5 or one and 8.5 or 9 + wide, 0)
			+ (one and info.dir:Cross(V(0, 6, 0)) or V(0, 0, 0)) -- one crate: from the side, so that you are not in front of it
		takeCamera(CFrame.lookAt(from, mid))
	end

	local started = os.clock()
	local wood = {hex(CRATE[info.crate][1]), hex(CRATE[info.crate][2]), hex(CRATE[info.crate][3])}
	local floor = info.at.Y
	local ending, buttons
	local link
	local middle = info.at + info.dir * ((rows - 1) * 3.5) + V(0, 2, 0)
	local rattle, rattleAt = nil, nil
	me.done = started + lastOpen
	sound("fall", middle)

	function me.stop(now)
		if now then
			link:Disconnect()
			if rattleAt then rattleAt:Destroy() end
			for _, c in ipairs(crates) do clear(c.body) clear(c.lid) if c.list then clear(c.list) end c.glow:Destroy() if c.sign then c.sign:Destroy() end end
			local k = table.find(all, me)
			if k then table.remove(all, k) end
			if #all == 0 and shows[info.player] == all then
				shows[info.player] = nil
				if mine and not keep then noButtons() giveCamera() end
			end
		elseif not ending then
			ending = os.clock()
			for i = 0, math.min(n, 4) - 1 do task.delay(0.12 + i * 0.07, sound, "collect", middle, 1 / math.sqrt(math.min(n, 4)), 1 + i * 0.12) end
			for _, c in ipairs(crates) do if c.sign then c.sign:Destroy() c.sign = nil end end
			return true
		end
	end

	local function popOpen(c)
		c.opened = true
		local at = c.cf.Position
		-- each one a bit higher than the one before
		sound("boing", at, many and 0.5 or 1, 0.95 + math.random() * 0.15)
		sound("pop", at, 1, many and 0.9 + c.turn * 0.06 or 0.95 + c.turn * 0.12)
		if c.bait.Tier >= 5 then sound("secret", at) sound("magic", at) elseif c.bait.Tier == 4 then sound("rare", at, many and 0.7 or 1) end
		splash(at + V(0, 3.4, 0), {c.color, c.deep, wood[1]}, many and 9 or 18, 13 + c.bait.Tier, floor)
		ring(at, c.color, 16 + c.bait.Tier * 2, true)
		if c.bait.Tier >= 5 then beam(at, c.color, 3, 3) end
		c.list = makeBait(c.r.key)
		c.sign = part(Vector3.one, CFrame.new(at + V(0, c.up + 3.3, 0)), WHITE, {Transparency = 1})
		local g = make("BillboardGui", {Size = UDim2.fromScale(7, 2.5), LightInfluence = 0, MaxDistance = SEE}, c.sign)
		local function line(str, y, h, top, low)
			local t = make("TextLabel", {BackgroundTransparency = 1, Text = str, FontFace = HEAVY, TextScaled = true, TextColor3 = WHITE, Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, h)}, g)
			make("UIStroke", {Thickness = many and 2 or 3, Color = INK}, t)
			if top then make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(top), hex(low))}, t) end
		end
		line(news(c.r), 0, 0.44, "FFF3B0", "F2B632")
		line(c.bait.Short or c.bait.Name, 0.46, 0.52)
	end

	link = Run.RenderStepped:Connect(function(dt)
		local t = os.clock() - started
		local out = ending and math.clamp((os.clock() - ending) / 0.35, 0, 1) or 0
		if out >= 1 then return me.stop(true) end
		local char = ending and Players:GetPlayerByUserId(info.player)
		char = char and char.Character and char.Character:FindFirstChild("HumanoidRootPart")
		local shaking = 0
		for _, c in ipairs(crates) do
			local s = t - c.drop
			if s < 0 then continue end
			if s < 0.38 then -- falls
				local k = s / 0.38
				local cf = c.cf * CFrame.new(0, 26 * (1 - k * k), 0) * CFrame.Angles(0, c.spin * (1 - k), (1 - k) * 0.5)
				turn(c.body, cf) turn(c.lid, cf * CFrame.new(0, 3.35, 0))
			elseif s < 0.62 then -- lands and gets flat for a moment
				if not c.landed then
					c.landed = true
					sound("land", c.cf.Position, 1 / math.sqrt(n), 0.9 + math.random() * 0.25)
					splash(c.cf.Position + V(0, 0.4, 0), {hex("CFC3A6"), wood[2]}, many and 5 or 10, 8, floor)
					ring(c.cf.Position, hex("E9DFC6"), 11)
				end
				local k = math.sin((s - 0.38) / 0.24 * math.pi)
				move(c.body, c.cf, 1 + 0.16 * k, 1 - 0.3 * k) move(c.lid, c.cf * CFrame.new(0, 3.35 * (1 - 0.3 * k), 0), 1 + 0.16 * k, 1)
			elseif t < c.open then -- shakes harder and harder, the lid lets light out
				if not c.flat then c.flat = true move(c.body, c.cf) move(c.lid, c.cf * CFrame.new(0, 3.35, 0)) end
				local k = math.clamp((t - (c.open - SHAKE)) / SHAKE, 0, 1)
				local a = k * k
				shaking = math.max(shaking, a)
				local w = math.sin(t * 38 + c.seed)
				local hop = math.max(0, math.sin(t * 13 + c.seed)) * 0.9 * a
				local cf = c.cf * CFrame.new(w * 0.14 * a, hop, 0) * CFrame.Angles(math.sin(t * 31 + c.seed) * 0.09 * a, 0, w * 0.13 * a)
				turn(c.body, cf)
				local gapUp = math.abs(math.sin(t * 19 + c.seed)) * 0.55 * a
				turn(c.lid, cf * CFrame.new(0, 3.35 + gapUp, 0) * CFrame.Angles(0, 0, math.sin(t * 25) * 0.1 * a))
				c.glow.CFrame = cf * CFrame.new(0, 3.15 + gapUp * 0.5, 0)
				c.glow.Transparency = 1 - 0.8 * a
			else -- open!
				if not c.opened then popOpen(c) end
				local o = t - c.open
				if #c.lid > 0 then
					if o < 1 then
						turn(c.lid, c.cf * CFrame.new(c.spin * 3 * o, 3.35 + 27 * o - 42 * o * o, 11 * o) * CFrame.Angles(o * 8, 0, o * 3 * c.spin))
					else
						clear(c.lid)
					end
				end
				local kick = o < 0.25 and math.sin(o / 0.25 * math.pi) or 0
				if o < 0.3 or out > 0 then move(c.body, c.cf, math.max(0.02, (1 + 0.14 * kick) * (1 - out)), math.max(0.02, (1 - 0.2 * kick) * (1 - out))) end
				c.glow.CFrame = c.cf * CFrame.new(0, 1.9, 0)
				c.glow.Transparency = 0.15 + 0.85 * out
				-- the bait jumps out and floats
				local k = math.clamp(o / 0.5, 0, 1)
				local b = 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
				local pos = c.cf.Position + V(0, 1.5 + (c.up - 1.5) * b + math.sin(t * 2.4 + c.seed) * 0.18, 0)
				if char then pos = pos:Lerp(char.Position, out * out) end
				move(c.list, CFrame.new(pos) * c.cf.Rotation * CFrame.Angles(0, math.sin(t * 1.3 + c.seed) * 0.5 + (1 - b) * 5, 0), math.max(0.02, 1.15 * b * (1 - out * 0.9)))
			end
		end
		-- one rattle for all of them, louder and faster until the last one is open
		if shaking > 0.02 and not ending then
			if not rattle then rattle, rattleAt = sound("shake", middle, 0, 1, true) end
			rattle.Volume, rattle.PlaybackSpeed = SOUNDS.shake[2] * (0.15 + 0.85 * shaking), SOUNDS.shake[3] * (0.9 + 0.35 * shaking)
			if rattle.TimePosition > 2.2 then rattle.TimePosition = SOUNDS.shake[4] end -- the start of it is silent
		elseif rattle then
			rattle.Volume = math.max(0, rattle.Volume - dt * 5)
		end
		-- the newest ones decide when all are done
		if ending then return end
		local done = 0
		for _, s in ipairs(all) do done = math.max(done, s.done) end
		if os.clock() > done + STAY then
			me.stop()
		elseif mine and all[#all] == me and os.clock() > done + 0.75 and not buttons then
			buttons = true
			noButtons()
			bar = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.88), Size = UDim2.fromOffset(480, 60)}, gui)
			local view = cam.ViewportSize
			make("UIScale", {Scale = math.clamp(math.min(view.X / 860, view.Y / 520), 0.55, 1.4)}, bar)
			local crate = Baits.Crates[info.crate]
			local again = crate.Cash and n or math.min(n, info.left)
			local cost = crate.Cash and math.max(0, n - info.left) * crate.Cash or 0
			local ok = button(again > 0 and -122 or 0, 150, "OK", {"8FD8FF", "1F78DC"})
			ok.Activated:Connect(function()
				noButtons()
				collect(player.UserId)
				RS.TrapEvent:FireServer("collected")
			end)
			if again > 0 then
				local b, text = button(82, 236, "", {"B6F57C", "2FA81F"})
				local function say() text.Text = "AGAIN " .. again .. "x  " .. (cost > 0 and "$" .. commas(cost) or "FREE") end
				say()
				local busy
				b.Activated:Connect(function()
					if busy then return end
					busy = true
					local state
					if cost > 0 and player.leaderstats.Cash.Value < cost then
						state = {note = true}
					else
						keep = true
						collect(player.UserId) -- these are yours, now the next ones
						RS.TrapEvent:FireServer("collected")
						state = hud:InvokeServer("open:" .. info.crate .. ":" .. again)
						keep = false
						task.delay(1, function() if not shows[player.UserId] then noButtons() giveCamera() end end)
					end
					if state and state.note and text.Parent then
						text.Text = "Not enough!"
						task.wait(1.2)
						if text.Parent then say() end
					end
					busy = false
				end)
			end
		end
	end)
end

local function visit(at)
	local colors = {hex("C79BFF"), hex("5A35C8"), hex("F5F5FA")}
	beam(at, hex("9B6BFF"), 7, 5)
	ring(at, colors[1], 46, true)
	splash(at + V(0, 1, 0), colors, 34, 22, at.Y)
end
RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, info)
	if kind == "opened" then open(info) elseif kind == "collected" then collect(info) elseif kind == "visit" then visit(info) end
end)
