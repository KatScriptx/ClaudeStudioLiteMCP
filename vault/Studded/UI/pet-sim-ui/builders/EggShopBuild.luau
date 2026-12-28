-- EggShop builder v2 (Edit time; run via loadstring). 1:1 with the Pet-Sim style reference:
-- no window body, cards float over a blurred dim; lime tabs/prices, glossy cards with inner rims,
-- drop shadows, text shadows. Design canvas 1090 x 610, fitted by EggShopClient.
-- Icons = FOLK Icon Pack uploads. Rebuild = run again (replaces the old gui). v1 = Build_v1.luau.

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

----------------------------------------------------------------------------- root
local SG = game:GetService("StarterGui")
local NAME = ... or "EggShop" -- loadstring(src)("EggShop_Test") builds a test copy beside the real one
local old = SG:FindFirstChild(NAME)
if old then old:Destroy() end
local gui = new("ScreenGui", nil, { Name = NAME, IgnoreGuiInset = true, ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 20 })

-- HUD open button (left middle): clear holder (the clickable part) with a soft shadow, a glossy orange face,
-- spinning rays clipped by a CanvasGroup, a glow behind the egg, a big inked label and a red "!" badge
local open = new("ImageButton", gui, { Name = "OpenButton", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 66, 0.5, -38),
	Size = UDim2.fromOffset(84, 84), BackgroundTransparency = 1, AutoButtonColor = false, Image = "" })
-- same size and layout as the Menus squares; MenusClient gives it press + column magnify (no Juicy here)
shadow(open, "Face", 0, 5, 84, 84, 22)
do -- tight contact shadow: stays inside the 12 px rail gap (a full soft shadow darkened the neighbour squares)
	local fs = open.FaceShadow
	fs.Position, fs.Size, fs.SliceScale = UDim2.fromOffset(-5, 3), UDim2.fromOffset(94, 93), 0.3
end
local face = frame(open, "Face", 0, 0, 84, 84, WHITE, { ZIndex = 1 })
corner(face, 22)
stroke(face, 4)
grad(face, { "FFF08A", "FFC23A", "F5901A", "E06A10" }, 90)
local rayClip = new("CanvasGroup", face, { Name = "RayClip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 })
corner(rayClip, 22)
image(rayClip, "Rays", ICON.rays, -46, -46, 176, 176, { ImageColor3 = WHITE, ImageTransparency = 0.55, ZIndex = 1 })
image(face, "Glow", "rbxassetid://80473494275811", -6, -12, 96, 88, { ImageColor3 = rgb("FFF6C8"), ImageTransparency = 0.25, ZIndex = 2 })
image(face, "Icon", ICON.rainbowEgg, 10, -2, 64, 64, { ZIndex = 3, Rotation = -10 })
local lbl = text(face, "Label", "Shop", -6, 52, 96, 30, 23, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
lbl.UIStroke.Thickness = 3
local badge = frame(open, "Badge", 64, -8, 26, 26, WHITE, { ZIndex = 5 })
corner(badge, "full")
stroke(badge, 3)
grad(badge, { "FF7A86", "F23A4E", "B5102A" }, 90)
text(badge, "Label", "!", 0, -1, 26, 26, 20, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 })

local dim = frame(gui, "Dim", 0, 0, 0, 0, rgb("05081A"), { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.25, Visible = false })

local W, H = 1090, 610
local win = frame(gui, "Window", 0, 0, W, H, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false })
new("UIScale", win, { Name = "Fit" })
local body = frame(win, "Body", 0, 0, W, H, WHITE, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }) -- centre anchor: pop grows from the middle
new("UIScale", body, { Name = "Pop" })

----------------------------------------------------------------------------- header row
text(body, "Title", "Shop", 14, 10, 160, 58, 52, nil, { shadow = true })

