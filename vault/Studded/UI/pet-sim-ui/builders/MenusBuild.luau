-- Menus builder (Edit time): StarterGui.Menus = Settings, Quests and Updates screens + their HUD buttons,
-- in the EggShop look. Helpers = ServerStorage.ShopUIKit (require a clone). Rebuild = run again.
-- Quest progress and update notes below are sample data: wire quests to the server before shipping.
local K = require(game.ServerStorage.ShopUIKit:Clone())
local new, corner, stroke, grad, frame, text, image, gloss, shadow, card, button, chip, rgb =
	K.new, K.corner, K.stroke, K.grad, K.frame, K.text, K.image, K.gloss, K.shadow, K.card, K.button, K.chip, K.rgb
local WHITE, LIME, RBX = K.WHITE, K.LIME, K.RBX
local A = function(n) return "rbxassetid://" .. n end
local IC = {
	gear = A(109656514584266), music = A(122141371467441), speaker = A(138444543286480), monitor = A(138229895346875),
	paw = A(78450155291337), bell = A(86901252512853),
	-- ChatGPT sheets 4 (settings) + 5 (quests / updates), gpt_icons\sheet4.png / sheet5.png
	scroll = A(108484711010463), megaphone = A(73656265930818), trophy = A(128272439902583), check = A(138849230883364),
	chest = A(132576694731742), bolt = A(107324795076832),
	gem = K.ICON.gem, egg = K.ICON.egg, rays = K.ICON.rays, coin = A(123354190295979), crown = A(79245885922094),
}
local GREY = { "8A93A8", "5E6680", "434A60" }
local NAVY = { "24566E", "173A4D", "102A39" }

local SG = game:GetService("StarterGui")
local NAME = ... or "Menus" -- loadstring(src)("Menus_Test") builds a test copy beside the real one
local old = SG:FindFirstChild(NAME)
if old then old:Destroy() end
local gui = new("ScreenGui", nil, { Name = NAME, IgnoreGuiInset = true, ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 21 })

