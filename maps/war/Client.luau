-- First person: the view, moving, the rifle in your hands and the buttons
local RS, Players, UIS, Run = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("UserInputService"), game:GetService("RunService")
local player = Players.LocalPlayer
local War = RS:WaitForChild("War")
local S, Rifle = require(War:WaitForChild("Settings")), require(War:WaitForChild("Rifle"))
local cam = workspace.CurrentCamera
local rad, sin, cos, exp = math.rad, math.sin, math.cos, math.exp
-- bullets go through barbed wire and ladders
local function pass() local t = workspace:FindFirstChild("Trench") return t and t:FindFirstChild("Pass") end
local function smooth(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function bell(x, a, b, c, d) return smooth((x - a) / (b - a)) - smooth((x - c) / (d - c)) end -- 0, up from a to b, down from c to d

local char, human, root
local function seat() return char and char:GetAttribute("Seat") end -- "Driver", "Front", "Bed" or nothing. The truck itself is in WarTruck
local stance, aiming, running, ammo = "Stand", false, false, S.Magazine
local busy, busyAt, marks = nil, 0, {}
local aimK, crouchK, stepT, walkK, dip, dipV, mud = 0, 0, 0, 0, 0, 0, false
local kick, kickV, back, backV, swayX, swayY = 0, 0, 0, 0, 0, 0
local shake, lastLook, tilt = 0, nil, 0
local camP, camPV, camY, camYV, camR, camRV, zoom = 0, 0, 0, 0, 0, 0, 0 -- recoil of the camera, in degrees
local scare, hurtK, hurtFrom, hurtAt, darkK, beat = 0, 0, nil, 0, 0, 0 -- danger
local breathe, breathing, ring = 0, nil, 0

local function play(name, where, quiet)
	local d = S.Sounds[name]
	if not d then return end
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.PlaybackSpeed = d[1], d[2] * (quiet or 1), d[3] * (0.96 + math.random() * 0.08)
	local holder
	if where then
		holder = Instance.new("Attachment") holder.WorldPosition = where holder.Parent = workspace.Terrain
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, name == "shot" and 45 or 14, 700
	end
	s.Parent = holder or cam
	s:Play()
	game:GetService("Debris"):AddItem(holder or s, 6)
end

-- the rifle and the arms in front of the camera
local view = Instance.new("Model") view.Name = "View"
local gun, gunParts = Rifle.make()
gun.Parent = view
for _, v in gunParts do v[1].Anchored = true end
local clip = gun.Clip
local function block(name, size, color, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Material, p.Anchored = name, size, color, material, true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Parent = view
	return p
end
local COAT, SKIN = Color3.fromRGB(84, 92, 78), Color3.fromRGB(234, 192, 134)
local arms = {}
for _, side in {"Right", "Left"} do
	arms[side] = {sleeve = block(side .. "Sleeve", Vector3.new(0.29, 0.29, 1.5), COAT, Enum.Material.Fabric), cuff = block(side .. "Cuff", Vector3.new(0.32, 0.32, 0.1), Color3.fromRGB(66, 73, 62), Enum.Material.Fabric), hand = block(side .. "Hand", Vector3.new(0.27, 0.27, 0.26), SKIN, Enum.Material.SmoothPlastic)}
end
local function setArm(a, shoulder, hand)
	local cf = CFrame.lookAt(hand, shoulder, cam.CFrame.UpVector)
	a.hand.CFrame = cf
	a.cuff.CFrame = cf * CFrame.new(0, 0, -0.15)
	a.sleeve.CFrame = cf * CFrame.new(0, 0, -0.9)
end
local flash = block("Flash", Vector3.new(0.35, 0.35, 0.5), Color3.fromRGB(255, 190, 90), Enum.Material.Neon)
flash.Transparency = 1
local light = Instance.new("PointLight") light.Color, light.Range, light.Brightness, light.Enabled = Color3.fromRGB(255, 190, 110), 18, 4, false light.Parent = flash
local function puff(parent, color, size, speed, life)
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(color)
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(1, size)})
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1)})
	e.Lifetime, e.Speed, e.SpreadAngle, e.Rate, e.Enabled = NumberRange.new(life * 0.6, life), NumberRange.new(speed * 0.4, speed), Vector2.new(25, 25), 0, false
	e.Rotation, e.RotSpeed, e.Drag, e.LightInfluence = NumberRange.new(0, 360), NumberRange.new(-40, 40), 3, 1
	e.EmissionDirection = Enum.NormalId.Front
	e.Parent = parent
	return e
end
local smoke = puff(flash, Color3.fromRGB(190, 190, 185), 1.6, 6, 1.1)

-- where a bullet lands
local function impact(hit)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = Vector3.new(0.16, 0.16, 0.03), Color3.fromRGB(22, 20, 18), Enum.Material.SmoothPlastic
	p.CFrame = CFrame.lookAt(hit.Position, hit.Position + hit.Normal)
	p.Parent = workspace.Terrain
	local who = hit.Instance:FindFirstAncestorOfClass("Model")
	if who and who:FindFirstChild("Torso") then -- a soldier: only some dust from the coat
		p.Transparency = 1
		puff(p, Color3.fromRGB(104, 98, 88), 1.3, 7, 0.5):Emit(7)
		play("thud", hit.Position)
		game:GetService("Debris"):AddItem(p, 2)
		return
	end
	local metal = hit.Material == Enum.Material.Metal
	puff(p, metal and Color3.fromRGB(220, 190, 130) or Color3.fromRGB(120, 104, 86), metal and 0.8 or 2.4, metal and 14 or 11, metal and 0.35 or 0.9):Emit(metal and 8 or 12)
	play(metal and "metal" or "dirt", hit.Position)
	game:GetService("Debris"):AddItem(p, 12)
