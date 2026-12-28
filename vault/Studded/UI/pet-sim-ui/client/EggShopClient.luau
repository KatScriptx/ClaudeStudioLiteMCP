-- EggShopClient (StarterPlayerScripts): opens/closes StarterGui.EggShop, fits it to the screen,
-- tabs, featured carousel, hover/press juice, idle motion. Purchases go to onBuy (wire your products).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("EggShop")
local win = gui:WaitForChild("Window")
local body = win:WaitForChild("Body")
local fit, pop = win:WaitForChild("Fit"), body:WaitForChild("Pop")
local dim = gui:WaitForChild("Dim")
local fpage = body:WaitForChild("Page_Featured")
local feat = fpage:WaitForChild("Featured")

-- Purchases: ids + grants live in ReplicatedStorage.ShopCatalog (ShopServer pays out). Id 0 = "Soon!" flash.
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("ShopCatalog"))
local function flash(btn, txt)
	local l = btn:FindFirstChild("Label")
	if not l or l:GetAttribute("Flashing") then return end
	local was = l.Text
	l:SetAttribute("Flashing", true)
	l.Text = txt
	task.delay(0.9, function() l.Text = was l:SetAttribute("Flashing", nil) end)
end
local function onBuy(id, btn)
	local e = Catalog[id]
	if e and (e.Pass or 0) > 0 then
		if player:GetAttribute("Pass_" .. id) then return flash(btn, "Owned!") end
		MarketplaceService:PromptGamePassPurchase(player, e.Pass)
	elseif e and (e.Product or 0) > 0 then
		MarketplaceService:PromptProductPurchase(player, e.Product)
	else
		flash(btn, "Soon!")
	end
end
-- gem pill shows the Gems attribute (ClickServer saves it); "+" jumps to the Tokens tab
local gemLabel = body:WaitForChild("Currency"):WaitForChild("Amount")
local function showGems()
	local n = tostring(math.floor(player:GetAttribute("Gems") or 0))
	repeat local k n, k = n:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
	gemLabel.Text = n
end
player:GetAttributeChangedSignal("Gems"):Connect(showGems)
showGems()

local onTab, onOpen -- set by PREMIUM FX at the end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- screen fit (design 1090 x 610, kept clear of the edges)
local function refit()
	local vp = workspace.CurrentCamera.ViewportSize
	if vp.X < 10 then return end
	fit.Scale = math.min(vp.X / 1090, vp.Y / 650) * 0.94
	local ob = gui:FindFirstChild("OpenButton")
	if ob then
		local s = ob:FindFirstChild("Fit")
		if not s then
			s = Instance.new("UIScale")
			s.Name = "Fit"
			s.Parent = ob
		end
		s.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.2) -- same rail scale as MenusClient
		ob:SetAttribute("BaseFit", s.Scale) -- MenusClient magnifies on top of this
		local p = ob:GetAttribute("BasePos") or ob.Position -- rail spacing scales with the buttons
		ob:SetAttribute("BasePos", p)
		ob.Position = UDim2.new(p.X.Scale, math.round(p.X.Offset * s.Scale), p.Y.Scale, math.round(p.Y.Offset * s.Scale))
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
refit()

