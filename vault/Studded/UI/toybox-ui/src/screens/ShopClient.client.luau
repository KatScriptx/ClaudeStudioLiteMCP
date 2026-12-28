-- Shop: tabs, open pop + cascade, hover/press, idle motion. Reduced Motion = pop only.
local SM = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local TS, RS, GS = game:GetService("TweenService"), game:GetService("RunService"), game:GetService("GuiService")
local MPS, Players = game:GetService("MarketplaceService"), game:GetService("Players")
local gui = script.Parent
local win = gui:WaitForChild("Window")
local wsh = gui:WaitForChild("Window_Shadow")
local fit, pop = win:WaitForChild("Fit"), Instance.new("UIScale") -- pop scales the 3D plane (SM.card3d), never Fit: rescaling Fit relayouts every frame = stutter
SM.pops[gui] = pop
task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({win, wsh}) end)
local P = win.Pop
local cam = workspace.CurrentCamera
local C = {tab = {"2E6FC4", "1F57A8", "17418A"}, on = {"FFF08A", "FFC93A", "F59A12"}}
local function seq(t) return ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex(t[1])), ColorSequenceKeypoint.new(0.5, Color3.fromHex(t[2])), ColorSequenceKeypoint.new(1, Color3.fromHex(t[3]))}) end
local function tw(o, t, props, st, dir) local x = TS:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props); x:Play(); return x end
local function reduced() return GS.ReducedMotionEnabled end
local function shadowOf(o) return o.Parent:FindFirstChild(o.Name .. "_Shadow") end

local function refit() local v = cam.ViewportSize; fit.Scale = math.min(v.X / 980, v.Y / 680, 1.4) * 0.94; wsh.Fit.Scale = fit.Scale end
cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit); refit()

local function scaler(o) local s = o:FindFirstChild("Press") or Instance.new("UIScale"); s.Name = "Press"; s.Parent = o; return s end
local function press(btn, fn, hover)
	local list = {scaler(btn)}
	local sh = shadowOf(btn); if sh then table.insert(list, scaler(sh)) end
	local function to(v, t, st) for _, s in list do tw(s, t, {Scale = v}, st) end end
	btn.MouseEnter:Connect(function() to(hover or 1.06, 0.15, Enum.EasingStyle.Back) end)
	btn.MouseLeave:Connect(function() to(1, 0.15) end)
	btn.MouseButton1Down:Connect(function() to(0.9, 0.07) end)
	btn.MouseButton1Up:Connect(function() to(hover or 1.06, 0.35, Enum.EasingStyle.Back) end)
	if fn then btn.Activated:Connect(fn) end
end

