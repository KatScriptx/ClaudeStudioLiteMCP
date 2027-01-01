-- The paper map of the island: where you are, your friends, the trucks, and who holds each place. Button MAP, or the key M
local RS, Players, Run, UIS = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService"), game:GetService("UserInputService")
local player = Players.LocalPlayer
local S = require(RS:WaitForChild("War"):WaitForChild("Settings"))
local cam = workspace.CurrentCamera
local RED, BLUE, INK, PAPER = Color3.fromRGB(158, 42, 34), Color3.fromRGB(38, 84, 138), Color3.fromRGB(50, 38, 24), Color3.fromRGB(240, 230, 204)
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Parent = "WarMap", false, true, 30, player:WaitForChild("PlayerGui")
local function make(class, props, parent) local o = Instance.new(class) for k, v in props do o[k] = v end o.Parent = parent or gui return o end
local function press(b, f)
	b.Activated:Connect(f)
	if Run:IsStudio() then b:GetAttributeChangedSignal("ClaudeTap"):Connect(function() b:SetAttribute("ClaudeTapGot", b:GetAttribute("ClaudeTap")) f() end) end
end
local function bar(text, size, pos, anchor, parent)
	local b = make("TextButton", {Name = text, Text = text, Size = size, Position = pos, AnchorPoint = anchor, BackgroundColor3 = Color3.fromRGB(24, 24, 24), BackgroundTransparency = 0.5, AutoButtonColor = false, Font = Enum.Font.Oswald, TextSize = 17, TextColor3 = Color3.fromRGB(232, 228, 214), ZIndex = 20}, parent)
	make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
	return b
end
local open = bar("MAP", UDim2.fromOffset(64, 34), UDim2.new(1, -170, 0, 14), Vector2.new(1, 0))
local shade = make("TextButton", {Name = "Shade", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Visible = false, BorderSizePixel = 0})
local sheet = make("Frame", {Name = "Sheet", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 400), BackgroundColor3 = PAPER, BorderSizePixel = 0, ClipsDescendants = true, Active = true}, shade)
make("UIStroke", {Color = INK, Thickness = 3}, sheet)
local paper = make("ImageLabel", {Name = "Paper", Image = S.Map_Image, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0}, sheet)
local close = bar("X", UDim2.fromOffset(44, 40), UDim2.new(1, -10, 0, 10), Vector2.new(1, 0), sheet)
local zoomB = bar("ZOOM", UDim2.fromOffset(74, 40), UDim2.new(0, 10, 0, 10), Vector2.new(0, 0), sheet)
close.BackgroundTransparency, zoomB.BackgroundTransparency = 0.25, 0.25
local function spot(at) return (at.X - 400 + 3000) / 6000, (at.Z + 3000) / 6000 end -- the island is 6000 studs wide, and its middle is at 400, 0

-- places
local flags = {}
for _, p in S.Places do
	local x, y = spot(Vector3.new(p[2], 0, p[3]))
	local f = make("Frame", {Name = p[1], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1, ZIndex = 4}, paper)
	local d = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(0, -17), Size = UDim2.fromOffset(15, 15), BorderSizePixel = 0, ZIndex = 5}, f)
	make("UICorner", {CornerRadius = UDim.new(1, 0)}, d)
	make("UIStroke", {Color = PAPER, Thickness = 2}, d)
	local t = make("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(130, 18), BackgroundTransparency = 1, Font = Enum.Font.Oswald, TextSize = 16, Text = p[1], TextColor3 = INK, ZIndex = 5}, f)
	make("UIStroke", {Color = PAPER, Thickness = 2}, t)
	flags[p[1]] = {d, p[4]}
end
local function mark(color, size) -- an arrow: where somebody looks
	local f = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = 9, Visible = false}, paper)
	local t = make("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "▲", TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = color, ZIndex = 9}, f)
	make("UIStroke", {Color = PAPER, Thickness = 2.5}, t)
	return f
end
local you = mark(Color3.fromRGB(214, 110, 20), 24)
local friends, trucks = {}, {}
local zoom, mid = 1, Vector2.new(0.5, 0.5)
local function layout()
	local v = cam.ViewportSize
	local s = math.floor(math.min(v.X, v.Y) * 0.95)
	sheet.Size = UDim2.fromOffset(s, s)
	local edge = 0.5 / zoom
	mid = Vector2.new(math.clamp(mid.X, edge, 1 - edge), math.clamp(mid.Y, edge, 1 - edge))
	paper.Size = UDim2.fromScale(zoom, zoom)
	paper.Position = UDim2.fromScale(0.5 + (0.5 - mid.X) * zoom, 0.5 + (0.5 - mid.Y) * zoom)
	zoomB.Text = zoom == 1 and "ZOOM +" or "ZOOM -"
end
local function myPlace() local c = player.Character local r = c and c:FindFirstChild("HumanoidRootPart") return r and r.Position end
local function page() local s = S.Sounds.paper if s then local o = make("Sound", {SoundId = s[1], Volume = s[2], PlaybackSpeed = s[3]}, game:GetService("SoundService")) o:Play() task.delay(3, function() o:Destroy() end) end end
task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync({paper}) end) end) -- so it is there when you open it the first time
local function toggle()
	shade.Visible = not shade.Visible
	zoom, mid = 1, Vector2.new(0.5, 0.5)
	layout()
	page()
