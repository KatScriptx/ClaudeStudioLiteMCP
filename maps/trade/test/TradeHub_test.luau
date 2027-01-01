-- Makes Astra's Pet Trading Hub work (StarterGui.PetTradingHub). The rules of trading are in ServerScriptService.TradeServer
local RS, Tween = game:GetService("ReplicatedStorage"), game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local Modules = RS:WaitForChild("Modules")
local Baits, Kinds, PetIcon = require(Modules:WaitForChild("Baits")), require(Modules:WaitForChild("PetKinds")), require(Modules:WaitForChild("PetIcon"))
local event = RS:WaitForChild("TradeEvent")
local hub = player:WaitForChild("PlayerGui"):WaitForChild("PetTradingHub")
local window = hub:WaitForChild("Window")
local pop = window:WaitForChild("Pop")
local requests, mineBox, theirBox, confirm = pop:WaitForChild("Requests"), pop:WaitForChild("YourOffer"), pop:WaitForChild("TheirOffer"), pop:WaitForChild("Confirmation")
local WHITE, INK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local RAYS = "rbxassetid://113191300303143"
local TIERS = {
	{"Common", "EDEFF5", "B9BFCC", "7F8592"}, {"Rare", "86DCFF", "3FA8F2", "2276D4"}, {"Epic", "D7A6FF", "9C55F0", "6A28C8"}, {"Golden", "FFE97A", "FFBE2E", "DE8600"},
	{"Mythic", "FF9AB8", "FF4F7E", "C81E4E"}, {"Celestial", "A9B4FF", "5C68F0", "2A1FB0"}, {"Secret", "C0A4FF", "6E48D8", "341A92"},
}
local GREEN, YELLOW, RED, GREY, DARK = {"C9FF92", "66E63C", "2FB21F"}, {"FFF08A", "FFC93A", "F59A12"}, {"FF4545", "FF1F1F", "E00000"}, {"9AA8C4", "6B7A9C", "4A5878"}, {"3A4A66", "2C3A54", "222D44"}
local BLUE = {"91F8FF", "24C3FA", "0773DE"}

-- small helpers
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function kid(o, name) return o:FindFirstChild(name) end
local function paint(o, c)
	local g = o:FindFirstChildOfClass("UIGradient")
	g.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex(c[1])), ColorSequenceKeypoint.new(0.5, Color3.fromHex(c[2])), ColorSequenceKeypoint.new(1, Color3.fromHex(c[3]))})
end
local function short(n)
	n = math.floor(n)
	if n >= 1e9 then return "$" .. math.floor(n / 1e7) / 100 .. "B" end
	if n >= 1e6 then return "$" .. math.floor(n / 1e4) / 100 .. "M" end
	if n >= 1e5 then return "$" .. math.floor(n / 1e2) / 10 .. "K" end
	local str, k = tostring(n), nil
	repeat str, k = str:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return "$" .. str
end
local limits = {}
local function fit(t, size) -- long words get smaller instead of being cut off
	local c = make("UITextSizeConstraint", {MinTextSize = 1}, t)
	table.insert(limits, {c, size or t.TextSize})
	c.MaxTextSize = math.max(2, math.floor((size or t.TextSize) * window.Fit.Scale + 0.5)) -- this counts in real pixels
	t.TextScaled = true
end
local function picture(icon, id) -- Astra's icons are 8 black copies and the real one on top
	for _, o in ipairs(icon:GetChildren()) do if o:IsA("ImageLabel") then o.Image = id end end
	icon.Image = ""
end
local function press(b)
	local s = kid(b, "Press") or make("UIScale", {Name = "Press"}, b)
	local function to(x, t) Tween:Create(s, TweenInfo.new(t, x == 1 and Enum.EasingStyle.Back or Enum.EasingStyle.Quad), {Scale = x}):Play() end
	b.MouseButton1Down:Connect(function() to(0.93, 0.08) end)
	b.MouseButton1Up:Connect(function() to(1, 0.25) end)
	b.MouseLeave:Connect(function() to(1, 0.25) end)
