-- The admin panel. It lies in ServerStorage.AdminPanel, and the server only gives it to admins (AdminServer).
-- It is made of pieces of Astra's Pet Trading Hub (the children of this script)
local RS, Tween = game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local gui = script.Parent
local Modules = RS:WaitForChild("Modules")
local Kinds, Events, PetIcon = require(Modules:WaitForChild("PetKinds")), require(Modules:WaitForChild("GameEvents")), require(Modules:WaitForChild("PetIcon"))
local remote, eventState = RS:WaitForChild("AdminFunction"), RS:WaitForChild("EventState")
local window = gui:WaitForChild("Window")
local pop = window:WaitForChild("Pop")
local P = {}
for _, n in ipairs({"Tab", "Big", "Card", "Player", "Panel", "Search"}) do P[n] = script:WaitForChild(n) P[n].Parent = nil end
local WHITE, INK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local FONT = pop:WaitForChild("Title").FontFace
local GREEN, YELLOW, RED, GREY, DARK = {"C9FF92", "66E63C", "2FB21F"}, {"FFF08A", "FFC93A", "F59A12"}, {"FF7A6B", "F0352B", "B81414"}, {"9AA8C4", "6B7A9C", "4A5878"}, {"3A4A66", "2C3A54", "222D44"}
local BLUE = {"91F8FF", "24C3FA", "0773DE"}
local TIERS = {
	{"Common", "EDEFF5", "B9BFCC", "7F8592"}, {"Rare", "86DCFF", "3FA8F2", "2276D4"}, {"Epic", "D7A6FF", "9C55F0", "6A28C8"}, {"Golden", "FFE97A", "FFBE2E", "DE8600"},
	{"Mythic", "FF9AB8", "FF4F7E", "C81E4E"}, {"Celestial", "A9B4FF", "5C68F0", "2A1FB0"}, {"Secret", "C0A4FF", "6E48D8", "341A92"},
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function kid(o, name) return o:FindFirstChild(name) end
local function paint(o, c)
	o:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex(c[1])), ColorSequenceKeypoint.new(0.5, Color3.fromHex(c[2])), ColorSequenceKeypoint.new(1, Color3.fromHex(c[3]))})
end
local function short(n)
	for _, u in ipairs({{1e12, "T"}, {1e9, "B"}, {1e6, "M"}, {1e3, "K"}}) do if n >= u[1] then return "$" .. math.floor(n / u[1] * 10) / 10 .. u[2] end end
	return "$" .. math.floor(n)
end
-- text that gets smaller instead of being cut off
local limits = {}
local function fit(t, size)
	size = size or t.TextSize
	local c = make("UITextSizeConstraint", {MinTextSize = 1, MaxTextSize = math.max(2, math.floor(size * window.Fit.Scale + 0.5))}, t)
	table.insert(limits, {c, size})
	t.TextScaled = true
end
local function label(parent, str, x, y, w, h, size, left, color)
	local t = make("TextLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Text = str, FontFace = FONT, TextSize = size, TextColor3 = color or WHITE,
		TextXAlignment = left and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center, ZIndex = 12}, parent)
	make("UIStroke", {Thickness = math.clamp(size * 0.11, 2, 4), Color = INK}, t)
	fit(t)
	return t
end
local function press(b)
	local s = kid(b, "Press") or make("UIScale", {Name = "Press"}, b)
	local function to(x, t) Tween:Create(s, TweenInfo.new(t, x == 1 and Enum.EasingStyle.Back or Enum.EasingStyle.Quad), {Scale = x}):Play() end
	b.MouseButton1Down:Connect(function() to(0.93, 0.08) end)
	b.MouseButton1Up:Connect(function() to(1, 0.25) end)
	b.MouseLeave:Connect(function() to(1, 0.25) end)
end
local function button(parent, str, x, y, w, h, colors, size, f)
	local b = P.Tab:Clone()
	b.Name, b.Position, b.Size = str, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	b.Label.Text = str
	b.Label.Size = UDim2.new(1, -12, 1, -8)
	fit(b.Label, size)
	paint(b, colors)
	press(b)
	b.Parent = parent
	if f then b.Activated:Connect(f) end
	return b
