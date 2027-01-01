-- The truck on your screen: getting in, steering, the camera behind it, wheels that turn, engine sound and dust
local RS, Players, Run, UIS = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local player = Players.LocalPlayer
local War = RS:WaitForChild("War")
local S, Drive = require(War:WaitForChild("Settings")), require(War:WaitForChild("Drive"))
local event = War:WaitForChild("Truck")
local folder = workspace:WaitForChild("Trucks")
local cam = workspace.CurrentCamera
local exp, rad = math.exp, math.rad
local function ready(t) return t:FindFirstChild("Body") and t.Body:FindFirstChild("Push4") and t:FindFirstChild("Seat6") end
local function taken(t, i) local s = t:FindFirstChild("Seat" .. i) local h = s and s.Occupant return h ~= nil and h.Health > 0 end
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function me() local c = player.Character local h = c and c:FindFirstChildOfClass("Humanoid") return c, h, c and c:FindFirstChild("HumanoidRootPart") end

-- buttons
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Parent = "WarTruck", false, true, 12, player:WaitForChild("PlayerGui")
local function make(class, props, parent) local o = Instance.new(class) for k, v in props do o[k] = v end o.Parent = parent or gui return o end
local PAPER = Color3.fromRGB(232, 228, 214)
local function press(b, down, up)
	b.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		down()
		if up then local done done = i:GetPropertyChangedSignal("UserInputState"):Connect(function() if i.UserInputState == Enum.UserInputState.End then done:Disconnect() up() end end) end
	end)
	if Run:IsStudio() then b:GetAttributeChangedSignal("ClaudeTap"):Connect(function() b:SetAttribute("ClaudeTapGot", b:GetAttribute("ClaudeTap")) down() if up then task.delay(0.6, up) end end) end
end
local function round(text, name) -- like the other buttons
	local b = make("TextButton", {Name = name or text, Text = text, AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(24, 24, 24), BackgroundTransparency = 0.5, AutoButtonColor = false, Font = Enum.Font.Oswald, TextColor3 = PAPER, Visible = false})
	make("UICorner", {CornerRadius = UDim.new(1, 0)}, b)
	make("UIStroke", {Color = PAPER, Transparency = 0.45, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, b)
	return b
end
local enter = make("TextButton", {Name = "ENTER", Text = "DRIVE", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.68), Size = UDim2.fromOffset(150, 46), BackgroundColor3 = Color3.fromRGB(24, 24, 24), BackgroundTransparency = 0.35, AutoButtonColor = false, Font = Enum.Font.Oswald, TextSize = 22, TextColor3 = PAPER, Visible = false})
make("UICorner", {CornerRadius = UDim.new(0, 10)}, enter)
make("UIStroke", {Color = PAPER, Transparency = 0.3, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, enter)
local brakeB, horn, exit, out, wheel = round("BRAKE"), round("HORN"), round("EXIT"), round("EXIT", "GETOUT"), round("DRIVE", "WHEEL")
local places = {[brakeB] = {1.2, 0, 0}, [horn] = {0.72, -1.2, 0.25}, [exit] = {0.72, 0, -1.2}, [out] = {0.62, -2.05, 0.2}, [wheel] = {0.62, -1.98, -0.52}}
local meter = make("TextLabel", {Size = UDim2.fromOffset(140, 30), Position = UDim2.new(0.5, 0, 1, -16), AnchorPoint = Vector2.new(0.5, 1), BackgroundTransparency = 1, Font = Enum.Font.Oswald, TextSize = 24, TextColor3 = PAPER, TextStrokeTransparency = 0.6, Visible = false})
task.spawn(function()
	while true do
		local touch = player.PlayerGui:FindFirstChild("TouchGui")
		local jump = touch and touch:FindFirstChild("JumpButton", true)
		local v, top = cam.ViewportSize, game:GetService("GuiService"):GetGuiInset().Y
		local d = jump and jump.AbsoluteSize.X > 10 and jump.AbsoluteSize.X or 90
		local m = jump and jump.AbsoluteSize.X > 10 and jump.AbsolutePosition + jump.AbsoluteSize / 2 + Vector2.new(0, top) or Vector2.new(v.X - 110, v.Y - 110)
		for b, p in places do
			b.Size, b.TextSize, b.Position = UDim2.fromOffset(d * p[1], d * p[1]), math.max(10, math.floor(d * p[1] * 0.24)), UDim2.fromOffset(m.X + p[2] * d, m.Y + p[3] * d)
		end
		task.wait(0.5)
	end
end)

-- who sits where
local mine, kind = nil, nil -- the truck you are in, and your seat
local braking, near = false, nil
press(enter, function() if near then event:FireServer("in", near) end end)
local function getOut() event:FireServer("out") end
press(exit, getOut)
press(out, getOut)
press(wheel, function() if mine then event:FireServer("in", mine) end end)
press(brakeB, function() braking = true end, function() braking = false end)
local function toot(t)
	local d = S.Sounds.horn
	if not (d and t:FindFirstChild("Body")) then return end
	local s = make("Sound", {SoundId = d[1], Volume = d[2], PlaybackSpeed = d[3], RollOffMinDistance = 40, RollOffMaxDistance = 600}, t.Body)
	s:Play()
	task.delay(4, function() s:Destroy() end)
end
press(horn, function() if mine then toot(mine) event:FireServer("horn") end end)
event.OnClientEvent:Connect(function(what, t) if what == "horn" and t then toot(t) end end)
UIS.InputBegan:Connect(function(i, used)
	if used then return end
	if i.KeyCode == Enum.KeyCode.E then if mine then getOut() elseif near then event:FireServer("in", near) end
	elseif i.KeyCode == Enum.KeyCode.Space and kind == "Driver" then braking = true
	elseif i.KeyCode == Enum.KeyCode.H and kind == "Driver" then toot(mine) event:FireServer("horn") end
end)
UIS.InputEnded:Connect(function(i) if i.KeyCode == Enum.KeyCode.Space then braking = false end end)

-- your thumb: the raw stick, not turned by the camera
local controls
task.spawn(function()
	local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)
	if module then pcall(function() controls = require(module):GetControls() end) end
end)
local function stick()
	local v = workspace:GetAttribute("TestStick")
	if v then return v.X, v.Y end
	if controls then local ok, m = pcall(function() return controls:GetMoveVector() end) if ok and m then return m.X, -m.Z end end
	-- without Roblox's own control script: the walking direction, seen from the camera
	local _, h = me()
	if not h then return 0, 0 end
	local l = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
	l = l.Magnitude > 0.01 and l.Unit or -Vector3.zAxis
	return h.MoveDirection:Dot(l:Cross(Vector3.yAxis)), h.MoveDirection:Dot(l)