-- open / close (background blur while open)
local blur = Instance.new("BlurEffect")
blur.Name = "EggShopBlur"
blur.Size = 0
local isOpen = false
local closeTw
local function setOpen(v)
	if v == isOpen then return end
	isOpen = v
	if v then
		win.Visible, dim.Visible = true, true
		dim.BackgroundTransparency = 1
		tween(dim, 0.25, { BackgroundTransparency = 0.25 })
		blur.Parent = Lighting
		tween(blur, 0.3, { Size = 24 })
		if closeTw then closeTw:Cancel() end -- reopened mid-close
		win.Position, win.Rotation = UDim2.fromScale(0.5, 0.5), 0
		pop.Scale = 0.6
		tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		if onOpen then onOpen() end
	else
		-- one clean move: a small lift, then the whole window drops off the bottom of the screen; dim and blur fade with it
		local reduced = GuiService.ReducedMotionEnabled
		tween(dim, 0.3, { BackgroundTransparency = 1 })
		tween(blur, 0.3, { Size = 0 })
		closeTw = reduced and tween(pop, 0.15, { Scale = 0.9 })
			or tween(win, 0.42, { Position = UDim2.fromScale(0.5, 1.6) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		closeTw.Completed:Once(function()
			if isOpen then return end
			win.Visible, dim.Visible, blur.Parent = false, false, nil
			win.Position, win.Rotation = UDim2.fromScale(0.5, 0.5), 0
		end)
	end
end
gui.OpenButton.Activated:Connect(function() setOpen(not isOpen) end)
body.Close.Activated:Connect(function() setOpen(false) end)
UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.ButtonB then setOpen(false) end
end)

-- juice: every button with attribute Juicy grows on hover, sinks on press
local function juice(b)
	-- UIScale grows from the AnchorPoint: centre it so presses and hovers pop from the middle, not the corner
	if b.AnchorPoint == Vector2.zero and not b.Parent:FindFirstChildOfClass("UIListLayout") then
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = b.Position + UDim2.new(b.Size.X.Scale / 2, b.Size.X.Offset / 2, b.Size.Y.Scale / 2, b.Size.Y.Offset / 2)
	end
	local s = b:FindFirstChild("Press") or Instance.new("UIScale")
	s.Name = "Press"
	s.Parent = b
	local hover = false
	b.MouseEnter:Connect(function() hover = true tween(s, 0.12, { Scale = 1.06 }) end)
	b.MouseLeave:Connect(function() hover = false tween(s, 0.12, { Scale = 1 }) end)
	b.MouseButton1Down:Connect(function() tween(s, 0.06, { Scale = 0.92 }) end)
	b.MouseButton1Up:Connect(function() tween(s, 0.25, { Scale = hover and 1.06 or 1 }, Enum.EasingStyle.Back) end)
	if b:GetAttribute("Buy") then
		b.Activated:Connect(function() onBuy(b:GetAttribute("Buy"), b) end)
	end
end
for _, d in gui:GetDescendants() do
	if d:IsA("GuiButton") and d:GetAttribute("Juicy") then juice(d) end
end

-- tabs: only Featured has content in this sample; the rest show a placeholder
local soon = Instance.new("TextLabel")
soon.Name = "Soon"
soon.BackgroundTransparency, soon.Visible = 1, false
soon.Size, soon.Position = UDim2.fromOffset(1062, 500), UDim2.fromOffset(14, 86)
soon.FontFace, soon.TextSize, soon.TextColor3 = Font.fromEnum(Enum.Font.FredokaOne), 44, Color3.new(1, 1, 1)
soon.Text = "Coming soon!"
local ss = Instance.new("UIStroke")
ss.Thickness, ss.Color = 3, Color3.fromRGB(24, 32, 64)
ss.Parent = soon
soon.Parent = body
-- one lime pill that slides between tabs (stretches as it travels)
local slider = body.Tabs.Tab_Featured.On:Clone()
slider.Name = "Slider"
slider.Visible = true
slider.AnchorPoint = Vector2.new(0.5, 0.5)
slider.ZIndex = 1 -- under the tab icons and labels
slider.Parent = body.Tabs
for _, t in body.Tabs:GetChildren() do
	if t:IsA("GuiButton") then
		t.On.Visible = false
		t.Parent = nil t.Parent = body.Tabs -- draw tabs after the slider
	end
end
local function tabCentre(t) return t.Position + UDim2.fromOffset((0.5 - t.AnchorPoint.X) * t.Size.X.Offset, (0.5 - t.AnchorPoint.Y) * t.Size.Y.Offset) end
slider.Position = tabCentre(body.Tabs.Tab_Featured)
local function selectTab(name)
	local pg = body:FindFirstChild("Page_" .. name)
	if pg and pg:IsA("ScrollingFrame") then pg.CanvasPosition = Vector2.zero end
	for _, p in body:GetChildren() do
		if p.Name:sub(1, 5) == "Page_" then p.Visible = p == pg end
	end
	soon.Visible = name ~= "Featured" and pg == nil
	if onTab then onTab(name) end
end
body.Currency.Plus.Activated:Connect(function() selectTab("Tokens") end) -- "+" on the gem pill
for _, t in body.Tabs:GetChildren() do
	if t:IsA("GuiButton") then t.Activated:Connect(function() selectTab(t:GetAttribute("Tab")) end) end
end

-- featured carousel
local OFFERS = {
	{ title = "Magic Eggs!", sub = "1 in 20 Golden and 1 in 100 Shiny on every hatch", price = "1,799", buy = "MagicEggs",
		colors = { "3F7DFF", "8A4DFF", "D44DEA", "FF5FC8" } },
	{ title = "Lucky Pack!", sub = "x3 luck for 1 hour plus 500 gems", price = "499", buy = "LuckyPack",
		colors = { "6BF07A", "1FB86A", "1A8F7A" } },
	{ title = "VIP Forever!", sub = "x2 coins, VIP chat tag and a golden name", price = "999", buy = "VIP",
		colors = { "B26BFF", "6A3CFF", "3A2AB8" } },
}
local page = 1
local artBase = feat.Art.Position
local function seq(hexes)
	local kp = {}
	for i, h in hexes do kp[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #hexes - 1), Color3.fromHex(h)) end
	return ColorSequence.new(kp)
end
local function showPage(i)
	page = (i - 1) % #OFFERS + 1
	local o = OFFERS[page]
	feat.OfferTitle.Text, feat.OfferSub.Text = o.title, o.sub
	feat.OfferTitleShadow.Text = o.title
	feat.BuyMain.Label.Text = utf8.char(0xE002) .. " " .. o.price
	feat.BuyMain:SetAttribute("Buy", o.buy)
	feat.BuyGift.Label.Text = o.price
	feat.BuyGift:SetAttribute("Buy", o.buy .. "Gift")
	feat.Rainbow.Color = seq(o.colors)
	for d = 1, #OFFERS do
		local dot = feat.Pager.Dots["Dot" .. d]
		tween(dot, 0.2, { Size = UDim2.fromOffset(d == page and 26 or 10, 10), BackgroundTransparency = d == page and 0 or 0.5 })
	end
	local a = feat.Art
	a.Position = artBase + UDim2.fromOffset(40, 0)
	tween(a, 0.35, { Position = artBase }, Enum.EasingStyle.Back)
end
feat.Pager.Prev.Activated:Connect(function() showPage(page - 1) end)
feat.Pager.Next.Activated:Connect(function() showPage(page + 1) end)
task.spawn(function()
	while true do
		task.wait(6)
		if isOpen then showPage(page + 1) end
	end
end)

-- idle motion (only while open)
local eggs = { feat.Art.EggA, feat.Art.EggB, feat.Art.EggC }
local base = {}
for _, e in eggs do base[e] = e.Position end
local pets = {}
for _, p in fpage.Exclusive.Lineup:GetChildren() do
	pets[#pets + 1] = p.Icon
	base[p.Icon] = p.Icon.Position
end
local spins = { feat.Art.EggA.Spin, feat.Art.EggB.Spin, feat.Art.EggC.Spin, fpage.OfferHunter.Art.Spin }
local rays = fpage.Exclusive.ArtBox.Rays
-- tab pages: icons with attribute Float bob, every Rays image spins
local floats, pageRays = {}, {}
for _, d in body:GetDescendants() do
	if d:IsA("ImageLabel") and d:GetAttribute("Float") then
		floats[#floats + 1] = d
		base[d] = d.Position
	elseif d:IsA("ImageLabel") and d.Name == "Rays" and d ~= rays then
		pageRays[#pageRays + 1] = d
	end
end
local band = feat.Shine.Band
local ENDS = os.time() + 2 * 86400 + 14 * 3600
RunService.RenderStepped:Connect(function()
	if not isOpen or GuiService.ReducedMotionEnabled then return end
	local t = os.clock()
	for i, e in eggs do e.Position = base[e] + UDim2.fromOffset(0, math.sin(t * 2 + i) * 5) end
	for i, p in pets do p.Position = base[p] + UDim2.fromOffset(0, math.sin(t * 3 + i * 0.9) * 3) end
	for _, s in spins do s.Rotation = (t * 60) % 360 end
	rays.Rotation = (t * 20) % 360
	for _, r in pageRays do r.Rotation = (t * 14) % 360 end
	for i, f in floats do f.Position = base[f] + UDim2.fromOffset(0, math.sin(t * 2.4 + i * 0.7) * 4) end
	local u = (t % 3.2) / 3.2
	band.Position = UDim2.fromOffset(-200 + u * 1100, -60)
	local left = math.max(0, ENDS - os.time())
	local txt = string.format("%dd %02dh %02dm", left // 86400, (left % 86400) // 3600, (left % 3600) // 60)
	fpage.Exclusive.ArtBox.Timer.Label.Text = txt
end)

----------------------------------------------------------------------------- PREMIUM FX
-- cascade pop-in (open + tab switch), hover lift with growing shadow, glossy shine sweeps,
-- pulsing glow behind art, twinkles over art, header drop-in, sliding tab pill. Reduced motion = none of it.
local FX = { glow = "rbxassetid://80473494275811", spark = "rbxassetid://120064130265690" }
local cards, byTab = {}, { Featured = {} }
local function apply(st)
	local i, h = st.intro.Value, st.hover.Value
	st.fx.Scale = i * h
	st.c.Position = st.base + UDim2.fromOffset(0, -(h - 1) * st.lift + (1 - i) * 40)
	if st.sh then
		st.sfx.Scale = i * (1 + (h - 1) * 2)
		local base = math.clamp(st.shT - (h - 1) * st.lift * 0.05, 0.05, 1)
		st.sh.ImageTransparency = base + (1 - base) * (1 - math.clamp(i, 0, 1)) -- shadow fades in with its card
		st.sh.Position = st.shBase + UDim2.fromOffset(0, (h - 1) * st.lift * 0.6 + (1 - i) * 40)
	end
end
local function centre(o)
	local a = o.AnchorPoint -- juice() may already have centred it
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	o.Position = o.Position + UDim2.fromOffset(o.Size.X.Offset * (0.5 - a.X), o.Size.Y.Offset * (0.5 - a.Y))
	local s = Instance.new("UIScale")
	s.Name = "Fx"
	s.Parent = o
	return s
end
local function shineHolder(c, inset, z, canvas)
	local h = Instance.new(canvas and "CanvasGroup" or "Frame")
	h.Name = "ShineFx"
	h.BackgroundTransparency = 1
	h.ClipsDescendants = true
	h.Size = UDim2.new(1, -inset.X * 2, 1, -inset.Y * 2)
	h.Position = UDim2.fromOffset(inset.X, inset.Y)
	h.ZIndex = z
	local cr = c:FindFirstChildOfClass("UICorner")
	if canvas and cr then cr:Clone().Parent = h end
	local band = Instance.new("Frame")
	band.Name = "Band"
	band.BorderSizePixel = 0
	band.BackgroundColor3 = Color3.new(1, 1, 1)
	band.AnchorPoint = Vector2.new(0.5, 0.5)
	-- rotated children escape ClipsDescendants, so a plain-frame band stays upright and the slant lives in its gradient
	band.Size = canvas and UDim2.new(0, math.clamp(c.Size.X.Offset * 0.22, 26, 110), 3, 0) or UDim2.new(0, math.max(30, c.Size.X.Offset * 0.4), 1, 0)
	band.Position = UDim2.fromScale(-0.4, 0.5)
	band.Rotation = canvas and 18 or 0
	band.ZIndex = z
	local g = Instance.new("UIGradient")
	g.Rotation = canvas and 0 or 20
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = band
	band.Parent = h
	h.Parent = c
	return band
end
local function sweep(band, t)
	band.Position = UDim2.fromScale(-0.4, 0.5)
	tween(band, t or 0.75, { Position = UDim2.fromScale(1.4, 0.5) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
local function addCard(c, tab)
	local sh = c.Parent:FindFirstChild(c.Name .. "Shadow")
	local st = { c = c, sh = sh, fx = centre(c), intro = Instance.new("NumberValue"), hover = Instance.new("NumberValue") }
	st.intro.Value, st.hover.Value = 1, 1
	st.base = c.Position
	st.lift = 6
	if sh then
		st.sfx = centre(sh)
		st.shBase, st.shT = sh.Position, sh.ImageTransparency
		-- shadows are siblings of their card: hide them with it (tab switches left dark boxes behind)
		sh.Visible = c.Visible
		c:GetPropertyChangedSignal("Visible"):Connect(function() sh.Visible = c.Visible end)
	end
	st.band = shineHolder(c, Vector2.new(0, 0), 1, true)
	local amt = 1 + math.clamp(14 / c.Size.X.Offset, 0.012, 0.04)
	st.intro.Changed:Connect(function() apply(st) end)
	st.hover.Changed:Connect(function() apply(st) end)
	c.MouseEnter:Connect(function()
		tween(st.hover, 0.25, { Value = amt }, Enum.EasingStyle.Back)
		sweep(st.band, 0.6)
	end)
	c.MouseLeave:Connect(function() tween(st.hover, 0.3, { Value = 1 }) end)
	cards[c] = st
	table.insert(byTab[tab], st)
end
for _, p in body:GetChildren() do
	if p.Name:sub(1, 5) == "Page_" then
		local tab = p.Name:sub(6)
		byTab[tab] = {}
		for _, c in p:GetChildren() do
			if (c:IsA("Frame") or c:IsA("GuiButton")) and not c.Name:match("Shadow$") then addCard(c, tab) end
		end
	end
end
for _, list in byTab do
	table.sort(list, function(a, b)
		local pa, pb = a.base, b.base
		if math.abs(pa.Y.Offset - pb.Y.Offset) > 40 then return pa.Y.Offset < pb.Y.Offset end
		return pa.X.Offset < pb.X.Offset
	end)
end

-- shine bands on every lime / coloured buy button
local btnBands = {}
for _, d in body:GetDescendants() do
	if d:IsA("TextButton") and d:GetAttribute("Juicy") and d:FindFirstChild("Lip") and d.Size.X.Offset >= 60 and d.Rotation == 0 then
		btnBands[#btnBands + 1] = { b = d, band = shineHolder(d, Vector2.new(6, 4), 3, false) }
	end
end

-- pulsing glow behind every big art icon
local glows = {}
local function addGlow(icon, tint, scale)
	local g = Instance.new("ImageLabel")
	g.Name = "GlowFx"
	g.BackgroundTransparency = 1
	g.Image = FX.glow
	g.ImageColor3 = tint
	g.AnchorPoint = Vector2.new(0.5, 0.5)
	g.Size = UDim2.fromOffset(icon.Size.X.Offset * scale, icon.Size.Y.Offset * scale)
	g.Position = icon.Position + UDim2.fromOffset(icon.Size.X.Offset / 2, icon.Size.Y.Offset / 2)
	icon.ZIndex = math.max(icon.ZIndex, 4)
	g.ZIndex = icon.ZIndex - 1
	g.Parent = icon.Parent
	glows[#glows + 1] = g
end
for _, d in body:GetDescendants() do
	if d:IsA("ImageLabel") and d.Parent.Name == "ArtBox" and (d.Name == "Icon" or d.Name == "Egg") then
		local rays = d.Parent:FindFirstChild("Rays")
		addGlow(d, rays and rays.ImageColor3 or Color3.new(1, 1, 1), 1.35)
	end
end
addGlow(fpage.OfferChronos.Icon, Color3.fromHex("FFF0B0"), 1.4)

-- twinkles over the art boxes
local artBoxes = {}
for _, d in body:GetDescendants() do
	if d.Name == "ArtBox" or (d.Name == "Art" and d.Parent == feat) then artBoxes[#artBoxes + 1] = d end
end
local function twinkle()
	local live = {}
	for _, a in artBoxes do
		local p, shown = a, true
		while p and p ~= body do
			if p:IsA("GuiObject") and not p.Visible then shown = false break end
			p = p.Parent
		end
		if shown then live[#live + 1] = a end
	end
	if #live == 0 then return end
	local a = live[math.random(#live)]
	local s = Instance.new("ImageLabel")
	s.Name = "TwinkleFx"
	s.BackgroundTransparency = 1
	s.Image = FX.spark
	s.AnchorPoint = Vector2.new(0.5, 0.5)
	local d = math.random(14, 30)
	s.Size = UDim2.fromOffset(d, d)
	s.Position = UDim2.fromScale(0.1 + math.random() * 0.8, 0.1 + math.random() * 0.8)
	s.ZIndex = 6
	local sc = Instance.new("UIScale")
	sc.Scale = 0
	sc.Parent = s
	s.Parent = a
	tween(sc, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	tween(s, 0.9, { Rotation = 90 })
	task.delay(0.45, function()
		tween(sc, 0.4, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function() s:Destroy() end)
	end)
end

-- header drop-in + sliding tab pill
local header = {}
for _, n in { "Title", "TitleShadow", "Tabs", "TabsShadow", "Currency", "CurrencyShadow", "Close", "CloseShadow" } do
	local o = body:FindFirstChild(n)
	if o then header[#header + 1] = { o = o, p = o.Position } end
end
local function pill(name)
	local t = body.Tabs:FindFirstChild("Tab_" .. name)
	if not t then return end
	tween(slider, 0.38, { Position = tabCentre(t) }, Enum.EasingStyle.Back)
	tween(slider, 0.14, { Size = UDim2.fromOffset(170, 34) }, Enum.EasingStyle.Quad).Completed:Once(function()
		tween(slider, 0.3, { Size = UDim2.fromOffset(140, 40) }, Enum.EasingStyle.Back)
	end)
end

local curTab = "Featured"
local function cascade(tab, delay0)
	if GuiService.ReducedMotionEnabled then return end
	for i, st in byTab[tab] or {} do
		-- start hidden (scale 0), so waiting cards never sit half-sized; each rises 40 px and pops in
		local d = (delay0 or 0) + (i - 1) * 0.05
		st.intro.Value = 0
		TweenService:Create(st.intro, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, d), { Value = 1 }):Play()
		task.delay(d + 0.2, function() sweep(st.band, 0.7) end)
	end
end
onTab = function(name)
	curTab = name
	pill(name)
	cascade(name, 0)
end
onOpen = function()
	if GuiService.ReducedMotionEnabled then return end
	for i, h in header do
		h.o.Position = h.p + UDim2.fromOffset(0, -60)
		TweenService:Create(h.o, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, 0.05 + (i - 1) // 2 * 0.05),
			{ Position = h.p }):Play()
	end
	cascade(curTab, 0.12)
end

-- idle loop: glow pulse, button sweeps, twinkles (only while open)
local nextBtn, nextTw = 0, 0
RunService.Heartbeat:Connect(function()
	if not isOpen or GuiService.ReducedMotionEnabled then return end
	local t = os.clock()
	for i, g in glows do g.ImageTransparency = 0.45 + math.sin(t * 2.2 + i) * 0.15 end
	if t > nextBtn then
		nextBtn = t + 0.5
		local pick = btnBands[math.random(#btnBands)]
		if pick and pick.b.AbsoluteSize.X > 0 then sweep(pick.band, 0.55) end
	end
	if t > nextTw then
		nextTw = t + 0.14
		twinkle()
	end
end)
-- an occasional sweep on a random visible card
task.spawn(function()
	while true do
		task.wait(2.2)
		if isOpen and not GuiService.ReducedMotionEnabled then
			local list = byTab[curTab]
			if list and #list > 0 then sweep(list[math.random(#list)].band, 0.8) end
		end
	end
end)

-- X button: hover straightens the tilt (glyph turns with the box), press squashes, idle wiggle; shadow follows the tilt
do
	local x, xs = body.Close, nil -- shadow lives inside Close.Art and turns with it
	local rest = x.Rotation
	local tilt = Instance.new("NumberValue")
	tilt.Value = rest
	tilt.Changed:Connect(function(v) x.Rotation = v if xs then xs.Rotation = v end end)
	local over = false
	local function to(v, t, style) TweenService:Create(tilt, TweenInfo.new(t, style or Enum.EasingStyle.Back), { Value = v }):Play() end
	x.MouseEnter:Connect(function()
		over = true
		to(0, 0.3)
	end)
	x.MouseLeave:Connect(function()
		over = false
		to(rest, 0.35)
	end)
	x.MouseButton1Down:Connect(function() to(-10, 0.08, Enum.EasingStyle.Quad) end)
	x.MouseButton1Up:Connect(function() to(over and 0 or rest, 0.4, Enum.EasingStyle.Elastic) end)
	task.spawn(function()
		while x.Parent do
			task.wait(3 + math.random() * 2)
			if isOpen and not over and not GuiService.ReducedMotionEnabled then
				to(rest - 14, 0.12, Enum.EasingStyle.Quad)
				task.wait(0.12)
				to(rest, 0.6, Enum.EasingStyle.Elastic)
			end
		end
	end)
end

-- soft drop shadow behind every icon (dark copy, down-right); follows bobbing and spinning icons
do
	local pairs_ = {}
	local SKIP = { GlowFx = true, Rays = true, Texture = true, Shadow = true }
	for _, d in body:GetDescendants() do
		if d:IsA("ImageLabel") and (d.Name == "Icon" or d.Name == "Egg") and d.Size.X.Offset >= 20 and not SKIP[d.Name] and not d.Parent:FindFirstChildOfClass("UIListLayout") then
			local s = d:Clone()
			s.Name = "IconShadow"
			s:ClearAllChildren()
			for k in s:GetAttributes() do s:SetAttribute(k, nil) end
			s.ImageColor3 = Color3.fromRGB(20, 10, 40)
			s.ImageTransparency = 0.55
			d.ZIndex += 1 -- shadow sits one layer under its icon
			s.ZIndex = d.ZIndex - 1
			s.Parent = d.Parent
			d.Parent = nil d.Parent = s.Parent -- icon draws after its shadow
			pairs_[#pairs_ + 1] = { i = d, s = s, k = math.max(2, d.Size.X.Offset * 0.05) }
		end
	end
	RunService.RenderStepped:Connect(function()
		if not win.Visible then return end
		for _, p in pairs_ do
			p.s.Position = p.i.Position + UDim2.fromOffset(p.k * 0.6, p.k)
			p.s.Size, p.s.Rotation, p.s.Visible = p.i.Size, p.i.Rotation, p.i.Visible
		end
	end)
end

-- HUD shop button idle life: rays spin, egg bobs, glow breathes, badge pulses, a wiggle every few seconds while the shop is shut
do
	local ob = gui.OpenButton
	local face = ob:FindFirstChild("Face")
	if face then
		local rays, egg, glow, badge = face.RayClip.Rays, face.Icon, face.Glow, ob:FindFirstChild("Badge")
		local eggBase, eggRot = egg.Position, egg.Rotation
		local bs = Instance.new("UIScale")
		bs.Parent = badge
		local wig = Instance.new("NumberValue")
		RunService.RenderStepped:Connect(function()
			if GuiService.ReducedMotionEnabled then return end
			local t = os.clock()
			rays.Rotation = (t * 25) % 360
			egg.Position = eggBase + UDim2.fromOffset(0, math.sin(t * 2.6) * 3)
			egg.Rotation = eggRot + math.sin(t * 1.3) * 4 + wig.Value
			glow.ImageTransparency = 0.25 + math.sin(t * 3) * 0.12
			if badge then badge.Visible = not isOpen bs.Scale = 1 + math.max(0, math.sin(t * 4)) * 0.12 end
		end)
		task.spawn(function()
			while ob.Parent do
				task.wait(4 + math.random() * 2)
				if not isOpen and not GuiService.ReducedMotionEnabled then
					for _, a in { 14, -12, 8, -5, 0 } do
						TweenService:Create(wig, TweenInfo.new(0.08, Enum.EasingStyle.Sine), { Value = a }):Play()
						task.wait(0.08)
					end
				end
			end
		end)
	end
end