local NAVY = { "24566E", "173A4D", "102A39" }
shadow(body, "Tabs", 182, 14, 590, 52, 26)
local tabs = frame(body, "Tabs", 182, 14, 590, 52, WHITE, { ClipsDescendants = true }) -- keeps the sliding pill inside
corner(tabs, 26)
stroke(tabs, 3)
grad(tabs, NAVY, 90)
local trim = frame(tabs, "Rim", 2, 2, 0, 0, WHITE, { Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1 })
corner(trim, 24)
stroke(trim, 1.5, WHITE, 0.8)
local TABS = { { "Featured", ICON.gem }, { "Eggs", ICON.rainbowEgg }, { "Passes", "rbxassetid://79245885922094" }, { "Tokens", "rbxassetid://113352050956740" } }
for i, t in TABS do
	local b = new("TextButton", tabs, { Name = "Tab_" .. t[1], Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(6 + (i - 1) * 145, 6),
		Size = UDim2.fromOffset(140, 40), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2 })
	b:SetAttribute("Juicy", true)
	b:SetAttribute("Tab", t[1])
	local on = frame(b, "On", 0, 0, 140, 40, WHITE, { Visible = i == 1, ZIndex = 2 })
	corner(on, 20)
	stroke(on, 2.5)
	grad(on, LIME, 90)
	gloss(on, 20, 0.5, 0.5)
	-- icon + label centred as one group in the pill
	local tw = game:GetService("TextService"):GetTextSize(t[1], 18, Enum.Font.FredokaOne, Vector2.new(1000, 100)).X
	local x0 = math.floor((140 - (36 + tw)) / 2)
	image(b, "Icon", t[2], x0, 5, 30, 30, { ZIndex = 4, Rotation = -8 })
	text(b, "Label", t[1], x0 + 36, 0, tw + 6, 40, 18, { ZIndex = 5 })
end

shadow(body, "Currency", 790, 16, 182, 48, 24)
local cur = frame(body, "Currency", 790, 16, 182, 48, WHITE)
corner(cur, 24)
stroke(cur, 3)
grad(cur, NAVY, 90)
image(cur, "Icon", ICON.gem, 4, 3, 42, 42, { ZIndex = 3, Rotation = -10 })
text(cur, "Amount", "0", 52, 0, 80, 48, 26)
round(button(cur, "Plus", "+", 138, 6, 36, 36, LIME, 30))

-- glossy red rounded-square X: built flat inside a CanvasGroup (shadow, face, gloss, glyph), then the whole
-- group is tilted as one picture, so every layer turns together. Close = the clickable holder.
local close = button(body, "Close", "X", 996, 8, 62, 60, { "FF7A86", "F23A4E", "B5102A" }, 38)
body.CloseShadow:Destroy()
for _, k in close:GetChildren() do k:Destroy() end
close.BackgroundTransparency, close.Size, close.Position, close.Rotation = 1, UDim2.fromOffset(80, 80), UDim2.fromOffset(987, 2), 8
if close:IsA("TextButton") then close.Text = "" end
local art = new("CanvasGroup", close, { Name = "Art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local xs = frame(art, "Shadow", 9, 12, 62, 60, rgb("0A0620"), { BackgroundTransparency = 0.5 })
corner(xs, 16)
local xf = frame(art, "Face", 9, 6, 62, 60, WHITE, { ZIndex = 2 })
corner(xf, 16)
stroke(xf, 3.5, rgb("5A0614"))
grad(xf, { "FF7A86", "F23A4E", "B5102A" }, 90)
local xg = frame(xf, "Gloss", 4, 4, 0, 0, WHITE, { Size = UDim2.new(1, -8, 0.46, 0), BackgroundTransparency = 0.35, ZIndex = 2 })
corner(xg, 12)
new("UIGradient", xg, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }) })
local xl = text(xf, "Label", "X", 0, 0, 62, 60, 38, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
xl.UIStroke.Color, xl.UIStroke.Thickness = rgb("6A0818"), 3.2

----------------------------------------------------------------------------- featured carousel
local feat = card(body, "Featured", 14, 86, 712, 222, 18, { "3F7DFF", "8A4DFF", "D44DEA", "FF5FC8" }, 0)
-- lihfolk-ignore: findfirstchild-chain (card() always adds the gradient)
feat:FindFirstChildOfClass("UIGradient").Name = "Rainbow"
local shine = frame(feat, "Shine", 0, 0, 712, 222, WHITE, { BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1 })
local band = frame(shine, "Band", -200, -60, 80, 400, WHITE, { BackgroundTransparency = 0.55, Rotation = 22, ZIndex = 1 })
new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(1, 1) }) })
gloss(feat, 18, 0.82, 0.42)
chip(feat, "Tag", "FEATURED PASS", 22, 16, 120, 22, { "FFE884", "FFC22E", "F29A12" }, 12, 0, { color = rgb("5A2A00"), stroke = false, r = 6 })
text(feat, "OfferTitle", "Magic Eggs!", 22, 42, 420, 60, 52, nil, { shadow = true })
text(feat, "OfferSub", "1 in 20 Golden and 1 in 100 Shiny on every hatch", 24, 102, 440, 22, 16)
button(feat, "BuyMain", RBX .. " 1,799", 20, 150, 140, 54, LIME, 30):SetAttribute("Buy", "MagicEggs")
local gift = button(feat, "BuyGift", "1,799", 172, 157, 116, 44, { "FFE45C", "FFB52B", "F08A16" }, 22)
gift:SetAttribute("Buy", "MagicEggsGift")
gift.Label.Position = UDim2.fromOffset(40, -2)
gift.Label.Size = UDim2.new(1, -48, 1, 0)
image(gift, "Icon", ICON.gem, 10, 7, 30, 30, { ZIndex = 5, Rotation = -10 })