end

-- the screen
task.spawn(function() for _ = 1, 20 do if pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false) end) then break end task.wait(0.5) end end)
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "WarHud", false, true
gui.DisplayOrder = 10
gui.Parent = player:WaitForChild("PlayerGui")
local function make(class, props, parent) local o = Instance.new(class) for k, v in props do o[k] = v end o.Parent = parent or gui return o end
local dot = make("Frame", {Size = UDim2.fromOffset(4, 4), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(225, 222, 210), BackgroundTransparency = 0.35, BorderSizePixel = 0})
make("UICorner", {CornerRadius = UDim.new(1, 0)}, dot)
make("UIStroke", {Color = Color3.fromRGB(15, 15, 15), Transparency = 0.3, Thickness = 1}, dot)
local mark = make("Frame", {Size = UDim2.fromOffset(26, 26), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false})
for _, r in {45, -45} do for _, o in {-1, 1} do
	local a = rad(r)
	make("Frame", {Size = UDim2.fromOffset(9, 2), Position = UDim2.new(0.5, cos(a) * 10 * o, 0.5, sin(a) * 10 * o), AnchorPoint = Vector2.new(0.5, 0.5), Rotation = r, BorderSizePixel = 0}, mark)
end end
local far = make("TextLabel", {Size = UDim2.fromOffset(200, 18), Position = UDim2.new(0.5, 0, 0.5, 34), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Font = Enum.Font.Oswald, TextSize = 16, TextColor3 = Color3.fromRGB(225, 222, 210), TextStrokeTransparency = 0.6, Text = ""})
local rounds = make("Frame", {Size = UDim2.fromOffset(100, 34), Position = UDim2.new(0.5, 0, 1, -14), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1})
local bullets = {}
for i = 1, S.Magazine do
	local b = make("Frame", {Size = UDim2.fromOffset(8, 28), Position = UDim2.fromOffset((i - 1) * 16 + 10, 2), BackgroundColor3 = Color3.fromRGB(198, 156, 84), BorderSizePixel = 0}, rounds)
	make("UICorner", {CornerRadius = UDim.new(0.5, 0)}, b)
	make("UIStroke", {Color = Color3.fromRGB(20, 18, 16), Thickness = 1.5}, b)
	bullets[i] = b
end
local function count() for i, b in bullets do b.BackgroundTransparency = i <= ammo and 0 or 0.85 end end
count()

-- danger on the screen: dark edges, and a mark on the side the shot came from
local edges = {}
for _, v in {{UDim2.fromScale(1, 0.38), UDim2.fromScale(0, 0), 90}, {UDim2.fromScale(1, 0.38), UDim2.fromScale(0, 0.62), 270}, {UDim2.fromScale(0.3, 1), UDim2.fromScale(0, 0), 0}, {UDim2.fromScale(0.3, 1), UDim2.fromScale(0.7, 0), 180}} do
	local f = make("Frame", {Size = v[1], Position = v[2], BackgroundColor3 = Color3.fromRGB(26, 4, 3), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0})
	make("UIGradient", {Rotation = v[3], Transparency = NumberSequence.new(0, 1)}, f)
	table.insert(edges, f)
end
local compass = make("Frame", {Size = UDim2.fromOffset(250, 250), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1})
local wedge = make("Frame", {Size = UDim2.fromOffset(74, 7), Position = UDim2.fromScale(0.5, 0), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = Color3.fromRGB(190, 40, 28), BackgroundTransparency = 1, BorderSizePixel = 0}, compass)
make("UICorner", {CornerRadius = UDim.new(1, 0)}, wedge)
local black = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, TextTransparency = 1, Font = Enum.Font.Oswald, TextSize = 30, TextColor3 = Color3.fromRGB(200, 190, 175), Text = "YOU WENT DOWN", ZIndex = 50})
local tired = 0
local muffle = Instance.new("EqualizerSoundEffect") muffle.Enabled, muffle.LowGain, muffle.Parent = false, 0, game:GetService("SoundService")
local blur = Instance.new("BlurEffect") blur.Size, blur.Parent = 0, game.Lighting
if S.Sounds.breath then breathing = Instance.new("Sound") breathing.SoundId, breathing.Volume, breathing.Looped, breathing.Parent = S.Sounds.breath[1], 0, true, cam breathing:Play() end
local function danger(dt)
	hurtK *= exp(-dt * 1.6)
	scare *= exp(-dt * 0.75)
	local health = char and human and human.Health / human.MaxHealth or 1
	darkK += ((1 - health) * 0.7 - darkK) * (1 - exp(-dt * 5))
	local t = 1 - math.clamp(darkK + hurtK * 0.3 + scare * 0.1, 0, 0.85)
	for _, f in edges do f.BackgroundTransparency = t end
	local left = hurtFrom and 1 - (os.clock() - hurtAt) / 1.8 or 0
	wedge.BackgroundTransparency = 1 - math.clamp(left, 0, 0.9)
	if left > 0 then
		local d = cam.CFrame:PointToObjectSpace(hurtFrom)
		compass.Rotation = math.deg(math.atan2(d.X, -d.Z))
	end
	-- a shot close to your head: everything sounds far away for a moment, and your ears ring
	ring *= exp(-dt * 0.9)
	muffle.Enabled = ring > 0.06
	muffle.HighGain, muffle.MidGain = -38 * math.min(ring, 1), -16 * math.min(ring, 1)
	blur.Size = (hurtK * 9 + ring * 4)
	-- breathing: after you ran, when you are scared or hurt
	if running and walkK > 1.2 then tired = math.min(1, tired + dt / 5) else tired = math.max(0, tired - dt / 7) end
	if breathing then
		local want = char and math.clamp(math.max(tired - 0.3, scare * 0.9, os.clock() < breathe and 0.6 or 0, (0.7 - health) * 1.3), 0, 1) or 0
		breathing.Volume += (want * S.Sounds.breath[2] - breathing.Volume) * (1 - exp(-dt * 2.5))
		breathing.PlaybackSpeed = S.Sounds.breath[3] * (1 + want * 0.15)
	end
	if health < 0.6 and os.clock() > beat then beat = os.clock() + 0.55 + health * 0.6 play("heart", nil, 1.3 - health) end
