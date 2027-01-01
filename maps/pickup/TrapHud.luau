local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local hud = RS:WaitForChild("HudFunction", 30)
local cashValue = player:WaitForChild("leaderstats"):WaitForChild("Cash")
local rgb = Color3.fromRGB
local DARK, WHITE = rgb(10,12,20), rgb(255,255,255)
local PetIcon = require(RS:WaitForChild("Modules"):WaitForChild("PetIcon"))
local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
local CASH, INDEX, REBIRTH, BASKET = "rbxassetid://110828570822062", "rbxassetid://90501042247157", "rbxassetid://106951656480093", "rbxassetid://70765581269444"

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder = "TrapHud", false, 5
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function text(parent, str, size, pos, color)
	local t = make("TextLabel", {BackgroundTransparency = 1, Size = size, Position = pos or UDim2.new(), Text = str, FontFace = FONT, TextScaled = true, TextColor3 = color or WHITE, ZIndex = 3}, parent)
	make("UIStroke", {Thickness = 3, Color = DARK}, t)
	return t
end
local function box(class, parent, size, pos, top, bottom)
	local o = make(class, {Size = size, Position = pos, BackgroundColor3 = WHITE, BorderSizePixel = 0}, parent)
	if class == "TextButton" then o.Text, o.AutoButtonColor = "", true end
	make("UICorner", {CornerRadius = UDim.new(0, 6)}, o)
	make("UIStroke", {Thickness = 4, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
	make("UIGradient", {Rotation = 90, Color = ColorSequence.new(top, bottom)}, o)
	return o
end
local function studs(o, w, h, fade)
	for x = 8, w - 18, 22 do
		for y = 8, h - 18, 22 do
			local d = make("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(x, y), BackgroundColor3 = WHITE, BackgroundTransparency = fade or 0.82, BorderSizePixel = 0}, o)
			make("UICorner", {CornerRadius = UDim.new(0, 3)}, d)
		end
	end
end
local function image(parent, id, size, pos)
	return make("ImageLabel", {BackgroundTransparency = 1, Image = id, Size = size, Position = pos, ZIndex = 2}, parent)
end
local green, lime = rgb(40,190,20), rgb(190,255,50)
local blue, sky = rgb(20,100,230), rgb(45,215,255)
local orange, gold = rgb(235,95,10), rgb(255,190,45)
local red, pink = rgb(170,30,60), rgb(255,100,125)
local violet, lilac = rgb(100,35,190), rgb(200,120,255)

local function holder(size, anchor, pos)
	local f = make("Frame", {Size = size, AnchorPoint = anchor, Position = pos, BackgroundTransparency = 1}, gui)
	local u = make("UIScale", {}, f)
	local cam = workspace.CurrentCamera
	local function resize() u.Scale = math.clamp(math.min(cam.ViewportSize.X / 1100, cam.ViewportSize.Y / 620), 0.5, 1.4) end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
	resize()
	return f
end

local top = holder(UDim2.fromOffset(500, 56), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 8))
local function topButton(name, i, a, b)
	local btn = box("TextButton", top, UDim2.fromOffset(160, 56), UDim2.fromOffset((i - 1) * 170, 0), a, b)
	studs(btn, 160, 56)
	text(btn, name, UDim2.new(1, -20, 0.7, 0), UDim2.new(0, 10, 0.15, 0))
	return btn
end
local sell = topButton("Sell", 1, lime, green)
local base = topButton("Base", 2, sky, blue)
local shop = topButton("Shop", 3, gold, orange)

local side = holder(UDim2.fromOffset(180, 274), Vector2.new(0, 0.5), UDim2.new(0, 12, 0.4, 0))
local function sideButton(name, col, row, icon, a, b)
	local btn = box("TextButton", side, UDim2.fromOffset(84, 84), UDim2.fromOffset(col * 94, row * 94), a, b)
	studs(btn, 84, 84, 0.88)
	image(btn, icon, UDim2.fromOffset(66, 66), UDim2.fromOffset(9, 3))
	text(btn, name, UDim2.new(1, -4, 0, 24), UDim2.new(0, 2, 1, -22))
	return btn
end
local indexButton = sideButton("Index", 0, 0, INDEX, sky, blue)
local cageButton = sideButton("Traps", 1, 0, BASKET, pink, red)
local rebirthButton = sideButton("Rebirth", 0, 1, REBIRTH, lilac, violet)
local baitButton = sideButton("Baits", 1, 1, "rbxassetid://99965089651229", pink, red)
local tradeButton = sideButton("Trade", 0, 2, "rbxassetid://79466628555036", sky, blue)
local dailyButton = sideButton("Daily", 1, 2, "rbxassetid://103876842715011", gold, orange)
local myCrates, toBaits = {}, nil -- crates you can still open, and the function that slides the shop to them

local money = holder(UDim2.fromOffset(280, 56), Vector2.new(0, 1), UDim2.new(0, 12, 1, -12))
image(money, CASH, UDim2.fromOffset(56, 56), UDim2.new())
local cashText = text(money, "$0", UDim2.fromOffset(215, 46), UDim2.fromOffset(62, 5), rgb(60,255,70))
cashText.TextXAlignment = Enum.TextXAlignment.Left
local function commas(n)
	local str = tostring(math.floor(n))
	local k
	repeat str, k = str:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return str
end

local toast = holder(UDim2.fromOffset(420, 36), Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0.7, 0))
local toastText = text(toast, "", UDim2.fromScale(1, 1))

local panel = holder(UDim2.fromOffset(580, 390), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.52))
panel.Visible = false
local header = box("Frame", panel, UDim2.fromOffset(580, 66), UDim2.new(), WHITE, WHITE)
studs(header, 580, 66)
local headerIcon = image(header, INDEX, UDim2.fromOffset(60, 60), UDim2.fromOffset(10, 3))
local title = text(header, "", UDim2.fromOffset(360, 42), UDim2.fromOffset(80, 12))
title.TextXAlignment = Enum.TextXAlignment.Left
local close = box("TextButton", header, UDim2.fromOffset(52, 50), UDim2.new(1, -62, 0, 8), rgb(255,70,100), rgb(200,15,40))
text(close, "X", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.15, 0.15))
local back = box("Frame", panel, UDim2.fromOffset(568, 318), UDim2.fromOffset(6, 70), rgb(50,68,82), rgb(30,42,54))
studs(back, 568, 318, 0.95)
local body = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 2}, back)

