-- MenusClient (StarterPlayerScripts): Settings / Quests / Updates screens in StarterGui.Menus.
-- Open pops in with rows sliding in; close drops the window off the bottom (same as the shop). One menu open at a time.
-- Settings go on the player as attributes Setting_<Name>; Music / Sfx also set SoundGroups named Music / SFX if they exist.
-- ponytail: quests and settings are local only (no server, no save). Add a RemoteFunction + DataStore before shipping.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local gui = player:WaitForChild("PlayerGui"):WaitForChild("Menus")
local dim = gui:WaitForChild("Dim")
local KEYS = { "Settings", "Quests", "Updates", "Inventory", "Daily", "Rebirth", "Codes" }
local W = {}
for _, k in KEYS do W[k] = gui:WaitForChild("Window_" .. k) end

local function tween(o, t, props, style, dir, delay)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out, 0, false, delay or 0), props)
	tw:Play()
	return tw
end
local function reduced() return GuiService.ReducedMotionEnabled end

-- fit
local function refit()
	local vp = workspace.CurrentCamera.ViewportSize
	if vp.X < 10 then return end
	for _, w in W do w.Fit.Scale = math.min(vp.X / 740, vp.Y / 640) * 0.94 end
	local s = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.72, 1.2) -- 0.72 floor keeps rail labels >= 14 px on phones
	for _, k in KEYS do
		local b = gui["Open_" .. k]
		local f = b:FindFirstChild("Fit") or Instance.new("UIScale")
		f.Name, f.Scale, f.Parent = "Fit", s, b
		b:SetAttribute("BaseFit", s)
		-- spacing scales with the buttons, or they overlap above 1x and spread apart below it
		local p = b:GetAttribute("BasePos") or b.Position
		b:SetAttribute("BasePos", p)
		b.Position = UDim2.new(p.X.Scale, math.round(p.X.Offset * s), p.Y.Scale, math.round(p.Y.Offset * s))
	end
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
refit()

-- press juice: distort toward the cursor on press, wobble back
local function juice(b)
	if b.AnchorPoint == Vector2.zero and not b.Parent:FindFirstChildOfClass("UIListLayout") then
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = b.Position + UDim2.fromOffset(b.Size.X.Offset / 2, b.Size.Y.Offset / 2)
	end
	-- HUD squares already carry a Fit UIScale (only one UIScale per object works), so their press scale goes on the Face
	local host = b:FindFirstChild("Fit") and b:FindFirstChild("Face") or b
	if host ~= b and host.AnchorPoint == Vector2.zero then -- scale the face from its middle
		host.AnchorPoint = Vector2.new(0.5, 0.5)
		host.Position = host.Position + UDim2.fromOffset(host.Size.X.Offset / 2, host.Size.Y.Offset / 2)
	end
	local s = host:FindFirstChild("Press") or Instance.new("UIScale")
	s.Name, s.Parent = "Press", host
	local size = b.Size
	local function warp(x, y) return UDim2.new(size.X.Scale * x, size.X.Offset * x, size.Y.Scale * y, size.Y.Offset * y) end
	local over = false
	local hov = host == b and 1.06 or 1 -- HUD squares: hover growth comes from the column magnify instead
	b.MouseEnter:Connect(function() over = true tween(s, 0.12, { Scale = hov }) end)
	b.MouseLeave:Connect(function() over = false tween(s, 0.12, { Scale = 1 }) end)
	-- press: a straight squash from the middle (no lean, no shift), then it pops and wobbles back
	local pressed = false
	local function back(t)
		if not pressed then return end
		pressed = false
		tween(b, t, { Size = size }, Enum.EasingStyle.Elastic)
	end
	b.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if reduced() then return end
		pressed = true
		tween(b, 0.08, { Size = warp(1.06, 0.9) })
		tween(s, 0.08, { Scale = 0.95 })
	end)
	b.Activated:Connect(function()
		if reduced() then return end
		back(0.6)
		tween(s, 0.09, { Scale = 1.16 }).Completed:Once(function() -- pop
			tween(s, 0.3, { Scale = over and hov or 1 }, Enum.EasingStyle.Back)
		end)
	end)
	b.MouseButton1Up:Connect(function() task.defer(function() -- released off the button: just settle
		if pressed then back(0.45) tween(s, 0.25, { Scale = over and hov or 1 }, Enum.EasingStyle.Back) end
	end) end)
	b.MouseLeave:Connect(function() task.defer(back, 0.45) end)
end