-- shine sweep on a buy button
local function sweep(b)
	local s = b:FindFirstChild("Sweep")
	if not s then
		s = Instance.new("Frame"); s.Name = "Sweep"; s.BackgroundColor3 = Color3.new(1, 1, 1); s.BackgroundTransparency = 0.6; s.BorderSizePixel = 0
		s.AnchorPoint = Vector2.new(0.5, 0.5); s.Size = UDim2.new(0, 30, 1.8, 0); s.Rotation = 20; s.ZIndex = b.ZIndex + 1; s.Parent = b
	end
	s.Position = UDim2.new(-0.3, 0, 0.5, 0)
	tw(s, 0.55, {Position = UDim2.new(1.3, 0, 0.5, 0)}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end

-- pages + tabs
local pages, tabs, current = {}, {}, nil
for _, c in P:GetChildren() do
	if c.Name:find("^Page_") then pages[c.Name:sub(6)] = c end
	if c.Name:find("^Tab_") and not c.Name:find("_Shadow$") then tabs[c.Name:sub(5)] = c end
end
local rest = {}
local function remember(o) if o and not rest[o] then rest[o] = o.Position end end
local function cardsOf(pg)
	local t = {}
	for _, c in pg:GetChildren() do if c:IsA("GuiObject") and not c.Name:find("_Shadow$") then table.insert(t, c) end end
	return t
end
local function show(name)
	if current == name then return end
	current = name
	for n, t in tabs do
		local on = n == name
		t:FindFirstChildOfClass("UIGradient").Color = seq(on and C.on or C.tab)
		tw(scaler(t), 0.25, {Scale = on and 1.04 or 1}, Enum.EasingStyle.Back)
	end
	for n, pg in pages do pg.Visible = n == name end
	if reduced() then return end
	for k, c in cardsOf(pages[name]) do
		remember(c); local sh = shadowOf(c); remember(sh)
		local off = UDim2.fromOffset(0, 30)
		c.Position = rest[c] + off; if sh then sh.Position = rest[sh] + off end
		task.delay((k - 1) * 0.04, function()
			tw(c, 0.35, {Position = rest[c]}, Enum.EasingStyle.Back)
			if sh then tw(sh, 0.35, {Position = rest[sh]}, Enum.EasingStyle.Back) end
		end)
	end
end
for n, t in tabs do press(t, function() show(n) end, 1.05) end

-- buy buttons (ProductId attribute; 0 = not set up yet)
for _, pg in pages do
	for _, b in pg:GetDescendants() do
		if b:IsA("TextButton") and b.Name == "Buy" then
			press(b, function()
				sweep(b)
				local id = b:GetAttribute("ProductId") or 0
				if id > 0 then MPS:PromptProductPurchase(Players.LocalPlayer, id) end
			end, 1.05)
		end
	end
end

-- open / close
local open = false
local function setOpen(on)
	open = on
	if on then
		win.Visible = true; wsh.Visible = true
		SM.openFx(gui, pop, true)
		current = nil; show(current or "Treadmills")
	else
		SM.openFx(gui, pop, false).Completed:Wait()
		if not open then win.Visible = false; wsh.Visible = false end
	end
end
press(P.Close, function() gui:SetAttribute("Open", false) end, 1.08)
gui:SetAttribute("Open", false)
gui:GetAttributeChangedSignal("Open"):Connect(function() setOpen(gui:GetAttribute("Open") == true) end)

local animCache = {}
-- idle loop: rays spin, icons bob, sparkles twinkle, featured buy shines
local nextSweep = 2
RS.RenderStepped:Connect(function(dt)
	if not (open and win.Visible) or reduced() or not current then return end
	local t = os.clock()
	local pg = pages[current]
	animCache[pg] = animCache[pg] or pg:GetDescendants()
	for _, d in animCache[pg] do
		if false then -- rays stay still
		elseif d.Name == "Icon" and d:IsA("ImageLabel") then
			local base = d:GetAttribute("RestY") or d.Position.Y.Offset
			d:SetAttribute("RestY", base)
			local ph = d.Position.X.Offset * 0.05
			d.Position = UDim2.new(d.Position.X.Scale, d.Position.X.Offset, d.Position.Y.Scale, base + math.sin(t * 3 + ph) * 3)
			d.Rotation = -6 + math.sin(t * 2 + ph) * 5
		elseif d.Name:find("^Spark%d") then
			d.Tw.Scale = math.max(0, math.sin(t * 2.2 + tonumber(d.Name:sub(6)) * 1.7)); d.Rotation = 45 + t * 60
		elseif (d.Name:find("^Best%d$") or d.Name == "Limited") and d:IsA("GuiObject") then
			d.Rotation = (d.Name == "Limited" and 4 or -4) + math.sin(t * 3) * 3
			local sh = shadowOf(d); if sh then sh.Rotation = d.Rotation end
		end
	end
	local icon = P.TitleIcon
	icon.Rotation = -6 + math.sin(t * 2.4) * 7
	nextSweep -= dt
	if nextSweep <= 0 then nextSweep = 2.8; sweep(pg.Featured.Buy) end
end)

win.Visible = false; wsh.Visible = false

-- open from your HUD rail square (any GuiButton named OpenShop in a ScreenGui named HUD)
local hudBtn = SM.hudBtn(gui.Parent, "HUD", "OpenShop") -- your rail ScreenGui + square names
if hudBtn then hudBtn.Activated:Connect(function() gui:SetAttribute("Open", not gui:GetAttribute("Open")) end) end