local themes = {Rebirth = {REBIRTH, lilac, violet}, Shop = {BASKET, pink, red}, Index = {INDEX, sky, blue}}
local open, state, show
local function call(action)
	local result = hud:InvokeServer(action)
	if not result then return end
	state = result
	if result.note then
		toastText.Text = result.note
		task.delay(2.5, function() if toastText.Text == result.note then toastText.Text = "" end end)
	end
	if open then show(open) end
end

show = function(which)
	open = which
	panel.Visible = true
	title.Text = which
	local theme = themes[which]
	headerIcon.Image = theme[1]
	header.UIGradient.Color = ColorSequence.new(theme[2], theme[3])
	body:ClearAllChildren()
	if not state then return end
	local function button(label, y, a, b, action)
		local btn = box("TextButton", body, UDim2.fromOffset(320, 58), UDim2.fromOffset(124, y), a, b)
		studs(btn, 320, 58)
		text(btn, label, UDim2.new(1, -20, 0.65, 0), UDim2.new(0, 10, 0.17, 0))
		btn.Activated:Connect(function() call(action) end)
	end
	if which == "Rebirth" then
		for i, info in ipairs({{state.rebirths, "Before", 50}, {state.rebirths + 1, "After", 338}}) do
			text(body, "Rebirth " .. info[1], UDim2.fromOffset(180, 28), UDim2.fromOffset(info[3], 8))
			local card = box("Frame", body, UDim2.fromOffset(180, 112), UDim2.fromOffset(info[3], 40), rgb(30,40,50), rgb(15,20,28))
			text(card, info[2], UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 4))
			image(card, CASH, UDim2.fromOffset(58, 58), UDim2.fromOffset(61, 27))
			text(card, (1 + 0.5 * info[1]) .. "x Money", UDim2.new(1, -16, 0, 28), UDim2.new(0, 8, 1, -30), rgb(100,255,50))
		end
		text(body, "➜", UDim2.fromOffset(70, 60), UDim2.fromOffset(249, 66), rgb(70,220,80))
		text(body, "Resets your cash and trap. Pets stay!", UDim2.fromOffset(520, 24), UDim2.fromOffset(24, 162), rgb(255,70,70))
		local bar = box("Frame", body, UDim2.fromOffset(520, 34), UDim2.fromOffset(24, 194), rgb(25,35,45), rgb(25,35,45))
		local fill = make("Frame", {Size = UDim2.fromScale(math.clamp(state.cash / state.cost, 0, 1), 1), BackgroundColor3 = rgb(60,220,30), BorderSizePixel = 0}, bar)
		make("UICorner", {CornerRadius = UDim.new(0, 6)}, fill)
		text(bar, "$" .. commas(state.cash) .. " / $" .. commas(state.cost), UDim2.fromScale(1, 0.8), UDim2.fromScale(0, 0.1))
		button("REBIRTH", 244, lime, green, "rebirth")
	elseif which == "Shop" then
		image(body, BASKET, UDim2.fromOffset(110, 110), UDim2.fromOffset(229, 14))
		text(body, "Your trap: " .. state.cage, UDim2.fromOffset(520, 38), UDim2.fromOffset(24, 138))
		if state.nextName then
			button(state.nextName .. " Trap  $" .. commas(state.nextCost), 220, gold, orange, "cage")
		else
			text(body, "You own the best trap!", UDim2.fromOffset(520, 36), UDim2.fromOffset(24, 230), rgb(100,255,50))
		end
	elseif which == "Index" then
		local found = 0
		for i, sp in ipairs(state.species) do
			local col, row = (i - 1) % 6, math.floor((i - 1) / 6)
			local card = box("Frame", body, UDim2.fromOffset(82, 62), UDim2.fromOffset(16 + col * 91, 8 + row * 68), sp.found and lime or rgb(40,50,62), sp.found and green or rgb(20,26,34))
			local label = text(card, sp.found and sp.name or "???", UDim2.new(1, -8, 0.7, 0), UDim2.new(0, 4, 0.15, 0))
			if PetIcon.add(card, sp.name, sp.found, UDim2.new(1, -4, 1, -18), UDim2.fromOffset(2, 0)) then
				label.Size, label.Position = UDim2.new(1, -8, 0, 18), UDim2.new(0, 4, 1, -19)
			end
			if sp.found then found += 1 end
		end
		
		text(body, "Collected " .. found .. " / " .. #state.species, UDim2.fromOffset(520, 34), UDim2.fromOffset(24, 281))
	end
end

-- Toybox Shop (vault: Studded/UI/toybox-ui). Only changes the Shop button and Shop window
do
	local TOY_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	local INK = Color3.new(0, 0, 0)
	local BAG, CASHICON = "rbxassetid://100502433134221", "rbxassetid://77689842675584"
	local function hex(h) return Color3.fromHex(h) end
	local function label(p, str, size, props)
		local t = make("TextLabel", {BackgroundTransparency = 1, Text = str, FontFace = TOY_FONT, TextSize = size, TextColor3 = WHITE, Size = UDim2.fromScale(1, 1), ZIndex = 8}, p)
		for k, v in pairs(props or {}) do t[k] = v end
		make("UIStroke", {Thickness = math.clamp(size * 0.085, 2, 4.5), Color = INK}, t)
		return t
	end
	local function studded(o, w, h, fade)
		make("ImageLabel", {Name = "Studs", BackgroundTransparency = 1, Image = "rbxassetid://6927295847", ImageTransparency = fade or 0.4, ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(w / math.max(1, math.floor(w / 24 + 0.5)) * 4, h / math.max(1, math.floor(h / 24 + 0.5)) * 4), Size = UDim2.fromScale(1, 1), ZIndex = o.ZIndex}, o)
	end
	local function block(class, parent, x, y, w, h, top, bottom, z)
		local o = make(class, {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z or 2}, parent)
		if class == "TextButton" then o.Text, o.AutoButtonColor = "", false end
		make("UIStroke", {Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
		make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(top), hex(bottom))}, o)
		return o
	end
	-- chunky button: gloss on top, dark band at the bottom, presses down
	local function chunky(parent, x, y, w, h, top, bottom, str, size, z)
		local b = block("TextButton", parent, x, y, w, h, top, bottom, z or 4)
		studded(b, w, h, 0.75)
		make("Frame", {BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0.32, 0), ZIndex = b.ZIndex}, b)
		make("Frame", {BackgroundColor3 = INK, BackgroundTransparency = 0.75, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 7), ZIndex = b.ZIndex}, b)
		label(b, str, size)
		local s = make("UIScale", {}, b)
		b.MouseButton1Down:Connect(function() s.Scale = 0.94 end)
		b.MouseButton1Up:Connect(function() s.Scale = 1 end)
		b.MouseLeave:Connect(function() s.Scale = 1 end)
		return b
	end
	local function icon(parent, id, px, x, y, rot, z)
		for i = 0, 8 do
			local a = math.rad(i * 45)
			local d = i == 0 and 0 or 3
			make("ImageLabel", {BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromOffset(px, px), Rotation = rot or 0,
				Position = UDim2.fromOffset(x + math.cos(a) * d, y + math.sin(a) * d), ImageColor3 = i == 0 and WHITE or INK, ZIndex = (z or 6) + (i == 0 and 1 or 0)}, parent)
		end
	end

	-- the Shop button
	for _, c in ipairs(shop:GetChildren()) do c:Destroy() end
	shop.AutoButtonColor = false
	make("UIStroke", {Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, shop)
	make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex("FFD52E"), hex("F08A00"))}, shop)
	studded(shop, 160, 56, 0.55)
	make("Frame", {BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0, 17), ZIndex = 2}, shop)
	make("Frame", {BackgroundColor3 = INK, BackgroundTransparency = 0.75, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -7), Size = UDim2.new(1, 0, 0, 7), ZIndex = 2}, shop)
	icon(shop, BAG, 62, -4, -6, -10)
	label(shop, "Shop", 27, {Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -28, 1, 0)})

	-- the Shop window
	local toy = holder(UDim2.fromOffset(580, 390), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.52))
	toy.Visible = false
	local pop = make("Frame", {Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, toy)
	local popScale = make("UIScale", {}, pop)
	local bodyBox = block("Frame", pop, 0, 0, 580, 390, "101C5A", "060A2A", 1)
	local header = block("Frame", pop, 0, 0, 580, 82, "7FE4FF", "0A7BE0", 2)
	studded(header, 580, 82, 0.5)
	for _, band in ipairs({{0.55, 46}, {0.65, 18}}) do
		make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(band[1], 0.5), Size = UDim2.fromOffset(band[2], 78), Rotation = 18,
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = 3}, header)
	end
	icon(header, BASKET, 100, 8, -16, -10)
	label(header, "Traps", 40, {Position = UDim2.fromOffset(112, 0), Size = UDim2.fromOffset(220, 82), TextXAlignment = Enum.TextXAlignment.Left})
	local x = chunky(header, 506, 12, 60, 58, "FF3030", "C80000", "X", 30)
	local content = make("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 82), Size = UDim2.fromOffset(580, 308), ZIndex = 3}, pop)

	local function fill()
		content:ClearAllChildren()
		if not state then return end
		local card = block("Frame", content, 20, 20, 540, 112, "FFC21A", "F05A00")
		studded(card, 540, 112, 0.6)
		label(card, "Your Trap", 22, {Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(300, 28), TextXAlignment = Enum.TextXAlignment.Left})
		label(card, tostring(state.cage), 38, {Position = UDim2.fromOffset(20, 50), Size = UDim2.fromOffset(330, 44), TextXAlignment = Enum.TextXAlignment.Left})
		icon(card, BASKET, 92, 430, 10, 8)
		local next = block("Frame", content, 20, 152, 540, 136, "5FD6FF", "1470D0")
		studded(next, 540, 136, 0.6)
		if state.nextName then
			label(next, "Next: " .. state.nextName .. " Trap", 28, {Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(540, 34)})
			local buy = chunky(next, 120, 60, 300, 60, "7CF53A", "1FB000", "", 30)
			icon(buy, CASHICON, 54, 16, 2, -8)
			label(buy, "$" .. commas(state.nextCost), 30, {Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -40, 1, 0)})
			buy.Activated:Connect(function() call("cage") end)
		else
			label(next, "You own the best trap!", 30)
		end
	end

	local oldShow = show
	show = function(which)
		if which ~= "Traps" then
			toy.Visible = false
			return oldShow(which)
		end
		open = which
		panel.Visible = false
		if not toy.Visible then
			toy.Visible = true
			popScale.Scale = 0.7
			game:GetService("TweenService"):Create(popScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), {Scale = 1}):Play()
		end
		fill()
	end
	x.Activated:Connect(function() open = nil toy.Visible = false end)
