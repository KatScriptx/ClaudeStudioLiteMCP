-- ClickHUDClient (StarterPlayerScripts): sends world clicks / taps to ReplicatedStorage.Click and fills StarterGui.ClickHUD
-- from the player attribute Cash (ClickServer owns it). Coin fly-in on cash gain.
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player = game:GetService("Players").LocalPlayer
local remote = game:GetService("ReplicatedStorage"):WaitForChild("Click")
local root = player:WaitForChild("PlayerGui"):WaitForChild("ClickHUD"):WaitForChild("Root")
local pill = root:WaitForChild("CashPill")
local function reduced() return GuiService.ReducedMotionEnabled end

local function fit()
	local vp = workspace.CurrentCamera.ViewportSize
	root.Fit.Scale = math.clamp(math.min(vp.X / 1280, vp.Y / 720), 0.6, 1.2)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function pop(o, s)
	if reduced() then return end
	o.Pop.Scale = s
	tw(o.Pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
end
local gui = root.Parent
local function commas(n)
	local str = tostring(math.floor(n))
	repeat local k str, k = str:gsub("^(-?%d+)(%d%d%d)", "%1,%2") until k == 0
	return str
end

-- a coin flies from the click to the pill's coin, then the pill pops
local function flyCoin()
	if reduced() then return pop(pill, 1.15) end
	local m = UIS:GetMouseLocation() -- IgnoreGuiInset gui: same origin as the mouse
	local target = pill.Coin.AbsolutePosition + pill.Coin.AbsoluteSize / 2
	local c = Instance.new("ImageLabel")
	c.BackgroundTransparency, c.Image, c.ZIndex = 1, pill.Coin.Image, 10
	c.AnchorPoint, c.Size, c.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(40, 40), UDim2.fromOffset(m.X, m.Y)
	c.Parent = gui
	tw(c, 0.15, { Position = UDim2.fromOffset(m.X + math.random(-30, 30), m.Y - 50) })
	task.delay(0.15, function()
		tw(c, 0.4, { Position = UDim2.fromOffset(target.X, target.Y), Size = UDim2.fromOffset(28, 28), Rotation = 180 }, Enum.EasingStyle.Quad,
			Enum.EasingDirection.In).Completed:Once(function() c:Destroy() pop(pill, 1.15) end)
	end)
end

local lastCash = player:GetAttribute("Cash") or 0
player:GetAttributeChangedSignal("Cash"):Connect(function()
	local cash = player:GetAttribute("Cash") or 0
	pill.Amount.Text = "$" .. commas(cash)
	if cash > lastCash then flyCoin() else pop(pill, 1.15) end
	lastCash = cash
end)
pill.Amount.Text = "$" .. commas(lastCash)

UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.UserInputType == Enum.UserInputType.MouseButton1 then remote:FireServer() end
end)
UIS.TouchTap:Connect(function(_, processed)
	if not processed then remote:FireServer() end
end)