end
local function send(...) event:FireServer(...) end
-- an invisible button over something that isn't a button
local function tappable(o, f)
	local b = make("TextButton", {Name = "Tap", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 20}, o)
	b.Activated:Connect(f)
	return b
end

-- the window fits on every screen
local camera = workspace.CurrentCamera
local function resize()
	local v = camera.ViewportSize
	local s = math.min(v.X / 1210, v.Y / 930)
	window.Fit.Scale = s
	window.Position = UDim2.fromScale(0.5, 0.5)
	for i = #limits, 1, -1 do
		if limits[i][1].Parent then limits[i][1].MaxTextSize = math.max(2, math.floor(limits[i][2] * s + 0.5)) else table.remove(limits, i) end
	end
	local shadow = kid(hub, "Window_Shadow")
	if shadow then shadow.Fit.Scale = s shadow.Position = UDim2.new(0.5, 0, 0.5, 14 * s) end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

local state = {players = {}, history = {}, asks = 0}
local draw

-- templates from the design
local askCard, waitCard, petCard = requests["@Sunny"], requests["@Orbit"], mineBox.Ice
askCard.Parent, waitCard.Parent = nil, nil
local cardTemplate = petCard:Clone()

-- messages over the window
local toast = make("TextLabel", {Name = "Toast", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(769, 655), Size = UDim2.fromOffset(700, 46), BackgroundTransparency = 1, Text = "", TextSize = 30,
	FontFace = pop.Title.FontFace, TextColor3 = WHITE, ZIndex = 60}, pop)
make("UIStroke", {Thickness = 3.5, Color = INK}, toast)
local toastId = 0
local function tell(text)
	toastId += 1
	local id = toastId
	toast.Text = text
	task.delay(3.5, function() if id == toastId then toast.Text = "" end end)
end
RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, text) if kind == "msg" and hub.Enabled then tell(text) end end)

------ the list of players
local tab = "All"
local list = make("ScrollingFrame", {Name = "List", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(170, 190), Size = UDim2.fromOffset(330, 336), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 7, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 5}, requests)
local nobody = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(170, 340), Size = UDim2.fromOffset(280, 120), BackgroundTransparency = 1, Text = "", TextWrapped = true, TextSize = 25,
	FontFace = pop.Title.FontFace, TextColor3 = WHITE, ZIndex = 9}, requests)
make("UIStroke", {Thickness = 3, Color = INK}, nobody)
local hint = requests.Search.Hint
local search = make("TextBox", {Name = "Box", AnchorPoint = hint.AnchorPoint, Position = hint.Position, Size = hint.Size, BackgroundTransparency = 1, Text = "", PlaceholderText = "Search players", PlaceholderColor3 = WHITE,
	FontFace = hint.FontFace, TextSize = hint.TextSize, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 12}, requests.Search)
make("UIStroke", {Thickness = 3, Color = INK}, search)
hint.Visible = false
local cards = {} -- by player id: {state, frame}
local function playerCard(info)
	local ask = info.state == "in"
	local c = (ask and askCard or waitCard):Clone()
	c.Name = tostring(info.id)
	c.Player.Text = info.name
	fit(c.Player)
	c.Direction.Text = ask and "Wants to trade!" or info.state == "out" and "Waiting..." or info.state == "busy" and "Trading now" or "@" .. info.user
	fit(c.Direction)
	picture(c.Icon, info.id > 0 and "rbxthumb://type=AvatarHeadShot&id=" .. info.id .. "&w=150&h=150" or "rbxassetid://79466628555036")
	if ask then
		press(c.Accept) press(c.Decline)
		c.Accept.Activated:Connect(function() send("accept", info.id) end)
		c.Decline.Activated:Connect(function() send("decline", info.id) end)
	else
		local b = c.Cancel
		press(b)
		if info.state ~= "out" then
			local can = info.state == "none" and not state.trade
			b.Label.Text = info.state == "busy" and "Busy" or "Trade"
			paint(b, can and GREEN or GREY)
			if can then b.Activated:Connect(function() send("ask", info.id) end) end
		else
			b.Activated:Connect(function() send("cancel", info.id) end)
		end
	end
	return c
