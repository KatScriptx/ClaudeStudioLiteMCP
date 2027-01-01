-- Opening a crate: it drops in, shakes, bursts, baits spin by, and it stops on the one you got. The server already chose it.
-- Also the light when the Kitsune comes to a Moon Berry
local RS, Tween, Run = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local Baits = require(RS:WaitForChild("Modules"):WaitForChild("Baits"))
local hud = RS:WaitForChild("HudFunction")
local hex = Color3.fromHex
local INK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local SPIN = 2.2 -- seconds
local RARITY = {"Common", "Rare", "Epic", "Golden", "Mythic", [7] = "Secret"}
local LOOK = {{"E4E6EC", "8D929C"}, {"5FD6FF", "1470D0"}, {"D59BFF", "7A1FE0"}, {"FFE14A", "E08A00"}, {"FF8FB0", "E0104A"}, [7] = {"FFE97A", "F27A12"}}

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
local MID = Vector2.new(0.5, 0.5)

local gui = make("ScreenGui", {Name = "CrateShow", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))
local dim = make("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = hex("080B1E"), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1)}, gui)
local stage = make("Frame", {BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(600, 480), ZIndex = 2}, gui)
local fit = make("UIScale", {}, stage)

local function label(p, str, size, y, h, z)
	local t = make("TextLabel", {BackgroundTransparency = 1, Text = str, FontFace = HEAVY, TextSize = size, TextColor3 = WHITE, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.new(1, 0, 0, h), ZIndex = z or 6}, p)
	make("UIStroke", {Thickness = math.clamp(size * 0.085, 2, 4.5), Color = INK}, t)
	return t
end
local function block(class, p, x, y, w, h, look, z)
	local o = make(class, {BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z}, p)
	if class == "TextButton" then o.Text, o.AutoButtonColor = "", false end
	make("UIStroke", {Thickness = 5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
	make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(look[1]), hex(look[2]))}, o)
	make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://6927295847", ImageTransparency = 0.82, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(w / math.floor(w / 24 + 0.5) * 4, h / math.floor(h / 24 + 0.5) * 4), Size = UDim2.fromScale(1, 1), ZIndex = z}, o)
	return o
end
local function button(x, w, str, look)
	local b = block("TextButton", stage, x, 442, w, 58, look, 8)
	make("Frame", {BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0.32, 0), ZIndex = 8}, b)
	local t = label(b, str, 24, 0, 56, 9)
	local s = make("UIScale", {Scale = 0.6}, b)
	tween(s, 0.3, {Scale = 1}, Enum.EasingStyle.Back)
	return b, t
end