end
local function picture(parent, id, x, y, px)
	local f = make("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(px, px), ZIndex = 10}, parent)
	for i = 8, 0, -1 do
		local a, r = math.rad(i * 45), i == 0 and 0 or 3
		make("ImageLabel", {BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r), ImageColor3 = i == 0 and WHITE or INK, ZIndex = i == 0 and 12 or 11}, f)
	end
	return f
end
local function dark(parent, x, y, w, h) -- a dark box, for typing and for lists
	local f = P.Search:Clone()
	f.Name, f.Position, f.Size = "Box", UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	f.Parent = parent
	return f
end
local function typing(parent, hint, size, left)
	return make("TextBox", {BackgroundTransparency = 1, Position = UDim2.fromOffset(left or 14, 0), Size = UDim2.new(1, -(left or 14) - 8, 1, 0), Text = "", PlaceholderText = hint, PlaceholderColor3 = Color3.fromHex("B9C6DE"), FontFace = FONT, TextSize = size, TextColor3 = WHITE,
		TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 14}, parent)
end

------ size, opening and closing
local camera = workspace.CurrentCamera
local opener = make("ScreenGui", {Name = "AdminButton", ResetOnSpawn = false, DisplayOrder = 6}, player:WaitForChild("PlayerGui"))
local open = P.Tab:Clone()
open.Name, open.Label.Text, open.AnchorPoint, open.Size = "Admin", "", Vector2.new(1, 0), UDim2.fromOffset(56, 56)
paint(open, {"FF9AB8", "F0407A", "A81850"})
picture(open, "rbxassetid://124086486336630", 28, 27, 48)
local openScale = make("UIScale", {}, open)
open.Parent = opener
local function resize()
	local v = camera.ViewportSize
	local s = math.min(v.X / 1210, v.Y / 930)
	window.Fit.Scale = s
	window.Position = UDim2.fromScale(0.5, 0.5)
	local shadow = kid(gui, "Window_Shadow")
	if shadow then shadow.Fit.Scale = s shadow.Position = UDim2.new(0.5, 0, 0.5, 14 * s) end
	for i = #limits, 1, -1 do
		if limits[i][1].Parent then limits[i][1].MaxTextSize = math.max(2, math.floor(limits[i][2] * s + 0.5)) else table.remove(limits, i) end
	end
	local u = math.clamp(math.min(v.X / 1100, v.Y / 620), 0.5, 1.4) -- like the Sell button next to it
	openScale.Scale = u
	open.Position = UDim2.new(0.5, -262 * u, 0, 8)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()
open.Activated:Connect(function() gui.Enabled = not gui.Enabled end)
press(pop.Close)
pop.Close.Activated:Connect(function() gui.Enabled = false end)

------ talking to the server
local state = {players = {}, species = {}, worlds = {}}
local draw
local noteBox = P.Panel:Clone()
noteBox.Name, noteBox.Position, noteBox.Size = "Note", UDim2.fromOffset(769, 838), UDim2.fromOffset(782, 84)
noteBox.Parent = pop
local note = label(noteBox, "Tap a player, then give them something", 391, 42, 740, 60, 28)
local busy = false
local function call(...)
	if busy then return end
	busy = true
	local ok, new = pcall(function(...) return remote:InvokeServer(...) end, ...)
	busy = false
	if not ok or not new then note.Text = "That didn't work" return end
	state = new
	if new.note then
		note.Text = new.note
		note.TextColor3 = new.good and Color3.fromHex("B9FF8A") or Color3.fromHex("FFC08A")
	end
	draw()
end

------ players on the left
local left = pop:WaitForChild("Requests")
local chosen = player.UserId -- a user id, or "all"
local find = typing(dark(left, 170, 97, 312, 55), "Search players", 24, 16)
local list = make("ScrollingFrame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(170, 134), Size = UDim2.fromOffset(332, 610), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 7,
	ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 5}, left)