-- HUD square (same build as the Shop button), left column around the Shop button
local function hud(key, label, icon, hexes, dy, glowHex, x)
	local b = new("ImageButton", gui, { Name = "Open_" .. key, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x or 66, 0.5, dy + 10), -- +10: clears Roblox's top-bar buttons on phones
		Size = UDim2.fromOffset(84, 84), BackgroundTransparency = 1, AutoButtonColor = false, Image = "" })
	b:SetAttribute("Menu", key)
	shadow(b, "Face", 0, 5, 84, 84, 22)
	do -- tight contact shadow: stays inside the 12 px rail gap (a full soft shadow darkened the neighbour squares)
		local fs = b.FaceShadow
		fs.Position, fs.Size, fs.SliceScale = UDim2.fromOffset(-5, 3), UDim2.fromOffset(94, 93), 0.3
	end
	local f = frame(b, "Face", 0, 0, 84, 84, WHITE, { ZIndex = 1 })
	corner(f, 22)
	stroke(f, 4)
	grad(f, hexes, 90)
	local clip = new("CanvasGroup", f, { Name = "RayClip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 })
	corner(clip, 22)
	image(clip, "Rays", IC.rays, -46, -46, 176, 176, { ImageColor3 = WHITE, ImageTransparency = 0.6, ZIndex = 1 })
	image(f, "Glow", "rbxassetid://80473494275811", -6, -12, 96, 88, { ImageColor3 = rgb(glowHex), ImageTransparency = 0.3, ZIndex = 2 })
	image(f, "Icon", icon, 10, -2, 64, 64, { ZIndex = 3, Rotation = -8 }) -- centred on (42, 30), overlaps the label top a little
	local l = text(f, "Label", label, -6, 52, 96, 30, label:len() > 6 and 20 or 23, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
	l.UIStroke.Thickness = 3
	return b
end
-- column, 96 apart, centred on the screen: Settings, Shop (EggShop.OpenButton at 0.5,-48), Quests, Updates, Inventory
hud("Settings", "Settings", IC.gear, { "C8F0FF", "6CC4F5", "3A8AD6", "2A5CB0" }, -144, "E6F8FF")
hud("Quests", "Quests", IC.scroll, { "C8FF9A", "6EDC4A", "2FA83A", "1E7A2E" }, 48, "EFFFD8")
hud("Updates", "Updates", IC.megaphone, { "FFC2E6", "FF6FB8", "E2388E", "B01C6A" }, 144, "FFE6F4")
-- second column (x 162): Inventory, Daily, Rebirth, Codes
hud("Inventory", "Inventory", IC.paw, { "FFE08A", "FFB43A", "F0821A", "C85A10" }, -144, "FFF4D0", 162)
hud("Daily", "Daily", IC.chest, { "E0C8FF", "B07CFF", "8040E0", "5A20B0" }, -48, "F2E8FF", 162)
hud("Rebirth", "Rebirth", IC.crown, { "FFF2A0", "FFD23A", "F0A01A", "C07010" }, 48, "FFF8D8", 162)
do -- Codes: own ticket art (icons\code_icon.py), drawn a bit bigger than the other icons
	local cb = hud("Codes", "Codes", A(76247440278137), { "A8FFF0", "3EE0C8", "14A8A0", "0A7478" }, 144, "E0FFFA", 162)
	cb.Face.Icon.Position, cb.Face.Icon.Size = UDim2.fromOffset(2, -10), UDim2.fromOffset(80, 80)
end

local dim = frame(gui, "Dim", 0, 0, 0, 0, rgb("05081A"), { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.25, Visible = false })

-- window shell: floating title, tilted X (built flat in a CanvasGroup, turned as one), navy panel with the star texture
local function window(key, title, w, h)
	local win = frame(gui, "Window_" .. key, 0, 0, w, h, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 1, Visible = false })
	new("UIScale", win, { Name = "Fit" })
	local body = frame(win, "Body", 0, 0, w, h, WHITE, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) }) -- centre anchor: the Pop UIScale grows from the middle
	new("UIScale", body, { Name = "Pop" })
	-- light blue main frame, tilted, behind everything in the window
	local back = frame(body, "Back", -6, -2, w + 12, h + 8, WHITE, { Rotation = -1.5, ZIndex = 0 })
	corner(back, 30)
	stroke(back, 4)
	grad(back, { "7CC8FF", "3E96F0", "1F64C8" }, 90)
	corner(image(back, "Texture", "rbxassetid://130336321255592", 0, 0, 0, 0, { Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(200, 200), ImageTransparency = 0.55, ZIndex = 0 }), 30)
	text(body, "Title", title, 14, 6, 420, 62, 52, nil, { shadow = true })
	local close = new("ImageButton", body, { Name = "Close", Image = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(w - 93, -2), Size = UDim2.fromOffset(80, 80), Rotation = 8, ZIndex = 5 })
	local art = new("CanvasGroup", close, { Name = "Art", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	corner(frame(art, "Shadow", 9, 12, 62, 60, rgb("0A0620"), { BackgroundTransparency = 0.5 }), 16)
	local xf = frame(art, "Face", 9, 6, 62, 60, WHITE, { ZIndex = 2 })
	corner(xf, 16)
	stroke(xf, 3.5, rgb("5A0614"))
	grad(xf, { "FF7A86", "F23A4E", "B5102A" }, 90)
	local xg = frame(xf, "Gloss", 4, 4, 0, 0, WHITE, { Size = UDim2.new(1, -8, 0.46, 0), BackgroundTransparency = 0.35, ZIndex = 2 })
	corner(xg, 12)
	new("UIGradient", xg, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }) })
	local xl = text(xf, "Label", "X", 0, 0, 62, 60, 38, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
	xl.UIStroke.Color, xl.UIStroke.Thickness = rgb("6A0818"), 3.2
	local panel = card(body, "Panel", 14, 78, w - 28, h - 92, 22, NAVY, 90)
	local tex = image(panel, "Texture", "rbxassetid://130336321255592", 0, 0, 0, 0, { Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(200, 200), ImageTransparency = 0.75, ZIndex = 1 })
	corner(tex, 22)
	return body, panel
end
local function iconBox(p, x, y, s, icon)
	local box = frame(p, "ArtBox", x, y, s, s, Color3.new(0, 0, 0), { BackgroundTransparency = 0.72, ClipsDescendants = true, ZIndex = 2 })
	corner(box, 14)
	stroke(box, 2.5)
	image(box, "Rays", IC.rays, -s * 0.65, -s * 0.65, s * 2.3, s * 2.3, { ImageColor3 = WHITE, ImageTransparency = 0.7, ZIndex = 2 })
	image(box, "Icon", icon, s * 0.07, s * 0.07, s * 0.86, s * 0.86, { ZIndex = 3 })
	return box
end

-- violet tag pill on a dark lip (version tags, quest timer)
local function tag(p, name, str, x, y, w, h, size)
	local lip = frame(p, name .. "Lip", x, y + 4, w, h, rgb("2A0F5A"), { ZIndex = 4 })
	corner(lip, math.floor(h / 2))
	stroke(lip, 3)
	local c = chip(p, name, str, x, y, w, h, { "C9A2FF", "9356FF", "6A2BE0" }, size, 0, { r = math.floor(h / 2), rimT = 3 })
	c.Gloss.BackgroundTransparency = 0.25
	c.Rim.UIStroke.Transparency = 0.35
	c.Label.UIStroke.Color, c.Label.UIStroke.Thickness = rgb("2A0F5A"), 2.2
	return c
end

----------------------------------------------------------------------------- SETTINGS
local _, sp = window("Settings", "Settings", 700, 560)
local SET = {
	{ "Music", "Music", "Background music volume", IC.music, { "FFA6D8", "F25AB0", "C02880" }, "Slider", 0.6 },
	{ "Sfx", "Sound Effects", "Hatches, clicks and rewards", IC.speaker, { "9CDCFF", "4FA8F5", "2A6FD6" }, "Slider", 0.8 },
	{ "LowGraphics", "Low Graphics", "Fewer effects, smoother play", IC.monitor, { "C79CFF", "9A5CFF", "6A2ED8" }, "Toggle", false },
	{ "ShowPets", "Show Other Pets", "See everyone's pets around you", IC.paw, { "FFC27A", "F58A2E", "D0501C" }, "Toggle", true },
	{ "Notifications", "Notifications", "Pop-ups for rewards and events", IC.bell, { "FFE57A", "FFB52B", "E0840E" }, "Toggle", true },
}
for i, r in SET do
	local row = card(sp, "Row_" .. r[1], 14, 14 + (i - 1) * 90, 644, 78, 16, r[5], 90)
	row:SetAttribute("Setting", r[1])
	iconBox(row, 8, 8, 62, r[4])
	text(row, "Title", r[2], 82, 6, 300, 38, 28, nil, { shadow = true })
	text(row, "Sub", r[3], 84, 44, 300, 22, 16)
	if r[6] == "Toggle" then
		local tg = new("TextButton", row, { Name = "Toggle", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(520, 17),
			Size = UDim2.fromOffset(110, 44), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3 })
		tg:SetAttribute("On", r[7])
		corner(tg, "full")
		stroke(tg, 3)
		grad(tg, r[7] and LIME or GREY, 90).Name = "Fill"
		text(tg, "State", r[7] and "ON" or "OFF", r[7] and 10 or 46, 0, 56, 44, 20, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
		local knob = frame(tg, "Knob", r[7] and 68 or 4, 4, 36, 36, WHITE, { ZIndex = 5 })
		corner(knob, "full")
		stroke(knob, 3)
		grad(knob, { "FFFFFF", "E4E8F2" }, 90)
	else
		local sl = frame(row, "Slider", 372, 18, 210, 42, WHITE, { BackgroundTransparency = 1, ZIndex = 3, Active = true })
		sl:SetAttribute("Value", r[7])
		local track = frame(sl, "Track", 0, 13, 210, 16, rgb("0E1A30"), { ZIndex = 3 })
		corner(track, "full")
		stroke(track, 2.5)
		local fill = frame(track, "Fill", 0, 0, 0, 0, WHITE, { Size = UDim2.new(r[7], 0, 1, 0), ZIndex = 4 })
		corner(fill, "full")
		grad(fill, LIME, 90)
		local knob = frame(sl, "Knob", 0, 0, 34, 34, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(r[7], 0, 0.5, 0), ZIndex = 5 })
		corner(knob, "full")
		stroke(knob, 3)
		grad(knob, { "FFFFFF", "E4E8F2" }, 90)
		text(row, "Value", math.floor(r[7] * 100) .. "%", 586, 0, 52, 78, 20, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
	end
end

----------------------------------------------------------------------------- QUESTS
local qb, qp = window("Quests", "Daily Quests", 700, 560)
tag(qb, "Timer", "Resets in 12h 30m", 360, 26, 190, 34, 17)
local QUESTS = {
	{ "Hatch 10 eggs", IC.egg, 4, 10, 50, { "9CDCFF", "4FA8F5", "2A6FD6" } },
	{ "Open a treasure chest", IC.chest, 1, 1, 100, { "C79CFF", "9A5CFF", "6A2ED8" } },
	{ "Play for 15 minutes", IC.bolt, 9, 15, 75, { "FFC27A", "F58A2E", "D0501C" } },
	{ "Win a trophy", IC.trophy, 0, 1, 150, { "FFE57A", "FFB52B", "E0840E" } },
}
for i, q in QUESTS do
	local row = card(qp, "Quest" .. i, 14, 14 + (i - 1) * 112, 644, 100, 16, q[6], 90)
	row:SetAttribute("Progress", q[3])
	row:SetAttribute("Goal", q[4])
	iconBox(row, 10, 10, 80, q[2])
	text(row, "Title", q[1], 104, 8, 320, 40, 28, nil, { shadow = true })
	local bar = frame(row, "Bar", 104, 56, 300, 30, rgb("0E1A30"), { ZIndex = 3 })
	corner(bar, "full")
	stroke(bar, 2.5)
	local fill = frame(bar, "Fill", 0, 0, 0, 0, WHITE, { Size = UDim2.new(q[3] / q[4], 0, 1, 0), ZIndex = 4 })
	corner(fill, "full")
	grad(fill, LIME, 90)
	text(bar, "Count", q[3] .. " / " .. q[4], 0, 0, 300, 30, 18, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
	local rw = frame(row, "Reward", 420, 52, 80, 36, WHITE, { BackgroundTransparency = 1, ZIndex = 3 })
	image(rw, "Icon", IC.gem, 0, 2, 32, 32, { ZIndex = 4, Rotation = -10 })
	text(rw, "Amount", "+" .. q[5], 34, 0, 48, 36, 20, { ZIndex = 4 })
	local done = q[3] >= q[4]
	button(row, "Claim", done and "Claim!" or "Go", 510, 22, 118, 56, done and LIME or GREY, 26):SetAttribute("Ready", done)
end

----------------------------------------------------------------------------- UPDATES
local _, upPanel = window("Updates", "Updates", 700, 560)
local list = new("ScrollingFrame", upPanel, { Name = "List", Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 1, -20),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = rgb("A8EE24"),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2 })
new("UIListLayout", list, { Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder })
new("UIPadding", list, { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 14) })
local UPDATES = { -- newest first
	{ "Update 3", "Quests & Settings!", "Dec 14", { "Daily quests with gem rewards", "A brand new settings menu", "The shop got a glow-up" }, { "9CF28A", "4FCB4A", "238A3A" }, IC.trophy },
	{ "Update 2", "The Chronos Egg", "Dec 7", { "Limited Chronos Egg with 5 exclusive pets", "Secret Hunter pass: hatch secrets easier" }, { "FFD27A", "F5962E", "D8581C" }, K.ICON.chronosEgg },
	{ "Update 1", "Launch!", "Nov 30", { "Basic, Golden and Rainbow eggs", "Gem shop and 6 game passes" }, { "9CDCFF", "4FA8F5", "2A6FD6" }, K.ICON.rainbowEgg },
}
for i, u in UPDATES do
	local h = 92 + #u[4] * 30
	local hold = frame(list, "Entry" .. i, 0, 0, 618, h + 14, WHITE, { BackgroundTransparency = 1, LayoutOrder = i })
	local c = card(hold, "Card", 6, 12, 606, h, 18, u[5], 90) -- 12 px headroom for the NEW chip
	iconBox(c, 12, 12, 76, u[6])
	tag(c, "Version", u[1], 102, 12, 96, 26, 15)
	text(c, "Date", u[3], 208, 12, 120, 26, 16)
	text(c, "Title", u[2], 100, 40, 400, 42, 32, nil, { shadow = true })
	if i == 1 then chip(c, "New", "NEW!", 520, -10, 82, 30, { "FF7A8E", "FF3B5C", "D81A40" }, 18, 8) end
	for k, line in u[4] do
		text(c, "Line" .. k, "•  " .. line, 104, 84 + (k - 1) * 30, 480, 28, 19)
	end
end

----------------------------------------------------------------------------- INVENTORY
-- equipped badge: round lime disc, dark rim, gloss, white tick drawn from two bars
local function tick(f, on)
	local c = frame(f, "Check", 62, -12, 30, 30, WHITE, { ZIndex = 6, Visible = on }) -- centred on the tile's top-right corner
	corner(c, "full")
	stroke(c, 3, rgb("0E3A12"))
	grad(c, { "E4FF5C", "7FD61A", "3E9A0E" }, 90)
	-- black ink copies behind the white bars give the tick one seamless outline
	for _, bar in { { "Short", 10.5, 17.5, 9, 45 }, { "Long", 17.5, 14.5, 17, -50 } } do
		for _, ink in { true, false } do
			local pad = ink and 3.5 or 0
			local l = frame(c, bar[1] .. (ink and "Ink" or ""), 0, 0, bar[4] + pad, 4.5 + pad, ink and Color3.new(0, 0, 0) or WHITE,
				{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(bar[2], bar[3]), Rotation = bar[5], ZIndex = ink and 7 or 8 })
			corner(l, "full")
		end
	end
	return c
end
-- pet grid on the left (tiles carry Pet / Rarity / Coins / Luck / Equipped attributes), selected pet card on the right
-- a white band that sweeps across p now and then (client moves Band); CanvasGroup keeps it inside the rounded shape
local function shine(p, r)
	local cg = new("CanvasGroup", p, { Name = "Shine", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 20 })
	corner(cg, r)
	local band = frame(cg, "Band", 0, 0, 0, 0, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(-0.4, 0, 0.5, 0),
		Size = UDim2.new(0, 44, 2, 0), Rotation = 20, BackgroundTransparency = 0.5, ZIndex = 20 })
	new("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) })
	return p
end
local RAR = {
	Common = { "E4E9F2", "AEB8C9", "7D889C" }, Uncommon = { "B6F58A", "5FCB3A", "2F8F22" }, Rare = { "9CDCFF", "4FA8F5", "2A6FD6" },
	Epic = { "D2A6FF", "9A5CFF", "6A2ED8" }, Legendary = { "FFE57A", "FFB52B", "E0840E" }, Mythic = { "FFA6D8", "F25AB0", "C02880" },
	Secret = { "6A5A80", "33264A", "160C24" },
}
local PETS = { -- sample inventory: name, icon, rarity, coins x, luck %, equipped
	{ "Chronos", A(96541662152459), "Secret", 25, 20, true }, { "Sands of Time", A(136874995868712), "Mythic", 12, 10, true },
	{ "Golden Hour Cat", A(140527746406694), "Legendary", 6, 6, true }, { "Tick Tock Cat", A(99061721081017), "Epic", 3.5, 4, false },
	{ "Clockwork Pup", A(99737500924837), "Epic", 3, 4, false }, { "Gold Kitten", A(93947615291207), "Rare", 2, 2, false },
	{ "Gold Puppy", A(113568169574044), "Rare", 2, 2, false }, { "Bunny", A(99379900882593), "Uncommon", 1.5, 1, false },
	{ "Kitten", A(100967702352276), "Common", 1.2, 0, false }, { "Puppy", A(110693058775686), "Common", 1.2, 0, false },
	{ "Kitten", A(100967702352276), "Common", 1.2, 0, false },
}
local ib, ip = window("Inventory", "Inventory", 700, 560)
tag(ib, "Equipped", "Equipped 3/4", 300, 26, 150, 34, 17)
tag(ib, "Storage", "11/50", 466, 26, 90, 34, 17)
local grid = new("ScrollingFrame", ip, { Name = "Grid", Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(404, 448),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = rgb("A8EE24"),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2 })
new("UIGridLayout", grid, { CellSize = UDim2.fromOffset(88, 88), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder })
new("UIPadding", grid, { PaddingTop = UDim.new(0, 14), PaddingLeft = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) })
for i, p in PETS do
	-- the cell is a clear button; Face inside is centred so it can pop and grow from its middle
	local t = new("TextButton", grid, { Name = "Pet" .. i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, LayoutOrder = i, ZIndex = 2 })
	for k, v in { Pet = p[1], Rarity = p[3], Coins = p[4], Luck = p[5], Equipped = p[6], Icon = p[2] } do t:SetAttribute(k, v) end
	local f = frame(t, "Face", 0, 0, 0, 0, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(80, 80), ZIndex = 3 })
	corner(f, 16)
	stroke(f, 3)
	grad(f, RAR[p[3]], 90)
	gloss(f, 16, 0.6, 0.45)
	local rc = new("CanvasGroup", f, { Name = "RayClip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3,
		Visible = p[3] == "Mythic" or p[3] == "Secret" or p[3] == "Legendary" }) -- keeps the rays inside the rounded tile
	corner(rc, 16)
	image(rc, "Rays", IC.rays, -40, -40, 160, 160, { ImageColor3 = WHITE, ImageTransparency = 0.75, ZIndex = 3 })
	image(f, "Glow", "rbxassetid://80473494275811", 4, 4, 72, 66, { ImageColor3 = rgb(RAR[p[3]][1]), ImageTransparency = 0.35, ZIndex = 3 })
	image(f, "Icon", p[2], 8, 4, 64, 64, { ZIndex = 4 })
	text(f, "Mult", "x" .. p[4], 0, 56, 74, 22, 16, { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 })
	tick(f, p[6])
	local sel = frame(f, "Select", -5, -5, 0, 0, WHITE, { Size = UDim2.new(1, 10, 1, 10), BackgroundTransparency = 1, ZIndex = 7, Visible = false })
	corner(sel, 20)
	stroke(sel, 4, rgb("FFE45C"))