local art = frame(feat, "Art", 380, 0, 332, 222, WHITE, { BackgroundTransparency = 1, ZIndex = 2 })
image(art, "Glow", ICON.spark, 40, -10, 260, 230, { ImageTransparency = 0.35, ZIndex = 2 })
-- free-standing eggs (ring() with the orb hidden), big middle one in front
local function bare(o, d)
	o.BackgroundTransparency = 1
	o:FindFirstChildOfClass("UIStroke").Enabled = false
	local inner = o.Inner
	inner.BackgroundTransparency = 1
	inner:FindFirstChildOfClass("UIStroke").Enabled = false
	inner.Gloss.Visible, inner.Rim.Visible = false, false
	inner.Size, inner.Position = UDim2.fromOffset(d, d), UDim2.fromOffset(0, 0)
	inner.Icon.Size, inner.Icon.Position = UDim2.fromOffset(d * 1.15, d * 1.15), UDim2.fromOffset(-d * 0.075, -d * 0.075)
end
bare(ring(art, "EggB", 26, 62, 100, ICON.goldenEgg, -8), 100)
bare(ring(art, "EggC", 206, 62, 100, ICON.rainbowEgg, 10), 100)
bare(ring(art, "EggA", 86, -2, 160, ICON.rainbowEgg), 160)
for i, s in { { 30, 40, 26 }, { 262, 34, 20 }, { 160, 168, 18 }, { 300, 150, 24 } } do
	image(art, "Sparkle" .. i, ICON.spark, s[1], s[2], s[3], s[3], { ZIndex = 4 })
end
local pager = frame(feat, "Pager", 552, 176, 150, 36, rgb("1A1F4A"), { BackgroundTransparency = 0.25, ZIndex = 5 })
corner(pager, 18)
stroke(pager, 2.5)
for _, a in { { "Prev", 3, "<" }, { "Next", 117, ">" } } do
	local b = button(pager, a[1], a[3], a[2], 3, 30, 30, { "5A66CC", "2A2F7A" }, 22, { ZIndex = 6 })
	round(b)
	pager[a[1] .. "Shadow"].Visible = false
end
local dots = frame(pager, "Dots", 36, 0, 78, 36, WHITE, { BackgroundTransparency = 1, ZIndex = 6 })
new("UIListLayout", dots, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.Name })
for i = 1, 3 do
	local d = frame(dots, "Dot" .. i, 0, 0, i == 1 and 26 or 10, 10, WHITE, { ZIndex = 7, BackgroundTransparency = i == 1 and 0 or 0.5 })
	corner(d, 5)
end

----------------------------------------------------------------------------- side offers
local cA = card(body, "OfferChronos", 740, 86, 336, 104, 16, { "FFE07A", "FFC048", "F08C25" }, 90, true)
cA:SetAttribute("Buy", "ChronosEgg")
gloss(cA, 16, 0.7, 0.45)
image(cA, "Icon", ICON.chronosEgg, 8, 3, 98, 98, { ZIndex = 4, Rotation = -6 })
text(cA, "Title", "Chronos Egg", 110, 6, 220, 36, 30, nil, { shadow = true })
text(cA, "Sub", "Exclusive pets · 2% Secret", 112, 40, 220, 18, 14)
chip(cA, "Timer", "Limited time", 110, 66, 106, 26, { "6A3612", "4A2208" }, 14, 0, { r = 13 })
text(cA, "Label", "From " .. RBX .. " 399", 222, 66, 108, 26, 18, { TextXAlignment = Enum.TextXAlignment.Center })