end

-- actions
local function tell(what, value) War.Act:FireServer(what, value) end
local function setAim(on) if on and seat() == "Driver" then return end if aiming ~= on then aiming = on if on then running = false end tell("aim", on) end end
local function canStand()
	if not root then return false end
	local p = RaycastParams.new() p.FilterDescendantsInstances = {char, view}
	return workspace:Raycast(root.Position, Vector3.new(0, 2.6 + (stance == "Prone" and 1.5 or stance == "Crouch" and 0.8 or 0), 0), p) == nil
end
local function setStance(new)
	if not human or new == stance or seat() and new ~= "Stand" then return end
	if new == "Stand" and not canStand() then return end
	stance = new
	if new ~= "Stand" then running = false end
	tell("stance", new)
end
local function begin(what) busy, busyAt, marks = what, os.clock(), {} end
local function reload()
	if busy or ammo >= S.Magazine or not char or seat() == "Driver" then return end
	setAim(false)
	running = false
	begin("reload")
	tell("reload")
end
local function look(x, y) cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.Angles(0, rad(x), 0) * cam.CFrame.Rotation * CFrame.Angles(rad(y), 0, 0) end
local function gunTurn() -- where the sights point, seen from the eye
	local t = os.clock()
	local calm = (stance == "Crouch" and S.CrouchSway or stance == "Prone" and S.ProneSway or 1) * (1 + walkK * 2.2 + scare * S.Scare)
	return CFrame.Angles(rad(S.Sway * calm * (sin(t * 1.15) * 0.8 + sin(t * 2.7) * 0.25)), rad(S.Sway * calm * (sin(t * 0.8 + 1) + sin(t * 2.1) * 0.2)), 0)
end
local function fire()
	if not (char and human and human.Health > 0) or busy or seat() == "Driver" then return end
	if ammo < 1 then play("empty") reload() return end
	running = false
	ammo -= 1
	count()
	local spread = rad(S.HipSpread + (S.AimSpread - S.HipSpread) * smooth(aimK)) * math.sqrt(math.random())
	local turn = math.random() * math.pi * 2
	local aim = cam.CFrame * CFrame.identity:Lerp(gunTurn(), smooth(aimK)) * CFrame.Angles(sin(turn) * spread, cos(turn) * spread, 0)
	local from, way = cam.CFrame.Position, aim.LookVector
	War.Shoot:FireServer(from, way)
	local p = RaycastParams.new() p.FilterDescendantsInstances = {char, view, pass(), seat() and workspace:FindFirstChild("Trucks")}
	local hit = workspace:Raycast(from, way * S.Range, p)
	if hit then task.delay((hit.Position - from).Magnitude / 2400, impact, hit) end
	play("shot")
	flash.Transparency, light.Enabled = 0.1, true
	flash.Size = Vector3.new(0.3, 0.3, 0.45) * (0.8 + math.random() * 0.5)
	smoke:Emit(7)
	task.delay(0.05, function() flash.Transparency, light.Enabled = 1, false end)
	local k = aimK > 0.5 and S.AimKick or S.Kick
	kickV += k * 16
	backV += 5.5
	shake = 1
	-- the camera snaps up and to a side, and settles again
	local c = aimK > 0.5 and S.CamAimKick or S.CamKick
	if stance == "Crouch" then c *= 0.85 elseif stance == "Prone" then c *= 0.65 end
	local side = math.random() < 0.65 and 1 or -1 -- more often to the right, where the bolt is
	camPV += c * 34
	camYV += c * side * (6 + math.random() * 7)
	camRV -= S.CamRoll * side * 34
	look(0, c * S.CamStay)
	zoom = 1
	begin("bolt")
end

-- buttons. onTap also lets Claude's playtest press them, only in Studio
local touches = {} -- fingers that turn the view: all of them, also the ones that started on a button
local function onPress(b, down, up)
	b.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if i.UserInputState ~= Enum.UserInputState.Begin then return end -- a finger that only slides over the button, from the move stick, doesn't press it
		if i.UserInputType == Enum.UserInputType.Touch then touches[i] = i.Position end
		down(i)
		local done
		done = i:GetPropertyChangedSignal("UserInputState"):Connect(function() if i.UserInputState == Enum.UserInputState.End then done:Disconnect() if up then up() end end end)
	end)
	if Run:IsStudio() then b:GetAttributeChangedSignal("ClaudeTap"):Connect(function() b:SetAttribute("ClaudeTapGot", b:GetAttribute("ClaudeTap")) down() end) end
