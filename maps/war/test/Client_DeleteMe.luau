local pl = game:GetService("Players").LocalPlayer
local g = Instance.new("ScreenGui") g.DisplayOrder = 900 g.ResetOnSpawn = false g.Parent = pl:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(330, 200) l.Position = UDim2.fromOffset(0, 230) l.TextSize = 11 l.Font = Enum.Font.Code l.BackgroundTransparency = 0.4 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Top l.Parent = g
local n, fps, err = 0, 0, ""
game:GetService("RunService").RenderStepped:Connect(function() n += 1 end)
game:GetService("LogService").MessageOut:Connect(function(t, k) if k == Enum.MessageType.MessageError and not t:find("DnsResolve") and not t:find("HttpError") then err = t:sub(1, 120) end end)
task.spawn(function() while true do n = 0 task.wait(1) fps = n end end)
while true do task.wait(0.3) l.Text = fps .. " fps " .. err .. "\n" .. tostring(workspace:GetAttribute("TestText")) end