end
local function drawPlayers()
	local find = search.Text:lower()
	local order = {["in"] = 1, out = 2, none = 3, busy = 4}
	table.sort(state.players, function(a, b) if a.state ~= b.state then return order[a.state] < order[b.state] end return a.name < b.name end)
	local seen, n = {}, 0
	for _, info in ipairs(state.players) do
		local fits = tab == "All" or tab == "Incoming" and info.state == "in" or tab == "Sent" and info.state == "out"
		if fits and (find == "" or info.name:lower():find(find, 1, true) or info.user:lower():find(find, 1, true)) then
			local key = info.state .. tostring(state.trade ~= nil) .. info.name
			local old = cards[info.id]
			if not old or old.key ~= key then
				if old then old.frame:Destroy() end
				old = {key = key, frame = playerCard(info)}
				cards[info.id] = old
				old.frame.Parent = list
			end
			old.frame.Position = UDim2.fromOffset(161, 82 + n * 167)
			seen[info.id] = true
			n += 1
		end
	end
	for id, c in pairs(cards) do if not seen[id] then c.frame:Destroy() cards[id] = nil end end
	list.CanvasSize = UDim2.fromOffset(0, n * 167)
	nobody.Text = n > 0 and "" or #state.players == 0 and "Nobody else is here yet" or tab == "Incoming" and "No requests yet" or tab == "Sent" and "You asked nobody yet" or "No player found"
	for _, name in ipairs({"All", "Incoming", "Sent"}) do paint(requests[name], name == tab and YELLOW or DARK) end
end
search:GetPropertyChangedSignal("Text"):Connect(drawPlayers)
for _, name in ipairs({"All", "Incoming", "Sent"}) do
	press(requests[name])
	requests[name].Activated:Connect(function() tab = name list.CanvasPosition = Vector2.zero drawPlayers() end)
end

-- the last trades
local log = {}
for _, o in ipairs(requests:GetChildren()) do
	if o.Name == "Name" or o.Name == "Status" or o.Name == "Time" then
		local row = (o.Position.Y.Offset - 609) // 52 + 1
		log[row] = log[row] or {}
		log[row][o.Name] = o
		o.Text = ""
		fit(o)
	end