end

-- the camera: behind the truck. Slide on the right side to look around, and it comes back by itself
local yaw, turnX, turnY, slid, touches = 0, 0, 0, 0, {}
task.spawn(function()
	local look = player.PlayerGui:WaitForChild("WarLook", 20)
	local area = look and look:WaitForChild("Area", 5)
	if area then area.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch then touches[i] = i.Position end end) end
end)
UIS.InputChanged:Connect(function(i)
	if kind ~= "Driver" then return end
	local d
	if touches[i] then d = i.Position - touches[i] touches[i] = i.Position elseif i.UserInputType == Enum.UserInputType.MouseMovement and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then d = i.Delta end
	if not d then return end
	turnX -= rad(d.X * 0.4)
	turnY = math.clamp(turnY - rad(d.Y * 0.3), rad(-22), rad(45))
	slid = os.clock()
end)
UIS.InputEnded:Connect(function(i) touches[i] = nil end)

local steer, gas, state, sent, sentAt, speed = 0, 0, {}, 0, 0, 0
local function begin(t, k)
	mine, kind = t, k
	local _, h = me()
	if h then h:SetStateEnabled(Enum.HumanoidStateType.Jumping, false) end
	if k == "Driver" then
		state, steer, gas, braking = {}, 0, 0, false
		local _, y = Drive.origin(t):ToOrientation()
		yaw, turnX, turnY = y, 0, 0
		cam.CameraType = Enum.CameraType.Scriptable
	end
end
local function finish()
	if kind == "Driver" then
		if mine and ready(mine) then Drive.stop(mine) end
		cam.CameraType = Enum.CameraType.Custom
		local _, h = me()
		if h then cam.CameraSubject = h end
		cam.CFrame = CFrame.new(cam.CFrame.Position) * CFrame.Angles(0, yaw, 0)
	end
	local _, h = me()
	if h then h:SetStateEnabled(Enum.HumanoidStateType.Jumping, true) end
	mine, kind = nil, nil