end
-- selected pet card (client fills it from the tile's attributes)
local d = card(ip, "Detail", 426, 10, 236, 448, 18, RAR.Secret, 90)
local box = iconBox(d, 38, 16, 160, PETS[1][2])
text(d, "PetName", PETS[1][1], 0, 184, 236, 40, 30, { TextXAlignment = Enum.TextXAlignment.Center }, { shadow = true })
tag(d, "Rarity", PETS[1][3], 68, 228, 100, 28, 16)
for k, row in { { "Coins", IC.gem, "Coins x" .. PETS[1][4] }, { "Luck", IC.bolt, "Luck +" .. PETS[1][5] .. "%" } } do
	local r = frame(d, "Stat" .. row[1], 16, 270 + (k - 1) * 46, 204, 38, Color3.new(0, 0, 0), { BackgroundTransparency = 0.7, ZIndex = 3 })
	corner(r, 12)
	stroke(r, 2.5)
	image(r, "Icon", row[2], 6, 3, 32, 32, { ZIndex = 4 })
	text(r, "Value", row[3], 46, 0, 150, 38, 20, { ZIndex = 4 })
end
shine(d, 18)
shine(button(d, "Equip", "Unequip", 16, 370, 204, 58, { "FF7A86", "F23A4E", "B5102A" }, 26), 14)
-- empty sockets fill the last row (and one spare row) so the bag reads as slots
for i = #PETS + 1, math.ceil(#PETS / 4) * 4 + 4 do
	local cell = frame(grid, "Empty" .. i, 0, 0, 0, 0, WHITE, { BackgroundTransparency = 1, LayoutOrder = i })
	local e = frame(cell, "Socket", 0, 0, 80, 80, rgb("0A1524"), { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		BackgroundTransparency = 0.45, ZIndex = 2 })
	corner(e, 16)
	stroke(e, 2.5, rgb("2E4C66")).Transparency = 0.3
end

----------------------------------------------------------------------------- DAILY
-- 7 day cards; client paints each as claimed / today / locked from player attrs DailyDay + DailyDone (server owns them)
local DAILY = { 50, 100, 250, 500, 1000, 2500, 10000 } -- keep in step with ClickServer
local db, dp = window("Daily", "Daily Rewards", 700, 560)
tag(db, "Streak", "Day 1 / 7", 410, 26, 150, 34, 17)
local BLUE = { "9CDCFF", "4FA8F5", "2A6FD6" }
for i, amt in DAILY do
	local big = i == 7
	local x, y = big and 341 or 17 + ((i - 1) % 4) * 162, i <= 4 and 14 or 240
	local w = big and 314 or 152
	local c = card(dp, "Day" .. i, x, y, w, 212, 18, big and { "FFE57A", "FFB52B", "E0840E" } or BLUE, 90)
	c:SetAttribute("Day", i)
	local money = string.format("%d", amt):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	if big then
		iconBox(c, 14, 44, 150, IC.chest)
		text(c, "DayLabel", "Day 7", 176, 10, 130, 34, 26, nil, { shadow = true })
		text(c, "Title", "Mega Chest!", 176, 50, 130, 60, 26, { TextWrapped = true }, { shadow = true })
		text(c, "Amount", money, 176, 112, 130, 30, 24)
		button(c, "Claim", "Locked", 176, 150, 126, 48, GREY, 22)
	else
		text(c, "DayLabel", "Day " .. i, 0, 6, w, 34, 26, { TextXAlignment = Enum.TextXAlignment.Center }, { shadow = true })
		iconBox(c, 31, 42, 90, IC.coin)
		text(c, "Amount", "+" .. money, 0, 134, w, 26, 22, { TextXAlignment = Enum.TextXAlignment.Center })
		button(c, "Claim", "Locked", 12, 162, 128, 42, GREY, 20)
	end
	local veil = frame(c, "Veil", 0, 0, 0, 0, Color3.new(0, 0, 0), { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.45, ZIndex = 8, Visible = false })
	corner(veil, 18)
	local tk = tick(c, false)
	tk.Name, tk.ZIndex, tk.Position, tk.Size = "Done", 9, UDim2.fromOffset(w / 2 - 30, 76), UDim2.fromOffset(60, 60)
	tk.UIStroke.Thickness = 4
	for _, bar in tk:GetChildren() do -- scale the drawn tick up with the bigger disc
		if bar:IsA("Frame") then
			bar.Position = UDim2.fromOffset(bar.Position.X.Offset * 2, bar.Position.Y.Offset * 2)
			bar.Size = UDim2.fromOffset(bar.Size.X.Offset * 2, bar.Size.Y.Offset * 2)
			bar.ZIndex += 3
		end
	end
end

----------------------------------------------------------------------------- REBIRTH
-- now vs after multiplier, cash bar to the cost, Rebirth button; client fills numbers from attrs Cash / Rebirths
local rb, rp = window("Rebirth", "Rebirth", 700, 560)
tag(rb, "Count", "Rebirths: 0", 300, 26, 170, 34, 17)
for k, side in { { "Now", "Current", "x1", 30, BLUE }, { "After", "After Rebirth", "x2", 392, { "FFE57A", "FFB52B", "E0840E" } } } do
	local c = card(rp, side[1], side[4], 24, 250, 220, 20, side[5], 90)
	if k == 2 then
		local cg = new("CanvasGroup", c, { Name = "RayClip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2 })
		corner(cg, 20)
		image(cg, "Rays", IC.rays, -95, -110, 440, 440, { ImageColor3 = WHITE, ImageTransparency = 0.7, ZIndex = 2 })
	end
	text(c, "Label", side[2], 0, 14, 250, 34, 26, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, { shadow = true })
	text(c, "Mult", side[3], 0, 54, 250, 100, 90, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 }, { shadow = true })
	text(c, "Sub", "Cash per click", 0, 166, 250, 30, 20, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
end
text(rp, "Arrow", ">", 296, 84, 80, 100, 90, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 }, { shadow = true })
text(rp, "CostLabel", "Cost", 56, 262, 300, 30, 24, { ZIndex = 3 })
local rbar = frame(rp, "Bar", 56, 296, 560, 40, rgb("0E1A30"), { ZIndex = 3 })
corner(rbar, "full")
stroke(rbar, 3)
local rfill = frame(rbar, "Fill", 0, 0, 0, 0, WHITE, { Size = UDim2.new(0.3, 0, 1, 0), ZIndex = 4 })
corner(rfill, "full")
grad(rfill, LIME, 90)
text(rbar, "Count", "$30 / $100", 0, 0, 560, 40, 22, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 5 })
text(rp, "Note", "Rebirthing resets your cash.", 0, 342, 644, 28, 18, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
shine(button(rp, "Go", "Rebirth!", 186, 378, 300, 70, GREY, 34), 16)

-- Rebirth icons: crown by the title + on the count tag + on the button, coins on the "Cash per click" lines and the cost bar
do
	local COIN, CROWN = "rbxassetid://123354190295979", "rbxassetid://79245885922094"
	local function icon(parent, name, img, x, y, s, rot, z)
		local old = parent:FindFirstChild(name)
		if old then old:Destroy() end
		local i = Instance.new("ImageLabel")
		i.Name, i.BackgroundTransparency, i.Image, i.ZIndex = name, 1, img, z
		i.Position, i.Size, i.Rotation = UDim2.fromOffset(x, y), UDim2.fromOffset(s, s), rot or 0
		i.Parent = parent
		return i
	end
	local body = rb
	local p = body.Panel
	icon(body, "TitleIcon", CROWN, 190, 2, 60, 12, 6)
	local tag = body.Count
	icon(body, "CountIcon", CROWN, tag.Position.X.Offset - 18, tag.Position.Y.Offset - 6, 44, -12, tag.ZIndex + 2)
	for _, n in { "Now", "After" } do
		local c = p[n]
		c.Sub.Position = UDim2.fromOffset(16, c.Sub.Position.Y.Offset)
		icon(c, "SubIcon", COIN, 40, 165, 30, -8, 5)
	end
	icon(p.After, "Corner", CROWN, 204, -30, 58, 18, 6)
	icon(p, "BarIcon", COIN, 30, 290, 52, -10, 7)
	local go = p.Go
	if not go:FindFirstChild("Icon") then go.Label.Position = go.Label.Position + UDim2.fromOffset(20, 0) end
	icon(go, "Icon", CROWN, 34, 12, 46, -10, go.Label.ZIndex + 1)
end

----------------------------------------------------------------------------- CODES
local cbody, cp = window("Codes", "Codes", 560, 340)
text(cp, "Hint", "Enter a code for free rewards!", 0, 16, 532, 30, 22, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })
local well = frame(cp, "Well", 40, 58, 452, 62, rgb("0A1524"), { ZIndex = 3 })
corner(well, 18)
stroke(well, 3)
new("TextBox", well, { Name = "Box", Text = "", PlaceholderText = "Type code here...", ClearTextOnFocus = false,
	BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0), FontFace = K.FONT,
	TextSize = 28, TextColor3 = WHITE, PlaceholderColor3 = rgb("6F86A0"), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
shine(button(cp, "Redeem", "Redeem", 136, 136, 260, 62, LIME, 30), 14)
text(cp, "Feedback", "New codes in the Updates tab!", 0, 206, 532, 30, 20, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })

----------------------------------------------------------------------------- SKINS (same code as MenusSkins.luau)
do
-- MenusSkins: each screen gets its own colours + background pattern (run after the windows exist).
-- Needs: gui (StarterGui.Menus). Pattern = CanvasGroup "Pattern" in Body.Back > Frame "Drift" (client scrolls it by attr Step).
local function rgb(h) return Color3.fromHex(h) end
local function seq(t)
	local k = {}
	for i, h in t do k[i] = ColorSequenceKeypoint.new((i - 1) / (#t - 1), rgb(h)) end
	return ColorSequence.new(k)
end
local SKINS = {
	Settings  = { back = { "7CC8FF", "3E96F0", "1F64C8" }, panel = { "24566E", "173A4D", "102A39" }, ink = "0E1E40", pat = "diamonds" },
	Quests    = { back = { "C4FF8A", "62D44A", "2C9A34" }, panel = { "21583A", "163F2A", "0D2A1C" }, ink = "0B2A12", pat = "diamonds" },
	Updates   = { back = { "FFB0DC", "F2589F", "B81E6C" }, panel = { "5C2249", "421836", "2B0E23" }, ink = "3A0624", pat = "diamonds" },
	Inventory = { back = { "FFDA86", "FF9C30", "D9600E" }, panel = { "5C3519", "432512", "2B170A" }, ink = "3A1A04", pat = "diamonds" },
	Daily     = { back = { "D8B0FF", "9C5EFF", "6A2ED8" }, panel = { "3C2672", "2A1B54", "1B1038" }, ink = "1E0A44", pat = "diamonds" },
	Rebirth   = { back = { "FFEA80", "FFB52B", "E0780E" }, panel = { "5E2020", "421616", "2A0C0C" }, ink = "3A1404", pat = "diamonds" },
	Codes     = { back = { "92FFEA", "2ED8C0", "0E9898" }, panel = { "135058", "0D3A40", "08262C" }, ink = "042A2C", pat = "diamonds" },
}
local function bit(p, x, y, w, h, rot, round)
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3 = 0, Color3.new(1, 1, 1)
	f.AnchorPoint, f.Position, f.Size, f.Rotation = Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), rot or 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
	end
	f.Parent = p
end
-- each draws a tile-able pattern over 840 x 700 and returns its repeat step (the client scrolls by that much)
local DRAW = {
	stripes = function(d) for i = -8, 30 do bit(d, i * 46, 350, 18, 1100, 35) end return 46 / math.cos(math.rad(35)) end,
	dots = function(d)
		for r = -1, 16 do for c = -1, 20 do bit(d, c * 48 + (r % 2) * 24, r * 42, 12, 12, 0, true) end end
		return 48
	end,
	checker = function(d)
		for r = -1, 18 do for c = -1, 22 do if (r + c) % 2 == 0 then bit(d, c * 40, r * 40, 40, 40) end end end
		return 80
	end,
	diamonds = function(d)
		for r = -1, 14 do for c = -1, 18 do bit(d, c * 52 + (r % 2) * 26, r * 52, 16, 16, 45) end end
		return 52
	end,
	zigzag = function(d)
		for r = -1, 14 do for c = -1, 22 do bit(d, c * 40, r * 52 + 10, 30, 7, c % 2 == 0 and 30 or -30, true) end end
		return 80
	end,
}
for key, s in SKINS do
	local win = gui:FindFirstChild("Window_" .. key)
	if win then
		local body = win.Body
		local back = body.Back
		back.UIGradient.Color = seq(s.back)
		back.UIStroke.Color = rgb(s.ink)
		body.Panel.UIGradient.Color = seq(s.panel)
		body.Panel.UIStroke.Color = rgb(s.ink)
		body.Panel.Texture.ImageColor3 = rgb(s.back[1])
		for _, t in { body.Title, body.TitleShadow } do t.UIStroke.Color = rgb(s.ink) end
		body.TitleShadow.TextColor3 = rgb(s.ink)
		local old = back:FindFirstChild("Pattern")
		if old then old:Destroy() end
		back.Texture.Visible = s.pat == "stars"
		if s.pat ~= "stars" then
			local cg = Instance.new("CanvasGroup")
			cg.Name, cg.Size, cg.BackgroundTransparency = "Pattern", UDim2.fromScale(1, 1), 1
			cg.ZIndex, cg.GroupTransparency = back.Texture.ZIndex, s.pat == "rays" and 0.6 or 0.7
			back.UICorner:Clone().Parent = cg
			-- fade the pattern out toward the bottom so the title area pops
			local g = Instance.new("UIGradient")
			g.Rotation, g.Transparency = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.55) })
			g.Parent = cg
			local d = Instance.new("Frame")
			d.Name, d.BackgroundTransparency, d.Size = "Drift", 1, UDim2.fromOffset(840, 700)
			d.Parent = cg
			if s.pat == "rays" then
				local r = Instance.new("ImageLabel")
				r.Name, r.BackgroundTransparency, r.Image = "Rays", 1, "rbxassetid://101267161684975"
				r.AnchorPoint, r.Position, r.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(1100, 1100)
				r.Parent = cg
				d:Destroy()
			else
				d:SetAttribute("Step", DRAW[s.pat](d))
			end
			cg.Parent = back
		end
	end
end
-- Daily cards: a different colour per day (day 7 stays gold)
local DAYC = { { "B6F58A", "5FCB3A", "2F8F22" }, { "9CF2FF", "38C8E8", "1490B8" }, { "9CDCFF", "4FA8F5", "2A6FD6" },
	{ "D2A6FF", "9A5CFF", "6A2ED8" }, { "FFA6D8", "F25AB0", "C02880" }, { "FFC08A", "FF8A3A", "D9560E" } }
local dw = gui:FindFirstChild("Window_Daily")
if dw then for i, c in DAYC do dw.Body.Panel["Day" .. i].UIGradient.Color = seq(c) end end

end

gui.Parent = SG
return "built " .. #gui:GetDescendants()