end
press(open, toggle)
press(close, toggle)
press(zoomB, function()
	zoom = zoom == 1 and 2.6 or 1
	local p = myPlace()
	if p and zoom > 1 then local x, y = spot(p) mid = Vector2.new(x, y) end
	layout()
end)
UIS.InputBegan:Connect(function(i, used) if not used and i.KeyCode == Enum.KeyCode.M then toggle() end end)
-- slide the map when it is zoomed
local drag
sheet.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then drag = {i, i.Position} end end)
UIS.InputChanged:Connect(function(i)
	if not drag or not (i == drag[1] or i.UserInputType == Enum.UserInputType.MouseMovement and drag[1].UserInputType == Enum.UserInputType.MouseButton1) then return end
	local d = i.Position - drag[2]
	drag[2] = i.Position
	mid -= Vector2.new(d.X, d.Y) / (sheet.AbsoluteSize.X * zoom)
	layout()
end)
UIS.InputEnded:Connect(function(i) if drag and i == drag[1] then drag = nil end end)

local function put(f, at, way)
	local x, y = spot(at)
	f.Position, f.Visible = UDim2.fromScale(x, y), true
	if way then f.Rotation = math.deg(math.atan2(way.X, -way.Z)) end
end
Run.RenderStepped:Connect(function()
	if not shade.Visible then return end
	local p = myPlace()
	local c = player.Character
	local seat = c and c:FindFirstChildOfClass("Humanoid") and c:FindFirstChildOfClass("Humanoid").SeatPart
	if p then put(you, p, seat and c:GetAttribute("Seat") == "Driver" and seat.CFrame.LookVector or cam.CFrame.LookVector) end
end)
while true do
	task.wait(shade.Visible and 0.5 or 1)
	if not shade.Visible then continue end
	layout()
	for name, f in flags do
		local town = workspace:FindFirstChild(name == "Millbrook" and "Town" or name)
		f[1].BackgroundColor3 = (f[2] > 0 or town and town:GetAttribute("Captured")) and BLUE or RED
	end
	for _, q in Players:GetPlayers() do
		if q == player then continue end
		friends[q] = friends[q] or mark(BLUE, 18)
		local at = q:GetAttribute("At")
		if at then put(friends[q], at) end
	end
	for q, f in friends do if not q.Parent then f:Destroy() friends[q] = nil end end
	local folder = workspace:FindFirstChild("Trucks")
	for _, t in folder and folder:GetChildren() or {} do
		local f = trucks[t]
		if not f then
			f = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 12), BackgroundTransparency = 1, ZIndex = 7}, paper)
			for _, r in {{0, 0, 14, 9}, {15, 2, 7, 7}, {2, 8, 5, 5}, {14, 8, 5, 5}} do
				local b = make("Frame", {Position = UDim2.fromOffset(r[1], r[2]), Size = UDim2.fromOffset(r[3], r[4]), BackgroundColor3 = r[2] == 8 and INK or Color3.fromRGB(74, 92, 48), BorderSizePixel = 0, ZIndex = r[2] == 8 and 8 or 7}, f)
				make("UIStroke", {Color = PAPER, Thickness = 1}, b)
				if r[2] == 8 then make("UICorner", {CornerRadius = UDim.new(1, 0)}, b) end
			end
			trucks[t] = f
		end
		local at = t:GetAttribute("At")
		if at then put(f, at) f.Visible = (at - (myPlace() or at)).Magnitude > 60 end
	end
end
