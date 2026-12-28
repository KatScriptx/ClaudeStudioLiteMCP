-- Folk Toybox: shared screen motion. Screen fit, open/close (gui attribute "Open"), DoF + FOV zoom, hover/press springs
-- (shadow follows), shine sweep, REAL 3D windows (card3d) that turn toward the cursor.
local TS, GS = game:GetService("TweenService"), game:GetService("GuiService")
local S = {}
function S.tw(o, t, props, st, dir) local x = TS:Create(o, TweenInfo.new(t, st or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props); x:Play(); return x end
function S.reduced() return GS.ReducedMotionEnabled end
function S.shadowOf(o) return o.Parent and o.Parent:FindFirstChild(o.Name .. "_Shadow") end
local function scaler(o) local s = o:FindFirstChild("Press") or Instance.new("UIScale"); s.Name = "Press"; s.Parent = o; return s end
S.scaler = scaler
function S.press(btn, fn, hover)
	local list = {scaler(btn)}
	local sh = S.shadowOf(btn); if sh then table.insert(list, scaler(sh)) end
	local function to(v, t, st) for _, s in list do S.tw(s, t, {Scale = v}, st) end end
	btn.MouseEnter:Connect(function() to(hover or 1.06, 0.15, Enum.EasingStyle.Back) end)
	btn.MouseLeave:Connect(function() to(1, 0.15) end)
	btn.MouseButton1Down:Connect(function() to(0.9, 0.07) end)
	btn.MouseButton1Up:Connect(function() to(hover or 1.06, 0.35, Enum.EasingStyle.Back) end)
	if fn then btn.Activated:Connect(fn) end
end
function S.sweep(b)
	local s = b:FindFirstChild("Sweep")
	if not s then
		s = Instance.new("Frame"); s.Name = "Sweep"; s.BackgroundColor3 = Color3.new(1, 1, 1); s.BackgroundTransparency = 0.6; s.BorderSizePixel = 0
		s.AnchorPoint = Vector2.new(0.5, 0.5); s.Size = UDim2.new(0, 30, 1.8, 0); s.Rotation = 20; s.ZIndex = b.ZIndex + 1; s.Parent = b
	end
	s.Position = UDim2.new(-0.3, 0, 0.5, 0)
	S.tw(s, 0.55, {Position = UDim2.new(1.3, 0, 0.5, 0)}, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
end
-- staggered pop-in for a list of objects (shadows follow)
function S.cascade(list, step)
	if S.reduced() then return end
	for k, o in list do
		local ss = {S.scaler(o)}
		local sh = S.shadowOf(o); if sh then table.insert(ss, S.scaler(sh)) end
		for _, s in ss do s.Scale = 0.3 end
		task.delay((k - 1) * (step or 0.04), function() for _, s in ss do S.tw(s, 0.42, {Scale = 1}, Enum.EasingStyle.Back) end end)
	end
end
-- confetti from a point inside parent p
function S.burst(p, pos, n)
	for i = 1, n or 14 do
		local d = Instance.new("Frame")
		d.Size = UDim2.fromOffset(10, 10); d.AnchorPoint = Vector2.new(0.5, 0.5); d.Rotation = math.random(0, 90); d.Position = pos
		d.BackgroundColor3 = Color3.fromHSV(math.random(), 0.7, 1); d.BorderSizePixel = 0; d.ZIndex = 30
		local st = Instance.new("UIStroke"); st.Thickness = 2; st.Parent = d
		d.Parent = p
		local a, r = math.rad(i * 360 / (n or 14) + math.random(-10, 10)), math.random(80, 150)
		S.tw(d, 0.6, {Position = pos + UDim2.fromOffset(math.cos(a) * r, math.sin(a) * r * 0.7), Rotation = d.Rotation + 200, BackgroundTransparency = 1})
		S.tw(st, 0.6, {Transparency = 1})
		task.delay(0.65, function() d:Destroy() end)
	end
end
-- REAL 3D: at first use the window (+ its shadow + Dim) moves into a SurfaceGui on an invisible plane in front of the camera. The
-- plane covers the whole screen at rest (canvas = viewport, so layout and fit are unchanged) and turns toward the cursor in true
-- perspective. ScreenGuis draw over 3D, so PlayerGui attribute MenuOpen lets the HUD hide while any window is up.
local UIS = game:GetService("UserInputService")
local RunS = game:GetService("RunService")
S.DIST, S.YAW, S.PITCH = 6, 10, 7
S.open = {}
-- UI planes ignore the sun/time of day (LightInfluence 0), but ExposureCompensation still scales them:
-- cancel it so the UI keeps the look tuned at S.UI_EXPOSURE whatever the map's lighting does.
S.UI_EXPOSURE = -0.15
function S.uiBright(sg) sg.Brightness = 2 ^ (S.UI_EXPOSURE - game:GetService("Lighting").ExposureCompensation) end
-- The colour grade is baked into the UI colours: Lighting ColorCorrection only renders on some
-- graphics levels / devices (and never on AlwaysOnTop planes), so the UI can't rely on it.
S.GRADE = { Contrast = 0.15, Brightness = -0.04, Saturation = 0.1 }
local function gc(c)
	local g = S.GRADE
	local r, gg, b = c.R + g.Brightness, c.G + g.Brightness, c.B + g.Brightness
	local k = 1 + g.Contrast
	r, gg, b = (r - .5) * k + .5, (gg - .5) * k + .5, (b - .5) * k + .5
	local l = r * .299 + gg * .587 + b * .114
	local s = 1 + g.Saturation
	return Color3.new(math.clamp(l + (r - l) * s, 0, 1), math.clamp(l + (gg - l) * s, 0, 1), math.clamp(l + (b - l) * s, 0, 1))
end
S.gradeColor = gc
local PROPS = { GuiObject = { "BackgroundColor3" }, TextLabel = { "TextColor3", "TextStrokeColor3" }, TextButton = { "TextColor3", "TextStrokeColor3" }, TextBox = { "TextColor3", "TextStrokeColor3" }, UIStroke = { "Color" } }
local graded = setmetatable({}, { __mode = "k" }) -- attributes were 1 s per 1,800 objects; a weak table is free
local function gradeOne(o)
	if graded[o] then return end
	graded[o] = true
	if o:IsA("UIGradient") then
		local ks = {}
		for _, k in o.Color.Keypoints do table.insert(ks, ColorSequenceKeypoint.new(k.Time, gc(k.Value))) end
		o.Color = ColorSequence.new(ks)
		return
	end
	for cls, list in PROPS do
		if o:IsA(cls) then for _, prop in list do o[prop] = gc(o[prop]) end end
	end
end
function S.grade(root)
	gradeOne(root)
	for _, o in root:GetDescendants() do gradeOne(o) end
	root.DescendantAdded:Connect(function(o) task.defer(gradeOne, o) end)
end
S.pops = {} -- gui -> UIScale holding the open pop; card3d scales the 3D plane with it (GPU only, no relayout)
function S.card3d(gui)
	local ref = gui:FindFirstChild("Card3D")
	if ref then return ref.Value end
	local win = gui:FindFirstChild("Window")
	if not win then return nil end
	local wsh = gui:FindFirstChild("Window_Shadow")
	local cam = workspace.CurrentCamera
	local part = Instance.new("Part")
	part.Name = gui.Name .. "_Card"; part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CastShadow = false
	part.Transparency = 1; part.Size = Vector3.new(1, 1, 0.05); part.Parent = cam
	local sg = Instance.new("SurfaceGui")
	sg.Name = gui.Name .. "_3D"; sg.Face = Enum.NormalId.Back; sg.AlwaysOnTop = true; sg.LightInfluence = 0; sg.Brightness = 1
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize; sg.ZIndexBehavior = gui.ZIndexBehavior; sg.ResetOnSpawn = false
	sg.Adornee = part; sg.CanvasSize = cam.ViewportSize; sg.Parent = gui.Parent
	if wsh then wsh.Parent = sg end
	local dim = gui:FindFirstChild("Dim") -- a ScreenGui dim would draw over the 3D window: it rides on the plane, oversized so tilt shows no edge
	if dim then dim.Parent = sg; dim.ZIndex = -10; dim.AnchorPoint = Vector2.new(0.5, 0.5); dim.Position = UDim2.fromScale(0.5, 0.5); dim.Size = UDim2.fromScale(1.4, 1.4) end
	win.Parent = sg
	S.grade(sg)
	ref = Instance.new("ObjectValue"); ref.Name = "Card3D"; ref.Value = sg; ref.Parent = gui
	local d = S.DIST - (gui.DisplayOrder or 0) * 0.01 -- later screens sit a hair closer
	local rx, ry = 0, 0
	RunS.RenderStepped:Connect(function(dt)
		sg.Enabled = win.Visible
		S.open[gui] = win.Visible or nil
		local pg = gui.Parent
		if pg then pg:SetAttribute("MenuOpen", next(S.open) ~= nil) end
		if not win.Visible then return end
		local c = workspace.CurrentCamera
		local v = c.ViewportSize
		if sg.CanvasSize ~= v then sg.CanvasSize = v end
		S.uiBright(sg)
		local h = 2 * d * math.tan(math.rad(c.FieldOfView) / 2)
		local p = S.pops[gui]; local ps = p and p.Scale or 1
		part.Size = Vector3.new(h * v.X / v.Y * ps, h * ps, 0.05)
		if dim then local ds = UDim2.fromScale(1.4 / ps, 1.4 / ps); if dim.Size ~= ds then dim.Size = ds end end -- dim stays full screen while the plane pops
		local tx, ty = 0, 0
		if gui:GetAttribute("Settled") and not S.reduced() then
			local m, a, z = UIS:GetMouseLocation(), win.AbsolutePosition, win.AbsoluteSize
			tx = math.clamp((m.X - (a.X + z.X / 2)) / (z.X * 0.6), -1, 1)
			ty = math.clamp((m.Y - (a.Y + z.Y / 2)) / (z.Y * 0.6), -1, 1)
		end
		local k = 1 - math.exp(-dt * 7)
		rx, ry = rx + (tx - rx) * k, ry + (ty - ry) * k
		part.CFrame = c.CFrame * CFrame.new(0, 0, -d) * CFrame.Angles(math.rad(ry * S.PITCH), math.rad(rx * S.YAW), 0)
	end)
	return sg
end
-- HUD on a flat camera plane: Lighting post effects (ColorCorrection contrast/saturation) only touch 3D, so a 2D HUD looks
-- paler than the 3D windows. This moves a ScreenGui's pieces onto a screen-filling SurfaceGui so HUD and windows match.
-- Moved buttons keep their connections; look them up with S.hudBtn (they are no longer children of the ScreenGui).
function S.flat3d(gui, filter)
	local ref = gui:FindFirstChild("Flat3D")
	if ref then return ref.Value end
	local cam = workspace.CurrentCamera
	local part = Instance.new("Part")
	part.Name = gui.Name .. "_Flat"; part.Anchored = true; part.CanCollide = false; part.CanTouch = false; part.CanQuery = false; part.CastShadow = false
	part.Transparency = 1; part.Size = Vector3.new(1, 1, 0.05); part.Parent = cam
	local sg = Instance.new("SurfaceGui")
	sg.Name = gui.Name .. "_3D"; sg.Face = Enum.NormalId.Back; sg.AlwaysOnTop = true; sg.LightInfluence = 0; sg.Brightness = 1
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize; sg.ZIndexBehavior = gui.ZIndexBehavior; sg.ResetOnSpawn = false
	sg.Adornee = part; sg.CanvasSize = cam.ViewportSize; sg.Parent = gui.Parent
	for _, c in gui:GetChildren() do if c:IsA("GuiObject") and (not filter or filter(c)) then c.Parent = sg end end
	S.grade(sg)
	ref = Instance.new("ObjectValue"); ref.Name = "Flat3D"; ref.Value = sg; ref.Parent = gui
	local d = S.DIST + 0.5 -- just behind the windows
	RunS.RenderStepped:Connect(function()
		local c = workspace.CurrentCamera
		local v = c.ViewportSize
		if sg.CanvasSize ~= v then sg.CanvasSize = v end
		S.uiBright(sg)
		local h = 2 * d * math.tan(math.rad(c.FieldOfView) / 2)
		part.Size = Vector3.new(h * v.X / v.Y, h, 0.05)
		part.CFrame = c.CFrame * CFrame.new(0, 0, -d)
	end)
	return sg
end
-- find a HUD button whether or not its ScreenGui was moved by S.flat3d
function S.hudBtn(pg, hudName, btnName)
	local hud = pg:WaitForChild(hudName, 5)
	if not hud then return nil end
	for _ = 1, 50 do
		local b = hud:FindFirstChild(btnName, true)
		local ref = hud:FindFirstChild("Flat3D")
		if not b and ref and ref.Value then b = ref.Value:FindFirstChild(btnName, true) end
		if b then return b end
		task.wait(0.1)
	end
	return nil
end
function S.winOf(gui)
	local sg = S.card3d(gui)
	local h = sg or gui
	return h:FindFirstChild("Window"), h:FindFirstChild("Window_Shadow")
end
-- depth of field + slight camera zoom while any screen is open (counted, so screens can stack). Not a BlurEffect: it would blur the 3D window.
local openCount, baseFov = 0, nil
function S.blur(on)
	openCount = math.max(0, openCount + (on and 1 or -1))
	local L = game:GetService("Lighting")
	local b = L:FindFirstChild("ScreenDoF") or Instance.new("DepthOfFieldEffect")
	if not b.Parent then b.Name = "ScreenDoF"; b.FarIntensity = 0; b.NearIntensity = 0; b.FocusDistance = S.DIST; b.InFocusRadius = 3; b.Parent = L end
	local other = L:FindFirstChild("DepthOfField")
	local cam = workspace.CurrentCamera
	if openCount > 0 then
		baseFov = baseFov or cam.FieldOfView
		if other then other.Enabled = false end
		S.tw(b, 0.35, {FarIntensity = 0.8})
		if not S.reduced() then S.tw(cam, 0.45, {FieldOfView = baseFov - 6}, Enum.EasingStyle.Quart) end
	else
		S.tw(b, 0.3, {FarIntensity = 0})
		if other then other.Enabled = true end
		if baseFov then S.tw(cam, 0.35, {FieldOfView = baseFov}, Enum.EasingStyle.Quart); baseFov = nil end
	end
end
-- glossy header: top highlight + the glass bands slide across in a loop while the window is shown
function S.headerFx(gui)
	local win = S.winOf(gui)
	local head = win and win:FindFirstChild("Pop") and win.Pop:FindFirstChild("Header")
	if not head or head:GetAttribute("Sweeping") then return end
	head:SetAttribute("Sweeping", true)
	if not head:FindFirstChild("Gloss") then
		local g = Instance.new("Frame"); g.Name = "Gloss"; g.Size = UDim2.new(1, 0, 0.5, 0); g.BackgroundColor3 = Color3.new(1, 1, 1); g.BorderSizePixel = 0; g.ZIndex = head.ZIndex
		local gr = Instance.new("UIGradient"); gr.Rotation = 90; gr.Transparency = NumberSequence.new(0.55, 1); gr.Parent = g
		g.Parent = head
	end
	local bands = {}
	for _, b in head:GetChildren() do if b.Name:match("^Band%d") then table.insert(bands, {b, b.Position.X.Scale}) end end
	RunS.RenderStepped:Connect(function()
		if not win.Visible or S.reduced() then return end
		local t = os.clock() * 0.22
		for _, e in bands do local b, x0 = e[1], e[2]; b.Position = UDim2.new((x0 + t) % 1.5 - 0.25, 0, b.Position.Y.Scale, b.Position.Y.Offset) end
	end)
end
-- open / close: drop + overshoot, white flash, title icon spins in (no ray burst: loose rays read as clutter).
-- pop = the UIScale card3d multiplies into the 3D plane's size. Returns the tween to wait on.
function S.openFx(gui, pop, on)
	local win, wsh = S.winOf(gui)
	local P = win.Pop
	local base = win:GetAttribute("BasePos") or win.Position
	win:SetAttribute("BasePos", base)
	local sbase = wsh and (wsh:GetAttribute("BasePos") or wsh.Position)
	if wsh then wsh:SetAttribute("BasePos", sbase) end
	S.blur(on)
	S.headerFx(gui)
	S.hoverTilt(gui)
	gui:SetAttribute("Settled", false)
	local ti0 = P:FindFirstChild("TitleIcon"); if ti0 and ti0:GetAttribute("RestPos") then ti0.Position = ti0:GetAttribute("RestPos") end
	local function both(t, props, st, dir) S.tw(win, t, props, st, dir); if wsh then local p = table.clone(props); if p.Position then p.Position = sbase + (p.Position - base) end; S.tw(wsh, t, p, st, dir) end end
	if on then
		if S.reduced() then pop.Scale = 1; return S.tw(pop, 0.01, {Scale = 1}) end
		pop.Scale = 0.3
		win.Position = base + UDim2.fromOffset(0, 90) -- no rotation: rotated frames stop clipping their children
		if wsh then wsh.Position = sbase + UDim2.fromOffset(0, 90) end
		local t = S.tw(pop, 0.6, {Scale = 1}, Enum.EasingStyle.Back)
		both(0.45, {Position = base}, Enum.EasingStyle.Back)
		local ti = P:FindFirstChild("TitleIcon")
		if ti then
			local s = S.scaler(ti); s.Scale = 0
			local r = ti:GetAttribute("RestRot") or ti.Rotation; ti:SetAttribute("RestRot", r)
			ti.Rotation = r - 200
			task.delay(0.12, function() S.tw(s, 0.5, {Scale = 1}, Enum.EasingStyle.Back); S.tw(ti, 0.5, {Rotation = r}, Enum.EasingStyle.Back) end)
		end
		t.Completed:Connect(function() gui:SetAttribute("Settled", true) end)
		return t
	else
		local t = S.tw(pop, 0.24, {Scale = 0.45}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		both(0.24, {Position = base + UDim2.fromOffset(0, 40)}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t.Completed:Connect(function() win.Position = base; if wsh then wsh.Position = sbase end end)
		return t
	end
end
-- hover extra on top of the 3D turn (card3d): the title icon floats toward the cursor.
function S.hoverTilt(gui)
	if gui:GetAttribute("TiltHooked") then return end
	gui:SetAttribute("TiltHooked", true)
	local win = S.winOf(gui)
	local P = win.Pop
	local ti = P:FindFirstChild("TitleIcon")
	local old = P:FindFirstChild("Glare"); if old then old:Destroy() end -- the white glare washed the colours out
	if not ti then return end
	local cx, cy = 0, 0
	RunS.RenderStepped:Connect(function(dt)
		if not gui:GetAttribute("Settled") or not win.Visible or S.reduced() then cx, cy = 0, 0; return end
		local m, a, z = UIS:GetMouseLocation(), win.AbsolutePosition, win.AbsoluteSize
		local tx = math.clamp((m.X - (a.X + z.X / 2)) / (z.X / 2), -1, 1)
		local ty = math.clamp((m.Y - (a.Y + z.Y / 2)) / (z.Y / 2), -1, 1)
		local k = 1 - math.exp(-dt * 8)
		cx, cy = cx + (tx - cx) * k, cy + (ty - cy) * k
		local rp = ti:GetAttribute("RestPos") or ti.Position; ti:SetAttribute("RestPos", rp); ti.Position = rp + UDim2.fromOffset(cx * 8, cy * 6)
	end)
end
-- window: fit to screen, open/close from the gui's Open attribute, X closes. onOpen runs after each open.
function S.window(gui, design, onOpen)
	local win, wsh = gui:WaitForChild("Window"), gui:WaitForChild("Window_Shadow")
	local fit, pop = win:WaitForChild("Fit"), Instance.new("UIScale") -- pop scales the 3D plane (card3d), never Fit: rescaling Fit relayouts every frame = stutter
	S.pops[gui] = pop
	task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({win, wsh}) end) -- images ready before the first open
	local cam = workspace.CurrentCamera
	local function refit() local v = cam.ViewportSize; local k = math.min(v.X / design.X, v.Y / design.Y, 1.4) * 0.94; fit.Scale = k; wsh.Fit.Scale = k end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit); refit()
	local api = {open = false}
	local function set(on)
		api.open = on
		if on then
			win.Visible = true; wsh.Visible = true
			S.openFx(gui, pop, true)
			if onOpen then onOpen() end
		else
			S.openFx(gui, pop, false).Completed:Wait()
			if not api.open then win.Visible = false; wsh.Visible = false end
		end
	end
	S.press(win.Pop.Close, function() gui:SetAttribute("Open", false) end, 1.08)
	gui:SetAttribute("Open", false)
	gui:GetAttributeChangedSignal("Open"):Connect(function() set(gui:GetAttribute("Open") == true) end)
	win.Visible = false; wsh.Visible = false
	return api
end
-- a HUD square that toggles a screen
function S.hud(btn, gui)
	btn.Activated:Connect(function() gui:SetAttribute("Open", not gui:GetAttribute("Open")) end)
end
return S