end
local places = {}
-- size, x and y count in jump buttons, from the middle of the jump button. With left: x from the left side, and it stands above the part of the screen where you move (the lower two thirds)
local function button(text, size, x, y, left)
	local b = make("TextButton", {Name = text, Text = text, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(24, 24, 24), BackgroundTransparency = 0.5, AutoButtonColor = false, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(232, 228, 214), Visible = UIS.TouchEnabled})
	places[b] = {size, x, y, left}
	make("UICorner", {CornerRadius = UDim.new(1, 0)}, b)
	make("UIStroke", {Color = Color3.fromRGB(232, 228, 214), Transparency = 0.45, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
	return b
end
local function fireDown() fire() end
onPress(button("FIRE", 0.95, -1.15, -0.1), fireDown)
onPress(button("SHOOT", 0.68, 0.6, 0, true), fireDown)
local aimButton = button("AIM", 0.78, -0.02, -1.05)
onPress(aimButton, function() setAim(not aiming) end)
onPress(button("RELOAD", 0.62, -0.88, -0.98), reload)
local crouchButton = button("CROUCH", 0.62, -2.05, 0.2)
onPress(crouchButton, function() setStance(stance == "Crouch" and "Stand" or "Crouch") end)
local proneButton = button("PRONE", 0.62, -1.98, -0.52)
onPress(proneButton, function() setStance(stance == "Prone" and "Crouch" or "Prone") end)
local runButton = button("RUN", 0.66, -1.72, -1.24)
onPress(runButton, function() if seat() then return end if stance ~= "Stand" then setStance("Stand") end if stance == "Stand" then running = not running if running then setAim(false) end end end)
task.spawn(function() -- again and again, because the jump button moves when the screen turns
	while UIS.TouchEnabled do
		local touch = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touch and touch:FindFirstChild("JumpButton", true)
		local v, top = cam.ViewportSize, game:GetService("GuiService"):GetGuiInset().Y
		local d = jump and jump.AbsoluteSize.X > 10 and jump.AbsoluteSize.X or 90
		local m = jump and jump.AbsoluteSize.X > 10 and jump.AbsolutePosition + jump.AbsoluteSize / 2 + Vector2.new(0, top) or Vector2.new(v.X - 110, v.Y - 110)
		for b, p in places do
			b.Size = UDim2.fromOffset(d * p[1], d * p[1])
			b.TextSize = math.max(10, math.floor(d * p[1] * 0.24))
			b.Position = UDim2.fromOffset((p[4] and 0 or m.X) + p[2] * d, p[4] and math.min(m.Y - 1.75 * d, v.Y / 3 - d * p[1] / 2 - 8) or m.Y + p[3] * d)
		end
		task.wait(0.5)
	end
end)
-- turning. An invisible area takes the touches on the right, so Roblox's own (much faster) turning doesn't mix in
local lookSpeed = 1
if UIS.TouchEnabled then
	local under = Instance.new("ScreenGui")
	under.Name, under.ResetOnSpawn, under.IgnoreGuiInset, under.DisplayOrder = "WarLook", false, true, -10
	under.Parent = player.PlayerGui
	local area = make("Frame", {Name = "Area", Size = UDim2.fromScale(0.6, 1), Position = UDim2.fromScale(0.4, 0), BackgroundTransparency = 1, Active = true}, under)
	area.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then touches[i] = i.Position end end)
	local bar = make("Frame", {Size = UDim2.fromOffset(150, 34), Position = UDim2.new(1, -12, 0, 14), AnchorPoint = Vector2.new(1, 0), BackgroundColor3 = Color3.fromRGB(24, 24, 24), BackgroundTransparency = 0.5, BorderSizePixel = 0})
	make("UICorner", {CornerRadius = UDim.new(0, 8)}, bar)
	local word = make("TextLabel", {Size = UDim2.new(1, -72, 1, 0), Position = UDim2.fromOffset(36, 0), BackgroundTransparency = 1, Font = Enum.Font.Oswald, TextSize = 15, TextColor3 = Color3.fromRGB(232, 228, 214), Text = "LOOK 1.0"}, bar)
	for _, v in {{"-", 0, -0.1}, {"+", 1, 0.1}} do
		local b = make("TextButton", {Name = v[1], Text = v[1], Size = UDim2.new(0, 36, 1, 0), Position = UDim2.fromScale(v[2], 0), AnchorPoint = Vector2.new(v[2], 0), BackgroundTransparency = 1, Font = Enum.Font.Oswald, TextSize = 24, TextColor3 = Color3.fromRGB(232, 228, 214)}, bar)
		onPress(b, function() lookSpeed = math.clamp(lookSpeed + v[3], 0.3, 2.5) word.Text = string.format("LOOK %.1f", lookSpeed) end)
	end
end
UIS.InputChanged:Connect(function(i)
	local was = touches[i]
	if not was then return end
	if seat() == "Driver" then touches[i] = i.Position return end
	local d = i.Position - was
	touches[i] = i.Position
	local k = (S.Look + (S.AimLook - S.Look) * smooth(aimK)) * lookSpeed
	look(-d.X * k, -d.Y * k * 0.8)
end)
UIS.InputEnded:Connect(function(i, _)
	touches[i] = nil
	if i.UserInputType == Enum.UserInputType.MouseButton2 then setAim(false) end
	if i.KeyCode == Enum.KeyCode.LeftShift then running = false end
end)
UIS.InputBegan:Connect(function(i, used)
	if used then return end
	local k = i.KeyCode
	if i.UserInputType == Enum.UserInputType.MouseButton1 then fire()
	elseif i.UserInputType == Enum.UserInputType.MouseButton2 then setAim(true)
	elseif k == Enum.KeyCode.F then fire()
	elseif k == Enum.KeyCode.Q then setAim(not aiming)
	elseif k == Enum.KeyCode.R then reload()
	elseif k == Enum.KeyCode.C then setStance(stance == "Crouch" and "Stand" or "Crouch")
	elseif k == Enum.KeyCode.Z then setStance(stance == "Prone" and "Crouch" or "Prone")
	elseif k == Enum.KeyCode.LeftShift then setStance("Stand") if stance == "Stand" then running = true setAim(false) end end
end)
UIS.JumpRequest:Connect(function() if stance ~= "Stand" then setStance("Stand") end end)

War.Hit.OnClientEvent:Connect(function(kind, down, distance)
	local color = (kind == "head" or down) and Color3.fromRGB(214, 62, 44) or Color3.fromRGB(240, 236, 224)
	for _, f in mark:GetChildren() do f.BackgroundColor3 = color end
	mark.Visible = true
	far.Text = kind == "truck" and "RUN OVER" or (kind == "head" and "HEADSHOT  " or kind == "helmet" and "HELMET  " or down and "DOWN  " or "") .. distance .. " studs"
	play("hit")
	local id = os.clock()
	mark:SetAttribute("id", id)
	task.delay(0.22, function() if mark:GetAttribute("id") == id then mark.Visible = false end end)
	task.delay(1.4, function() if mark:GetAttribute("id") == id then far.Text = "" end end)
end)
War.Shown.OnClientEvent:Connect(function(who, from, to)
	play("shot", from)
	task.delay(0.5, function() local t = who and who:FindFirstChild("Torso") if t and not who:GetAttribute("Dead") then play("bolt", t.Position, 1.3) task.wait(0.4) play("boltClose", t.Position, 1.3) end end)
	-- the flash and smoke show where he is
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = Vector3.new(0.6, 0.6, 0.9), Color3.fromRGB(255, 190, 90), Enum.Material.Neon
	p.CFrame = CFrame.lookAt(from, to)
	local l = Instance.new("PointLight") l.Color, l.Range, l.Brightness, l.Parent = Color3.fromRGB(255, 190, 110), 22, 5, p
	p.Parent = workspace.Terrain
	puff(p, Color3.fromRGB(196, 196, 190), 3.4, 7, 1.8):Emit(12)
	task.delay(0.07, function() p.Transparency = 1 l.Enabled = false end)
	game:GetService("Debris"):AddItem(p, 3)
	local params = RaycastParams.new() params.FilterDescendantsInstances = {who, view, pass()}
	local hit = workspace:Raycast(from, (to - from) * 1.02, params)
	local far2 = (to - from).Magnitude
	if hit and not (char and hit.Instance:IsDescendantOf(char)) then task.delay(far2 / 2400, impact, hit) end
	-- a thin streak
	local streak = Instance.new("Part")
	streak.Anchored, streak.CanCollide, streak.CanQuery, streak.CanTouch, streak.CastShadow = true, false, false, false, false
	streak.Size, streak.Color, streak.Material, streak.Transparency = Vector3.new(0.05, 0.05, math.min(14, far2)), Color3.fromRGB(255, 226, 170), Enum.Material.Neon, 0.35
	streak.Parent = workspace.Terrain
	task.spawn(function()
		local t = 0
		while t < far2 do streak.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -math.min(t + streak.Size.Z / 2, far2)) t += 1300 * Run.RenderStepped:Wait() end
		streak:Destroy()
	end)
	-- it passed close to you
	local me, line = cam.CFrame.Position, to - from
	local k = math.clamp((me - from):Dot(line) / math.max(line:Dot(line), 0.01), 0, 1)
	local near = from + line * k
	local d = (near - me).Magnitude
	if char and d < 9 then
		if not (hit and hit.Instance:IsDescendantOf(char)) then play("crack", near) end
		scare = math.min(1, scare + 1 - d / 12)
		shake = math.max(shake, 1.9 - d / 7)
		if d < 5 then ring = math.max(ring, 1 - d / 7) play("ring", nil, 1 - d / 7) end
	end
end)
War.Hurt.OnClientEvent:Connect(function(from)
	hurtFrom, hurtAt, hurtK, scare = from, os.clock(), 1, 1
	shake = 3
	ring = 1
	play("ring")
	kickV += 24
	play("hurt")
end)