local cB = card(body, "OfferHunter", 740, 202, 336, 106, 16, { "5A2AAE", "3A1878", "22104A" }, 90)
gloss(cB, 16, 0.82, 0.42)
ring(cB, "Art", 12, 12, 82, ICON.secretHunter)
chip(cB, "Sale", "SALE!", -12, -12, 64, 26, { "FF7A8E", "FF3B5C", "D81A40" }, 16, -14)
grad(text(cB, "Title", "Secret Hunter!", 106, 6, 226, 36, 30, nil, { shadow = true }), { "B4FFE6", "5BF2C9", "3FC8FF" }, 90)
text(cB, "Sub", "10% easier to hatch secrets", 108, 40, 226, 18, 14)
button(cB, "Buy", RBX .. " 399", 106, 64, 104, 34, LIME, 20):SetAttribute("Buy", "SecretHunter")
strike(cB, RBX .. " 999", 218, 70, 76, 16)

----------------------------------------------------------------------------- exclusive egg card
local ex = card(body, "Exclusive", 14, 322, 1062, 270, 18, { "F2A23A", "FFD85E", "FFC24A", "F58A2E", "DD4F1C" }, 0)
gloss(ex, 18, 0.82, 0.42)
local artBox = frame(ex, "ArtBox", 6, 6, 226, 258, WHITE, { ClipsDescendants = true, ZIndex = 2 })
corner(artBox, 14)
stroke(artBox, 3)
grad(artBox, { "7A3A14", "4A2008", "2A1206" }, 90)
image(artBox, "Rays", ICON.rays, -97, -81, 420, 420, { ImageColor3 = rgb("FFD98A"), ImageTransparency = 0.6, ZIndex = 2 })
image(artBox, "Egg", ICON.chronosEgg, 22, 14, 182, 182, { ZIndex = 3 })
chip(artBox, "Timer", "Limited time", 18, 214, 190, 34, { "3A1C0A", "24100A" }, 18, 0, { r = 17 })
chip(ex, "Limited", "LIMITED!", 8, 8, 104, 30, { "FF7AA6", "FF3D7A", "D81A58" }, 17, -10)
text(ex, "Title", "Chronos Egg", 250, 16, 290, 58, 50, nil, { shadow = true })
chip(ex, "Exclusive", "EXCLUSIVE", 542, 26, 130, 38, { "C77CFF", "9A3CFF", "6C1FD0" }, 20, 0, { rimT = 3, r = 12 })
text(ex, "Sub", "Exclusive pets you can only get from this egg", 252, 76, 470, 22, 16)
local LINEUP = {
	{ "Tick Tock Cat", ICON.tickTockCat, "45%", "FFFFFF", 40, 78 }, { "Clockwork Pup", ICON.clockworkPup, "30%", "FFFFFF", 138, 76 },
	{ "Golden Hour Cat", ICON.goldenHourCat, "15%", "8CF2FF", 240, 94 }, { "Sands of Time", ICON.sandsOfTime, "Mythic · 8%", "FF7AD6", 360, 114 },
	{ "Chronos", ICON.chronos, "Secret · 2%", "FF5A5A", 492, 150 },
}
local row = frame(ex, "Lineup", 238, 100, 572, 166, WHITE, { BackgroundTransparency = 1, ZIndex = 2 })
for i, p in LINEUP do
	local cx, s = p[5], p[6]
	local sw = math.max(s, 104)
	local slot = frame(row, "Pet" .. i, cx - sw / 2, 0, sw, 166, WHITE, { BackgroundTransparency = 1, ZIndex = 2 })
	-- soft oval contact shadow (radial glow texture tinted dark), not a flat bar
	image(slot, "Shadow", "rbxassetid://80473494275811", sw / 2 - s * 0.5, 104, s, 22, { ImageColor3 = rgb("3A1A00"), ImageTransparency = 0.35, ZIndex = 2 })
	image(slot, "Icon", p[2], (sw - s) / 2, 118 - s, s, s, { ZIndex = 3 })
	text(slot, "Name", p[1], 0, 126, sw, 18, 13, { TextXAlignment = Enum.TextXAlignment.Center })
	text(slot, "Chance", p[3], 0, 144, sw, 18, 14, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = rgb(p[4]) })