end
Run.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	if kind ~= "Driver" or not (mine and ready(mine)) then return end
	local x, y = stick()
	local hard = math.sqrt(x * x + y * y)
	-- pushing the stick halfway to the side still gives full gas
	local wantGas = math.abs(y) < 0.18 and 0 or math.sign(y) * math.clamp((math.abs(y) - 0.18) / 0.45, 0, 1)
	local wantSteer = math.abs(x) < 0.12 and 0 or math.sign(x) * math.clamp((math.abs(x) - 0.12) / 0.75, 0, 1) ^ 1.35
	if hard < 0.1 then wantGas, wantSteer = 0, 0 end
	gas += (wantGas - gas) * (1 - exp(-dt * 7))
	steer += math.clamp(wantSteer - steer, -dt * 3.6, dt * 3.6)
	if not mine.Body.Anchored then speed = Drive.step(mine, dt, gas, steer, braking, state) end
	mine:SetAttribute("Steer", steer)
	if math.abs(steer - sent) > 0.06 and os.clock() - sentAt > 0.12 then sent, sentAt = steer, os.clock() event:FireServer("steer", steer) end
end)

Run:BindToRenderStep("WarTruck", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local c, h, root = me()
	local k = c and h and h.Health > 0 and c:GetAttribute("Seat") or nil
	local seat = h and h.SeatPart
	local t = k and seat and seat.Parent
	if t and t.Parent ~= folder then t = nil end
	if not t then k = nil end
	if k ~= kind or t ~= mine then
		if mine then finish() end
		if k and ready(t) then begin(t, k) end
	end
	local driver = kind == "Driver"
	brakeB.Visible, horn.Visible, exit.Visible = driver and UIS.TouchEnabled, driver and UIS.TouchEnabled, driver and UIS.TouchEnabled
	brakeB.BackgroundTransparency = braking and 0.15 or 0.5
	meter.Visible = driver
	out.Visible = mine ~= nil and not driver
	wheel.Visible = mine ~= nil and not driver and not taken(mine, 1)
	-- the closest truck you can get into
	near = nil
	if root and not mine and h.Health > 0 then
		for _, q in folder:GetChildren() do
			if ready(q) then
				local p = Drive.origin(q):PointToObjectSpace(root.Position)
				if math.abs(p.X) < 10 and math.abs(p.Z) < 15 and math.abs(p.Y) < 9 then
					local free = false
					for i = 1, 6 do if not taken(q, i) then free = true end end
					if free then near = q end
				end
			end
		end
	end
	enter.Visible = near ~= nil
	if near then enter.Text = taken(near, 1) and "GET IN" or "DRIVE" end
	if not driver then return end
	local o = Drive.origin(mine)
	meter.Text = math.floor(math.abs(speed) + 0.5) .. " km/h"
	local _, y = o:ToOrientation()
	yaw += wrap(y - yaw) * (1 - exp(-dt * (2.2 + math.clamp(math.abs(speed) / 20, 0, 1) * 2.4)))
	if os.clock() - slid > 1.3 and next(touches) == nil then
		turnX = wrap(turnX) * exp(-dt * 2.6)
		turnY *= exp(-dt * 2.6)
	end
	local fast = math.clamp(speed / S.Truck.Speed, 0, 1)
	local aim = o.Position + Vector3.new(0, 8, 0)
	local turn = CFrame.Angles(0, yaw + turnX, 0) * CFrame.Angles(rad(-13) + turnY, 0, 0)
	local back = turn.LookVector * -(25 + 5 * fast)
	local p = Drive.rays(mine)
	local hit = workspace:Raycast(aim, back * 1.05, p)
	local far = hit and math.max(9, hit.Distance - 1.5) or back.Magnitude
	state.far = state.far and (far < state.far and far or state.far + (far - state.far) * (1 - exp(-dt * 4))) or far
	cam.CFrame = CFrame.new(aim + back.Unit * state.far) * turn.Rotation * CFrame.new(0, 1.2, 0)
	cam.FieldOfView = 68 + 9 * fast
end)