War.Noise.OnClientEvent:Connect(function(name, who)
	local torso = who and who:FindFirstChild("Torso")
	if not torso then return end
	play(name, torso.Position, name == "yell" and 1 or 1)
	if name == "yell" and char then
		local d = (torso.Position - cam.CFrame.Position).Magnitude
		scare = math.min(1, scare + math.clamp(1.3 - d / 80, 0.2, 1))
		breathe = os.clock() + 7
	end
end)

-- the storm: rain around you, lightning that shows everything for a moment, thunder and far guns
task.spawn(function()
	local function loop(name) local d = S.Sounds[name] if not d then return end local l = Instance.new("Sound") l.Name, l.SoundId, l.Volume, l.PlaybackSpeed, l.Looped, l.Parent = name, d[1], d[2], d[3], true, game:GetService("SoundService") l:Play() return l end
	local sound = loop("rain")
	local cloud = Instance.new("Part")
	cloud.Anchored, cloud.CanCollide, cloud.CanQuery, cloud.CanTouch, cloud.Transparency, cloud.Size, cloud.CastShadow = true, false, false, false, 1, Vector3.new(46, 1, 46), false
	local r = Instance.new("ParticleEmitter")
	r.Texture, r.Color, r.LightInfluence, r.LightEmission = "rbxasset://textures/particles/sparkles_main.dds", ColorSequence.new(Color3.fromRGB(176, 190, 205)), 0.4, 0.1
	r.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	r.EmissionDirection, r.Speed, r.Lifetime, r.Rate, r.SpreadAngle = Enum.NormalId.Bottom, NumberRange.new(62, 74), NumberRange.new(0.42, 0.5), S.Rain, Vector2.new(3, 3)
	r.Size, r.Squash = NumberSequence.new(0.34), NumberSequence.new(3)
	r.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 0.6)})
	r.Parent = cloud
	cloud.Parent = workspace.Terrain
	local under, look = RaycastParams.new(), 0
	local L = game.Lighting
	local amb, out, air = L.Ambient, L.OutdoorAmbient, L:FindFirstChildOfClass("Atmosphere")
	local thick = air and air.Density
	local flash, here = 0, 1
	local function light(k)
		flash = k
		L.Ambient, L.OutdoorAmbient = amb:Lerp(Color3.fromRGB(190, 205, 225), k), out:Lerp(Color3.fromRGB(215, 228, 245), k)
		if air then air.Density = thick * (1 - 0.3 * k) end
	end
	Run.RenderStepped:Connect(function()
		local p = cam.CFrame.Position
		-- under a roof it doesn't rain, you only hear it outside
		if os.clock() > look then
			look = os.clock() + 0.2
			under.FilterDescendantsInstances = {char or cam, view}
			local dry = workspace:Raycast(p, Vector3.new(0, 14, 0), under) ~= nil
			r.Rate = dry and 0 or S.Rain
			-- thick fog at the front line, clearer on the rest of the island
			if air and S.Map == "Trench" then
				local far = math.clamp((math.abs(p.Z) - 260) / 500, 0, 1)
				here += ((1 - far) - here) * 0.1
				thick = 0.36 + 0.22 * here
				L.ExposureCompensation = 0.3 + 0.45 * (1 - here) -- and a bit lighter
				air.Density, air.Haze = thick * (1 - 0.3 * flash), 2.6 + 3.4 * here
			end
			if sound then sound.Volume = S.Sounds.rain[2] * (dry and 0.45 or 1) end
		end
		cloud.CFrame = CFrame.new(p + cam.CFrame.LookVector * Vector3.new(12, 0, 12) + Vector3.new(0, 20, 0))
	end)
	task.spawn(function() while true do task.wait(math.random(9, 24)) play("guns", nil, 0.5 + math.random() * 0.5) end end)
	task.wait(6)
	while true do
		for _, k in {1, 0.25, 0.8, 0.45, 0.2, 0} do light(k) task.wait(0.05 + math.random() * 0.05) end
		task.wait(0.5 + math.random() * 1.8)
		play("thunder", nil, 0.7 + math.random() * 0.4)
		task.wait(math.random(12, 26))
	end