end

-- Toybox Index and Rebirth (vault: Studded/UI/toybox-ui). The Shop is not touched
do
	local Tween, Run = game:GetService("TweenService"), game:GetService("RunService")
	local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
	local INK = Color3.new(0, 0, 0)
	local BOOK, SPIN, MONEY, CUP = "rbxassetid://88251876852077", "rbxassetid://70982472555300", "rbxassetid://77689842675584", "rbxassetid://94922324878489"
	local TIERS = {
		{"Common", "rbxassetid://77556779836674", "E4E6EC", "8D929C"},
		{"Rare", "rbxassetid://114101458185377", "5FD6FF", "1470D0"},
		{"Epic", "rbxassetid://74134394334532", "D59BFF", "7A1FE0"},
		{"Golden", "rbxassetid://100869676063303", "FFE14A", "E08A00"},
		{"Mythic", "rbxassetid://106768451390192", "FF8FB0", "E0104A"},
		{"Celestial", "rbxassetid://78307802311698", "7D8BFF", "1A0FA8"},
	}
	local function hex(h) return Color3.fromHex(h) end
	local function tween(o, t, props, style, dir)
		local tw = Tween:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Back, dir or Enum.EasingDirection.Out), props)
		tw:Play()
		return tw
	end
	local function label(p, str, size, x, y, w, h, left, z)
		local t = make("TextLabel", {BackgroundTransparency = 1, Text = str, FontFace = HEAVY, TextSize = size, TextColor3 = WHITE,
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = z or 18,
			TextXAlignment = left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center}, p)
		make("UIStroke", {Thickness = math.clamp(size * 0.085, 2, 4.5), Color = INK}, t)
		return t
	end
	local function studded(o, w, h, fade)
		make("ImageLabel", {Name = "Studs", BackgroundTransparency = 1, Image = "rbxassetid://6927295847", ImageTransparency = fade, ScaleType = Enum.ScaleType.Tile,
			TileSize = UDim2.fromOffset(w / math.max(1, math.floor(w / 24 + 0.5)) * 4, h / math.max(1, math.floor(h / 24 + 0.5)) * 4), Size = UDim2.fromScale(1, 1), ZIndex = o.ZIndex}, o)
	end
	local function block(class, parent, x, y, w, h, top, bottom, z)
		local o = make(class, {Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = z}, parent)
		if class == "TextButton" then o.Text, o.AutoButtonColor = "", false end
		make("UIStroke", {Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
		make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(top), hex(bottom))}, o)
		return o
	end
	local function shine(o)
		make("Frame", {BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 0.32, 0), ZIndex = o.ZIndex}, o)
		make("Frame", {BackgroundColor3 = INK, BackgroundTransparency = 0.75, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -6), Size = UDim2.new(1, 0, 0, 6), ZIndex = o.ZIndex}, o)
	end
	local function press(b)
		local s = make("UIScale", {}, b)
		b.MouseButton1Down:Connect(function() tween(s, 0.08, {Scale = 0.92}, Enum.EasingStyle.Quad) end)
		b.MouseButton1Up:Connect(function() tween(s, 0.25, {Scale = 1}) end)
		b.MouseLeave:Connect(function() tween(s, 0.25, {Scale = 1}) end)
	end
	-- icon with a black outline, in one frame so it can spin as a whole
	local function icon(parent, id, px, x, y, rot, z)
		local f = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + px / 2, y + px / 2), Size = UDim2.fromOffset(px, px), Rotation = rot or 0, ZIndex = z or 18}, parent)
		local d = px > 40 and 3 or 2
		for i = 0, 8 do
			local a, r = math.rad(i * 45), i == 0 and 0 or d
			make("ImageLabel", {BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1),
				Position = UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r), ImageColor3 = i == 0 and WHITE or INK, ZIndex = (z or 18) + (i == 0 and 1 or 0)}, f)
		end
		return f
	end

	-- the two buttons
	local function rail(btn, name, id, topColor, bottomColor)
		btn:ClearAllChildren()
		btn.AutoButtonColor = false
		make("UICorner", {CornerRadius = UDim.new(0, 5)}, btn)
		make("UIStroke", {Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, btn)
		make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex(topColor), hex(bottomColor))}, btn)
		studded(btn, 84, 84, 0.7)
		icon(btn, id, 64, 10, 2, 0, 3)
		label(btn, name, 19, 0, 58, 84, 24, false, 6)
		press(btn)
	end
	rail(indexButton, "Index", BOOK, "8CF25A", "18A000")
	rail(rebirthButton, "Rebirth", SPIN, "E2A6FF", "7A22D8")
	rail(baitButton, "Baits", "rbxassetid://99965089651229", "FFC26B", "E8701A")
	rail(tradeButton, "Trade", "rbxassetid://79466628555036", "7FD8FF", "1C6FDC")
	rail(dailyButton, "Daily", "rbxassetid://103876842715011", "FFE36B", "F08A00")
	do
		-- a red badge on Trade when somebody asks you, and on Daily when the free crate is there
		local function badge(parent, str)
			local b = block("Frame", parent, 56, -8, 34, 28, "FF5A48", "C81E1E", 8)
			make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
			b.Visible = false
			return b, label(b, str, 18, 0, 0, 34, 28, false, 9)
		end
		local asks, count = badge(tradeButton, "0")
		task.spawn(function()
			local hub = player.PlayerGui:WaitForChild("PetTradingHub", 30)
			if not hub then return end
			local function update()
				local n = hub:GetAttribute("Asks") or 0
				asks.Visible, count.Text = n > 0, tostring(n)
			end
			hub:GetAttributeChangedSignal("Asks"):Connect(update)
			update()
		end)
		local free = badge(dailyButton, "!")
		local time
		for _, o in ipairs(dailyButton:GetChildren()) do if o:IsA("TextLabel") then time = o end end
		RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data)
			if kind ~= "ui" or not data.daily then return end
			local left = data.daily
			free.Visible = left <= 0
			free.Rotation = math.sin(os.clock() * 6) * 8
			time.Text = left <= 0 and "FREE!" or left >= 3600 and math.ceil(left / 3600) .. "h" or math.ceil(left / 60) .. "m"
		end)
	end
	do
		local badge = block("Frame", baitButton, 56, -8, 34, 28, "FF5A48", "C81E1E", 8)
		make("UICorner", {CornerRadius = UDim.new(0, 8)}, badge)
		local count = label(badge, "0", 18, 0, 0, 34, 28, false, 9)
		badge.Visible = false
		RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data)
			if kind ~= "ui" or not data.crates then return end
			myCrates = data.crates
			local n = (myCrates.wood or 0) + (myCrates.gold or 0)
			badge.Visible = n > 0
			count.Text = n > 99 and "99+" or tostring(n)
		end)
	end

	-- window with a studded header, moving light bands and a spinning title icon
	local function window(name, id, topColor, bottomColor)
		local w = {}
		w.root = holder(UDim2.fromOffset(580, 390), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.52))
		w.root.Visible = false
		w.pop = make("Frame", {Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1}, w.root)
		w.scale = make("UIScale", {}, w.pop)
		local back = block("Frame", w.pop, 0, 0, 580, 390, "101C5A", "060A2A", 11)
		back.Active = true
		studded(back, 580, 390, 0.88)
		w.header = block("Frame", w.pop, 0, 0, 580, 82, topColor, bottomColor, 12)
		studded(w.header, 580, 82, 0.5)
		local clip = make("Frame", {BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 13}, w.header)
		local bands = {}
		for i, b in ipairs({{0.2, 46}, {0.32, 18}, {0.9, 30}}) do
			bands[i] = {make("ImageLabel", {BackgroundColor3 = WHITE, BackgroundTransparency = 0.8, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(b[1], 0.5), Size = UDim2.fromOffset(b[2], 82), ZIndex = 13}, clip), b[1]}
		end
		Run.RenderStepped:Connect(function()
			if not w.root.Visible then return end
			for _, b in ipairs(bands) do b[1].Position = UDim2.fromScale((b[2] + os.clock() * 0.18) % 1.4 - 0.2, 0.5) end
		end)
		w.icon = icon(w.header, id, 96, 8, -14, -8, 19)
		w.iconScale = make("UIScale", {}, w.icon)
		label(w.header, name, 38, 110, 0, 200, 82, true)
		local x = block("TextButton", w.header, 506, 12, 60, 58, "FF3030", "C80000", 18)
		shine(x)
		label(x, "X", 30, 0, 0, 60, 58, false, 20)
		press(x)
		w.content = make("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 82), Size = UDim2.fromOffset(580, 308), ZIndex = 13}, w.pop)
		function w.show()
			if w.root.Visible and not w.closing then return end
			w.closing = nil
			w.root.Visible = true
			w.scale.Scale, w.pop.Position = 0.4, UDim2.new(0.5, 0, 0.5, 80)
			w.iconScale.Scale, w.icon.Rotation = 0, -200
			tween(w.scale, 0.45, {Scale = 1})
			tween(w.pop, 0.4, {Position = UDim2.fromScale(0.5, 0.5)})
			task.delay(0.12, function()
				tween(w.iconScale, 0.5, {Scale = 1})
				tween(w.icon, 0.5, {Rotation = -8})
			end)
		end
		function w.hide(quick)
			if not w.root.Visible then return end
			if quick then w.closing = nil w.root.Visible = false return end
			local me = {}
			w.closing = me
			tween(w.scale, 0.2, {Scale = 0.4}, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Connect(function()
				if w.closing == me then w.closing = nil w.root.Visible = false end
			end)
		end
		x.Activated:Connect(function() open = nil w.hide() end)
		return w
	end

	-- Index
	local index = window("Index", BOOK, "A6F56A", "17A300")
	icon(index.header, CUP, 50, 246, 8, -6, 20)
	local barBox = block("Frame", index.header, 284, 18, 208, 30, "05070F", "05070F", 14)
	local barFill = make("Frame", {BackgroundColor3 = hex("FFC21A"), BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 15}, barBox)
	local barText = label(barBox, "", 16, 0, 0, 208, 30)
	label(index.header, "Trap pets to fill it up!", 13, 270, 54, 226, 20)
	local grid = make("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(160, 6), Size = UDim2.fromOffset(412, 296), ScrollBarThickness = 7,
		ScrollBarImageColor3 = hex("3FCB2A"), CanvasSize = UDim2.new(), ClipsDescendants = true, ZIndex = 13}, index.content)
	local tab, tabs, drawn = 0, {}, nil
	local function tierOf(sp)
		if type(sp.tier) == "number" then return sp.tier end
		for i, t in ipairs(TIERS) do if t[1] == sp.tier then return i end end
		return 1
	end
	local function fillIndex()
		if not state then return end
		local found, key = 0, tostring(tab)
		for _, sp in ipairs(state.species) do
			if sp.found then found += 1 end
			key = key .. (sp.found and "1" or "0")
		end
		barText.Text = found .. " / " .. #state.species .. " Found"
		tween(barFill, 0.6, {Size = UDim2.fromScale(math.clamp(found / math.max(1, #state.species), 0, 1), 1)}, Enum.EasingStyle.Quad)
		for i, t in pairs(tabs) do t.Position = UDim2.fromOffset(i == tab and 14 or 8, 10 + i * 42) t.Shade.Visible = i ~= tab end
		if key == drawn then return end -- nothing new: keep the pictures
		drawn = key
		grid:ClearAllChildren()
		grid.CanvasPosition = Vector2.new()
		local n = 0
		for _, sp in ipairs(state.species) do
			local tier = math.clamp(tierOf(sp), 1, #TIERS)
			if tab ~= 0 and tier ~= tab then continue end
			local col, row = n % 4, math.floor(n / 4)
			n += 1
			local look = TIERS[tier]
			local card = block("Frame", grid, 6 + col * 98, 6 + row * 106, 88, 96, sp.found and look[3] or "18256B", sp.found and look[4] or "0A1038", 14)
			studded(card, 88, 96, sp.found and 0.6 or 0.85)
			if PetIcon.add(card, sp.name, sp.found, UDim2.fromOffset(80, 70), UDim2.fromOffset(4, 6)) then card.Icon.ZIndex = 15 end
			icon(card, look[2], 24, 2, 2, 0, 16)
			local name = label(card, sp.found and sp.name or "???", 13, 3, 74, 82, 18)
			name.TextScaled = true
			make("UITextSizeConstraint", {MaxTextSize = 14}, name)
			local s = make("UIScale", {Scale = 0.6}, card)
			task.delay(math.min(n, 16) * 0.02, function() if card.Parent then tween(s, 0.3, {Scale = 1}) end end)
		end
		grid.CanvasSize = UDim2.fromOffset(0, math.ceil(n / 4) * 106 + 8)
	end
	for i = 0, #TIERS do
		local look = TIERS[i] or {"All", BOOK, "FFE14A", "E0A000"}
		local b = block("TextButton", index.content, 8, 10 + i * 42, 132, 34, look[3], look[4], 14)
		shine(b)
		icon(b, look[2], 32, 2, 1, 0, 16)
		label(b, look[1], 15, 38, 0, 92, 34, true)
		make("Frame", {Name = "Shade", BackgroundColor3 = INK, BackgroundTransparency = 0.72, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 15}, b)
		press(b)
		b.Activated:Connect(function() tab = i fillIndex() end)
		tabs[i] = b
	end

	-- Rebirth
	local rebirth = window("Rebirth", SPIN, "E7B3FF", "8A2BE2")
	local arrow
	local function card(x, title, colors)
		local c = block("Frame", rebirth.content, x, 16, 216, 124, colors[1], colors[2], 14)
		studded(c, 216, 124, 0.6)
		label(c, title, 16, 0, 6, 216, 20)
		icon(c, MONEY, 54, 81, 28, 0, 16)
		return label(c, "", 24, 0, 88, 216, 28)
	end
	local before = card(20, "NOW", {"5FD6FF", "1470D0"})
	local after = card(344, "AFTER", {"FFD84A", "F07A00"})
	arrow = label(rebirth.content, "➜", 54, 246, 44, 88, 64)
	arrow.TextColor3 = hex("7CF53A")
	Run.RenderStepped:Connect(function()
		if rebirth.root.Visible then arrow.Position = UDim2.fromOffset(246 + math.sin(os.clock() * 5) * 6, 44) end
	end)
	label(rebirth.content, "Resets your cash and trap. Pets stay!", 17, 20, 148, 540, 24).TextColor3 = hex("FF6A6A")
	local costBox = block("Frame", rebirth.content, 20, 178, 540, 36, "05070F", "05070F", 14)
	local costFill = make("Frame", {BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 15}, costBox)
	make("UIGradient", {Rotation = 90, Color = ColorSequence.new(hex("9CFF5A"), hex("1FB000"))}, costFill)
	local costText = label(costBox, "", 19, 0, 0, 540, 36)
	local go = block("TextButton", rebirth.content, 130, 232, 320, 62, "7CF53A", "1FB000", 14)
	studded(go, 320, 62, 0.75)
	shine(go)
	icon(go, SPIN, 50, 14, 5, 0, 16)
	label(go, "REBIRTH", 30, 40, 0, 280, 62)
	press(go)
	go.Activated:Connect(function() call("rebirth") end)
	local function fillRebirth()
		if not state then return end
		before.Text = (1 + 0.5 * state.rebirths) .. "x Money"
		after.Text = (1.5 + 0.5 * state.rebirths) .. "x Money"
		costText.Text = "$" .. commas(state.cash) .. " / $" .. commas(state.cost)
		tween(costFill, 0.5, {Size = UDim2.fromScale(math.clamp(state.cash / state.cost, 0, 1), 1)}, Enum.EasingStyle.Quad)
	end

	-- the Robux shop (what is in it: ReplicatedStorage.Modules.ShopItems). One long page: the tabs slide to their part
	local fillShop, robux
	do
		local Market = game:GetService("MarketplaceService")
		local Shop = require(RS.Modules:WaitForChild("ShopItems"))
		local Baits = require(RS.Modules:WaitForChild("Baits"))
		local LOOKS = { -- colours of each part: big offer, its rays, cards, their rays
			{{"FFDA85", "FFA030", "F56A12"}, "FFF0C4", {"9BE8FF", "42B6FF", "1C7AE6"}, "D2F4FF"},
			{{"E9B4FF", "B862FF", "7C2CEB"}, "F3D6FF", {"FFB3D7", "FF64AA", "E2307F"}, "FFDCEC"},
			{{"9CFFE6", "2EDDBA", "0C9F92"}, "D5FFF4", {"FFE988", "FFBB2C", "F38410"}, "FFF6CC"},
		}
		local PART, CRATES = 340, 490 -- height of a part with offers, and of the crates
		local tops, full = {}, 4
		for i, page in ipairs(Shop.Tabs) do tops[i] = full - 4 full += page.Crates and CRATES or PART end
		robux = window("Shop", "rbxassetid://100502433134221", "A2F0FF", "1F84EA")
		robux.pop:FindFirstChildOfClass("Frame").UIGradient.Color = ColorSequence.new(hex("2A52B4"), hex("142869"))
		local scroll = make("ScrollingFrame", {BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(3, 4), Size = UDim2.fromOffset(574, 301), CanvasSize = UDim2.new(),
			ScrollBarThickness = 8, ScrollBarImageColor3 = hex("6FD8FF"), ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 13}, robux.content)
		scroll.CanvasSize = UDim2.fromOffset(0, full)
		local tabs, updates, sway, at = {}, {}, {}, 0

		local function paint(o, c)
			local g = o:FindFirstChildOfClass("UIGradient")
			g.Color = c[3] and ColorSequence.new({ColorSequenceKeypoint.new(0, hex(c[1])), ColorSequenceKeypoint.new(0.5, hex(c[2])), ColorSequenceKeypoint.new(1, hex(c[3]))}) or ColorSequence.new(hex(c[1]), hex(c[2]))
		end
		local function rays(p, x, y, px, color)
			make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://113191300303143", ImageColor3 = hex(color), ImageTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), ZIndex = 14}, p)
		end
		local function clock(s) s = math.ceil(s) return string.format("%d:%02d", s // 60, s % 60) end
		-- the small text of an item, with what you have of it right now
		local function sub(item)
			if not state then return item.Sub end
			local s, gone = state.shop, os.clock() - at
			if item.Rescues == 1 and s.rescues > 0 then return "You have " .. s.rescues end
			if item.Shield and s.shield - gone > 0 then return clock(s.shield - gone) .. " left" end
			if item.Potion and s.potion - gone > 0 then return clock(s.potion - gone) .. " left" end
			return item.Sub
		end
		local function buyButton(p, key, x, y, w, h, size)
			local item = Shop.Items[key]
			local owned, soon
			local poor = 0 -- until when it says that you can't pay it
			local b = block("TextButton", p, x, y, w, h, "FFFFFF", "FFFFFF", 16)
			studded(b, w, h, 0.8)
			shine(b)
			local t = label(b, "", size, 0, -1, w, h, false, 20)
			press(b)
			table.insert(updates, function()
				owned = state and item.Flag and state.shop[item.Flag]
				soon = item.Soon or item.Id == 0 and not (state and state.shop.test)
				local have = item.Crate and myCrates[item.Crate] or 0
				local canOpen = item.Crate and not item.Cash and have >= (item.Amount > 1 and 2 or 1) -- Golden Crates you already bought
				if item.Crate and not item.Cash and state and state.shop.noRandom then soon = true end -- this player may not buy random things
				if canOpen then soon = false end
				paint(b, owned and {"FFE36B", "FF9F14"} or soon and {"8C9BB8", "4C5A78"} or {"C9FF92", "66E63C", "2FB21F"})
				if canOpen then t.Text = "OPEN " .. (item.Amount > 1 and math.min(have, 10) or 1) return end
				if item.Cash then
					local cost = math.max(0, item.Amount - have) * item.Cash
					t.Text = os.clock() < poor and "Not enough!" or item.Amount .. "x  " .. (cost > 0 and "$" .. commas(cost) or "FREE!")
					return
				end
				t.Text = (item.Count and item.Count .. "x   " or "") .. (owned and "OWNED" or soon and "SOON" or "R$ " .. item.Price)
			end)
			b.Activated:Connect(function()
				if owned or soon then return end
				local have = item.Crate and myCrates[item.Crate] or 0
				if item.Cash then
					if cashValue.Value < math.max(0, item.Amount - have) * item.Cash then poor = os.clock() + 1.5 t.Text = "Not enough!" else call("open:" .. item.Crate .. ":" .. item.Amount) end
				elseif item.Crate and have >= (item.Amount > 1 and 2 or 1) then
					call("open:" .. item.Crate .. ":" .. (item.Amount > 1 and math.min(have, 10) or 1))
				elseif item.Id == 0 then
					call("test:" .. key)
				elseif item.Kind == "pass" then
					pcall(function() Market:PromptGamePassPurchase(player, item.Id) end)
				else
					pcall(function() Market:PromptProductPurchase(player, item.Id) end)
				end
			end)
			return b
		end

		-- the window is scaled to the screen, and scrolling counts in real pixels
		local function pixels() return math.max(0.05, scroll.AbsoluteSize.Y / scroll.Size.Y.Offset) end
		local glints = {}
		-- a crate with the baits you could get. The last one is bigger, black and ???
		local function crateCard(key, y, look, rayColor, part)
			local crate = Baits.Crates[key]
			local card = block("Frame", scroll, 14, y, 538, 204, "FFFFFF", "FFFFFF", 14)
			paint(card, look)
			card.ClipsDescendants = true
			rays(card, 58, 100, 900, rayColor)
			studded(card, 538, 204, 0.8)
			label(card, crate.Name, 27, 14, 8, 300, 34, true)
			table.insert(sway, {icon(card, crate.Icon, 92, 12, 54, 0, 16), 5, part})
			for i, item in ipairs(crate.Items) do
				local bait = Baits.List[item[1]]
				local tier = TIERS[bait.Tier]
				local tile = block("Frame", card, 116 + (i - 1) * 76, 54, 70, 92, tier[3], tier[4], 15)
				studded(tile, 70, 92, 0.85)
				icon(tile, bait.Icon, 46, 12, 21, 0, 17)
				local name = label(tile, bait.Short or bait.Name, 12, 2, 3, 66, 16, false, 20)
				name.TextScaled = true
				make("UITextSizeConstraint", {MaxTextSize = 13}, name)
				label(tile, item[2] .. "%", 16, 0, 69, 70, 22, false, 20)
			end
			local big = block("Frame", card, 424, 12, 102, 134, "FFFFFF", "FFFFFF", 15)
			paint(big, {"FFE97A", "FFB62E", "F27A12"})
			big.ClipsDescendants = true
			rays(big, 51, 58, 300, "FFF8D6")
			for _, o in ipairs(icon(big, Baits.List[crate.Secret[1]].Icon, 84, 9, 13, 0, 17):GetChildren()) do if o:IsA("ImageLabel") then o.ImageColor3 = INK end end
			label(big, "???", 40, 0, 32, 102, 46, false, 20)
			label(big, crate.Secret[2] .. "%", 20, 0, 106, 102, 26, false, 20)
			local n = #crate.Buy
			local w = (514 - (n - 1) * 12) / n
			for i, item in ipairs(crate.Buy) do buyButton(card, item, 12 + (i - 1) * (w + 12), 156, w, 36, 21) end
		end
		for part, page in ipairs(Shop.Tabs) do
			local look, top = LOOKS[part], tops[part]
			if page.Crates then
				toBaits = function() tween(scroll, 0.5, {CanvasPosition = Vector2.new(0, top * pixels())}, Enum.EasingStyle.Quint) end
				for i, key in ipairs(page.Crates) do crateCard(key, top + 48 + (i - 1) * 218, look[i * 2 - 1], look[i * 2], part + i) end
			end
			icon(scroll, page.Icon, 32, 16, top + 8, -6, 16)
			label(scroll, page.Name, 25, 58, top + 6, 300, 36, true)
			if not page.Crates then
			-- the big offer
			local item = Shop.Items[page.Big]
			local big = block("Frame", scroll, 14, top + 48, 538, 118, "FFFFFF", "FFFFFF", 14)
			paint(big, look[1])
			big.ClipsDescendants = true
			rays(big, 64, 59, 760, look[2])
			studded(big, 538, 118, 0.78)
			table.insert(sway, {icon(big, item.Icon, 92, 18, 13, -6, 16), 6, part})
			label(big, item.Name, 28, 124, 12, 270, 34, true)
			local text = label(big, item.Sub, 17, 124, 48, 252, 62, true)
			text.TextWrapped, text.TextYAlignment = true, Enum.TextYAlignment.Top
			local buy = buyButton(big, page.Big, 388, 54, 134, 48, 24)
			buy.ClipsDescendants = true
			if not item.Soon then
				table.insert(glints, make("Frame", {BackgroundColor3 = WHITE, BackgroundTransparency = 0.45, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(-0.3, 0.5), Size = UDim2.fromOffset(16, 90), Rotation = 20, ZIndex = 17}, buy))
			end
			if item.Tag then
				local tag = block("Frame", big, 396, 14, 118, 26, "FF5A48", "D81F1F", 16)
				label(tag, item.Tag, 14, 0, 0, 118, 26, false, 20)
			end
			-- the cards under it
			local n = #page.Cards
			local w = (538 - (n - 1) * 14) / n
			local wide = n < 3
			for i, key in ipairs(page.Cards) do
				local it = Shop.Items[key]
				local card = block("Frame", scroll, 14 + (i - 1) * (w + 14), top + 182, w, 142, "FFFFFF", "FFFFFF", 14)
				paint(card, look[3])
				card.ClipsDescendants = true
				rays(card, wide and 53 or w / 2, 58, 480, look[4])
				studded(card, w, 142, 0.8)
				label(card, it.Name, 20, 0, 5, w, 26)
				table.insert(sway, {icon(card, it.Icon, wide and 66 or 50, wide and 20 or w / 2 - 25, 30, -6, 16), 4, part + i * 0.9})
				local t = label(card, it.Sub, wide and 18 or 15, wide and 98 or 0, wide and 34 or 80, wide and w - 110 or w, wide and 58 or 18, wide)
				t.TextWrapped = wide
				table.insert(updates, function() t.Text = sub(it) end)
				buyButton(card, key, 12, 101, w - 24, 32, 19)
			end
			end
			-- the tab on top slides to this part
			local b = block("TextButton", robux.header, 222 + (part - 1) * 93, 21, 88, 40, "FFFFFF", "FFFFFF", 16)
			icon(b, page.Icon, 28, 3, 6, -6, 17)
			label(b, page.Name, 13, 32, 0, 54, 40, true, 20)
			press(b)
			b.Activated:Connect(function() tween(scroll, 0.5, {CanvasPosition = Vector2.new(0, top * pixels())}, Enum.EasingStyle.Quint) end)
			tabs[part] = b
		end
		local lit
		local function light()
			local y = scroll.CanvasPosition.Y / pixels()
			local now = 1
			for k, top in ipairs(tops) do if y + 130 >= top then now = k end end
			if now == lit then return end
			lit = now
			for k, b in ipairs(tabs) do paint(b, k == now and {"FFE36B", "FF9F14"} or {"4F9BF0", "1F57B4"}) end
		end
		scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(light)
		light()

		local function refreshAll() for _, f in ipairs(updates) do f() end end
		fillShop = function() at = os.clock() refreshAll() end
		refreshAll()
		-- small movements while the window is open
		Run.RenderStepped:Connect(function()
			if not robux.root.Visible then return end
			local t = os.clock()
			for _, s in ipairs(sway) do s[1].Rotation = -6 + math.sin(t * 2.2 + s[3]) * s[2] end
			for _, g in ipairs(glints) do g.Position = UDim2.fromScale(math.min((t % 2.6) * 2, 1.6) - 0.3, 0.5) end
		end)
		-- clocks count down while the window is open
		task.spawn(function() while true do task.wait(0.5) if robux.root.Visible then refreshAll() end end end)
		-- the real prices, for everything that is made on Roblox
		task.spawn(function()
			for _, it in pairs(Shop.Items) do
				if it.Id and it.Id ~= 0 then
					local ok, info = pcall(function() return Market:GetProductInfo(it.Id, it.Kind == "pass" and Enum.InfoType.GamePass or Enum.InfoType.Product) end)
					if ok and info.PriceInRobux then it.Price = info.PriceInRobux end
				end
			end
		end)
		local function refresh(_, _, bought) if bought then task.wait(1) call("state") end end
		Market.PromptProductPurchaseFinished:Connect(refresh)
		Market.PromptGamePassPurchaseFinished:Connect(refresh)
	end

	-- your baits: one card for each, tap to use it
	local bag = window("Baits", "rbxassetid://99965089651229", "FFC98A", "E8641A")
	local fillBag
	do
		local Baits = require(RS.Modules:WaitForChild("Baits"))
		local get = block("TextButton", bag.header, 318, 17, 170, 48, "B6F57C", "2FA81F", 18)
		studded(get, 170, 48, 0.8)
		shine(get)
		label(get, "GET MORE", 20, 0, -1, 170, 48, false, 20)
		press(get)
		get.Activated:Connect(function()
			show("Shop")
			task.wait(0.5)
			toBaits()
		end)
		local cards = {}
		for i, key in ipairs(Baits.Order) do
			local bait = Baits.List[key]
			local look = TIERS[bait.Tier] or {"Secret", nil, "FFE07A", "EE7A14"}
			local c = block("Frame", bag.content, 12 + (i - 1) % 3 * 189, 10 + math.floor((i - 1) / 3) * 148, 178, 138, "FFFFFF", "FFFFFF", 14)
			studded(c, 178, 138, 0.82)
			local name = label(c, "", 17, 6, 4, 166, 22)
			local pic = icon(c, bait.Icon, 54, 9, 28, 0, 16)
			local text = label(c, "", 15, 68, 27, 108, 58, true)
			text.TextWrapped = true
			local level = label(c, "", 14, 0, 85, 178, 18)
			local use = block("TextButton", c, 10, 104, 158, 27, "FFFFFF", "FFFFFF", 16)
			shine(use)
			local useText = label(use, "", 15, 0, -1, 158, 27, false, 20)
			press(use)
			use.Activated:Connect(function() if state and (state.lures[key] or 0) > 0 then call("equip:" .. key) end end)
			cards[key] = function()
				local n = state.lures[key] or 0
				local l = Baits.Level(n)
				local using = state.using == key
				c.UIGradient.Color = ColorSequence.new(hex(l > 0 and look[3] or "3A4A86"), hex(l > 0 and look[4] or "18234F"))
				for k, o in ipairs(pic:GetChildren()) do if o:IsA("ImageLabel") then o.ImageColor3 = l > 0 and k == 1 and WHITE or INK end end
				name.Text = l > 0 and bait.Name or "???"
				text.Text = l > 0 and bait.Text(bait, l) or "Find it in crates"
				local need = Baits.NEED[l + 1]
				level.Text = l == 0 and "" or need and "Level " .. l .. "  (" .. n .. "/" .. need .. ")" or "Level " .. l .. "  MAX"
				use.Visible = l > 0
				use.UIGradient.Color = ColorSequence.new(hex(using and "FFE36B" or "B6F57C"), hex(using and "F29A12" or "2FA81F"))
				useText.Text = using and "USING" or "USE"
			end
		end
		fillBag = function() if state then for _, f in pairs(cards) do f() end end end
	end

	local mine = {Index = {index, fillIndex}, Rebirth = {rebirth, fillRebirth}, Shop = {robux, fillShop}, Baits = {bag, fillBag}}
	-- crates open on the floor, so the windows go away
	RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, info)
		if kind ~= "opened" or info.player ~= player.UserId then return end
		open = nil
		for _, m in pairs(mine) do m[1].hide() end
		task.delay(0.3, call, "state")
	end)
	local oldShow = show
	show = function(which)
		for name, m in pairs(mine) do if name ~= which then m[1].hide(true) end end
		local m = mine[which]
		if not m then return oldShow(which) end
		if open == "Traps" then oldShow("Rebirth") end -- closes the Traps window
		panel.Visible = false
		open = which
		m[1].show()
		m[2]()
	end
end
-- end Toybox Index and Rebirth

close.Activated:Connect(function() open = nil panel.Visible = false end)
local function openPanel(which) show(which) call("state") end
shop.Activated:Connect(function() openPanel("Shop") end)
cageButton.Activated:Connect(function() openPanel("Traps") end)
indexButton.Activated:Connect(function() openPanel("Index") end)
rebirthButton.Activated:Connect(function() openPanel("Rebirth") end)
base.Activated:Connect(function() call("base") end)
baitButton.Activated:Connect(function() openPanel("Baits") end)
dailyButton.Activated:Connect(function() call("daily") end)
tradeButton.Activated:Connect(function()
	local hub = player.PlayerGui:FindFirstChild("PetTradingHub")
	if hub then hub.Enabled = not hub.Enabled end
end)
local sellArmed = 0
local holding = false -- with a pet on your head Sell only sells that one
RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data) if kind == "ui" then holding = data.hold == true end end)
sell.Activated:Connect(function()
	if holding then
		sellArmed = 0
		call("sell")
		return
	end
	if os.clock() - sellArmed < 3 then
		sellArmed = 0
		call("sell")
	else
		sellArmed = os.clock()
		toastText.Text = "Tap Sell again to sell ALL pets"
		task.delay(3, function() if toastText.Text == "Tap Sell again to sell ALL pets" then toastText.Text = "" end end)
	end
end)
local function update() cashText.Text = "$" .. commas(cashValue.Value) end
cashValue.Changed:Connect(update)
update()
