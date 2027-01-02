-- Running on your treadmill: you run on the spot when you let go of the stick, the belt moves, and a panel shows your speed and the next treadmill
local Players, RS, Run = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local player = Players.LocalPlayer
local T = require(RS:WaitForChild("Modules"):WaitForChild("Treadmills"))
local remote = RS:WaitForChild("TrapEvent")
local folder = workspace:WaitForChild("TrapMap"):WaitForChild("Treadmills", 60)
if not folder then return end
local FONT = Font.new("rbxasset://fonts/families/FredokaOne.json")
local DARK, WHITE = Color3.fromRGB(20, 25, 40), Color3.new(1, 1, 1)
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local gui = make("ScreenGui", {Name = "TreadmillGui", ResetOnSpawn = false, DisplayOrder = 2, Enabled = false}, player:WaitForChild("PlayerGui"))
local panel = make("Frame", {AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.9, 0), Size = UDim2.fromOffset(430, 122), BackgroundColor3 = WHITE, BorderSizePixel = 0}, gui)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, panel)
make("UIStroke", {Thickness = 4, Color = DARK}, panel)
make("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(50, 68, 92), Color3.fromRGB(30, 42, 60))}, panel)
local scale = make("UIScale", {}, panel)
for x = 8, 400, 22 do for y = 8, 100, 22 do make("UICorner", {CornerRadius = UDim.new(0, 3)}, make("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(x, y), BackgroundColor3 = WHITE, BackgroundTransparency = 0.95, BorderSizePixel = 0}, panel)) end end
make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://88613768130850", Size = UDim2.fromOffset(92, 92), Position = UDim2.fromOffset(8, 14), ZIndex = 3}, panel)
local function text(parent, size, pos, color)
	local t = make("TextLabel", {BackgroundTransparency = 1, Size = size, Position = pos, Text = "", FontFace = FONT, TextScaled = true, TextColor3 = color or WHITE, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4}, parent)
	make("UIStroke", {Thickness = 2.5, Color = DARK}, t)
	return t
end
local title = text(panel, UDim2.fromOffset(310, 28), UDim2.fromOffset(106, 8))
local bar = make("Frame", {Size = UDim2.fromOffset(310, 24), Position = UDim2.fromOffset(106, 40), BackgroundColor3 = Color3.fromRGB(18, 22, 34), BorderSizePixel = 0, ZIndex = 3}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, bar)
local fill = make("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, bar)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, fill)
make("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(130, 245, 255), Color3.fromRGB(30, 150, 240))}, fill)
local speed = text(bar, UDim2.new(1, -12, 0.84, 0), UDim2.fromScale(0.02, 0.08))
local buy = make("TextButton", {Text = "", Size = UDim2.fromOffset(310, 40), Position = UDim2.fromOffset(106, 72), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, buy)
make("UIStroke", {Thickness = 3, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, buy)
local shade = make("UIGradient", {Rotation = 90}, buy)
local price = text(buy, UDim2.new(1, -16, 0.7, 0), UDim2.new(0, 8, 0.15, 0))
price.TextXAlignment = Enum.TextXAlignment.Center
buy.Activated:Connect(function() remote:FireServer("treadmill") end)
local off = make("TextButton", {Text = "", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(180, 50), Position = UDim2.new(0.5, 0, 0, -12), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, off)
make("UIStroke", {Thickness = 4, Color = DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, off)
make("UIGradient", {Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 130, 110), Color3.fromRGB(214, 40, 40))}, off)
local offText = text(off, UDim2.fromScale(0.9, 0.7), UDim2.fromScale(0.05, 0.15))
offText.Text, offText.TextXAlignment = "GET OFF", Enum.TextXAlignment.Center
local mine
local function getOff()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (mine and root and T.On(root.Position, mine:GetPivot().Position)) then return end
	local spot = mine:GetPivot().Position
	local at = Vector3.new(spot.X, root.Position.Y, spot.Z + 9)
	root.CFrame = CFrame.lookAt(at, at + Vector3.new(0, 0, 1)) -- behind the treadmill, looking into the lobby
end
off.Activated:Connect(getOff)
game:GetService("UserInputService").JumpRequest:Connect(getOff) -- jumping gets you off too
local function commas(n)
	local s, k = tostring(n), nil
	repeat s, k = s:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
	return s
end
local YES, NO = ColorSequence.new(Color3.fromRGB(190, 255, 50), Color3.fromRGB(40, 190, 20)), ColorSequence.new(Color3.fromRGB(170, 176, 190), Color3.fromRGB(110, 116, 130))

-- the run animation of your own character
local track, trackOf
local function runTrack(char, human)
	if trackOf == char then return track end
	local animator = human:FindFirstChildOfClass("Animator")
	if not animator then return end
	trackOf, track = char, nil
	local script = char:FindFirstChild("Animate")
	local a = script and script:FindFirstChild("run") and script.run:FindFirstChildOfClass("Animation")
	if not a then a = make("Animation", {AnimationId = human.RigType == Enum.HumanoidRigType.R6 and "rbxassetid://180426354" or "rbxassetid://507767714"}) end
	local ok, t = pcall(function() return animator:LoadAnimation(a) end)
	if ok then track = t track.Priority, track.Looped = Enum.AnimationPriority.Action, true end
	return track
end

local belts = {} -- per treadmill: the stripes that run over its belt
local LONG, GAP = 9.4, 1.34
local since = 0 -- how long you have been on it
Run.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	scale.Scale = math.clamp(math.min(cam.ViewportSize.X / 1100, cam.ViewportSize.Y / 620), 0.55, 1.3)
	local char = player.Character
	local human, root = char and char:FindFirstChildOfClass("Humanoid"), char and char:FindFirstChild("HumanoidRootPart")
	mine = nil
	for _, m in folder:GetChildren() do
		if m:GetAttribute("Owner") == player.UserId then mine = m end
		local b = belts[m]
		if not b and m:FindFirstChild("Screen") then
			b = {at = 0, v = 0, parts = {}}
			belts[m] = b
			for i = 1, 7 do b.parts[i] = make("Part", {Name = "Stripe", Size = Vector3.new(4.5, 0.06, 0.34), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.SmoothPlastic, Color = m:GetAttribute("Stripe") or Color3.fromRGB(70, 74, 90)}, m) end
			b.fresh = true
			m.Destroying:Connect(function() belts[m] = nil end)
		end
		if b then
			b.v += ((m:GetAttribute("Running") and 15 or 0) - b.v) * math.min(1, dt * 4)
			if b.v > 0.05 or b.fresh then
				b.fresh = false
				b.at = (b.at + b.v * dt) % GAP
				local at = m:GetPivot()
				for i, p in b.parts do p.CFrame = at * CFrame.new(0, 1.17, -4.2 + b.at + (i - 1) * GAP) end
			end
		end
	end
	local near, running = false, false
	if mine and root and human and human.Health > 0 then
		local spot = mine:GetPivot().Position
		near = ((root.Position - spot) * Vector3.new(1, 0, 1)).Magnitude < 13
		local on = T.On(root.Position, spot)
		off.Visible = on
		if not on then since = 0 end
		if on and mine:GetAttribute("Running") and human.MoveDirection.Magnitude < 0.1 then
			since += dt
			running = true
			if since < 0.6 then -- only at the start: slide to the middle and look at the screen. After that you can always walk off
				root.CFrame = root.CFrame:Lerp(CFrame.new(spot.X, root.Position.Y, spot.Z + 0.4), math.min(1, dt * 10))
				root.AssemblyLinearVelocity = Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0)
			end
			local t = runTrack(char, human)
			if t and not t.IsPlaying then t:Play(0.15) end
			if t then t:AdjustSpeed(0.9 + (player:GetAttribute("Speed") or 0) / T.Max * 1.1) end
		end
	end
	if not running and track and track.IsPlaying then track:Stop(0.15) end
	gui.Enabled = near
	if near then
		local tier, extra = player:GetAttribute("Mill") or 1, player:GetAttribute("Speed") or 0
		local nextOne = T.List[tier + 1]
		title.Text, title.TextColor3 = T.List[tier].name .. " Treadmill", T.List[tier].color
		fill.Size = UDim2.fromScale(math.clamp(extra / T.Max, 0.03, 1), 1)
		speed.Text = extra >= T.Max and "Speed " .. T.Start + T.Max .. "  MAX!" or string.format("Speed %.2f / %d", T.Start + extra, T.Start + T.Max)
		buy.Visible = nextOne ~= nil
		if nextOne then
			local stats = player:FindFirstChild("leaderstats")
			local cash = stats and stats:FindFirstChild("Cash") and stats.Cash.Value or 0
			price.Text = nextOne.name .. "  $" .. commas(nextOne.cost)
			shade.Color = cash >= nextOne.cost and YES or NO
		end
	end
end)
