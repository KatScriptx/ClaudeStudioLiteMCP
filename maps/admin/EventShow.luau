-- What you see during an event: the sky, things falling, the sign with the clock, and the hits on pets
local RS, Tween, Run, Lighting = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("RunService"), game:GetService("Lighting")
local player = game:GetService("Players").LocalPlayer
local Modules = RS:WaitForChild("Modules")
local Events, Kinds = require(Modules:WaitForChild("GameEvents")), require(Modules:WaitForChild("PetKinds"))
local state = RS:WaitForChild("EventState")
local INK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end

-- the sign
local gui = make("ScreenGui", {Name = "EventSign", ResetOnSpawn = false, DisplayOrder = 4, Enabled = false}, player:WaitForChild("PlayerGui"))
local sign = make("Frame", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0.27, 0), Size = UDim2.fromOffset(250, 72), BackgroundColor3 = WHITE, BorderSizePixel = 0}, gui)
local scale = make("UIScale", {}, sign)
local camera = workspace.CurrentCamera
local function resize() scale.Scale = math.clamp(math.min(camera.ViewportSize.X / 1100, camera.ViewportSize.Y / 620), 0.55, 1.4) end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()
make("UIStroke", {Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, sign)
local grad = make("UIGradient", {Rotation = 90}, sign)
make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://6927295847", ImageTransparency = 0.7, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(100, 96), Size = UDim2.fromScale(1, 1)}, sign)
local icon = {}
for i = 0, 8 do
	local a, r = math.rad(i * 45), i == 0 and 0 or 2.5
	icon[i] = make("ImageLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(34 + math.cos(a) * r, 36 + math.sin(a) * r), Size = UDim2.fromOffset(70, 70), ImageColor3 = i == 0 and WHITE or INK, ZIndex = i == 0 and 4 or 3}, sign)
end
local function line(y, size, h)
	local t = make("TextLabel", {BackgroundTransparency = 1, Position = UDim2.fromOffset(74, y), Size = UDim2.fromOffset(170, h), FontFace = HEAVY, TextSize = size, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5}, sign)
	make("UIStroke", {Thickness = 3, Color = INK}, t)
	return t
end
local title, sub, clock = line(6, 20, 24), line(28, 14, 20), line(46, 17, 22)

-- the sky
local tint = make("ColorCorrectionEffect", {Name = "EventTint"}, Lighting)
local normalClock = Lighting.ClockTime
local sky = make("Part", {Name = "EventRain", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, CastShadow = false, Size = Vector3.new(110, 1, 110)}, workspace)
local rain = make("ParticleEmitter", {Rate = 0, EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(6, 6)}, sky)
local moon = make("Part", {Name = "EventMoon", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, CastShadow = false, Size = Vector3.one}, workspace)
local moonGui = make("BillboardGui", {Size = UDim2.fromScale(230, 230), MaxDistance = 5000, LightInfluence = 0, Enabled = false}, moon)
make("ImageLabel", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Events.List.blood.Icon}, moonGui)
local now, looked
-- rain: thin blocks that fall around you, and start again on top
local drops, places, drift = {}, {}, {}
local function wet(on)
	if on and #drops == 0 then
		for i = 1, player:GetAttribute("LowFx") and 45 or 110 do
			drops[i] = make("Part", {Name = "Rain", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = Vector3.new(0.16, 4.5, 0.16), Color = Color3.fromHex("BFDDF2"), Material = Enum.Material.SmoothPlastic, Transparency = 0.35}, workspace)
			drift[i] = Vector3.new(math.random(-45, 45), math.random(0, 50), math.random(-10, 80))
		end
	elseif not on then
		for _, p in ipairs(drops) do p:Destroy() end
		drops, places = {}, {}
	end
end
Run.RenderStepped:Connect(function(dt)
	if #drops == 0 then return end
	local cam = workspace.CurrentCamera.CFrame
	local look = cam.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.05 and look.Unit or Vector3.zAxis
	local side = look:Cross(Vector3.yAxis)
	for i = 1, #drops do
		local d = drift[i] - Vector3.new(0, 75 * dt, 0)
		if d.Y < 0 then d = Vector3.new(math.random(-45, 45), 50, math.random(-10, 80)) end
		drift[i] = d
		places[i] = CFrame.new(cam.Position + side * d.X + look * d.Z + Vector3.new(0, d.Y - 20, 0)) * CFrame.Angles(0, 0, 0.12)
	end
	workspace:BulkMoveTo(drops, places, Enum.BulkMoveMode.FireCFrameChanged)
end)
local heaven = Lighting:FindFirstChildOfClass("Sky")
local normalStars = heaven and heaven.StarCount

local function sky_(event)
	local time = TweenInfo.new(3, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	Tween:Create(tint, time, {TintColor = event and event.Tint or WHITE}):Play()
	local goal = event and event.Clock or normalClock
	-- from day to midnight and back is through the evening
	if goal == 0 and Lighting.ClockTime > 1 then goal = 23.99 end
	Tween:Create(Lighting, time, {ClockTime = goal}):Play()
	moonGui.Enabled = event ~= nil and event.Moon == true
	rain.Rate = 0
	if heaven then heaven.StarCount = event and event.Clock == 0 and 5000 or normalStars end
	wet(event ~= nil and event.Rain.Streak == true)
	if not event or event.Rain.Streak then return end
	local r = event.Rain
	rain.Texture = (r.Streak or r.Plain) and "rbxasset://textures/particles/sparkles_main.dds" or event.Icon
	rain.Color = ColorSequence.new(r.Color or WHITE)
	rain.Size = NumberSequence.new(r.Size)
	rain.Squash = NumberSequence.new(r.Streak and 2.5 or 0)
	rain.Orientation = r.Streak and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
	rain.Lifetime, rain.Speed, rain.Acceleration = NumberRange.new(r.Life * 0.8, r.Life), NumberRange.new(r.Speed * 0.8, r.Speed), r.Push
	rain.EmissionDirection = r.Up and Enum.NormalId.Top or Enum.NormalId.Bottom
	rain.RotSpeed, rain.Rotation = r.Streak and NumberRange.new(0) or NumberRange.new(-80, 80), r.Streak and NumberRange.new(0) or NumberRange.new(0, 360)
	rain.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, r.Streak and 0.25 or 0.1), NumberSequenceKeypoint.new(0.85, r.Streak and 0.25 or 0.1), NumberSequenceKeypoint.new(1, 1)})
	rain.LightEmission = 0
	rain.Rate = r.Rate * (player:GetAttribute("LowFx") and 0.4 or 1)
