-- The towns on your screen: the windmill turns, and the battle for the town you are in is at the top: how many are left, where, and "captured"
local Run, Tween = game:GetService("RunService"), game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("War"):WaitForChild("Settings"))
local towns = {}
for _, B in require(game:GetService("ReplicatedStorage").War:WaitForChild("Battles")) do table.insert(towns, {name = B.name, folder = B.folder, mid = Vector3.new(B.at[1], 0, B.at[2]), bell = B.bell, inside = false}) end

-- the text
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.DisplayOrder, gui.Parent = "WarTown", false, 3, player:WaitForChild("PlayerGui")
local function text(y, size, h, color)
	local t = Instance.new("TextLabel")
	t.AnchorPoint, t.Position, t.Size, t.BackgroundTransparency = Vector2.new(0.5, 0), UDim2.new(0.5, 0, y, 0), UDim2.new(0.6, 0, 0, h), 1
	t.Font, t.TextSize, t.TextColor3, t.TextStrokeTransparency, t.Text, t.Parent = Enum.Font.Oswald, size, color or Color3.fromRGB(232, 228, 214), 0.55, "", gui
	return t
end
local name, left = text(0, 24, 28), text(0, 19, 24)
left.Position = UDim2.new(0.5, 0, 0, 27)
local big, under = text(0.24, 46, 54), text(0.24, 20, 28)
under.Position = UDim2.new(0.5, 0, 0.24, 54)
big.TextTransparency, big.TextStrokeTransparency, under.TextTransparency, under.TextStrokeTransparency = 1, 1, 1, 1
local function show(a, b, time)
	big.Text, under.Text = a, b
	for _, t in {big, under} do
		Tween:Create(t, TweenInfo.new(0.8), {TextTransparency = 0, TextStrokeTransparency = 0.55}):Play()
		task.delay(time, function() Tween:Create(t, TweenInfo.new(1.5), {TextTransparency = 1, TextStrokeTransparency = 1}):Play() end)
	end
end
-- the church bell rings when the town is yours
local function ring(t, times)
	if not t.bell then return end
	local d = S.Sounds.bell
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size, p.Position, p.Parent = true, false, false, false, 1, Vector3.one, t.mid + Vector3.new(t.bell[1], t.bell[2], t.bell[3]), workspace
	for _ = 1, times do
		local s = Instance.new("Sound")
		s.SoundId, s.Volume, s.PlaybackSpeed, s.RollOffMinDistance, s.RollOffMaxDistance, s.Parent = d[1], d[2], d[3], 130, 1500, p
		s:Play()
		task.wait(2.6)
	end
	task.delay(9, function() p:Destroy() end)
end
local function update()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local now
	for _, t in towns do
		local town = workspace:FindFirstChild(t.folder)
		local n = town and town:GetAttribute("Left")
		if not n then continue end
		local d = root and ((root.Position - t.mid) * Vector3.new(1, 0, 1)).Magnitude or 9999
		local was = t.inside
		t.inside = d < (was and 340 or 290)
		local taken = town:GetAttribute("Captured") == true
		if t.done == nil then t.done = taken end
		if taken and not t.done then
			t.done = true
			if t.inside then
				show(t.name:upper() .. " CAPTURED", "The town is yours", 6)
				task.spawn(ring, t, 5)
			end
		elseif t.inside and not was and not taken then
			show(t.name:upper(), "Take the town, street by street", 4)
		end
		if t.inside then
			now = true
			name.Text = t.name:upper()
			local hint = town:GetAttribute("Hint") or ""
			left.Text = taken and "Captured" or n .. (n == 1 and " enemy left" or " enemies left") .. (hint ~= "" and ":  " .. hint or "")
			left.TextColor3 = taken and Color3.fromRGB(150, 190, 220) or Color3.fromRGB(226, 150, 130)
		end
	end
	name.Visible, left.Visible = now == true, now == true
end
task.spawn(function() while true do update() task.wait(0.3) end end)

-- the windmill
local sails, home, angle = {}, nil, 0
local function look()
	local town = workspace:FindFirstChild("Town")
	local f = town and town:FindFirstChild("Sails")
	sails = f and f:GetChildren() or {}
end
Run.Heartbeat:Connect(function(dt)
	angle += dt * 0.35
	for _, p in sails do
		local rest = p:GetAttribute("Rest")
		if not rest then rest = p.CFrame p:SetAttribute("Rest", rest) end
		local axle = p:GetAttribute("Axle")
		if axle then p.CFrame = axle * CFrame.Angles(0, 0, angle) * axle:ToObjectSpace(rest) end
	end
end)
while true do look() task.wait(3) end -- pieces that were far away come in later
