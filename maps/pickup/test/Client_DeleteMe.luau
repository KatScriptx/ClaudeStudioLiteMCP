local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui") gui.ResetOnSpawn = false gui.DisplayOrder = 500 gui.Parent = player:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(150, 300) l.Position = UDim2.new(1, -150, 0, 60) l.BackgroundTransparency = 0.3 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextWrapped = true l.TextSize = 9 l.TextYAlignment = Enum.TextYAlignment.Top l.TextXAlignment = Enum.TextXAlignment.Left l.Text = "" l.Parent = gui
local logs = {}
local function log(t) table.insert(logs, tostring(t):sub(1, 220)) l.Text = table.concat(logs, "\n") end
game:GetService("LogService").MessageOut:Connect(function(text, kind) if kind == Enum.MessageType.MessageError and not text:find("DnsResolve") and not text:find("HttpError") then log(text) end end)
local R = game:GetService("ReplicatedStorage")
local f, hud, remote = R:WaitForChild("AdminFunction", 20), R:WaitForChild("HudFunction"), R:WaitForChild("TrapEvent")
local button
remote.OnClientEvent:Connect(function(k, d) if k == "ui" then button = d.button end end)
local me = player.UserId
local function pets() for _, p in ipairs(f:InvokeServer("state").players) do if p.id == me then return p.pets, p.cash end end end
local function go(x, z) player.Character.HumanoidRootPart.CFrame = CFrame.new(x, 24, z) * CFrame.Angles(0, math.pi, 0) task.wait(0.7) end
task.wait(7)
f:InvokeServer("pet", me, "Frog", "Gold", "", 1) f:InvokeServer("pet", me, "Camel", "", "Candied", 1) f:InvokeServer("pet", me, "Moonfire Kitsune", "", "", 1) f:InvokeServer("pet", me, "Walrus", "", "", 1)
go(-123, -60) log("outside pen: " .. tostring(button))
go(-123 - 20, -101) log("by frog: " .. tostring(button) .. " pets " .. pets())
remote:FireServer("main") task.wait(0.6) log("carry: " .. tostring(button))
local hum = player.Character.Humanoid
hum:MoveTo(Vector3.new(-143, 23, -60)) task.wait(3)
hum:MoveTo(Vector3.new(-70, 23, -20)) task.wait(5)
go(-46, -6) log("stand: " .. tostring(button))
task.wait(2)
local n, c = pets() remote:FireServer("main") task.wait(0.5) local n2, c2 = pets() log("sold: " .. n .. " to " .. n2 .. " cash +" .. c2 - c .. " " .. tostring(button))
go(-123, -101) remote:FireServer("main") task.wait(0.5) log("second: " .. tostring(button)) remote:FireServer("main") task.wait(0.5) log("put back: " .. tostring(button) .. " " .. pets())
go(-143, -101) remote:FireServer("main") task.wait(0.5) go(0, 60) log("left zone: " .. tostring(button) .. " " .. pets())
go(-123, -101) remote:FireServer("main") task.wait(3.5) log("kitsune: " .. tostring(button))
local r = hud:InvokeServer("sell") log("HUD sell: " .. tostring(r and r.note) .. " " .. pets())
go(-143, -101) remote:FireServer("main") task.wait(0.5) player.Character.Humanoid.Health = 0 task.wait(1) log("died: " .. pets()) task.wait(6)
for _, m in ipairs(workspace.TrapMap:GetChildren()) do if m:IsA("Model") and m.PrimaryPart and m.PrimaryPart.Position.Z < -60 and m:FindFirstChild("Root") then log(m.Name .. " " .. tostring(m.PrimaryPart.Anchored) .. " " .. tostring(m.PrimaryPart.Position)) end end
log("END")