end
local function drawLog()
	for i, row in ipairs(log) do
		local h = state.history[i]
		row.Name.Text, row.Status.Text = h and h[1] or i == 1 and "No trades yet" or "", h and h[2] or ""
		row.Time.Text = h and (h[3] < 60 and "now" or h[3] < 3600 and h[3] // 60 .. "m" or h[3] // 3600 .. "h") or ""
		row.Status.TextColor3 = h and h[2] == "Traded" and Color3.fromHex("8CEB5A") or Color3.fromHex("FFB36B")
	end
end

------ a card with a pet
local function petLook(c, pet)
	if c:GetAttribute("Pet") == (pet and pet.id .. pet.name .. tostring(pet.kind) or "") then return end
	c:SetAttribute("Pet", pet and pet.id .. pet.name .. tostring(pet.kind) or "")
	local old = kid(c, "PetView")
	if old then old:Destroy() end
	c.Icon.Visible = false
	c.Rays.Image, c.Rays.Visible = RAYS, pet ~= nil
	c.Stats.Visible = pet ~= nil
	local kind = kid(c, "KindText") or make("TextLabel", {Name = "KindText", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(86, 148), Size = UDim2.fromOffset(160, 26), BackgroundTransparency = 1, TextSize = 21,
		FontFace = pop.Title.FontFace, ZIndex = 12}, c)
	if not kid(kind, "UIStroke") then make("UIStroke", {Thickness = 3, Color = INK}, kind) end
	kind.Text = pet and pet.kind and Kinds.List[pet.kind].Text or ""
	if not pet then
		kid(c, "Name").Text = ""
		paint(c, DARK)
		return
	end
	if pet.kind then kind.TextColor3 = Kinds.List[pet.kind].Color end
	local tier = TIERS[pet.tier] or TIERS[1]
	paint(c, {tier[2], tier[3], tier[4]})
	kid(c, "Name").Text = pet.name
	c.Stats.Rarity.Text = tier[1] .. "  $" .. pet.value .. "/s"
	if PetIcon.add(c, pet.name, true, UDim2.fromOffset(150, 128), UDim2.fromOffset(11, 32)) then
		local view
		for _, o in ipairs(c:GetChildren()) do if o:IsA("ViewportFrame") and o.Name == "Icon" then view = o end end
		if view then
			view.Name, view.ZIndex = "PetView", 7
			local model = view:FindFirstChildWhichIsA("Model")
			if model and pet.kind then Kinds.Paint(model, pet.kind) end
		end
	end
end

------ choosing a pet or a bait
local shade = make("TextButton", {Name = "Picker", AutoButtonColor = false, Text = "", BackgroundColor3 = INK, BackgroundTransparency = 0.45, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 30}, pop)
local box = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = UDim2.fromOffset(806, 640), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 31}, shade)
make("UIGradient", {Rotation = 90}, box)
paint(box, {"3D6FD6", "2A52B4", "1B3A8C"})
make("UIStroke", {Thickness = 5, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, box)
make("TextButton", {BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 31}, box) -- a tap in the box doesn't close it
local boxTitle = make("TextLabel", {BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 10), Size = UDim2.fromOffset(600, 70), FontFace = pop.Title.FontFace, TextSize = 42, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33}, box)
make("UIStroke", {Thickness = 4, Color = INK}, boxTitle)
local boxNone = make("TextLabel", {BackgroundTransparency = 1, Position = UDim2.fromOffset(60, 200), Size = UDim2.fromOffset(686, 200), FontFace = pop.Title.FontFace, TextSize = 32, TextColor3 = WHITE, TextWrapped = true, ZIndex = 33}, box)
make("UIStroke", {Thickness = 4, Color = INK}, boxNone)
local done = confirm.Confirm:Clone()
done.Name, done.Position, done.Size = "Done", UDim2.fromOffset(700, 45), UDim2.fromOffset(176, 62)
done.Label.Text = "Done"
done.Parent = box
press(done)
local boxList = make("ScrollingFrame", {Position = UDim2.fromOffset(14, 88), Size = UDim2.fromOffset(780, 540), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), ScrollBarThickness = 9,
	ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 32}, box)
