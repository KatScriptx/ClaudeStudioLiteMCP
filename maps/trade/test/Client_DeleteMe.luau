local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui") gui.ResetOnSpawn = false gui.DisplayOrder = 500 gui.Parent = player:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(100, 330) l.Position = UDim2.new(1, -100, 0, 60) l.BackgroundTransparency = 0.3 l.TextWrapped = true l.TextSize = 9 l.TextYAlignment = Enum.TextYAlignment.Top l.Text = "" l.Parent = gui
local logs = {}
game:GetService("LogService").MessageOut:Connect(function(text, kind) if kind == Enum.MessageType.MessageError and not text:find("DnsResolve") and not text:find("HttpError") then table.insert(logs, text:sub(1, 200)) l.Text = table.concat(logs, "\n") end end)
player:GetAttributeChangedSignal("Test"):Connect(function() l.Text = player:GetAttribute("Test"):sub(1, 200) .. "\n" .. table.concat(logs, "\n") end)
task.wait(10) player.PlayerGui.PetTradingHub.Enabled = true
local hud = game:GetService("ReplicatedStorage"):WaitForChild("HudFunction")
hud:InvokeServer("T")
