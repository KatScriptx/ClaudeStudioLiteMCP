local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui") gui.ResetOnSpawn = false gui.DisplayOrder = 500 gui.Parent = player:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(150, 330) l.Position = UDim2.new(1, -150, 0, 0) l.BackgroundTransparency = 0.3 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextWrapped = true l.TextSize = 9 l.Font = Enum.Font.Code l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Top l.Text = "waiting" l.Parent = gui
local logs = {}
game:GetService("LogService").MessageOut:Connect(function(text, kind) if kind == Enum.MessageType.MessageError and not text:find("DnsResolve") and not text:find("HttpError") then table.insert(logs, text:sub(1, 200)) l.TextColor3 = Color3.new(1, 0.5, 0.5) l.Text = table.concat(logs, "\n") end end)
player:GetAttributeChangedSignal("Test"):Connect(function() l.Text = player:GetAttribute("Test") .. "\n" .. table.concat(logs, "\n") end)
local hud = game:GetService("ReplicatedStorage"):WaitForChild("HudFunction")
task.wait(14)
player.PlayerGui.PetTradingHub.Enabled = true
task.spawn(function() hud:InvokeServer("T") player.PlayerGui.PetTradingHub.Enabled = false task.wait(0.5) hud:InvokeServer("base") task.wait(0.5)
	local r = player.Character.HumanoidRootPart workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	workspace.CurrentCamera.CFrame = CFrame.lookAt(r.Position + Vector3.new(0, 16, -18), r.Position + Vector3.new(0, 0, -48)) task.wait(9) workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	r.CFrame = CFrame.new(0, 25, 36) * CFrame.Angles(0, math.pi, 0) end)
