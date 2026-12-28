-- ShopUIKit (ServerStorage): the EggShop look as Edit-time builder helpers. Shared by Build.luau and MenusBuild.luau.
local ICON = {
	egg = "rbxassetid://98548893591379", catEggGold = "rbxassetid://82223524472981",
	dragonEggGold = "rbxassetid://119007583128536", dragonEgg = "rbxassetid://96507754264288",
	clock = "rbxassetid://112284857649151", gem = "rbxassetid://95185173526155",
	coin = "rbxassetid://123354190295979", luck = "rbxassetid://89711711787550", vip = "rbxassetid://79967576081450",
	crown = "rbxassetid://129164641959140", cat = "rbxassetid://100967702352276", dog = "rbxassetid://110693058775686",
	goldCat = "rbxassetid://93947615291207", goldDog = "rbxassetid://113568169574044", bunny = "rbxassetid://99379900882593", -- ChatGPT sheet 3
	rays = "rbxassetid://101267161684975",
	-- ChatGPT icon sheet (gpt_icons\sheet1.png, cut to 512 px)
	rainbowEgg = "rbxassetid://98341485895652", goldenEgg = "rbxassetid://78153728889137", chronosEgg = "rbxassetid://83689676450452",
	tickTockCat = "rbxassetid://99061721081017", clockworkPup = "rbxassetid://99737500924837", goldenHourCat = "rbxassetid://140527746406694",
	sandsOfTime = "rbxassetid://136874995868712", chronos = "rbxassetid://96541662152459", secretHunter = "rbxassetid://84432086527388", spark = "rbxasset://textures/particles/sparkles_main.dds",
}
local RBX = utf8.char(0xE002)
local INK = Color3.fromHex("1B1430")
local WHITE = Color3.new(1, 1, 1)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)
local LIME = { "E4FF5C", "A8EE24", "6EC20E" }
local function rgb(h) return Color3.fromHex(h) end

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props or {} do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(p, r) return new("UICorner", p, { CornerRadius = r == "full" and UDim.new(0.5, 0) or UDim.new(0, r) }) end
-- lihfolk-ignore: findfirstchild-chain (corner made by this builder just before)
local function round(o)
	o:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	local lip = o:FindFirstChild("Lip") if lip then lip:Destroy() end -- a half-height strip reads as a dark spot on a circle
end
local function stroke(p, t, c, tr)
	return new("UIStroke", p, { Thickness = t, Color = c or INK, Transparency = tr or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round })
end
local function grad(p, hexes, rot)
	local kp = {}
	for i, h in hexes do kp[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #hexes - 1), rgb(h)) end
	return new("UIGradient", p, { Color = ColorSequence.new(kp), Rotation = rot or 90 })
end
local function frame(p, name, x, y, w, h, color, props)
	local f = new("Frame", p, { Name = name, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or WHITE, BorderSizePixel = 0 })
	for k, v in props or {} do f[k] = v end
	return f
end
-- text: opts.stroke (Color3 | false), opts.shadow (dark copy a few px lower, named <name>Shadow)
local function text(p, name, str, x, y, w, h, size, props, opts)
	opts = opts or {}
	local function make(n, dy, isShadow)
		local t = new("TextLabel", p, { Name = n, Text = str, Position = UDim2.fromOffset(x, y + dy), Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 1, FontFace = FONT, TextSize = size, TextColor3 = WHITE, ZIndex = 3,
			TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center })
		for k, v in props or {} do t[k] = v end
		if isShadow then
			t.TextColor3 = INK
			t.ZIndex -= 1
		end
		if opts.stroke ~= false then
			new("UIStroke", t, { Thickness = math.max(1.6, size * 0.075), Color = opts.stroke or INK, LineJoinMode = Enum.LineJoinMode.Round })
		end
		return t
	end
	if opts.shadow then make(name .. "Shadow", math.max(2, math.floor(size * 0.07)), true) end
	return make(name, 0, false)
end
local function image(p, name, id, x, y, w, h, props)
	local i = new("ImageLabel", p, { Name = name, Image = id, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 2 })
	for k, v in props or {} do i[k] = v end
	return i
end
-- glossy top highlight + thin inner white rim: the premium layer every surface gets
local function gloss(p, r, alpha, frac)
	-- glass band: bright at the top, still visible at its lower edge so it reads as a reflection,
	-- plus a small specular pill on buttons and chips. The orb's Inner keeps a soft old-style fade.
	local small = p.Size.Y.Offset > 0 and p.Size.Y.Offset <= 80
	local orb = p.Name == "Inner"
	if not small and not orb then return end -- big cards: no glass box (looked like a stray light rectangle)
	local g = frame(p, "Gloss", 3, 3, 0, 0, WHITE, { Size = UDim2.new(1, -6, frac or 0.48, 0),
		BackgroundTransparency = orb and (alpha or 0.7) or (small and 0.45 or 0.6), ZIndex = 1 })
	corner(g, r == "full" and "full" or math.max(2, r - 3))
	new("UIGradient", g, { Rotation = 90, Transparency = orb and NumberSequence.new(0, 1)
		or NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) }) })
	local rim = frame(p, "Rim", 2, 2, 0, 0, WHITE, { Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, ZIndex = 1 })
	corner(rim, r == "full" and "full" or math.max(2, r - 2))
	stroke(rim, 1.5, WHITE, 0.55)
	return g