end
local function change()
	local key = state:GetAttribute("Event")
	if key == looked then return end
	looked = key
	now = key and Events.List[key]
	gui.Enabled = now ~= nil
	sky_(now)
	if now then
		local m = Kinds.Muts[now.Mut]
		for _, o in pairs(icon) do o.Image = now.Icon end
		local c = now.Look
		grad.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex(c[1])), ColorSequenceKeypoint.new(0.5, Color3.fromHex(c[2])), ColorSequenceKeypoint.new(1, Color3.fromHex(c[3]))})
		title.Text, sub.Text = now.Name, m.Text .. " pets: x" .. m.Mult
	end
end
state:GetAttributeChangedSignal("Event"):Connect(change)
change()
Run.RenderStepped:Connect(function()
	if not now then return end
	local cam = workspace.CurrentCamera.CFrame
	sky.CFrame = CFrame.new(cam.Position + Vector3.new(0, now.Rain.Up and -16 or 30, 0) + cam.LookVector * Vector3.new(1, 0, 1) * 42)
	if now.Moon then moon.CFrame = CFrame.new(cam.Position + Vector3.new(0.3, 0.27, 1).Unit * 900) end
	local left = math.max(0, math.ceil((state:GetAttribute("Ends") or 0) - workspace:GetServerTimeNow()))
	clock.Text = string.format("%d:%02d", left // 60, left % 60)
	for _, o in pairs(icon) do o.Rotation = math.sin(os.clock() * 2.4) * 7 end
end)

-- a hit on a pet
local function sound(s, at, loud)
	local p = make("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, Position = at}, workspace)
	local o = make("Sound", {SoundId = "rbxassetid://" .. s[1], Volume = s[2] * (loud or 1), PlaybackSpeed = s[3], RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 40, RollOffMaxDistance = 260}, p)
	o:Play()
	task.delay(7, function() p:Destroy() end)
end
local function block(parent, size, color)
	return make("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = size, Color = color, Material = Enum.Material.Plastic, TopSurface = Enum.SurfaceType.Studs, BottomSurface = Enum.SurfaceType.Studs,
		FrontSurface = Enum.SurfaceType.Studs, BackSurface = Enum.SurfaceType.Studs, LeftSurface = Enum.SurfaceType.Studs, RightSurface = Enum.SurfaceType.Studs}, parent)
end
local function burst(event, at)
	local p = make("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(3, 2, 3), Position = at + Vector3.new(0, 3, 0)}, workspace)
	local picture = event.Fall and not event.Moon
	local e = make("ParticleEmitter", {Texture = picture and event.Icon or "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(picture and WHITE or Kinds.Muts[event.Mut].Color), Rate = 0, Lifetime = NumberRange.new(0.6, 1.1),
		Speed = NumberRange.new(14, 26), SpreadAngle = Vector2.new(180, 180), Drag = 2.5, Acceleration = Vector3.new(0, -24, 0), RotSpeed = NumberRange.new(-200, 200), Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0)})}, p)
	e:Emit(26)
	task.delay(2, function() p:Destroy() end)
end
RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, key, model, pos)
	if kind ~= "strike" then return end
	local event = Events.List[key]
	if not event or (workspace.CurrentCamera.CFrame.Position - pos).Magnitude > 420 then return end
	local function target() -- the pet keeps walking
		local root = model and model.Parent and model:FindFirstChild("Root", true)
		return root and root.Position or pos + Vector3.new(0, 3, 0)
	end
	local folder = make("Folder", {Name = "EventHit"}, workspace)
	if event.Fall then
		local blocks = {}
		for i, b in ipairs(event.Fall) do blocks[i] = {block(folder, Vector3.new(b[4], b[5], b[6]), Color3.fromHex(b[7])), CFrame.new(b[1], b[2], b[3])} end
		local from = Vector3.new(-34, 75, -20)
		local t = 0
		while t < 1.1 do
			t += Run.RenderStepped:Wait()
			local k = math.clamp(t / 1.1, 0, 1)
			local at = CFrame.new(target() + from * (1 - k * k)) * CFrame.Angles(0, t * 2, t * 5)
			for _, b in ipairs(blocks) do b[1].CFrame = at * b[2] end
		end
	else
		-- a bolt: it stands there for a short moment
		task.wait(1)
		local at = target()
		local last = at
		for i = 1, 7 do
			local to = at + Vector3.new(i == 7 and 0 or math.random(-6, 6), i * 10, i == 7 and 0 or math.random(-3, 3))
			local p = block(folder, Vector3.new(1.5, 1.5, (to - last).Magnitude + 0.8), Color3.fromHex("FFE066"))
			p.CFrame = CFrame.lookAt((last + to) / 2, to)
			last = to
		end
	end
	local at = target()
	sound(event.Sound, at)
	burst(event, at)
	if not event.Fall then task.wait(0.28) end
	folder:Destroy()
end)
