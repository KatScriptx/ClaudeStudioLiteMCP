local pl = game:GetService("Players").LocalPlayer
local Run = game:GetService("RunService")
local g = Instance.new("ScreenGui") g.DisplayOrder = 900 g.ResetOnSpawn = false g.Parent = pl:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(330, 26) l.Position = UDim2.fromOffset(200, 4) l.TextSize = 13 l.Parent = g
local n, low = 0, 999
Run.RenderStepped:Connect(function() n += 1 end)
local at, to
Run:BindToRenderStep("Tour", 3000, function() if at then workspace.CurrentCamera.CFrame = CFrame.lookAt(at, to) end end)
local AT = Vector3.new(-500, 9, 1150)
local err = ""
game:GetService("LogService").MessageOut:Connect(function(t, k) if k == Enum.MessageType.MessageError and not t:find("DnsResolve") and not t:find("HttpError") then err = t:sub(1, 80) end end)
task.spawn(function() while true do n = 0 task.wait(1) l.Text = n .. " fps  " .. math.floor(game:GetService("Stats"):GetTotalMemoryUsageMb()) .. " MB  " .. #workspace.Town:GetDescendants() .. " " .. err end end)
task.wait(8)
pl.PlayerGui:WaitForChild("WarHud", 2)
for _, v in {{60, 62, 150, -20, 14, -10}, {-66, 62, 16, 30, 6, -10}, {-92, 8, 30, -92, 9, -5}, {-140, 12, -12, -170, 30, -44}, {100, 12, -12, 174, 8, -40}, {14, 12, -160, 2, 14, -80}, {-100, 9, 58, -66, 26, 30}, {66, 9, 37, 52, 5, 44}} do
	at, to = AT + Vector3.new(v[1], v[2], v[3]), AT + Vector3.new(v[4], v[5], v[6])
	local r = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
	task.wait(5)
end
at = nil
