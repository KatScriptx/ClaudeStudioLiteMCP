-- Shows new players what to do: a banner, an arrow and dots on the ground. TrapServer decides the step (lesson)
local RS, Run = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local remote = RS:WaitForChild("TrapEvent")
local INK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local TEXT = {
	go = "Follow the arrow to a pet!", set = "Tap SET TRAP!", drop = "Wait until it runs under the trap...", now = "NOW! Tap DROP!",
	run = "RUN home! The guardian is awake!", calm = "Tap CALM IT!", done = "It earns cash now! Tap FREE! for a crate",
}
local COLOR = {now = {"C9FF92", "2FB21F"}, run = {"FF8A6B", "D8321F"}, calm = {"FF8A6B", "D8321F"}, done = {"C9FF92", "2FB21F"}}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local gui, banner, label, grad, point, marker, dots
local function build()
	gui = make("ScreenGui", {Name = "Tutorial", ResetOnSpawn = false, DisplayOrder = 4}, player:WaitForChild("PlayerGui"))
	banner = make("Frame", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.25), Size = UDim2.fromOffset(470, 54), BackgroundColor3 = WHITE, BorderSizePixel = 0}, gui)
	make("UISizeConstraint", {MaxSize = Vector2.new(470, 54)}, banner)
	make("UIStroke", {Thickness = 4, Color = INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, banner)
	grad = make("UIGradient", {Rotation = 90}, banner)
	make("ImageLabel", {BackgroundTransparency = 1, Image = "rbxassetid://6927295847", ImageTransparency = 0.75, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(94, 108), Size = UDim2.fromScale(1, 1)}, banner)
	label = make("TextLabel", {BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -28, 1, -16), TextScaled = true, TextColor3 = WHITE, FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy), ZIndex = 3}, banner)
	make("UIStroke", {Thickness = 3, Color = INK}, label)
	make("UITextSizeConstraint", {MaxTextSize = 24}, label)
	-- points at the big button
	point = make("TextLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(110, 84), Text = "▼", TextScaled = true, TextColor3 = Color3.fromHex("FFD23A"), Font = Enum.Font.GothamBlack, Visible = false}, gui)
	make("UIStroke", {Thickness = 4, Color = INK}, point)
	-- the arrow in the world, made of blocks
	marker = make("Folder", {Name = "TutorialArrow"}, workspace)
	dots = {}
	local function part(size, color)
		return make("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Size = size, Color = color, Material = Enum.Material.Plastic, TopSurface = Enum.SurfaceType.Studs,
			FrontSurface = Enum.SurfaceType.Studs, BackSurface = Enum.SurfaceType.Studs, LeftSurface = Enum.SurfaceType.Studs, RightSurface = Enum.SurfaceType.Studs, Position = Vector3.new(0, -400, 0)}, marker)
	end
	local yellow = Color3.fromHex("F7BE2A")
	for i, w in ipairs({1, 3, 5}) do dots["a" .. i] = part(Vector3.new(w, 1, 1.4), yellow) end -- the head, from the tip up
	dots.a4 = part(Vector3.new(2, 3, 1.4), yellow)
	for i = 1, 14 do dots[i] = part(Vector3.new(1.3, 0.3, 1.3), yellow) end
end
local function clear()
	if gui then gui:Destroy() marker:Destroy() gui = nil end
end

local now
remote.OnClientEvent:Connect(function(kind, data)
	if kind ~= "ui" then return end
	now = data.tut
	if not now then return clear() end
	if not gui then build() end
	local step = now.step == "drop" and now.now and "now" or now.step
	local str = TEXT[step]
	if step == "done" and data.daily ~= 0 then str = "It earns cash now! Go catch more" end
	banner.Visible = str ~= nil -- while you carry a pet to the SELL stand there is only the arrow
	label.Text = str or ""
	local c = COLOR[step] or {"7FD8FF", "1C6FDC"}
	grad.Color = ColorSequence.new(Color3.fromHex(c[1]), Color3.fromHex(c[2]))
	point.Visible = step == "set" or step == "now" or step == "calm"
end)
local away = CFrame.new(0, -400, 0)
Run.RenderStepped:Connect(function()
	if not (gui and now) then return end
	local t = os.clock()
	point.Position = UDim2.new(0.5, 0, 0.84, -60 - math.abs(math.sin(t * 5)) * 14)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local show = now.at and root
	local cam = workspace.CurrentCamera.CFrame.Position
	if show then
		local base = now.at + Vector3.new(0, now.tall + math.abs(math.sin(t * 4)) * 1.8, 0)
		local flat = Vector3.new(cam.X, base.Y, cam.Z)
		local face = (flat - base).Magnitude > 0.1 and CFrame.lookAt(base, flat) or CFrame.new(base)
		for i = 1, 3 do dots["a" .. i].CFrame = face * CFrame.new(0, i - 0.5, 0) end
		dots.a4.CFrame = face * CFrame.new(0, 4.5, 0)
	else
		for i = 1, 4 do dots["a" .. i].CFrame = away end
	end
	-- dots run along the ground to the place
	local floor = show and now.at.Y + 0.15
	local from = show and Vector3.new(root.Position.X, floor, root.Position.Z)
	local to = show and Vector3.new(now.at.X, floor, now.at.Z)
	local far = show and (to - from).Magnitude or 0
	for i = 1, 14 do
		local d = (i - 1) * 4 + t * 7 % 4 + 3
		if show and now.step ~= "drop" and d < far - 2 then dots[i].CFrame = CFrame.lookAt(from + (to - from).Unit * d, to) else dots[i].CFrame = away end
	end
end)
