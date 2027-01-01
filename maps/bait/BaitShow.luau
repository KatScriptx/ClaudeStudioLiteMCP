-- What everybody sees when somebody throws bait: it flies, lands, pets spin above it, and the one that comes bursts out.
-- The server already chose the pet and puts it there when the wheel stops (SPIN_TIME in TrapServer).
local RS, Tween, Run = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("RunService")
local PetIcon = require(RS:WaitForChild("Modules"):WaitForChild("PetIcon"))
local Baits = require(RS.Modules:WaitForChild("ShopItems")).Baits
local FLY, SPIN = 0.5, 2.2
local SEE = 260 -- farther away only the light beam shows
local hex = Color3.fromHex
local INK = hex("0E0E1C")
-- top and bottom colour of each rarity, the same as in the Index
local LOOK = {{"E4E6EC", "8D929C"}, {"5FD6FF", "1470D0"}, {"D59BFF", "7A1FE0"}, {"FFE14A", "E08A00"}, {"FF8FB0", "E0104A"}, {"A9B4FF", "4A3BE8"}, {"FFE97A", "F27A12"}}
local FRUIT = {berry = {"D93046", "7D3AD0"}, gold = {"FFC62E", "F0A31A"}}
local BEAM = {[5] = "FF4F8B", [6] = "6F7BFF", [7] = "9B6BFF"}
local folder = Instance.new("Folder")
folder.Name = "BaitShow"
folder.Parent = workspace

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function part(size, cf, color, props)
	local p = make("Part", {Size = size, CFrame = cf, Color = color, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Plastic}, nil)
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = folder
	return p
end
local function studs(p) for _, s in ipairs({"TopSurface", "FrontSurface", "BackSurface", "LeftSurface", "RightSurface"}) do p[s] = Enum.SurfaceType.Studs end end
local function tween(o, t, props, style, dir)
	local tw = Tween:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- a bunch of chunky berries with two leaves
local SPOTS = {{-1, 0.8, 0}, {1, 0.8, 0.2}, {0, 0.8, -1.1}, {0.1, 0.8, 1.2}, {-0.5, 2.1, -0.3}, {0.7, 2, 0.4}, {0, 3, 0}}
local function makeBait(kind)
	local list, colors = {}, FRUIT[kind]
	for i, s in ipairs(SPOTS) do
		local p = part(Vector3.one * 1.55, CFrame.new(), hex(colors[i % 2 + 1]))
		studs(p)
		table.insert(list, {p, CFrame.new(s[1], s[2], s[3]), p.Size})
	end
	for _, s in ipairs({-1, 1}) do
		local size = Vector3.new(1.7, 0.4, 0.9)
		table.insert(list, {part(size, CFrame.new(), hex("4DB52C")), CFrame.new(s * 0.9, 4, 0) * CFrame.Angles(0, 0, s * 0.5), size})
	end
	return list
end
local function place(list, cf, scale)
	for _, b in ipairs(list) do
		b[1].Size = b[3] * scale
		b[1].CFrame = cf * CFrame.new(b[2].Position * scale) * b[2].Rotation
	end
end