-- rows of the open window slide in one after another
local rows = {}
for k, w in W do
	local list = {}
	local panel = w.Body.Panel
	local src = panel:FindFirstChild("List") or panel
	for _, r in src:GetChildren() do
		if r:IsA("Frame") and not r.Name:match("Shadow$") and r.Name ~= "Texture" then list[#list + 1] = r end
	end
	table.sort(list, function(a, b)
		if a.LayoutOrder ~= b.LayoutOrder then return a.LayoutOrder < b.LayoutOrder end
		return a.Position.Y.Offset < b.Position.Y.Offset
	end)
	rows[k] = list
end
local base = {}
for _, list in rows do for _, r in list do base[r] = r.Position end end

-- every card pops up from its own middle in place (nothing slides past the panel), its shadow fading in behind it
local function popCard(r, d)
	if r.AnchorPoint == Vector2.zero then
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		base[r] = base[r] + UDim2.fromOffset(r.Size.X.Offset / 2, r.Size.Y.Offset / 2)
	end
	local sh = r.Parent:FindFirstChild(r.Name .. "Shadow")
	if sh then
		sh:SetAttribute("T", sh:GetAttribute("T") or sh.ImageTransparency)
		sh.ImageTransparency = 1
		tween(sh, 0.35, { ImageTransparency = sh:GetAttribute("T") }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, d + 0.2)
	end
	local sc = r:FindFirstChild("Intro") or Instance.new("UIScale")
	sc.Name, sc.Parent, sc.Scale = "Intro", r, 0.4
	r.Position = base[r] + UDim2.fromOffset(0, 26)
	tween(sc, 0.45, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, d)
	tween(r, 0.45, { Position = base[r] }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, d)
end

-- per-menu open animations (others: cards pop in turn)
local intro = {}
-- Quests: the window drops in from the top with a bounce, each quest card pops up in turn,
-- then its bar fills from empty while the count ticks up, the reward gem pops and ready Claim buttons bounce
intro.Quests = function(w, pop)
	tween(pop, 0.01, { Scale = 1 }) -- overrides the generic pop (a new tween on the same property wins)
	w.Position = UDim2.fromScale(0.5, -0.6)
	tween(w, 0.55, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
	for i, r in rows.Quests do
		local d = 0.25 + (i - 1) * 0.09
		popCard(r, d)
		local bar, goal = r:FindFirstChild("Bar"), r:GetAttribute("Goal") or 1
		local have = r:GetAttribute("Progress") or 0
		if bar then
			bar.Fill.Size = UDim2.new(0, 0, 1, 0)
			tween(bar.Fill, 0.6, { Size = UDim2.new(math.clamp(have / goal, 0, 1), 0, 1, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, d + 0.3)
			local n = Instance.new("NumberValue")
			n.Changed:Connect(function(v) bar.Count.Text = math.floor(v + 0.5) .. " / " .. goal end)
			n.Value = 0
			tween(n, 0.6, { Value = have }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, d + 0.3).Completed:Once(function() n:Destroy() end)
		end
		local rw = r:FindFirstChild("Reward")
		if rw then
			local rs = rw:FindFirstChild("Intro") or Instance.new("UIScale")
			rs.Name, rs.Parent, rs.Scale = "Intro", rw, 0
			tween(rs, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, d + 0.75)
		end
		local cl = r:FindFirstChild("Claim")
		if cl and cl:GetAttribute("Ready") then
			task.delay(d + 0.85, function()
				local ps = cl:FindFirstChild("Press")
				if ps then
					tween(ps, 0.12, { Scale = 1.18 }).Completed:Once(function() tween(ps, 0.4, { Scale = 1 }, Enum.EasingStyle.Elastic) end)
				end
			end)
		end
	end
end

-- Inventory: pet tiles pop in a wave across the grid, the pet card swings up from below
intro.Inventory = function(w, pop)
	local tiles = {}
	for _, t in w.Body.Panel.Grid:GetChildren() do
		if t:IsA("TextButton") then tiles[#tiles + 1] = t end
	end
	table.sort(tiles, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	for i, t in tiles do
		local s = t.Face:FindFirstChild("Intro") or Instance.new("UIScale")
		s.Name, s.Parent, s.Scale = "Intro", t.Face, 0
		local col, row = (i - 1) % 4, (i - 1) // 4
		local d = 0.12 + (col + row) * 0.05
		t.Face.Rotation = -25
		tween(s, 0.5, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, d)
		tween(t.Face, 0.55, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, d)
	end
	popCard(w.Body.Panel.Detail, 0.2)
end

-- Daily: cards spin + pop in a wave, day 7 lands last with a bigger bounce
intro.Daily = function(w, pop)
	for i, r in rows.Daily do
		popCard(r, 0.1 + (i - 1) * 0.06)
		r.Rotation = i == 7 and -10 or -6
		tween(r, 0.5, { Rotation = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0.1 + (i - 1) * 0.06)
	end
end

-- open / close
local blur = Instance.new("BlurEffect")
blur.Name, blur.Size = "MenusBlur", 0
local current, closeTw = nil, nil
local function hide(k)
	local w = W[k]
	if reduced() then
		w.Visible = false
		return
	end
	-- straight drop, no tilt: a rotated window stops clipping its scroll list, so cards spilled out under the panel
	closeTw = tween(w, 0.42, { Position = UDim2.fromScale(0.5, 1.6) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	closeTw.Completed:Once(function()
		if current == k then return end
		w.Visible, w.Position, w.Rotation = false, UDim2.fromScale(0.5, 0.5), 0
	end)
end
local function setMenu(k)
	if k == current then k = nil end
	local was = current
	current = k
	if was then hide(was) end
	if k then
		if closeTw then closeTw:Cancel() end
		local w = W[k]
		w.Visible, w.Position, w.Rotation = true, UDim2.fromScale(0.5, 0.5), 0
		dim.Visible = true
		blur.Parent = Lighting
		tween(dim, 0.25, { BackgroundTransparency = 0.25 })
		tween(blur, 0.3, { Size = 24 })
		local pop = w.Body.Pop
		pop.Scale = 0.6
		tween(pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		if not reduced() and intro[k] then
			intro[k](w, pop)
		elseif not reduced() then
			for i, r in rows[k] do
				if not r.Parent:IsA("ScrollingFrame") then popCard(r, 0.12 + (i - 1) * 0.07) end -- list layouts own their positions
			end
		end
	else
		tween(dim, 0.3, { BackgroundTransparency = 1 }).Completed:Once(function() if not current then dim.Visible = false end end)
		tween(blur, 0.3, { Size = 0 }).Completed:Once(function() if not current then blur.Parent = nil end end)
	end
end
for _, k in KEYS do
	local b = gui["Open_" .. k]
	juice(b)
	b.Activated:Connect(function() setMenu(k) end)
	local x = W[k].Body.Close
	juice(x)
	x.Activated:Connect(function() setMenu(nil) end)
	-- X hover straightens the tilt (the glyph turns with the box, no spin) (whole X is one CanvasGroup, so it turns as one piece)
	local rest = x.Rotation
	x.MouseEnter:Connect(function()
		tween(x, 0.3, { Rotation = 0 }, Enum.EasingStyle.Back)
	end)
	x.MouseLeave:Connect(function()
		tween(x, 0.35, { Rotation = rest }, Enum.EasingStyle.Back)
	end)
end
UIS.InputBegan:Connect(function(i, gp)
	if not gp and current and (i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.ButtonB) then setMenu(nil) end
end)

----------------------------------------------------------------------------- settings
local GROUP = { Music = "Music", Sfx = "SFX" }
local function apply(name, v)
	player:SetAttribute("Setting_" .. name, v)
	local g = GROUP[name] and SoundService:FindFirstChild(GROUP[name])
	if g and g:IsA("SoundGroup") then g.Volume = v end
end
local function seq(a, b, c)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex(a)), ColorSequenceKeypoint.new(0.5, Color3.fromHex(b)), ColorSequenceKeypoint.new(1, Color3.fromHex(c)) })
end
local LIME, GREY = seq("E4FF5C", "A8EE24", "6EC20E"), seq("8A93A8", "5E6680", "434A60")
for _, r in rows.Settings do
	local name = r:GetAttribute("Setting")
	local tg = r:FindFirstChild("Toggle")
	if tg then
		juice(tg)
		local function paint(on, t)
			tg.Fill.Color = on and LIME or GREY
			tween(tg.Knob, t, { Position = UDim2.fromOffset(on and 68 or 4, 4) }, Enum.EasingStyle.Back)
			tg.State.Text = on and "ON" or "OFF"
			tween(tg.State, t, { Position = UDim2.fromOffset(on and 10 or 46, 0) })
		end
		paint(tg:GetAttribute("On"), 0)
		apply(name, tg:GetAttribute("On"))
		tg.Activated:Connect(function()
			local on = not tg:GetAttribute("On")
			tg:SetAttribute("On", on)
			paint(on, 0.25)
			apply(name, on)
		end)
	end
	local sl = r:FindFirstChild("Slider")
	if sl then
		local function set(v)
			v = math.clamp(v, 0, 1)
			sl:SetAttribute("Value", v)
			sl.Track.Fill.Size = UDim2.new(v, 0, 1, 0)
			sl.Knob.Position = UDim2.new(v, 0, 0.5, 0)
			r.Value.Text = math.floor(v * 100 + 0.5) .. "%"
			apply(name, v)
		end
		set(sl:GetAttribute("Value"))
		local drag = false
		local ks = Instance.new("UIScale")
		ks.Parent = sl.Knob
		local function at(x) set((x - sl.AbsolutePosition.X) / sl.AbsoluteSize.X) end
		sl.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				drag = true
				tween(ks, 0.12, { Scale = 1.2 })
				at(i.Position.X)
			end
		end)
		UIS.InputChanged:Connect(function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then at(i.Position.X) end
		end)
		UIS.InputEnded:Connect(function(i)
			if drag and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
				drag = false
				tween(ks, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			end
		end)
	end
end

----------------------------------------------------------------------------- claim reward fly
-- gems burst out of the reward, hang a beat, then stream into the matching bottom-left currency row, which pops per hit.
local fxGui = Instance.new("ScreenGui")
fxGui.Name, fxGui.IgnoreGuiInset, fxGui.ResetOnSpawn, fxGui.DisplayOrder = "ClaimFX", true, false, 50
fxGui.Parent = player.PlayerGui
local function rewardFly(src, n)
	if reduced() then return end
	local img = src.Image
	local from = src.AbsolutePosition + src.AbsoluteSize / 2
	local target, row
	local cur = player.PlayerGui:FindFirstChild("Currencies")
	local holder = cur and cur:FindFirstChild("Holder")
	if holder then
		for _, r in holder:GetChildren() do
			local ic = r:FindFirstChild("Icon")
			if ic and ic.Image == img then row, target = r, ic.AbsolutePosition + ic.AbsoluteSize / 2 end
		end
	end
	-- flash ring where the reward was
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency, ring.AnchorPoint, ring.Position, ring.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromOffset(from.X, from.Y), UDim2.fromOffset(30, 30)
	local rc = Instance.new("UICorner") rc.CornerRadius, rc.Parent = UDim.new(0.5, 0), ring
	local rs = Instance.new("UIStroke") rs.Color, rs.Thickness, rs.Parent = Color3.fromHex("9EEBFF"), 6, ring
	ring.Parent = fxGui
	tween(ring, 0.45, { Size = UDim2.fromOffset(150, 150) })
	tween(rs, 0.45, { Transparency = 1, Thickness = 1 }).Completed:Once(function() ring:Destroy() end)
	for i = 1, n do
		local g = Instance.new("ImageLabel")
		g.BackgroundTransparency, g.Image, g.AnchorPoint = 1, img, Vector2.new(0.5, 0.5)
		g.Position, g.Size, g.Rotation = UDim2.fromOffset(from.X, from.Y), UDim2.fromOffset(4, 4), math.random(-40, 40)
		g.Parent = fxGui
		local a, d = (i / n) * math.pi * 2 + math.random() * 0.5, math.random(55, 105)
		local out = UDim2.fromOffset(from.X + math.cos(a) * d, from.Y + math.sin(a) * d * 0.8)
		local sz = math.random(34, 44)
		tween(g, 0.35, { Position = out, Size = UDim2.fromOffset(sz, sz), Rotation = math.random(-25, 25) }, Enum.EasingStyle.Back)
		task.delay(0.45 + i * 0.06, function()
			if not target then
				tween(g, 0.3, { ImageTransparency = 1, Size = UDim2.fromOffset(10, 10) }).Completed:Once(function() g:Destroy() end)
				return
			end
			-- curve: overshoot up first, then dive into the counter icon
			local mid = UDim2.fromOffset((out.X.Offset + target.X) / 2 + math.random(-40, 40), math.min(out.Y.Offset, target.Y) - 70)
			tween(g, 0.22, { Position = mid, Rotation = 0 }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out).Completed:Once(function()
				tween(g, 0.28, { Position = UDim2.fromOffset(target.X, target.Y), Size = UDim2.fromOffset(24, 24) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
					.Completed:Once(function()
						g:Destroy()
						local p = row:FindFirstChild("Pop")
						if p then p.Scale = 1.18 tween(p, 0.22, { Scale = 1 }, Enum.EasingStyle.Back) end
					end)
			end)
		end)
	end
end

----------------------------------------------------------------------------- quests
for _, r in rows.Quests do
	local b = r:FindFirstChild("Claim")
	if b then
		juice(b)
		b.Activated:Connect(function()
			if not b:GetAttribute("Ready") then
				setMenu(nil) -- "Go": back to the game
				return
			end
			b:SetAttribute("Ready", false)
			b.Active = false
			local rw = r.Reward
			local sz = b.Size
			local INK, DONE = Color3.fromHex("0E1A14"), Color3.fromHex("C8FF5A")
			-- 1) the button flips over (squash shut, swap face, spring open) into a dark "Claimed" well
			local function face()
				b:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(Color3.fromHex("1A2430"), Color3.fromHex("0E141C"))
				for _, n in { "Lip", "Gloss", "Rim" } do local o = b:FindFirstChild(n) if o then o.Visible = false end end
				b.ZIndex = 6 -- above the card veil
				local lb = b.Label
				lb.Text, lb.TextColor3, lb.TextSize = "Claimed", DONE, 21
				lb.TextSize, lb.TextXAlignment = 20, Enum.TextXAlignment.Left
				lb.Position, lb.Size = UDim2.fromOffset(36, -2), UDim2.new(1, -42, 1, 0)
				-- check icon (art/icons Check) slams in
				local tk = Instance.new("ImageLabel")
				tk.Name, tk.BackgroundTransparency, tk.Image, tk.ZIndex = "Tick", 1, "rbxassetid://138849230883364", 7
				tk.AnchorPoint, tk.Position, tk.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(20, 28), UDim2.fromOffset(32, 32)
				tk.Parent = b
				if not reduced() then
					local ts = Instance.new("UIScale") ts.Scale, ts.Parent = 2.4, tk
					tk.Rotation, tk.ImageTransparency = -30, 1
					tween(tk, 0.18, { ImageTransparency = 0 }, nil, nil, 0.08)
					tween(ts, 0.4, { Scale = 1 }, Enum.EasingStyle.Back, nil, 0.08)
					tween(tk, 0.4, { Rotation = 0 }, Enum.EasingStyle.Back, nil, 0.08)
				end
			end
			-- 2) the card dims behind the button
			local veil = Instance.new("Frame")
			veil.Name, veil.BackgroundColor3, veil.BackgroundTransparency, veil.BorderSizePixel = "Veil", Color3.new(0, 0, 0), 1, 0
			veil.Size, veil.ZIndex = UDim2.fromScale(1, 1), 5
			local rc = r:FindFirstChildOfClass("UICorner")
			if rc then rc:Clone().Parent = veil end
			veil.Parent = r
			if reduced() then
				face()
				veil.BackgroundTransparency = 0.5
				return
			end
			tween(b, 0.1, { Size = UDim2.new(sz.X.Scale, sz.X.Offset * 1.08, 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Once(function()
				face()
				tween(b, 0.4, { Size = sz }, Enum.EasingStyle.Back)
			end)
			tween(veil, 0.35, { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.15)
			-- 3) a shine sweeps the card once
			local cg = Instance.new("CanvasGroup")
			cg.Name, cg.Size, cg.BackgroundTransparency, cg.ZIndex = "ClaimShine", UDim2.fromScale(1, 1), 1, 7
			if rc then rc:Clone().Parent = cg end
			local band = Instance.new("Frame")
			band.BorderSizePixel, band.BackgroundColor3, band.BackgroundTransparency = 0, Color3.new(1, 1, 1), 0.35
			band.AnchorPoint, band.Position, band.Size, band.Rotation = Vector2.new(0.5, 0.5), UDim2.new(-0.1, 0, 0.5, 0), UDim2.new(0, 60, 2, 0), 20
			local bg = Instance.new("UIGradient")
			bg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
			bg.Parent = band
			band.Parent = cg
			cg.Parent = r
			tween(band, 0.55, { Position = UDim2.new(1.1, 0, 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut).Completed:Once(function() cg:Destroy() end)
			-- 4) the reward pops, then its gems burst out and fly into the bottom-left counter
			local s = rw:FindFirstChild("Intro") or Instance.new("UIScale")
			s.Name, s.Parent, s.Scale = "Intro", rw, 1.35
			tween(s, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			rewardFly(rw.Icon, 9)
			-- 5) the card gives one small pulse
			local cs = r:FindFirstChild("Intro")
			if cs then cs.Scale = 1.03 tween(cs, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end
		end)
	end
end

----------------------------------------------------------------------------- idle motion
RunService.RenderStepped:Connect(function()
	if reduced() then return end
	local t = os.clock()
	for i, k in KEYS do
		local f = gui["Open_" .. k].Face
		f.RayClip.Rays.Rotation = (t * 25) % 360
		f.Icon.Rotation = k == "Settings" and (t * 30) % 360 or -8 + math.sin(t * 1.4 + i) * 5
		f.Glow.ImageTransparency = 0.3 + math.sin(t * 3 + i) * 0.12
	end
	if current then
		-- window pattern drifts diagonally (loops by its tile step); Rebirth's rays turn
		local pat = W[current].Body.Back:FindFirstChild("Pattern")
		if pat then
			local d, ry = pat:FindFirstChild("Drift"), pat:FindFirstChild("Rays")
			if d then
				local o = (t * 10) % (d:GetAttribute("Step") or 40)
				d.Position = UDim2.fromOffset(o - 80, o - 80)
			end
			if ry then ry.Rotation = (t * 8) % 360 end
		end
		for i, r in rows[current] do
			local box = r:FindFirstChild("ArtBox", true)
			if box then box.Rays.Rotation = (t * 18 + i * 40) % 360 end
		end
	end
end)

----------------------------------------------------------------------------- HUD column magnify
-- magnifying glass over the left squares (Settings, Shop, Quests, Updates): only the square under the cursor
-- and its close neighbours grow, by how near the cursor is; the rest stay put. Scales ride on each square's Fit (times BaseFit).
local column = { gui.Open_Settings, gui.Open_Quests, gui.Open_Updates, gui.Open_Inventory, gui.Open_Daily, gui.Open_Rebirth, gui.Open_Codes }
local mag = {}
task.spawn(function()
	local shop = player.PlayerGui:WaitForChild("EggShop"):WaitForChild("OpenButton")
	shop:WaitForChild("Fit") -- EggShopClient adds it; press scale must then go on the Face
	juice(shop)
	table.insert(column, 2, shop)
end)
RunService.RenderStepped:Connect(function(dt)
	local m = UIS:GetMouseLocation() - GuiService:GetGuiInset() -- same space as AbsolutePosition
	local top, bot, left, right = math.huge, -math.huge, math.huge, -math.huge
	for _, b in column do
		local p, s = b.AbsolutePosition, b.AbsoluteSize
		top, bot, left, right = math.min(top, p.Y), math.max(bot, p.Y + s.Y), math.min(left, p.X), math.max(right, p.X + s.X)
	end
	local inside = not reduced() and m.X >= left - 12 and m.X <= right + 12 and m.Y >= top - 12 and m.Y <= bot + 12
	local a = math.min(1, dt * 14)
	for _, b in column do
		local f = b:FindFirstChild("Fit")
		if f then
			local t = 1
			if inside then
				local d = (m - (b.AbsolutePosition + b.AbsoluteSize / 2)).Magnitude / math.max(1, b.AbsoluteSize.Y) -- two columns: true distance
				t = 1 + 0.22 * math.max(0, 1 - d / 1.3) ^ 2
			end
			mag[b] = (mag[b] or 1) + (t - (mag[b] or 1)) * a
			f.Scale = (b:GetAttribute("BaseFit") or f.Scale) * mag[b]
		end
	end
end)

----------------------------------------------------------------------------- cursor
-- own cursor that follows the mouse; a click wobbles it like jelly (stretch, squash, settle) and sends two
-- wave rings out from the tip. Touch gets the rings only. ponytail: GUI can't bend pixels, so the "warp" is this.
local CURSOR = "rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png" -- hotspot = image centre
local cg = Instance.new("ScreenGui")
-- IgnoreGuiInset off: offsets here, AbsolutePosition and InputObject.Position all share one space (top bar excluded)
cg.Name, cg.IgnoreGuiInset, cg.ResetOnSpawn, cg.DisplayOrder = "CursorFX", false, false, 1000
cg.Parent = player.PlayerGui
local cur = Instance.new("ImageLabel")
cur.Name, cur.Image, cur.BackgroundTransparency, cur.AnchorPoint = "Cursor", CURSOR, 1, Vector2.new(0.5, 0.5)
cur.Size, cur.ZIndex, cur.Parent = UDim2.fromOffset(64, 64), 10, cg
local function wave(at)
	for n = 0, 1 do
		local r = Instance.new("Frame")
		r.BackgroundTransparency, r.AnchorPoint, r.Position, r.Size = 1, Vector2.new(0.5, 0.5), UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(6, 6)
		Instance.new("UICorner", r).CornerRadius = UDim.new(0.5, 0)
		local st = Instance.new("UIStroke")
		st.Color, st.Thickness, st.Transparency, st.Parent = Color3.new(1, 1, 1), 4 - n * 1.5, 0.15 + n * 0.25, r
		r.Parent = cg
		tween(st, 0.5, { Transparency = 1, Thickness = 0.5 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, n * 0.08)
		tween(r, 0.5, { Size = UDim2.fromOffset(70 + n * 30, 70 + n * 30) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, n * 0.08)
			.Completed:Once(function() r:Destroy() end)
	end
end
local jelly
local function wobble()
	if jelly then task.cancel(jelly) end
	jelly = task.spawn(function()
		for _, k in { { 1.35, 0.7, 0.05 }, { 0.8, 1.25, 0.08 }, { 1.12, 0.9, 0.08 }, { 0.96, 1.04, 0.08 } } do
			tween(cur, k[3], { Size = UDim2.fromOffset(64 * k[1], 64 * k[2]) }, Enum.EasingStyle.Sine)
			task.wait(k[3])
		end
		tween(cur, 0.12, { Size = UDim2.fromOffset(64, 64) }, Enum.EasingStyle.Sine)
	end)
end
UIS.InputBegan:Connect(function(i)
	local mouse = i.UserInputType == Enum.UserInputType.MouseButton1
	if not mouse and i.UserInputType ~= Enum.UserInputType.Touch then return end
	if reduced() then return end
	wave(Vector2.new(i.Position.X, i.Position.Y))
	if mouse then wobble() end
end)
RunService.RenderStepped:Connect(function()
	local mouseMode = UIS.MouseEnabled and UIS:GetLastInputType() ~= Enum.UserInputType.Touch
	UIS.MouseIconEnabled = not mouseMode
	cur.Visible = mouseMode
	if mouseMode then
		local m = UIS:GetMouseLocation() - GuiService:GetGuiInset()
		cur.Position = UDim2.fromOffset(m.X, m.Y)
	end
end)

----------------------------------------------------------------------------- hide the rail under open screens
-- while the shop or any of these menus is open, the left squares tuck away (they drew over the shop window)
task.spawn(function()
	local shopWin = player.PlayerGui:WaitForChild("EggShop"):WaitForChild("Window")
	RunService.Heartbeat:Connect(function()
		local show = not shopWin.Visible and current == nil
		for _, b in column do b.Visible = show end
	end)
end)

----------------------------------------------------------------------------- inventory
-- tap a pet to see it on the card; Equip / Unequip flips its check (max 4 equipped). Sample data: no server yet.
do
	local MAX = 4
	local RAR = {
		Common = { "E4E9F2", "AEB8C9", "7D889C" }, Uncommon = { "B6F58A", "5FCB3A", "2F8F22" }, Rare = { "9CDCFF", "4FA8F5", "2A6FD6" },
		Epic = { "D2A6FF", "9A5CFF", "6A2ED8" }, Legendary = { "FFE57A", "FFB52B", "E0840E" }, Mythic = { "FFA6D8", "F25AB0", "C02880" },
		Secret = { "6A5A80", "33264A", "160C24" },
	}
	local body = W.Inventory.Body
	local grid, d = body.Panel.Grid, body.Panel.Detail
	local tiles, picked = {}, nil
	for _, t in grid:GetChildren() do
		if t:IsA("TextButton") then tiles[#tiles + 1] = t end
	end
	local function count()
		local n = 0
		for _, t in tiles do if t:GetAttribute("Equipped") then n += 1 end end
		return n
	end
	local function refresh()
		body.Equipped.Label.Text = "Equipped " .. count() .. "/" .. MAX
		body.Storage.Label.Text = #tiles .. "/50"
		if not picked then return end
		local on = picked:GetAttribute("Equipped")
		d.Equip.Label.Text = on and "Unequip" or "Equip"
		d.Equip:FindFirstChildOfClass("UIGradient").Color = on and seq("FF7A86", "F23A4E", "B5102A") or count() < MAX and LIME or GREY
	end
	local function pick(t)
		if picked then picked.Face.Select.Visible = false end
		picked = t
		t.Face.Select.Visible = true
		local r = t:GetAttribute("Rarity")
		d:FindFirstChildOfClass("UIGradient").Color = seq(table.unpack(RAR[r]))
		d.ArtBox.Icon.Image = t:GetAttribute("Icon")
		d.PetName.Text, d.PetNameShadow.Text = t:GetAttribute("Pet"), t:GetAttribute("Pet")
		d.Rarity.Label.Text = r
		d.Rarity:FindFirstChildOfClass("UIGradient").Color = seq(table.unpack(RAR[r]))
		d.RarityLip.BackgroundColor3 = Color3.fromHex(RAR[r][3]):Lerp(Color3.new(0, 0, 0), 0.55)
		d.StatCoins.Value.Text = "Coins x" .. t:GetAttribute("Coins")
		d.StatLuck.Value.Text = "Luck +" .. t:GetAttribute("Luck") .. "%"
		local cs = d:FindFirstChild("Intro")
		if cs and not reduced() then cs.Scale = 0.93 tween(cs, 0.35, { Scale = 1 }, Enum.EasingStyle.Back) end
		if not reduced() then -- the card's art hops when a new pet lands on it
			local s = d.ArtBox.Icon:FindFirstChild("Hop") or Instance.new("UIScale")
			s.Name, s.Parent, s.Scale = "Hop", d.ArtBox.Icon, 0.6
			tween(s, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		refresh()
	end
	for _, t in tiles do
		local s = t.Face.Icon:FindFirstChild("Hover") or Instance.new("UIScale") -- Face already has Intro; hover lives on the icon
		s.Name, s.Parent = "Hover", t.Face.Icon
		t.MouseEnter:Connect(function() tween(s, 0.15, { Scale = 1.12 }, Enum.EasingStyle.Back) end)
		t.MouseLeave:Connect(function() tween(s, 0.15, { Scale = 1 }) end)
		t.Activated:Connect(function() pick(t) end)
	end
	juice(d.Equip)
	d.Equip.Activated:Connect(function()
		if not picked then return end
		local on = picked:GetAttribute("Equipped")
		if not on and count() >= MAX then return end
		picked:SetAttribute("Equipped", not on)
		local f, ck = picked.Face, picked.Face.Check
		local s = ck:FindFirstChild("Pop") or Instance.new("UIScale")
		s.Name, s.Parent = "Pop", ck
		if reduced() then
			ck.Visible = not on
		elseif not on then
			ck.Visible, s.Scale = true, 0
			tween(s, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
			-- tile jumps and throws sparkles
			f.Position = UDim2.new(0.5, 0, 0.5, -16)
			tween(f, 0.5, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Bounce)
			for k = 1, 8 do
				local sp = Instance.new("ImageLabel")
				sp.BackgroundTransparency, sp.Image, sp.ZIndex = 1, "rbxasset://textures/particles/sparkles_main.dds", 9
				sp.ImageColor3 = k % 2 == 0 and Color3.fromHex("FFE45C") or Color3.new(1, 1, 1)
				sp.AnchorPoint, sp.Position, sp.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(26, 26)
				sp.Parent = f
				local a = k / 8 * math.pi * 2
				tween(sp, 0.5, { Position = UDim2.new(0.5, math.cos(a) * 60, 0.5, math.sin(a) * 60), Size = UDim2.fromOffset(6, 6), ImageTransparency = 1 })
				task.delay(0.55, function() sp:Destroy() end)
			end
		else
			-- tile shakes, check shrinks away
			tween(s, 0.2, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Once(function()
				if not picked or not ck.Parent then return end
				ck.Visible = ck.Parent.Parent:GetAttribute("Equipped") == true
				s.Scale = 1
			end)
			task.spawn(function()
				for _, r in { 9, -9, 6, -6, 3, 0 } do f.Rotation = r task.wait(0.04) end
			end)
		end
		refresh()
	end)
	table.sort(tiles, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	pick(tiles[1])

	-- idle: icons bob, rare rays turn, the picked outline pulses, the card's pet floats and sways
	RunService.RenderStepped:Connect(function()
		if current ~= "Inventory" or reduced() then return end
		local t = os.clock()
		for i, tl in tiles do
			local f = tl.Face
			f.Icon.Position = UDim2.fromOffset(8, 4 + math.sin(t * 2.2 + i * 0.8) * 3)
			if f.RayClip.Visible then f.RayClip.Rays.Rotation = (t * 30 + i * 25) % 360 end
		end
		if picked then picked.Face.Select.UIStroke.Transparency = 0.2 + math.sin(t * 6) * 0.2 end
		-- shine bands sweep the card, then the button a beat later, every 3.5 s
		for k, sh in { d.Shine, d.Equip:FindFirstChild("Shine") } do
			local ph = ((t + k * 0.35) % 3.5) / 0.6
			sh.Band.Position = UDim2.new(ph < 1 and -0.4 + ph * 1.8 or 1.5, 0, 0.5, 0)
		end
		local ic = d.ArtBox.Icon
		ic.Position = UDim2.fromOffset(11, 11 + math.sin(t * 1.8) * 6)
		ic.Rotation = math.sin(t * 1.3) * 6
	end)
end

----------------------------------------------------------------------------- server actions (Daily / Rebirth / Codes)
local fn = game:GetService("ReplicatedStorage"):WaitForChild("Menus")
local GOLD = seq("FFE57A", "FFB52B", "E0840E")
local function commas(n)
	local s = tostring(math.floor(n))
	repeat local k s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
	return s
end
local function shake(o)
	if reduced() then return end
	local p = o.Position
	task.spawn(function()
		for _, x in { 10, -10, 7, -7, 3, 0 } do o.Position = p + UDim2.fromOffset(x, 0) task.wait(0.04) end
		o.Position = p
	end)
end
local function burst(parent, n, dist)
	if reduced() then return end
	for k = 1, n do
		local sp = Instance.new("ImageLabel")
		sp.BackgroundTransparency, sp.Image, sp.ZIndex = 1, k % 3 == 0 and "rbxassetid://123354190295979" or "rbxasset://textures/particles/sparkles_main.dds", 20
		sp.ImageColor3 = k % 3 == 0 and Color3.new(1, 1, 1) or (k % 2 == 0 and Color3.fromHex("FFE45C") or Color3.new(1, 1, 1))
		sp.AnchorPoint, sp.Position, sp.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(30, 30)
		sp.Parent = parent
		local a = k / n * math.pi * 2 + math.random() * 0.3
		tween(sp, 0.6, { Position = UDim2.new(0.5, math.cos(a) * dist, 0.5, math.sin(a) * dist), Size = UDim2.fromOffset(8, 8),
			Rotation = math.random(-200, 200), ImageTransparency = 1 })
		task.delay(0.65, function() sp:Destroy() end)
	end
end
local function popScale(o, from, name)
	if reduced() then return end
	local s = o:FindFirstChild(name or "Pop") or Instance.new("UIScale")
	s.Name, s.Parent, s.Scale = name or "Pop", o, from
	tween(s, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Daily: claimed = dim + tick, today = lime Claim!, later days locked
do
	local body = W.Daily.Body
	local function paint()
		local day, done = player:GetAttribute("DailyDay") or 1, player:GetAttribute("DailyDone")
		body.Streak.Label.Text = "Day " .. day .. " / 7"
		for _, r in rows.Daily do
			local i = r:GetAttribute("Day")
			local claimed = i < day or (i == day and done)
			local today = i == day and not done
			r.Veil.Visible, r.Done.Visible = claimed, claimed
			r.Claim.Visible, r.ClaimShadow.Visible = not claimed, not claimed
			r.Claim.Label.Text = today and "Claim!" or "Locked"
			r.Claim:FindFirstChildOfClass("UIGradient").Color = today and LIME or GREY
			r.Claim.Active = today
		end
	end
	paint()
	player:GetAttributeChangedSignal("DailyDay"):Connect(paint)
	player:GetAttributeChangedSignal("DailyDone"):Connect(paint)
	for _, r in rows.Daily do
		juice(r.Claim)
		r.Claim.Activated:Connect(function()
			if r:GetAttribute("Day") ~= player:GetAttribute("DailyDay") or player:GetAttribute("DailyDone") then return shake(r.Claim) end
			local ok = fn:InvokeServer("Daily")
			if not ok then return shake(r.Claim) end
			-- the tick slams onto the card, coins and sparkles burst out
			popScale(r.Done, 2.2)
			burst(r, 14, 130)
			local p = base[r] or r.Position
			r.Position = p + UDim2.fromOffset(0, 8)
			tween(r, 0.4, { Position = p }, Enum.EasingStyle.Elastic)
		end)
	end
end

-- Rebirth: now / after multipliers, cash bar to the cost, button lights up when affordable
do
	local body = W.Rebirth.Body
	local p = body.Panel
	local function cost(r) return 100 * 3 ^ r end -- keep in step with ClickServer
	local function paint()
		local cash, r = player:GetAttribute("Cash") or 0, player:GetAttribute("Rebirths") or 0
		local need = cost(r)
		body.Count.Label.Text = "Rebirths: " .. r
		p.Now.Mult.Text, p.Now.MultShadow.Text = "x" .. (1 + r), "x" .. (1 + r)
		p.After.Mult.Text, p.After.MultShadow.Text = "x" .. (2 + r), "x" .. (2 + r)
		p.Bar.Fill.Size = UDim2.new(math.clamp(cash / need, 0.04, 1), 0, 1, 0)
		p.Bar.Count.Text = "$" .. commas(cash) .. " / $" .. commas(need)
		p.Go:FindFirstChildOfClass("UIGradient").Color = cash >= need and LIME or GREY
	end
	paint()
	player:GetAttributeChangedSignal("Cash"):Connect(paint)
	player:GetAttributeChangedSignal("Rebirths"):Connect(paint)
	juice(p.Go)
	p.Go.Activated:Connect(function()
		local ok = fn:InvokeServer("Rebirth")
		if not ok then return shake(p.Bar) end
		-- white flash over the window, the After card swells, multipliers roll over
		local fl = Instance.new("Frame")
		fl.BackgroundColor3, fl.BorderSizePixel, fl.Size, fl.ZIndex = Color3.new(1, 1, 1), 0, UDim2.fromScale(1, 1), 30
		Instance.new("UICorner", fl).CornerRadius = UDim.new(0, 22)
		fl.Parent = p
		tween(fl, 0.6, { BackgroundTransparency = 1 }).Completed:Once(function() fl:Destroy() end)
		popScale(p.After, 1.35, "Intro") -- cards already carry an Intro UIScale (one per object)
		popScale(p.Now, 0.6, "Intro")
		burst(p.After, 18, 170)
	end)
	RunService.RenderStepped:Connect(function()
		if current ~= "Rebirth" or reduced() then return end
		local t = os.clock()
		p.After.RayClip.Rays.Rotation = (t * 20) % 360
		p.Arrow.Position = UDim2.fromOffset(296 + math.sin(t * 4) * 8, 84)
		p.ArrowShadow.Position = UDim2.fromOffset(296 + math.sin(t * 4) * 8, 90)
		local ph = (t % 3) / 0.6
		p.Go.Shine.Band.Position = UDim2.new(ph < 1 and -0.4 + ph * 1.8 or 1.5, 0, 0.5, 0)
	end)
end

-- Codes: redeem asks the server; green pop on success, red shake on a bad code
do
	local p = W.Codes.Body.Panel
	local box, fb = p.Well.Box, p.Feedback
	local busy = false
	local function redeem()
		if busy then return end
		if box.Text:gsub("%s", "") == "" then return shake(p.Well) end
		busy = true
		local ok, msg = fn:InvokeServer("Code", box.Text)
		busy = false
		fb.Text = msg or (ok and "Redeemed!" or "Invalid code")
		fb.TextColor3 = ok and Color3.fromHex("C8FF5A") or Color3.fromHex("FF7A86")
		popScale(fb, 1.4)
		if ok then
			box.Text = ""
			burst(p.Redeem, 14, 120)
		else
			shake(p.Well)
		end
	end
	juice(p.Redeem)
	p.Redeem.Activated:Connect(redeem)
	box.FocusLost:Connect(function(enter) if enter then redeem() end end)
	RunService.RenderStepped:Connect(function()
		if current ~= "Codes" or reduced() then return end
		local ph = (os.clock() % 3) / 0.6
		p.Redeem.Shine.Band.Position = UDim2.new(ph < 1 and -0.4 + ph * 1.8 or 1.5, 0, 0.5, 0)
	end)
end