for _, o in ipairs(done:GetDescendants()) do if o:IsA("GuiObject") then o.ZIndex += 30 end end
done.ZIndex += 30
local picking -- "pets", "baits" or nil
local drawn
local function closePicker() picking, drawn, shade.Visible = nil, nil, false boxList:ClearAllChildren() end
shade.Activated:Connect(closePicker)
done.Activated:Connect(closePicker)
local function newCard(n)
	local c = cardTemplate:Clone()
	c.Position = UDim2.fromOffset(98 + n % 4 * 188, 120 + n // 4 * 234)
	for _, o in ipairs(c:GetDescendants()) do if o:IsA("GuiObject") then o.ZIndex += 30 end end
	c.ZIndex += 30
	fit(kid(c, "Name")) fit(c.Stats.Rarity)
	return c
end
local function drawPicker()
	local t = state.trade
	if not picking then return end
	if not t then return closePicker() end
	local mine = t.mine
	if picking == "pets" then
		local free = {}
		for _, pet in ipairs(state.pets) do
			local used = false
			for _, o in ipairs(mine.pets) do if o.id == pet.id then used = true end end
			if not used then table.insert(free, pet) end
		end
		table.sort(free, function(a, b) return a.value > b.value end)
		local key = "pets"
		for _, pet in ipairs(free) do key ..= "," .. pet.id end
		if key == drawn then return end
		drawn = key
		boxList:ClearAllChildren()
		boxTitle.Text = "Pick a pet"
		boxNone.Text = #free == 0 and "No pets in your pen. Trap some first!" or ""
		for i, pet in ipairs(free) do
			local c = newCard(i - 1)
			kid(c, "Remove"):Destroy()
			kid(c, "Name").Position, kid(c, "Name").Size = UDim2.fromOffset(86, 24), UDim2.fromOffset(160, 36)
			petLook(c, pet)
			for _, o in ipairs({kid(c, "PetView"), kid(c, "KindText")}) do o.ZIndex += 30 end
			tappable(c, function() send("add", pet.id) closePicker() end).ZIndex = 50
			c.Parent = boxList
		end
		boxList.CanvasSize = UDim2.fromOffset(0, math.ceil(#free / 4) * 234 + 10)
	else
		local key = "baits" .. tostring(mine.bait) .. mine.n
		for k, n in pairs(state.baits) do key ..= k .. n end
		if key == drawn then return end
		drawn = key
		boxList:ClearAllChildren()
		boxTitle.Text = "Pick a bait"
		local n = 0
		for _, k in ipairs(Baits.Order) do
			local have = state.baits[k] or 0
			if have > 0 then
				local bait = Baits.List[k]
				local c = newCard(n)
				n += 1
				local tier = TIERS[bait.Tier]
				local picked = mine.bait == k and mine.n or 0
				paint(c, picked > 0 and GREEN or {tier[2], tier[3], tier[4]})
				c.Rays.Image = RAYS
				picture(c.Icon, bait.Icon)
				kid(c, "Name").Text = bait.Short or bait.Name
				c.Stats.Rarity.Text = picked > 0 and picked .. " of " .. have or "You have " .. have
				kid(c, "Remove").Visible = picked > 0
				tappable(c, function() send("bait", k, math.min(picked + 1, have)) end).ZIndex = 50
				kid(c, "Remove").ZIndex = 52
				for _, o in ipairs(kid(c, "Remove"):GetDescendants()) do if o:IsA("GuiObject") then o.ZIndex += 22 end end
				kid(c, "Remove").Activated:Connect(function() send("bait", k, picked - 1) end)
				c.Parent = boxList
			end
		end
		boxNone.Text = n == 0 and "No baits yet. You get them from crates!" or ""
		boxList.CanvasSize = UDim2.fromOffset(0, math.ceil(n / 4) * 234 + 10)
	end
end
local function pick(what)
	local t = state.trade
	if not t then return tell("Pick a player to trade with first!") end
	if t.busy then return end
	if what == "pets" and #t.mine.pets >= 2 then return tell("2 pets is the most for one trade") end
	if what == "baits" and not t.baitOk then return tell("Baits can't be traded with this player") end
	picking, drawn = what, nil
	shade.Visible = true
	boxList.CanvasPosition = Vector2.zero
	drawPicker()
end

------ the two offers
local function worth(o)
	local sum = o.cash
	for _, pet in ipairs(o.pets) do sum += pet.value * 30 end
	if o.bait then sum += Baits.SPARE[Baits.List[o.bait].Tier] * o.n end
	return sum
end
local sides = {{box = mineBox, cards = {mineBox.Ice, mineBox.Leaf}}, {box = theirBox, cards = {theirBox.Shadow, theirBox.Fire}}}
for _, s in ipairs(sides) do
	for i, c in ipairs(s.cards) do
		fit(kid(c, "Name")) fit(c.Stats.Rarity)
		if s.box == mineBox then
			press(kid(c, "Remove"))
			tappable(c, function() local t = state.trade if not (t and t.mine.pets[i]) then pick("pets") end end).ZIndex = 15
			for _, o in ipairs(kid(c, "Remove"):GetDescendants()) do if o:IsA("GuiObject") then o.ZIndex += 10 end end
			kid(c, "Remove").ZIndex += 10
			kid(c, "Remove").Activated:Connect(function() local pet = state.trade and state.trade.mine.pets[i] if pet then send("remove", pet.id) end end)
		end
	end
	fit(s.box.Heading.Trader) fit(s.box.Heading.Value) fit(s.box.Item.Count) fit(s.box.Cash.CashAmount) fit(s.box.Lock.State) fit(s.box.Ready.Label)
end
for _, name in ipairs({"Left", "Right", "Fairness", "Status"}) do fit(confirm[name]) end
fit(confirm.Confirm.Label)
fit(pop.Wallet.Balance)
press(mineBox.Add) press(mineBox.Lock) press(mineBox.Ready) press(confirm.Confirm) press(pop.Close)
for _, b in ipairs({theirBox.Lock, theirBox.Ready}) do b.Active, b.AutoButtonColor, b.Interactable = false, false, false end
mineBox.Add.Activated:Connect(function() pick("pets") end)
tappable(mineBox.Item, function() pick("baits") end)
mineBox.Lock.Activated:Connect(function() if state.trade then send("lock", state.trade.version) end end)
mineBox.Ready.Activated:Connect(function() if state.trade then send("ready", state.trade.version) end end)

-- your cash: tap it and type
local amount = mineBox.Cash.CashAmount
local cashBox = make("TextBox", {Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", TextTransparency = 0, FontFace = amount.FontFace,
	TextSize = amount.TextSize, TextColor3 = WHITE, ClearTextOnFocus = true, ZIndex = 21}, mineBox.Cash)
make("UIPadding", {PaddingLeft = UDim.new(0, 60)}, cashBox)
make("UIStroke", {Thickness = 3, Color = INK}, cashBox)
cashBox.TextEditable = false
cashBox.Focused:Connect(function()
	if not state.trade then tell("Pick a player to trade with first!") end
	amount.Visible = false
end)
cashBox.FocusLost:Connect(function()
	local str = cashBox.Text:lower():gsub("[,%$%s]", "")
	local n, unit = str:match("^(%d+%.?%d*)([kmb]?)$")
	n = tonumber(n)
	cashBox.Text = ""
	amount.Visible = true
	if n and state.trade then send("cash", math.floor(n * (({k = 1e3, m = 1e6, b = 1e9})[unit] or 1))) end
end)

local ends -- when Confirm opens, on this clock
local EMPTY = {pets = {}, n = 0, cash = 0}
local function lockLook(b, on)
	b.State.Text = on and "Locked" or "Lock"
	paint(b, on and YELLOW or DARK)
end
local function drawConfirm()
	local t = state.trade
	local a, b = t and worth(t.mine) or 0, t and worth(t.theirs) or 0
	local most = math.max(a, b, 1)
	confirm.Left.Text, confirm.Right.Text = short(a), short(b)
	local wa, wb = math.max(6, a / most * 368), math.max(6, b / most * 368)
	confirm.LeftBar.Size, confirm.LeftBar.Position = UDim2.fromOffset(wa, 18), UDim2.fromOffset(390 - wa / 2, 71)
	confirm.RightBar.Size, confirm.RightBar.Position = UDim2.fromOffset(wb, 18), UDim2.fromOffset(392 + wb / 2, 71)
	confirm.Fairness.Text = not t and "" or a + b == 0 and "Add something!" or math.min(a, b) / most >= 0.8 and "Fair Trade" or a > b and "You give more!" or "You get more!"
	confirm.Fairness.TextColor3 = t and a > b and b / most < 0.8 and Color3.fromHex("FFB36B") or WHITE
	local status, button, color = "No trade yet", "Confirm", GREY
	if t then
		local left = ends and math.max(0, ends - os.clock())
		if t.busy then status, button = "Trading...", "Wait..."
		elseif left and left > 0 then status, button = "Both ready!", "Confirm in " .. math.ceil(left) .. "s"
		elseif left and t.mine.confirm then status, button = "Waiting for " .. t.name, "Waiting..."
		elseif left then status, button, color = "Check it again!", "CONFIRM", YELLOW
		elseif t.mine.ready then status = "Waiting for " .. t.name
		elseif t.theirs.ready then status = t.name .. " is ready!"
		else status = "Add things, then Ready!" end
	end
	confirm.Status.Text, confirm.Confirm.Label.Text = status, button
	paint(confirm.Confirm, color)
end
confirm.Confirm.Activated:Connect(function() local t = state.trade if t and ends and os.clock() >= ends then send("confirm", t.version) end end)
local function drawOffers()
	local t = state.trade
	cashBox.TextEditable = t ~= nil
	for i, s in ipairs(sides) do
		local o = t and (i == 1 and t.mine or t.theirs) or EMPTY
		local b = s.box
		b.Heading.Trader.Text = i == 1 and "Your Offer" or t and t.name or "Nobody yet"
		b.Heading.Value.Text = short(worth(o))
		for k, c in ipairs(s.cards) do
			petLook(c, o.pets[k])
			if kid(c, "Remove") then kid(c, "Remove").Visible = o.pets[k] ~= nil end
		end
		b.Item.Icon.Visible = true
		picture(b.Item.Icon, o.bait and Baits.List[o.bait].Icon or Baits.List.apple.Icon)
		b.Item.Count.Text = "x" .. o.n
		b.Cash.CashAmount.Text = short(o.cash)
		lockLook(b.Lock, o.lock)
		paint(b.Ready, o.ready and GREEN or DARK)
		b.Ready.Label.Text = o.ready and "Ready!" or i == 1 and "Ready?" or "Not ready"
	end
	local n = t and #t.mine.pets or 0
	paint(mineBox.Add, t and n < 2 and BLUE or GREY)
	mineBox.Add.Label.Text = n >= 2 and "2 / 2 pets" or "+  Add Pet"
	theirBox.Pets.Text = t and (#t.theirs.pets == 1 and "1 trapped pet" or #t.theirs.pets .. " trapped pets") or "Pick a player on the left"
end
fit(theirBox.Pets)

draw = function()
	drawPlayers() drawLog() drawOffers() drawConfirm() drawPicker()
	pop.Wallet.Balance.Text = short(state.cash or 0)
end
event.OnClientEvent:Connect(function(what, new)
	if what == "show" then
		hub.Enabled = true
	elseif what == "state" then
		state = new
		ends = new.trade and new.trade.left and os.clock() + new.trade.left or nil
		hub:SetAttribute("Asks", new.trade and 0 or new.asks)
		if hub.Enabled then draw() end
	end
end)
task.spawn(function()
	while true do
		task.wait(0.1)
		if hub.Enabled and ends then drawConfirm() end
	end
end)

local cash = player:WaitForChild("leaderstats"):WaitForChild("Cash")
cash.Changed:Connect(function() if hub.Enabled then pop.Wallet.Balance.Text = short(cash.Value) end end)
hub:GetPropertyChangedSignal("Enabled"):Connect(function()
	if hub.Enabled then
		pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) -- it would lie over the window
		send("open")
		draw()
		pop.Wallet.Balance.Text = short(cash.Value)
		pop.PopScale.Scale = 0.85
		Tween:Create(pop.PopScale, TweenInfo.new(0.3, Enum.EasingStyle.Back), {Scale = 1}):Play()
	else
		closePicker()
		send("close")
		pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true) end)
	end
end)
pop.Close.Activated:Connect(function() hub.Enabled = false end)
draw()

task.spawn(function()
	while not state.trade do task.wait(0.1) end
	task.wait(0.5) pick("pets") task.wait(5)
	closePicker() pick("baits") task.wait(1) send("bait", "apple", 2) task.wait(5) closePicker()
end)