-- little squares that fly out of the middle
local function burst(colors, n, power)
	for i = 1, n do
		local a, far = i / n * math.pi * 2 + math.random() * 0.5, power * (0.5 + math.random() * 0.7)
		local px = math.random(10, 24)
		local f = make("Frame", {BackgroundColor3 = colors[i % #colors + 1], BorderSizePixel = 0, AnchorPoint = MID, Position = UDim2.fromOffset(300, 190), Size = UDim2.fromOffset(px, px), Rotation = math.random(0, 90), ZIndex = 7}, stage)
		make("UIStroke", {Thickness = 3, Color = INK}, f)
		tween(f, 0.55, {Position = UDim2.fromOffset(300 + math.cos(a) * far, 190 + math.sin(a) * far), Rotation = f.Rotation + math.random(-220, 220)}, Enum.EasingStyle.Quart)
		task.delay(0.35, function() tween(f, 0.4, {Size = UDim2.new()}, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Connect(function() f:Destroy() end) end)
	end
end

local showing
local function close()
	showing = nil
	tween(dim, 0.2, {BackgroundTransparency = 1})
	gui.Enabled = false
	stage:ClearAllChildren()
	fit = make("UIScale", {}, stage)
end

local function open(info)
	local me = {}
	showing = me
	stage:ClearAllChildren()
	local view = workspace.CurrentCamera.ViewportSize
	fit = make("UIScale", {Scale = math.clamp(math.min(view.X / 700, view.Y / 520), 0.4, 1.5)}, stage)
	gui.Enabled = true
	tween(dim, 0.2, {BackgroundTransparency = 0.35})
	local crate, got = Baits.Crates[info.crate], Baits.List[info.key]
	local skip = false
	local tap = dim.Activated:Connect(function() skip = true end)
	local function over() return showing ~= me end
	local function pause(t)
		local till = os.clock() + t
		while os.clock() < till and not skip and not over() do Run.RenderStepped:Wait() end
	end

	-- the crate drops in and shakes harder and harder
	local box = make("ImageLabel", {BackgroundTransparency = 1, Image = crate.Icon, ScaleType = Enum.ScaleType.Fit, AnchorPoint = MID, Position = UDim2.fromOffset(300, -160), Size = UDim2.fromOffset(250, 250), ZIndex = 5}, stage)
	tween(box, 0.5, {Position = UDim2.fromOffset(300, 200)}, Enum.EasingStyle.Bounce)
	pause(0.55)
	local from = os.clock()
	while os.clock() - from < 0.75 and not skip and not over() do
		local k = (os.clock() - from) / 0.75
		box.Rotation = math.sin(os.clock() * 42) * (3 + 11 * k)
		box.Size = UDim2.fromOffset(250 + 36 * k, 250 + 36 * k)
		Run.RenderStepped:Wait()
	end
	if over() then return tap:Disconnect() end
	box:Destroy()
	burst({hex("C98345"), hex("8A4D24"), hex("FFE2B0")}, 16, 250)

	-- the baits spin by, slower and slower
	local list = {}
	for _, item in ipairs(crate.Items) do table.insert(list, item[1]) end
	table.insert(list, crate.Secret[1])
	local goal = table.find(list, info.key) or #list
	local card = block("Frame", stage, 300, 190, 216, 216, LOOK[1], 4)
	local grow = make("UIScale", {}, card)
	local pic = make("ImageLabel", {BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.82, 0.82), ZIndex = 5}, card)
	local q = label(card, "???", 64, 72, 72, 6)
	local name = label(stage, "", 38, 312, 44)
	local function face(key, final)
		local bait = Baits.List[key]
		local hidden = key == crate.Secret[1] and not final
		local look = LOOK[bait.Tier]
		card.UIGradient.Color = ColorSequence.new(hex(look[1]), hex(look[2]))
		pic.Image, pic.ImageColor3, q.Visible = bait.Icon, hidden and INK or WHITE, hidden
		name.Text = hidden and "???" or bait.Name
	end
	local steps, sum = 19, 0
	for i = 1, steps - 1 do sum += 1.17 ^ i end
	for i = 1, steps - 1 do
		if skip or over() then break end
		face(list[(goal - 1 - (steps - i)) % #list + 1])
		card.Position = UDim2.fromOffset(300, 170)
		tween(card, 0.1, {Position = UDim2.fromOffset(300, 190)})
		pause(1.17 ^ i / sum * SPIN)
	end
	tap:Disconnect()
	if over() then return end

	-- this is it!
	local look = LOOK[got.Tier]
	face(info.key, true)
	local rays = make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://113191300303143", ImageColor3 = hex(look[1]), ImageTransparency = 0.25, AnchorPoint = MID, Position = UDim2.fromOffset(300, 190), Size = UDim2.fromOffset(200, 200), ZIndex = 1}, stage)
	tween(rays, 0.4, {Size = UDim2.fromOffset(900, 900)}, Enum.EasingStyle.Back)
	burst({hex(look[1]), hex(look[2]), WHITE}, got.Tier >= 5 and 40 or 22, 200 + got.Tier * 25)
	card.Position = UDim2.fromOffset(300, 190)
	grow.Scale = 1.3
	tween(grow, 0.45, {Scale = 1.08}, Enum.EasingStyle.Back)
	local top = label(stage, RARITY[got.Tier]:upper(), 26, 22, 34)
	top.TextColor3 = hex(look[1])
	local level, before = Baits.Level(info.count), Baits.Level(info.before)
	local need = Baits.NEED[level + 1]
	local news = info.spare and "You have the max!  +$" .. info.spare or before == 0 and "NEW!" or level > before and "LEVEL " .. level .. "!" or info.count .. " of " .. need .. " for level " .. level + 1
	label(stage, news, 24, 352, 30)
	label(stage, got.Text(got, level), 18, 381, 26)
	task.wait(0.35)
	if over() then return end
	local more = info.left > 0 or crate.Cash ~= nil
	local ok = button(more and 196 or 300, 190, "OK", {"8FD8FF", "1F78DC"})
	ok.Activated:Connect(close)
	if more then
		local again, text = button(408, 210, info.left > 0 and "AGAIN (" .. info.left .. ")" or "AGAIN $" .. crate.Cash, {"B6F57C", "2FA81F"})
		local busy
		again.Activated:Connect(function()
			if busy then return end
			busy = true
			local state = hud:InvokeServer("open:" .. info.crate)
			if state and state.note then
				text.Text = "Not enough!"
				task.wait(1.2)
				if text.Parent then text.Text = "AGAIN $" .. (crate.Cash or 0) end
			end
			busy = false
		end)
	end
end

-- blocks, a ring and a beam of light in the world
local folder = make("Folder", {Name = "CrateShow"}, workspace)
local function part(size, cf, color, props)
	local p = make("Part", {Size = size, CFrame = cf, Color = color, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Plastic}, nil)
	for k, v in pairs(props or {}) do p[k] = v end
	p.Parent = folder
	return p
end
local function visit(at)
	local colors = {hex("C79BFF"), hex("5A35C8"), hex("F5F5FA")}
	local up = CFrame.new(at + Vector3.new(0, 211, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	for _, b in ipairs({{5, hex("9B6BFF"), 0.5}, {2, WHITE, 0.4}}) do
		local p = part(Vector3.new(400, 0.2, 0.2), up, b[2], {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = b[3]})
		tween(p, 0.35, {Size = Vector3.new(400, b[1], b[1])}, Enum.EasingStyle.Back)
		task.delay(7, function() tween(p, 1.2, {Size = Vector3.new(400, 0.1, 0.1), Transparency = 1}).Completed:Connect(function() p:Destroy() end) end)
	end
	local ring = part(Vector3.new(0.3, 3, 3), CFrame.new(at + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.pi / 2), colors[1], {Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.3})
	tween(ring, 0.6, {Size = Vector3.new(0.3, 46, 46), Transparency = 1}).Completed:Connect(function() ring:Destroy() end)
	local bits = {}
	for i = 1, 34 do
		local a = i / 34 * math.pi * 2
		bits[i] = {p = part(Vector3.one, CFrame.new(at), colors[i % 3 + 1]), v = Vector3.new(math.cos(a), 0, math.sin(a)) * (10 + math.random() * 14) + Vector3.new(0, 22 + math.random() * 14, 0), pos = at + Vector3.new(0, 1, 0)}
	end
	local t = 0
	while t < 1 do
		local dt = Run.RenderStepped:Wait()
		t += dt
		for _, b in ipairs(bits) do
			b.v -= Vector3.new(0, 70 * dt, 0)
			b.pos += b.v * dt
			if b.pos.Y < at.Y + 0.3 then b.pos, b.v = Vector3.new(b.pos.X, at.Y + 0.3, b.pos.Z), b.v * Vector3.new(0.6, -0.35, 0.6) end
			b.p.CFrame = CFrame.new(b.pos) * CFrame.Angles(t * 7, t * 5, 0)
			b.p.Size = Vector3.one * math.clamp((1 - t) * 3, 0.05, 1)
		end
	end
	for _, b in ipairs(bits) do b.p:Destroy() end
end

RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, info)
	if kind == "opened" then open(info) elseif kind == "visit" then visit(info) end
end)
-- the pictures load now, so they are there when the first crate opens
task.spawn(function()
	local all = {"rbxassetid://113191300303143"}
	for _, b in pairs(Baits.List) do table.insert(all, b.Icon) end
	for _, c in pairs(Baits.Crates) do table.insert(all, c.Icon) end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(all) end)
end)