end)

local function setup(c)
	human, root = c:WaitForChild("Humanoid"), c:WaitForChild("HumanoidRootPart")
	char, stance, aiming, running, ammo, busy = c, "Stand", false, false, S.Magazine, nil
	human.UseJumpPower = true
	count()
	view.Parent = cam
	hurtFrom, hurtK, scare = nil, 0, 0
	game:GetService("TweenService"):Create(black, TweenInfo.new(0.6), {BackgroundTransparency = 1, TextTransparency = 1}):Play()
	human.StateChanged:Connect(function(_, new) if new == Enum.HumanoidStateType.Landed then dipV -= 6 play("step") end end)
	human.Died:Connect(function() view.Parent = nil char = nil setAim(false) game:GetService("TweenService"):Create(black, TweenInfo.new(1.1), {BackgroundTransparency = 0, TextTransparency = 0}):Play() end)
end
player.CharacterAdded:Connect(setup)
player.CharacterAdded:Connect(function(c) -- you came back at another town: look at it
	c:GetAttributeChangedSignal("Face"):Connect(function()
		task.wait(0.1)
		local cam, to = workspace.CurrentCamera, c:GetAttribute("Face")
		if to then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + to) end
	end)
end)
if player.Character then task.spawn(setup, player.Character) end

local LOW = {Stand = 0, Crouch = 1.15, Prone = 2}
local lastPitch, pitchAt = 0, 0
local sat, rideYaw = nil, nil
local function sitting(s) -- getting in or out of the truck
	sat = s
	rideYaw = nil
	if s then
		if stance ~= "Stand" then stance = "Stand" tell("stance", "Stand") end
		running, busy = false, nil
		setAim(false)
	end
	local drives = s == "Driver"
	view.Parent = char and not drives and cam or nil
	for b in places do b.Visible = UIS.TouchEnabled and not drives and not (s and (b == crouchButton or b == proneButton or b == runButton)) end
	dot.Visible, rounds.Visible = not drives, not drives