end
-- soft blurred drop shadow (9-slice blur texture fx\shadow.png), 26 px of blur round the shape, 4 px down
local function shadow(p, name, x, y, w, h, r, rot)
	return image(p, name .. "Shadow", "rbxassetid://114783625033022", x - 26, y - 16, w + 52, h + 52, { ImageColor3 = rgb("0A0620"),
		ImageTransparency = 0.3, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(100, 100, 156, 156), SliceScale = 0.4,
		Rotation = rot or 0, ZIndex = 0 })
end
-- card: shadow sibling + gradient body + ink outline. asButton makes the whole card clickable.
local function card(p, name, x, y, w, h, r, hexes, rot, asButton)
	shadow(p, name, x, y, w, h, r)
	local c
	if asButton then
		c = new("TextButton", p, { Name = name, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BorderSizePixel = 0 })
		c:SetAttribute("Juicy", true)
	else
		c = frame(p, name, x, y, w, h, WHITE)
	end
	corner(c, r)
	stroke(c, 3)
	grad(c, hexes, rot or 90)
	return c
end
-- chunky glossy button: dark lip under a gradient face, label child "Label"
local function button(p, name, str, x, y, w, h, hexes, size, props, labelColor)
	local r = math.min(14, math.floor(h / 2))
	shadow(p, name, x, y - 2, w, h, r)
	local b = new("TextButton", p, { Name = name, Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 })
	b:SetAttribute("Juicy", true)
	corner(b, r)
	stroke(b, 3)
	grad(b, hexes, 90)
	-- soft bottom shade (a gradient, not a hard strip)
	local lip = frame(b, "Lip", 0, 0, 0, 0, Color3.new(0, 0, 0), { Size = UDim2.new(1, 0, 0.55, 0), Position = UDim2.new(0, 0, 0.45, 0), ZIndex = 2 })
	corner(lip, r)
	new("UIGradient", lip, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.82) }) })
	gloss(b, r, 0.55, 0.5)
	text(b, "Label", str, 0, -2, 0, 0, size or 24, { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4,
		TextColor3 = labelColor or WHITE })
	for k, v in props or {} do b[k] = v end
	return b
end
local function chip(p, name, str, x, y, w, h, hexes, size, rot, opts)
	opts = opts or {}
	local c = frame(p, name, x, y, w, h, WHITE, { Rotation = rot or 0, ZIndex = 5 })
	corner(c, opts.r or 8)
	stroke(c, opts.rimT or 2.5, opts.rim or INK)
	grad(c, hexes, 90)
	gloss(c, opts.r or 8, 0.6, 0.5)
	text(c, "Label", str, 0, 0, 0, 0, size or 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6,
		TextColor3 = opts.color or WHITE }, { stroke = opts.stroke })
	return c
end
-- rainbow-rimmed orb holding an icon (featured eggs, secret hunter art)
local RAINBOW = { "FF4F6D", "FFB43B", "FFF25A", "5BEA6E", "4FD4FF", "8A5BFF", "FF4FD8", "FF4F6D" }
local function ring(p, name, x, y, d, icon, iconRot)
	local o = frame(p, name, x, y, d, d, WHITE, { ZIndex = 2 })
	corner(o, "full")
	stroke(o, 3)
	grad(o, RAINBOW, 45).Name = "Spin"
	local t = math.max(6, math.floor(d * 0.075))
	local inner = frame(o, "Inner", t, t, d - 2 * t, d - 2 * t, WHITE, { ZIndex = 2 })
	corner(inner, "full")
	stroke(inner, 2)
	grad(inner, { "5C74FF", "2A2E9A", "171A5C" }, 90) -- lit from the top, no dark crescent
	gloss(inner, "full", 0.72, 0.45)
	local pad = math.floor(d * 0.1)
	image(inner, "Icon", icon, pad, pad, d - 2 * t - 2 * pad, d - 2 * t - 2 * pad, { ZIndex = 3, Rotation = iconRot or 0 })
	return o
end
local function strike(p, str, x, y, w, size)
	local t = text(p, "Was", str, x, y, w, size + 4, size, { TextColor3 = rgb("FFD0D0"), TextXAlignment = Enum.TextXAlignment.Center })
	-- slanted strike sized to the text, rounded, with an ink edge (a flat full-width bar read as a stray line)
	local tw = game:GetService("TextService"):GetTextSize(str, size, Enum.Font.FredokaOne, Vector2.new(1000, 100)).X + 6
	local s = frame(t, "Strike", 0, 0, tw, 3, rgb("FF3B3B"), { ZIndex = 5, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0), Rotation = -10 })
	corner(s, "full")
	stroke(s, 1, rgb("5A0614"))
	return t
end


return { ICON = ICON, RBX = RBX, INK = INK, WHITE = WHITE, FONT = FONT, LIME = LIME, rgb = rgb, new = new, corner = corner, round = round,
	stroke = stroke, grad = grad, frame = frame, text = text, image = image, gloss = gloss, shadow = shadow, card = card, button = button,
	chip = chip, ring = ring, strike = strike }