-- little blocks that fly away and fall
local function splash(at, colors, n, power)
	local bits = {}
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		local p = part(Vector3.one * (0.5 + math.random() * 0.7), CFrame.new(at), colors[i % #colors + 1])
		bits[i] = {p = p, v = Vector3.new(math.cos(a), 0, math.sin(a)) * power * (0.5 + math.random() * 0.6) + Vector3.new(0, power * (1 + math.random() * 0.7), 0), pos = at + Vector3.new(0, 1, 0), s = p.Size.X}
	end
	task.spawn(function()
		local t = 0
		while t < 1 do
			local dt = Run.RenderStepped:Wait()
			t += dt
			for _, b in ipairs(bits) do
				b.v -= Vector3.new(0, 70 * dt, 0)
				b.pos += b.v * dt
				if b.pos.Y < at.Y + 0.3 then b.pos, b.v = Vector3.new(b.pos.X, at.Y + 0.3, b.pos.Z), b.v * Vector3.new(0.6, -0.35, 0.6) end
				b.p.CFrame = CFrame.new(b.pos) * CFrame.Angles(t * 7, t * 5, 0)
				b.p.Size = Vector3.one * b.s * math.clamp((1 - t) * 3, 0.05, 1)
			end
		end
		for _, b in ipairs(bits) do b.p:Destroy() end
	end)
end
local function ring(at, color, size)
	local p = part(Vector3.new(0.3, 3, 3), CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.3})
	tween(p, 0.55, {Size = Vector3.new(0.3, size, size), Transparency = 1}).Completed:Connect(function() p:Destroy() end)
end
local function beam(at, color)
	local cf = CFrame.new(at + Vector3.new(0, 211, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	for _, b in ipairs({{5, color, 0.5}, {2, Color3.new(1, 1, 1), 0.4}}) do
		local p = part(Vector3.new(400, 0.2, 0.2), cf, b[2], {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = b[3]})
		tween(p, 0.35, {Size = Vector3.new(400, b[1], b[1])}, Enum.EasingStyle.Back)
		task.delay(7, function() tween(p, 1.2, {Size = Vector3.new(400, 0.1, 0.1), Transparency = 1}).Completed:Connect(function() p:Destroy() end) end)
	end
end

-- the wheel above the bait. It is drawn on the screen, because 3D pictures stay empty in a BillboardGui
local screen = make("ScreenGui", {Name = "BaitWheels", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"))
local function makeWheel(bait)
	local at, moving = Vector3.zero, nil
	local gui = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1)}, screen)
	local function follow()
		local cam = workspace.CurrentCamera
		local v = cam:WorldToViewportPoint(at + Vector3.new(0, 9, 0))
		gui.Visible = v.Z > 0
		local px = math.clamp(8 * cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView / 2)) * math.max(v.Z, 1)), 64, cam.ViewportSize.Y * 0.34)
		px = math.round(px / 24) * 24 -- in big steps: a 3D picture is empty for a moment each time its size changes
		if gui.Size.X.Offset ~= px then gui.Size = UDim2.fromOffset(px, px * 1.2) end
		gui.Position = UDim2.fromOffset(v.X, v.Y)
	end
	local box = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92)}, gui)
	local scale = make("UIScale", {}, box)
	local text = make("TextLabel", {BackgroundTransparency = 1, Position = UDim2.fromScale(-0.2, 0.83), Size = UDim2.fromScale(1.4, 0.17), Font = Enum.Font.FredokaOne, TextScaled = true, TextColor3 = Color3.fromRGB(245, 245, 245), Text = ""}, box)
	make("UIStroke", {Thickness = 3, Color = INK}, text)
	-- every pet has its own card in one stack, and the one to show goes on top. A picture that was hidden is empty for a moment
	local list, above = {}, 2
	local function card(pet, shown)
		local look = LOOK[pet[3] or 7]
		local tile = make("Frame", {BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 0.8), ClipsDescendants = true}, box)
		make("UICorner", {CornerRadius = UDim.new(0.08, 0)}, tile)
		make("UIStroke", {Thickness = 4, Color = INK}, tile)
		make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(look[1]), hex(look[2]))}, tile)
		PetIcon.add(tile, pet[1], shown, UDim2.fromScale(1.2, 1.2), UDim2.fromScale(-0.1, -0.1))
		return tile
	end
	local function add(pet, secret)
		local e = {name = pet[1], secret = secret}
		if secret then e.real = card(pet, true) end
		e.card = card(pet, not secret)
		table.insert(list, e)
	end
	for _, pet in ipairs(bait.Pets) do add(pet) end
	add(bait.Secret, true)
	local wheel = {list = list}
	-- waiting: tiny, behind the Roblox button. It is never hidden, because then the models would have to load again
	local function park()
		if moving then moving:Disconnect() moving = nil end
		scale.Scale, text.Text, box.Position = 1, "", UDim2.fromScale(0.5, 0.5)
		gui.Visible, gui.Size, gui.Position = true, UDim2.fromOffset(6, 7), UDim2.fromOffset(30, 32)
		wheel.busy = false
	end
	park()
	function wheel.open(where)
		at, wheel.busy = where, true
		follow()
		wheel.show(#list) -- starts with the ???
		moving = Run.RenderStepped:Connect(follow)
	end
	function wheel.show(i, final)
		local e = list[i]
		above += 1
		local top = final and e.real or e.card
		top.ZIndex = above
		text.Text = e.secret and not final and "???" or e.name
		-- it hops. Growing would make the picture flicker
		box.Position = UDim2.fromScale(0.5, final and 0.2 or 0.42)
		tween(box, final and 0.7 or 0.12, {Position = UDim2.fromScale(0.5, 0.5)}, final and Enum.EasingStyle.Bounce or nil)
	end
	function wheel.close()
		tween(scale, 0.25, {Scale = 0}, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Connect(park)
	end
	return wheel
end

-- The first time a pet is drawn, its model takes seconds to load. So the wheels are made when you join, and used again and again
local wheels = {}
local function getWheel(kind)
	wheels[kind] = wheels[kind] or {}
	for _, w in ipairs(wheels[kind]) do if not w.busy then return w end end
	local w = makeWheel(Baits[kind])
	table.insert(wheels[kind], w)
	return w
end
task.spawn(function() for kind in pairs(Baits) do getWheel(kind) end end)

local function run(info)
	local bait, look, at = Baits[info.kind], LOOK[info.tier], info.at
	local cam = workspace.CurrentCamera
	local fruit = {hex(FRUIT[info.kind][1]), hex(FRUIT[info.kind][2])}
	local started = os.clock()
	local near = (cam.CFrame.Position - at).Magnitude < SEE
	local model, wheel
	if near then
		model = makeBait(info.kind)
		wheel = getWheel(info.kind)
		wheel.open(at)
		local t = 0
		while t < FLY do
			t = math.min(FLY, os.clock() - started)
			local k = t / FLY
			place(model, CFrame.new(info.from:Lerp(at, k) + Vector3.new(0, math.sin(k * math.pi) * 8, 0)) * CFrame.Angles(k * math.pi * 2, 0, 0), 0.6 + 0.4 * k)
			Run.RenderStepped:Wait()
		end
		place(model, CFrame.new(at), 1)
		splash(at, fruit, 14, 11)
		ring(at, fruit[1], 16)
		-- slower and slower, and it stops on the pet that comes
		local goal = #wheel.list
		for i, e in ipairs(wheel.list) do if e.name == info.name then goal = i end end
		local steps, sum, waits = 17, 0, {}
		for i = 1, steps do waits[i] = 1.17 ^ i sum += waits[i] end
		local when = started + FLY
		for i = 1, steps - 1 do
			wheel.show((goal - 1 - (steps - i)) % #wheel.list + 1)
			when += waits[i] / (sum - waits[steps]) * SPIN
			while os.clock() < when do Run.RenderStepped:Wait() end
		end
		wheel.show(goal, true)
	else
		task.wait(FLY + SPIN)
	end
	-- it is here!
	local colors = {hex(look[1]), hex(look[2]), Color3.fromRGB(250, 250, 250)}
	if info.tier >= 5 then beam(at, hex(BEAM[info.tier])) end
	if not near then return end
	splash(at, colors, info.tier >= 5 and 34 or 20, 15 + info.tier)
	ring(at, hex(look[1]), 26 + info.tier * 3)
	task.delay(0.12, ring, at, hex(look[2]), 20 + info.tier * 3)
	task.delay(1.7, wheel.close)
	-- the bait gets eaten
	local from = os.clock()
	while os.clock() - from < info.eat do
		place(model, CFrame.new(at), math.max(0.05, 1 - (os.clock() - from) / info.eat))
		task.wait(0.1)
	end
	for _, b in ipairs(model) do b[1]:Destroy() end
end
RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, info) if kind == "bait" then task.spawn(run, info) end end)