end
Run:BindToRenderStep("War", Enum.RenderPriority.Camera.Value + 1, function(dt)
	danger(math.min(dt, 0.1))
	if not (char and root and root.Parent) then return end
	dt = math.min(dt, 1 / 20)
	local now = os.clock()
	local s = seat()
	if s ~= sat then sitting(s) end
	if s == "Driver" then human.HipHeight, crouchK, lastLook = 0, 0, nil return end
	if s and human.SeatPart then -- you turn together with the truck
		local _, y = human.SeatPart.CFrame:ToOrientation()
		if rideYaw then look(math.deg((y - rideYaw + math.pi) % (2 * math.pi) - math.pi), 0) end
		rideYaw = y
	end
	-- moving
	local going = human.MoveDirection.Magnitude > 0.1
	if running and (not going or aiming) then if not UIS:IsKeyDown(Enum.KeyCode.LeftShift) then running = false end end
	local p = RaycastParams.new() p.FilterDescendantsInstances = {char, view}
	local floor = workspace:Raycast(root.Position, Vector3.new(0, -4.5, 0), p)
	mud = floor and floor.Instance:GetAttribute("Mud") == true
	local speed = stance == "Crouch" and S.Crouch or stance == "Prone" and S.Prone or aiming and S.Aim or (running and going) and S.Run or S.Walk
	human.WalkSpeed = speed * (mud and S.Mud or 1)
	human.JumpPower = stance == "Stand" and S.Jump * (mud and 0.7 or 1) or 0
	crouchK += (LOW[stance] - crouchK) * (1 - exp(-dt * 9))
	human.HipHeight = -crouchK
	human.CameraOffset = Vector3.new(0, stance == "Prone" and 0.1 or 0, -0.35)
	local v = root.AssemblyLinearVelocity
	local real = s and 0 or Vector3.new(v.X, 0, v.Z).Magnitude
	local ground = human.FloorMaterial ~= Enum.Material.Air
	walkK += ((ground and math.clamp(real / S.Walk, 0, 1.5) or 0) - walkK) * (1 - exp(-dt * 9))
	local before = math.floor(stepT / math.pi)
	stepT += real * dt * (mud and 0.72 or 0.55) * (ground and 1 or 0)
	if math.floor(stepT / math.pi) ~= before and real > 2 then play(mud and "mudStep" or "step", nil, math.clamp(real / S.Run, 0.3, 1)) if mud then dipV -= 1.6 end end
	-- springs
	local look2 = cam.CFrame.LookVector
	if lastLook then
		local d = cam.CFrame:VectorToObjectSpace(lastLook)
		swayX += (math.clamp(d.X * 1.6, -0.14, 0.14) - swayX) * (1 - exp(-dt * 12))
		swayY += (math.clamp(d.Y * 1.6, -0.12, 0.12) - swayY) * (1 - exp(-dt * 12))
	end
	kickV += (-kick * 190 - kickV * 19) * dt kick += kickV * dt
	backV += (-back * 230 - backV * 22) * dt back += backV * dt
	dipV += (-dip * 120 - dipV * 15) * dt dip += dipV * dt
	shake *= exp(-dt * 11)
	zoom *= exp(-dt * 12)
	local p0, y0 = camP, camY
	for _ = 1, 3 do -- small steps, so it feels the same at 30 and 60 fps
		local h = dt / 3
		camPV += (-camP * 130 - camPV * 17) * h camP += camPV * h
		camYV += (-camY * 130 - camYV * 15) * h camY += camYV * h
		camRV += (-camR * 190 - camRV * 15) * h camR += camRV * h
	end
	look(y0 - camY, camP - p0)
	if math.abs(camR) > 0.01 then cam.CFrame *= CFrame.Angles(0, 0, rad(camR)) end
	aimK = math.clamp(aimK + (aiming and dt or -dt) / S.AimTime, 0, 1)
	local a = smooth(aimK)
	cam.FieldOfView = S.FieldOfView + (S.AimFieldOfView - S.FieldOfView) * a + (running and going and 4 or 0) * (1 - a) + zoom * 5
	-- the dot is where the bullet goes, also when the rifle sways
	local spot = cam:WorldToViewportPoint(cam.CFrame.Position + (cam.CFrame * CFrame.identity:Lerp(gunTurn(), a)).LookVector * 200)
	dot.Position = UDim2.fromOffset(spot.X, spot.Y)
	dot.BackgroundTransparency = 0.35 * (1 - a)
	-- the bolt and reloading. hand: how much the right hand is on the bolt
	local open, slide, hand, low, roll, showClip, clipDown = 0, 0, 0, 0, 0, false, 0
	local function once(name, at, u) if u >= at and not marks[name] then marks[name] = true play(name) end end
	if busy == "bolt" then
		local u = (now - busyAt - 0.18) / (S.BoltTime - 0.18)
		open, slide, hand = bell(u, 0.08, 0.26, 0.74, 0.9), bell(u, 0.24, 0.44, 0.52, 0.76), bell(u, -0.1, 0.1, 0.9, 1.05)
		low, roll = bell(u, 0, 0.25, 0.75, 1) * (0.1 + 0.16 * a), bell(u, 0, 0.25, 0.75, 1) * 12
		once("bolt", 0.14, u) once("boltClose", 0.7, u)
		if u >= 1 then busy = nil if ammo < 1 then reload() end end
	elseif busy == "reload" then
		local u = (now - busyAt) / S.ReloadTime
		open, slide = bell(u, 0.1, 0.17, 0.86, 0.93), bell(u, 0.16, 0.25, 0.78, 0.87)
		hand = bell(u, 0.02, 0.09, 0.24, 0.32) + bell(u, 0.7, 0.77, 0.94, 1)
		low, roll = bell(u, 0, 0.1, 0.9, 1) * 0.16, bell(u, 0, 0.1, 0.9, 1) * 20
		showClip, clipDown = u > 0.34 and u < 0.68, smooth((u - 0.52) / 0.12)
		once("bolt", 0.14, u) once("clip", 0.56, u) once("boltClose", 0.82, u)
		if u >= 0.66 and ammo < S.Magazine then ammo = S.Magazine count() end
		if u >= 1 then busy = nil end
	end
	-- where the rifle is
	local bob = walkK * (1 - a * 0.85)
	local runK = (running and going) and 1 or 0
	tilt += (runK - tilt) * (1 - exp(-dt * 9))
	local hip = CFrame.new(0.5, -0.42, -1.45) * CFrame.Angles(rad(1), rad(4), rad(-3))
	local sights = CFrame.new(0, 0, -1.4)
	local eye = cam.CFrame * CFrame.Angles(rad((math.random() - 0.5) * shake * 0.9), rad((math.random() - 0.5) * shake * 0.9), 0)
	if shake > 0.05 then cam.CFrame = eye end
	local pose = eye * CFrame.identity:Lerp(gunTurn(), a) * hip:Lerp(sights, a)
		* CFrame.new(sin(stepT) * 0.05 * bob + swayX * (1 - a * 0.8), -math.abs(cos(stepT)) * 0.05 * bob + sin(now * 1.6) * 0.008 * (1 - a) + dip * 0.12 + swayY * (1 - a * 0.8) - low, back * 0.9 - (busy == "bolt" and low * 2.2 or 0))
		* CFrame.Angles(rad(kick * 0.9 - low * 60) - rad(14) * tilt, rad(38) * tilt + swayX * 0.4 * (1 - a), rad(roll) + sin(stepT) * 0.03 * bob + rad(14) * tilt)
		* CFrame.new(0, -0.1 * tilt, 0.1 * tilt)
	local boltMove = CFrame.new(0, -0.11, slide * 0.34) * CFrame.Angles(0, 0, rad(48) * open) * CFrame.new(0, 0.11, 0)
	for _, g in gunParts do g[1].CFrame = pose * (g[3] and boltMove or CFrame.identity) * g[2] end
	clip.Transparency = showClip and 0 or 1
	clip.CFrame = pose * CFrame.new(0, 0.12 - clipDown * 0.3, -0.12)
	flash.CFrame = pose * CFrame.new(0, -0.13, -3.05)
	-- the arms
	local grip = pose * Vector3.new(0.03, -0.37, 0.42)
	local knob = pose * boltMove * Vector3.new(0.27, -0.2, 0.3)
	local right = grip:Lerp(knob, math.clamp(hand, 0, 1))
	if busy == "reload" then
		local u = (now - busyAt) / S.ReloadTime
		right = right:Lerp(pose * Vector3.new(0.35, -1.1, 0.5), bell(u, 0.24, 0.32, 0.34, 0.44)):Lerp(pose * Vector3.new(0.04, 0.24 - clipDown * 0.16, -0.05), bell(u, 0.36, 0.46, 0.66, 0.74))
	end
	setArm(arms.Right, cam.CFrame * Vector3.new(0.78, -1.15, 0.55), right)
	setArm(arms.Left, cam.CFrame * Vector3.new(-0.75, -1.2, -0.25), pose * Vector3.new(-0.02, -0.4, -1.05))
	lastLook = look2
	aimButton.BackgroundTransparency = aiming and 0.15 or 0.5
	runButton.BackgroundTransparency = running and 0.15 or 0.5
	crouchButton.BackgroundTransparency = stance == "Crouch" and 0.15 or 0.5
	proneButton.BackgroundTransparency = stance == "Prone" and 0.15 or 0.5
	local pitch = math.asin(math.clamp(look2.Y, -1, 1))
	if now - pitchAt > 0.15 and math.abs(pitch - lastPitch) > 0.03 then pitchAt, lastPitch = now, pitch tell("pitch", pitch) end
end)
-- you can see your own coat and legs when you look down
Run:BindToRenderStep("WarBody", Enum.RenderPriority.Last.Value, function()
	if not char then return end
	local show = stance ~= "Prone" and cam.CFrame.LookVector.Y < -0.5 -- only when you look down
	local all = seat() == "Driver" -- the camera is behind the truck
	for _, d in char:GetDescendants() do
		if d:IsA("BasePart") then
			local below = d.Name == "Torso" or d.Name == "Left Leg" or d.Name == "Right Leg" or d:GetAttribute("Below")
			d.LocalTransparencyModifier = (all or below and show) and 0 or 1
		end
	end
end)