-- every truck: wheels, sound, dust
local looks = {}
local function add(t)
	local b = t.Body
	local function sound(name)
		local d = S.Sounds[name]
		return d and make("Sound", {Name = name, SoundId = d[1], Volume = 0, PlaybackSpeed = d[3], Looped = true, RollOffMode = Enum.RollOffMode.InverseTapered, RollOffMinDistance = 25, RollOffMaxDistance = 420}, b)
	end
	local e = {spin = 0, steer = 0, drop = {0, 0, 0, 0}, idle = sound("idle"), rev = sound("engine"), dust = {}, last = b.Position, v = 0}
	for i = 3, 4 do
		local a = make("Attachment", {Position = Drive.Body:Inverse() * (Drive.Wheels[i] - Vector3.new(0, 1.4, -1))}, b)
		e.dust[i - 2] = make("ParticleEmitter", {Texture = "rbxasset://textures/particles/smoke_main.dds", Rate = 0, Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(3, 8), SpreadAngle = Vector2.new(35, 35), Drag = 2, LightInfluence = 1,
			Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 3.6)}), Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1)}), Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(Color3.fromRGB(128, 116, 98))}, a)
	end
	looks[t] = e
	return e
end
Run.PreSimulation:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for _, t in folder:GetChildren() do
		if not ready(t) then continue end
		local e = looks[t] or add(t)
		local o = Drive.origin(t)
		if (o.Position - cam.CFrame.Position).Magnitude > 420 then continue end
		local b = t.Body
		local v = b.Anchored and 0 or b.AssemblyLinearVelocity:Dot(o.LookVector)
		e.v += (v - e.v) * (1 - exp(-dt * 8))
		e.spin = (e.spin + e.v * dt / Drive.Radius) % (2 * math.pi)
		e.steer += ((t:GetAttribute("Steer") or 0) - e.steer) * (1 - exp(-dt * 12))
		if not e.rays or os.clock() - e.raysAt > 2 then e.rays, e.raysAt = Drive.rays(t), os.clock() end
		for i, w in Drive.Wheels do
			local hit = workspace:Raycast(o * Vector3.new(w.X, 3.6, w.Z), -o.UpVector * 4.6, e.rays)
			local want = math.clamp(hit and 3.6 - hit.Distance or -0.8, -0.8, 0.9)
			e.drop[i] += (want - e.drop[i]) * (1 - exp(-dt * 20))
			local motor = t["Wheel" .. i]:FindFirstChild("Axle")
			if motor then motor.Transform = CFrame.new(0, e.drop[i], 0) * CFrame.Angles(0, i <= 2 and -e.steer * 0.5 or 0, 0) * CFrame.Angles(-e.spin, 0, 0) end
			if i >= 3 then
				local d = e.dust[i - 2]
				d.Rate = hit and math.abs(e.v) > 12 and math.abs(e.v) * 0.35 or 0
				if hit and hit.Material ~= e.ground then
					e.ground = hit.Material
					local ok, col = pcall(function() return workspace.Terrain:GetMaterialColor(hit.Material) end)
					for _, q in e.dust do q.Color = ColorSequence.new(ok and col:Lerp(Color3.fromRGB(150, 140, 125), 0.5) or Color3.fromRGB(128, 120, 108)) end
				end
			end
		end
		local sw = t:FindFirstChild("SteerWheel")
		local motor = sw and sw:FindFirstChild("Axle")
		if motor then motor.Transform = CFrame.Angles(0, -e.steer * 2, 0) end
		-- the engine: louder and higher when it goes faster
		local on, fast = t:GetAttribute("On") == true, math.clamp(math.abs(e.v) / S.Truck.Speed, 0, 1)
		for name, s in {idle = e.idle, engine = e.rev} do
			local d = S.Sounds[name]
			local vol = on and d[2] * (name == "idle" and 1 - fast * 0.8 or math.clamp(fast * 2.2, 0, 1)) or 0
			s.Volume += (vol - s.Volume) * (1 - exp(-dt * 5))
			s.PlaybackSpeed = d[3] * (name == "idle" and 1 + fast * 0.5 or 0.75 + fast * 0.6)
			if on and not s.IsPlaying then s:Play() elseif not on and s.IsPlaying and s.Volume < 0.02 then s:Stop() end
		end
	end
end)