end
for i, s in { { 300, 120, 22 }, { 418, 86, 18 }, { 560, 70, 26 }, { 700, 200, 20 } } do
	image(ex, "Sparkle" .. i, ICON.spark, s[1], s[2], s[3], s[3], { ZIndex = 4 })
end

-- buy column
local col = frame(ex, "BuyColumn", 818, 16, 232, 240, WHITE, { BackgroundTransparency = 1, ZIndex = 2 })
shadow(col, "Header", 0, 0, 232, 46, 12)
local hd = frame(col, "Header", 0, 0, 232, 46, WHITE, { ZIndex = 2 })
corner(hd, 12)
stroke(hd, 3)
grad(hd, { "6A3214", "4A200A", "321406" }, 90)
text(hd, "Have", "You have 0", 12, 0, 130, 46, 18)
button(hd, "Open", "Open", 146, 7, 80, 32, { "8CE4FF", "3AAEF5", "1E78D8" }, 19)
local function eggRow(name, y, label, price, buyId)
	local r = card(col, name, 0, y, 232, 50, 12, { "FFFFFF", "F2F3F8", "DADDEA" }, 90)
	gloss(r, 12, 0.4, 0.45)
	text(r, "What", label, 14, 0, 110, 50, 22, { TextColor3 = rgb("2A1A3A") }, { stroke = false })
	button(r, "Buy", RBX .. " " .. price, 136, 7, 90, 36, LIME, 19):SetAttribute("Buy", buyId)
	return r
end
eggRow("Buy1", 56, "1 Egg", "399", "Chronos1")
eggRow("Buy3", 114, "3 Eggs", "1,200", "Chronos3")
local r10 = eggRow("Buy10", 186, "10 Eggs", "3,200", "Chronos10")
r10.What.Position = UDim2.fromOffset(14, -10) -- clear of the struck price (layout check TEXT_ON_TEXT)
strike(r10, RBX .. " 4,000", 12, 31, 74, 13)
chip(r10, "Best", "BEST VALUE", 12, -14, 96, 20, { "FFE884", "FFC22E", "F29A12" }, 12, 0, { color = rgb("5A2A00"), stroke = false, r = 6 })

----------------------------------------------------------------------------- tab pages (Eggs / Passes / Tokens)
-- Each page is Body.Page_<Tab> at the content area (14, 86, 1062 x 506); EggShopClient shows one per tab.
-- Images with attribute Float bob, images named Rays spin (client).
local function A(n) return "rbxassetid://" .. n end
local PI = { -- ChatGPT icon sheet 2 (gpt_icons\sheet2.png)
	VIP = A(79245885922094), Luck = A(113671311658698), Triple = A(101149024367884), Auto = A(104512217517670),
	Fast = A(104827901009913), Storage = A(133514507209581),
	Gems1 = A(135300849520774), Gems2 = A(95886977067409), Gems3 = A(113352050956740), Gems4 = A(140190059782498),
	Gems5 = A(80334449773763), Gems6 = A(112834840460752),
}
local function page(name)
	return frame(body, "Page_" .. name, 14, 86, 1062, 506, WHITE, { BackgroundTransparency = 1, Visible = false })
end
local function rayBox(p, x, y, w, h, tint, icon, isz)
	local box = frame(p, "ArtBox", x, y, w, h, WHITE, { ClipsDescendants = true, ZIndex = 2 })
	corner(box, 14)
	stroke(box, 2.5)
	grad(box, { "000000", "000000" }, 90)
	box.BackgroundTransparency = 0.72
	local rs = math.max(w, h) * 1.6
	image(box, "Rays", ICON.rays, (w - rs) / 2, (h - rs) / 2, rs, rs, { ImageColor3 = rgb(tint), ImageTransparency = 0.55, ZIndex = 2 })
	local ic = image(box, "Icon", icon, (w - isz) / 2, (h - isz) / 2, isz, isz, { ZIndex = 3 })
	ic:SetAttribute("Float", true)
	return box