local cards = {}
local function card(id)
	local c = P.Player:Clone()
	c.Name, c.Size = tostring(id), UDim2.fromOffset(312, 92)
	c.Cancel:Destroy()
	fit(c.Player) fit(c.Direction)
	local pic = id == "all" and "rbxassetid://124086486336630" or "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
	c.Icon.Image = ""
	for _, o in ipairs(c.Icon:GetChildren()) do if o:IsA("ImageLabel") then o.Image = pic end end
	local tap = make("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 20}, c)
	tap.Activated:Connect(function() chosen = id draw() end)
	c.Parent = list
	return c
end
local function drawPlayers()
	local all = {{id = "all", name = "Everyone", sub = #state.players .. " here"}}
	for _, p in ipairs(state.players) do
		if find.Text == "" or p.name:lower():find(find.Text:lower(), 1, true) or p.user:lower():find(find.Text:lower(), 1, true) then
			table.insert(all, {id = p.id, name = p.name, sub = short(p.cash) .. "   R" .. p.rebirths .. "   " .. p.pets .. "/" .. p.room})
		end
	end
	local seen = {}
	for i, p in ipairs(all) do
		local c = cards[p.id] or card(p.id)
		cards[p.id], seen[p.id] = c, true
		c.Position = UDim2.fromOffset(162, 50 + (i - 1) * 102)
		c.Player.Text, c.Direction.Text = p.name, p.sub
		paint(c, p.id == chosen and YELLOW or DARK)
	end
	for id, c in pairs(cards) do if not seen[id] then c:Destroy() cards[id] = nil end end
	list.CanvasSize = UDim2.fromOffset(0, #all * 102 + 6)
end
find:GetPropertyChangedSignal("Text"):Connect(function() draw() end)
local function target() -- who it is for, and his numbers
	if chosen == "all" then return "Everyone" end
	for _, p in ipairs(state.players) do if p.id == chosen then return p.name, p end end
	return "nobody"
end

------ three pages
local pages, tabs, page = {}, {}, "Give"
for i, name in ipairs({"Give", "Pets", "Events"}) do
	tabs[name] = button(pop, name, 378 + 130 + (i - 1) * 261, 150, 250, 58, DARK, 30, function() page = name draw() end)
	local f = P.Panel:Clone()
	f.Name, f.Position, f.Size, f.Visible = name .. "Page", UDim2.fromOffset(769, 489), UDim2.fromOffset(782, 594), false
	f.Parent = pop
	pages[name] = f
end

-- Give: cash and rebirths
local give = pages.Give
local cashTitle = label(give, "", 391, 38, 740, 50, 34, true)
for i, n in ipairs({1e3, 1e4, 1e5, 1e6, 1e7, 1e8}) do
	button(give, "+" .. short(n), 136 + (i - 1) % 3 * 255, 112 + (i - 1) // 3 * 86, 240, 72, GREEN, 32, function() call("cash", chosen, n) end)
end
local amount = typing(dark(give, 206, 290, 380, 72), "Type cash, like 5m", 30, 20)
local function typed()
	local n, unit = amount.Text:lower():gsub("[,%$%s]", ""):match("^(%d+%.?%d*)([kmbt]?)$")
	n = tonumber(n)
	return n and math.floor(n * (({k = 1e3, m = 1e6, b = 1e9, t = 1e12})[unit] or 1))
end
local function typedCall(sign)
	local n = typed()
	if n and n > 0 then call("cash", chosen, n * sign) else note.Text, note.TextColor3 = "Type a number first, like 5000 or 5m", Color3.fromHex("FFC08A") end
end
button(give, "Give", 490, 290, 166, 72, GREEN, 32, function() typedCall(1) end)
button(give, "Take", 672, 290, 166, 72, RED, 32, function() typedCall(-1) end)
make("Frame", {BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(391, 360), Size = UDim2.fromOffset(782, 4), ZIndex = 8}, give)
picture(give, "rbxassetid://70982472555300", 66, 418, 88)
local rebirthText = label(give, "", 310, 402, 370, 44, 32, true)
label(give, "They keep their cash and pets", 310, 440, 370, 32, 20, true, Color3.fromHex("C9D6EE"))
button(give, "-1", 580, 418, 110, 72, RED, 34, function() call("rebirth", chosen, -1) end)
button(give, "+1", 702, 418, 110, 72, GREEN, 34, function() call("rebirth", chosen, 1) end)
make("Frame", {BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(391, 476), Size = UDim2.fromOffset(782, 4), ZIndex = 8}, give)
-- speed
picture(give, "rbxassetid://88613768130850", 66, 536, 88)
local speedText = label(give, "", 226, 536, 210, 44, 32, true)
for i, n in ipairs({{"-10", -10, RED}, {"+10", 10, GREEN}, {"+50", 50, GREEN}, {"Max", 1000, YELLOW}}) do
	button(give, n[1], 388 + (i - 1) * 105, 536, 98, 72, n[3], 30, function() call("speed", chosen, n[2]) end)
end

-- Pets: choose one, then give it or let it walk around in a world
local pets = pages.Pets
local grid = make("ScrollingFrame", {Position = UDim2.fromOffset(10, 10), Size = UDim2.fromOffset(762, 292), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 5}, pets)
local pet, base, mut, count, world = nil, nil, nil, 1, 1
local petCards, chips = {}, {}
local function look(c, sp) -- shows the chosen kind on the picture
	local old = kid(c, "View")
	if old then old:Destroy() end
	PetIcon.add(c, sp.name, true, UDim2.fromOffset(160, 138), UDim2.fromOffset(6, 34))
	for _, o in ipairs(c:GetChildren()) do
		if o:IsA("ViewportFrame") and o.Name == "Icon" then
			o.Name, o.ZIndex = "View", 7
			local model = o:FindFirstChildWhichIsA("Model")
			local kind = Kinds.Join(base, mut)
			if model and kind then Kinds.Paint(model, kind) end
		end
	end
end
local function fillGrid()
	if #petCards > 0 or #state.species == 0 then return end
	for i, sp in ipairs(state.species) do
		local c = P.Card:Clone()
		c.Name = sp.name
		c.Position = UDim2.fromOffset(68 + (i - 1) % 6 * 124, 82 + (i - 1) // 6 * 158)
		make("UIScale", {Scale = 0.68}, c)
		kid(c, "Icon"):Destroy()
		local name = kid(c, "Name")
		name.Text, name.Position, name.Size = sp.name, UDim2.fromOffset(86, 24), UDim2.fromOffset(160, 38)
		fit(name, 20)
		local tier = TIERS[sp.tier]
		paint(c, {tier[2], tier[3], tier[4]})
		c.Rays.Image = "rbxassetid://113191300303143"
		c.Stats.Rarity.Text = tier[1]
		fit(c.Stats.Rarity, 16)
		local mark = kid(c, "Edge"):FindFirstChildOfClass("UIStroke")
		make("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 20}, c).Activated:Connect(function() pet = sp.name draw() end)
		look(c, sp)
		c.Parent = grid
		petCards[i] = {sp = sp, card = c, mark = mark}
	end
	grid.CanvasSize = UDim2.fromOffset(0, math.ceil(#state.species / 6) * 158 + 8)
end
local function row(y, names, color, get, set)
	local w = (762 - (#names - 1) * 8) / #names
	for i, n in ipairs(names) do
		local b = button(pets, n[1], 10 + w / 2 + (i - 1) * (w + 8), y, w, 44, DARK, 21, function() set(n[2]) draw() end)
		table.insert(chips, function() paint(b, get() == n[2] and (n[3] or color) or DARK) end)
	end
end
local function repaint() for _, c in ipairs(petCards) do look(c.card, c.sp) end end
row(332, {{"Normal", nil}, {"Shiny", "Shiny"}, {"Gold", "Gold"}, {"Rainbow", "Rainbow"}}, YELLOW, function() return base end, function(v) base = v repaint() end)
local muts = {{"No mutation", nil}}
for _, m in ipairs(Kinds.MutOrder) do table.insert(muts, {Kinds.Muts[m].Text:sub(1, 1) .. Kinds.Muts[m].Text:sub(2):lower(), m}) end
row(384, muts, YELLOW, function() return mut end, function(v) mut = v repaint() end)
local worldsMade = false
local function fillWorlds()
	if worldsMade or #state.worlds == 0 then return end
	worldsMade = true
	local names = {}
	for i, n in ipairs(state.worlds) do names[i] = {n, i} end
	row(436, names, BLUE, function() return world end, function(v) world = v end)
end
for i, n in ipairs({1, 5, 10}) do
	local b = button(pets, n .. "x", 46 + (i - 1) * 80, 528, 72, 84, DARK, 28, function() count = n draw() end)
	table.insert(chips, function() paint(b, count == n and YELLOW or DARK) end)
end
local function chosenPet(f) if pet then f() else note.Text, note.TextColor3 = "Tap a pet first", Color3.fromHex("FFC08A") end end
local giveButton = button(pets, "Give", 377, 528, 254, 84, GREEN, 27, function() chosenPet(function() call("pet", chosen, pet, base or "", mut or "", count) end) end)
local spawnButton = button(pets, "Spawn", 641, 528, 258, 84, BLUE, 27, function() chosenPet(function() call("spawn", nil, world, pet, base or "", mut or "", count) end) end)

-- Events
local events = pages.Events
local minutes = 3
local eventCards = {}
for i, key in ipairs(Events.Order) do
	local e = Events.List[key]
	local m = Kinds.Muts[e.Mut]
	local c = P.Panel:Clone()
	c.Name, c.Position, c.Size = key, UDim2.fromOffset(134 + (i - 1) % 3 * 257, 148 + (i - 1) // 3 * 290), UDim2.fromOffset(244, 276)
	paint(c, e.Look)
	c.Parent = events
	picture(c, e.Icon, 122, 104, 112)
	label(c, e.Name, 122, 28, 226, 40, 27)
	label(c, m.Text .. "  x" .. m.Mult, 122, 183, 226, 32, 21)
	local b = button(c, "Start", 122, 235, 216, 56, GREEN, 27, function()
		if eventState:GetAttribute("Event") == key then call("stop") else call("event", nil, key, minutes) end
	end)
	eventCards[key] = b
end
label(events, "How long", 648, 326, 240, 40, 27)
local timeChips = {}
for i, n in ipairs({1, 3, 5, 10}) do
	timeChips[n] = button(events, n .. " min", 586 + (i - 1) % 2 * 124, 384 + (i - 1) // 2 * 66, 114, 56, DARK, 24, function() minutes = n draw() end)
end
local running = label(events, "", 648, 530, 240, 70, 24)
running.TextWrapped = true

draw = function()
	drawPlayers()
	for name, f in pairs(pages) do
		f.Visible = name == page
		paint(tabs[name], name == page and YELLOW or DARK)
	end
	local name, info = target()
	cashTitle.Text = "Cash for " .. name .. (info and "  (" .. short(info.cash) .. ")" or "")
	speedText.Text = info and info.speed and "Speed: " .. math.floor(info.speed + 0.5) or "Speed"
	rebirthText.Text = info and "Rebirths: " .. info.rebirths or "Rebirth"
	if page == "Pets" then fillGrid() fillWorlds() end
	for _, f in ipairs(chips) do f() end
	for _, c in ipairs(petCards) do local on = c.sp.name == pet c.mark.Color, c.mark.Thickness = on and Color3.fromHex("FFE04A") or INK, on and 8 or 4 end
	giveButton.Label.Text = "Give to " .. name
	spawnButton.Label.Text = "Spawn in " .. (state.worlds[world] or "")
	for n, b in pairs(timeChips) do paint(b, n == minutes and YELLOW or DARK) end
	local now = eventState:GetAttribute("Event")
	for key, b in pairs(eventCards) do
		b.Label.Text = key == now and "Stop" or "Start"
		paint(b, key == now and RED or GREEN)
	end
end
eventState:GetAttributeChangedSignal("Event"):Connect(function() if gui.Enabled then draw() end end)
gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if gui.Enabled then
		pop.PopScale.Scale = 0.85
		Tween:Create(pop.PopScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), {Scale = 1}):Play()
		call("state")
	end
	pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not gui.Enabled) end)
end)
task.spawn(function()
	local n = 0
	while true do
		task.wait(0.5)
		n += 1
		if gui.Enabled then
			local key = eventState:GetAttribute("Event")
			local left = math.max(0, math.ceil((eventState:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()))
			running.Text = key and Events.List[key].Name .. "\n" .. string.format("%d:%02d", left // 60, left % 60) or "Nothing is running"
			if n % 6 == 0 then call("state") end -- new players, new numbers
		end
	end
end)
draw()