end
local function gemAmount(p, name, str, x, y, w, size)
	local h = size + 10
	local hold = frame(p, name, x, y, w, h, WHITE, { BackgroundTransparency = 1, ZIndex = 3 })
	new("UIListLayout", hold, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	image(hold, "Icon", ICON.gem, 0, 0, h, h, { ZIndex = 4, Rotation = -10, LayoutOrder = 1 })
	text(hold, "Label", str, 0, 0, 0, h, size, { ZIndex = 4, AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 2 })
	return hold
end

-- EGGS: 4 egg cards, art in rays, price, top-3 odds, Open x1 / x3 / Auto
local EGGS = {
	{ id = "Basic", name = "Basic Egg", icon = ICON.egg, col = { "9CDCFF", "4FA8F5", "2A6FD6" }, tint = "D8F0FF", price = "250",
		pets = { { ICON.cat, "60%" }, { ICON.dog, "35%" }, { ICON.goldCat, "5%" } } },
	{ id = "Golden", name = "Golden Egg", icon = ICON.goldenEgg, col = { "FFE57A", "FFC02E", "E88A12" }, tint = "FFF2B0", price = "2,500",
		pets = { { ICON.goldCat, "50%" }, { ICON.goldDog, "40%" }, { ICON.goldenHourCat, "10%" } } },
	{ id = "Rainbow", name = "Rainbow Egg", icon = ICON.rainbowEgg, col = { "C79CFF", "9A5CFF", "E25AD8" }, tint = "FFD6FA", price = "25K",
		pets = { { ICON.goldenHourCat, "55%" }, { ICON.sandsOfTime, "40%" }, { ICON.chronos, "5%" } } },
	{ id = "Chronos", name = "Chronos Egg", icon = ICON.chronosEgg, col = { "FFD27A", "F5962E", "D8581C" }, tint = "FFE2A0", robux = "399",
		pets = { { ICON.tickTockCat, "45%" }, { ICON.sandsOfTime, "8%" }, { ICON.chronos, "2%" } } },
}
local pEggs = page("Eggs")
for i, e in EGGS do
	local x = (i - 1) * 270
	local c = card(pEggs, "Egg_" .. e.id, x, 0, 252, 500, 18, e.col, 90)
	gloss(c, 18, 0.8, 0.35)
	rayBox(c, 10, 10, 232, 190, e.tint, e.icon, 168)
	if e.robux then chip(c, "Tag", "EXCLUSIVE", 16, 18, 112, 28, { "C77CFF", "9A3CFF", "6C1FD0" }, 15, -8).ZIndex = 6 end
	text(c, "Title", e.name, 0, 204, 252, 38, 30, { TextXAlignment = Enum.TextXAlignment.Center }, { shadow = true })
	if e.robux then
		text(c, "Price", RBX .. " " .. e.robux, 0, 242, 252, 30, 24, { TextXAlignment = Enum.TextXAlignment.Center })
	else
		gemAmount(c, "Price", e.price, 0, 240, 252, 24)
	end
	local odds = frame(c, "Odds", 12, 280, 228, 104, WHITE, { ZIndex = 2 })
	corner(odds, 14)
	stroke(odds, 2.5)
	grad(odds, { "000000", "000000" }, 90)
	odds.BackgroundTransparency = 0.75
	for k, p in e.pets do
		local sx = 6 + (k - 1) * 74
		local slot = frame(odds, "Pet" .. k, sx, 4, 70, 96, WHITE, { BackgroundTransparency = 1, ZIndex = 3 })
		local ic = image(slot, "Icon", p[1], 5, 0, 60, 60, { ZIndex = 4 })
		ic:SetAttribute("Float", true)
		text(slot, "Chance", p[2], 0, 64, 70, 26, 19, { TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = k == 3 and rgb("FFE45C") or WHITE })
	end
	local tag = "Egg_" .. e.id
	button(c, "Open1", "Open x1", 12, 392, 110, 46, LIME, 21):SetAttribute("Buy", tag .. "_1")
	button(c, "Open3", "Open x3", 130, 392, 110, 46, { "8CE4FF", "3AAEF5", "1E78D8" }, 21):SetAttribute("Buy", tag .. "_3")
	button(c, "Auto", "Auto Open", 12, 446, 228, 44, { "D6A2FF", "A55CFF", "7A2BE0" }, 21):SetAttribute("Buy", tag .. "_Auto")
end

-- PASSES: 3 x 2 game pass cards, icon in rays on the left, text right, price bottom right
local PASSES = {
	{ "VIP", "VIP", "x2 coins, VIP tag and a golden name", "499", { "FFE57A", "FFB52B", "E0840E" }, "FFF2B0" },
	{ "Luck", "Lucky", "x2 luck on every hatch, forever", "349", { "9CF28A", "4FCB4A", "238A3A" }, "E2FFD6" },
	{ "Triple", "Triple Eggs", "Open 3 eggs at once", "299", { "FFA6D8", "F25AB0", "C02880" }, "FFE0F2" },
	{ "Auto", "Auto Hatch", "Hatch eggs while you stand still", "249", { "9CDCFF", "4FA8F5", "2A6FD6" }, "D8F0FF" },
	{ "Fast", "Fast Hatch", "Egg animations twice as fast", "149", { "FFC27A", "F58A2E", "D0501C" }, "FFE2B8" },
	{ "Storage", "Pet Storage", "+50 pet slots in your backpack", "199", { "C79CFF", "9A5CFF", "6A2ED8" }, "EEDDFF" },
}
local pPass = page("Passes")
for i, p in PASSES do
	local x, y = ((i - 1) % 3) * 360, ((i - 1) // 3) * 260
	local c = card(pPass, "Pass_" .. p[1], x, y, 342, 240, 18, p[5], 90)
	gloss(c, 18, 0.78, 0.4)
	rayBox(c, 12, 12, 146, 216, p[6], PI[p[1]], 128)
	text(c, "Title", p[2], 170, 14, 166, 40, 28, nil, { shadow = true })
	text(c, "Desc", p[3], 172, 60, 160, 66, 17, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })
	button(c, "Buy", RBX .. " " .. p[4], 170, 172, 160, 54, LIME, 26):SetAttribute("Buy", "Pass_" .. p[1])
end

-- TOKENS: 3 x 2 gem packs, gem art in rays, amount, price
local PACKS = {
	{ "Handful", "100", "25", { "9CDCFF", "4FA8F5", "2A6FD6" } },
	{ "Pouch", "550", "129", { "8AD0FF", "3A8AF0", "2050C8" } },
	{ "Sack", "1,200", "249", { "8AB8FF", "4A6CF0", "3038C0" } },
	{ "Chest", "2,600", "499", { "B39CFF", "7A5CF5", "4A2ED0" } },
	{ "Vault", "6,000", "999", { "D69CFF", "A55CFF", "7A2BE0" }, "BEST VALUE" },
	{ "Mountain", "14,000", "1,999", { "FF9CE0", "E25AD8", "A82AB0" }, "MOST GEMS" },
}
local pTok = page("Tokens")
for i, p in PACKS do
	local x, y = ((i - 1) % 3) * 360, ((i - 1) // 3) * 260
	local c = card(pTok, "Pack_" .. p[1], x, y, 342, 240, 18, p[4], 90)
	gloss(c, 18, 0.78, 0.4)
	rayBox(c, 12, 12, 318, 118, "D8F0FF", PI["Gems" .. i], 104)
	if p[5] then chip(c, "Tag", p[5], 220, -10, 128, 28, { "FFE884", "FFC22E", "F29A12" }, 15, 6, { color = rgb("5A2A00"), stroke = false }) end
	text(c, "Name", p[1], 16, 134, 150, 30, 22, nil, { shadow = true })
	gemAmount(c, "Amount", "+" .. p[2], 0, 160, 342, 26)
	c.Amount.Position = UDim2.fromOffset(0, 136)
	c.Amount.Size = UDim2.fromOffset(330, 36)
	c.Amount.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	button(c, "Buy", RBX .. " " .. p[3], 12, 180, 318, 48, LIME, 26):SetAttribute("Buy", "Gems_" .. p[1])
end

-- card texture: soft diagonal stripes + tiny sparkles (fx\cardtex.png), tiled and clipped to the card's corners
local textured = { feat, cB, ex }
for _, p in { pEggs, pPass, pTok } do
	for _, c in p:GetChildren() do textured[#textured + 1] = c end
end
for _, c in textured do
	if c:IsA("Frame") and not c.Name:match("Shadow$") then
		local t = image(c, "Texture", "rbxassetid://130336321255592", 0, 0, 0, 0, { Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(200, 200), ImageTransparency = 0.45, ZIndex = 1 })
		c:FindFirstChildOfClass("UICorner"):Clone().Parent = t
	end
end
-- shop pages scroll: each tab's content lives in a ScrollingFrame Page_<Tab> under the header (y 70 .. H).
-- Featured's loose cards move into Page_Featured. Wider than the content so card shadows aren't clipped.
do
	local function canvas(sf)
		local bottom = 0
		for _, c in sf:GetChildren() do
			if c:IsA("GuiObject") and not c.Name:match("Shadow$") then bottom = math.max(bottom, c.Position.Y.Offset + c.Size.Y.Offset) end
		end
		sf.CanvasSize = UDim2.fromOffset(0, bottom + 18)
	end
	local function scroller(name, kids, dx, dy, visible, z)
		local sf = Instance.new("ScrollingFrame")
		sf.Name, sf.BackgroundTransparency, sf.BorderSizePixel, sf.ZIndex, sf.Visible = name, 1, 0, z or 1, visible
		sf.Position, sf.Size = UDim2.fromOffset(-14, 70), UDim2.fromOffset(1100, H - 70)
		sf.ScrollingDirection, sf.ElasticBehavior = Enum.ScrollingDirection.Y, Enum.ElasticBehavior.WhenScrollable
		sf.ScrollBarThickness, sf.ScrollBarImageColor3, sf.ScrollBarImageTransparency = 8, Color3.fromHex("1B1430"), 0.25
		for _, k in kids do
			k.Position += UDim2.fromOffset(dx, dy)
			k.Parent = sf
		end
		canvas(sf)
		return sf
	end
	if not body:FindFirstChild("Page_Featured") then
		local kids = {}
		for _, n in { "Featured", "OfferChronos", "OfferHunter", "Exclusive" } do
			for _, k in { body[n .. "Shadow"], body[n] } do table.insert(kids, k) end
		end
		scroller("Page_Featured", kids, 14, -70, true).Parent = body
	end
	for _, p in body:GetChildren() do
		if p.Name:sub(1, 5) == "Page_" and not p:IsA("ScrollingFrame") then
			local sf = scroller(p.Name, p:GetChildren(), p.Position.X.Offset + 14, p.Position.Y.Offset - 70, p.Visible, p.ZIndex)
			for k, v in p:GetAttributes() do sf:SetAttribute(k, v) end
			sf.Parent = body
			p:Destroy()
		end
	end
end

-- bundles row under the Chronos Egg card (Featured tab), cloned from the pass cards so each gets its colour
do
	local fp, passes = body.Page_Featured, body.Page_Passes
	local BUNDLES = {
		{ "Bundle_Starter", "Pass_VIP", "Starter Bundle", "500 gems + 3 Chronos Eggs", "132576694731742", "199" }, -- chest
		{ "Bundle_Hatcher", "Pass_Luck", "Hatcher Bundle", "2,600 gems + 10 Chronos Eggs", "78153728889137", "999" }, -- golden egg
		{ "Bundle_Mega", "Pass_Triple", "Mega Bundle", "14,000 gems, 25 Chronos Eggs + VIP", "128272439902583", "2,999" }, -- trophy
	}
	for i, b in BUNDLES do
		local name, src, title, desc, icon, price = table.unpack(b)
		local x, y = 28 + (i - 1) * 360, 556
		local sh = passes[src .. "Shadow"]:Clone()
		sh.Name, sh.Position, sh.Parent = name .. "Shadow", UDim2.fromOffset(x - 26, y - 16), fp
		local c = passes[src]:Clone()
		c.Name, c.Position = name, UDim2.fromOffset(x, y)
		c.Title.Text, c.TitleShadow.Text, c.Desc.Text = title, title, desc
		c.Title.TextSize, c.TitleShadow.TextSize = 23, 23 -- "Hatcher Bundle" touched the card edge at 28
		c.ArtBox.Icon.Image = "rbxassetid://" .. icon
		c.Buy:SetAttribute("Buy", name)
		c.Buy.Label.Text = c.Buy.Label.Text:gsub("[%d,]+", price)
		c.Parent = fp
	end
	local bottom = 0
	for _, c in fp:GetChildren() do
		if c:IsA("GuiObject") and not c.Name:match("Shadow$") then bottom = math.max(bottom, c.Position.Y.Offset + c.Size.Y.Offset) end
	end
	fp.CanvasSize = UDim2.fromOffset(0, bottom + 18)
end

gui.Parent = SG
return "built " .. #gui:GetDescendants()
