local player = game:GetService("Players").LocalPlayer
local gui = Instance.new("ScreenGui") gui.ResetOnSpawn = false gui.DisplayOrder = 500 gui.Parent = player:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(100, 330) l.Position = UDim2.new(1, -100, 0, 60) l.BackgroundTransparency = 0.4 l.TextWrapped = true l.TextSize = 8 l.TextYAlignment = Enum.TextYAlignment.Top l.Text = "" l.Parent = gui
local logs = {}
local function log(t) table.insert(logs, tostring(t):sub(1, 220)) l.Text = table.concat(logs, "\n") end
game:GetService("LogService").MessageOut:Connect(function(text, kind) if kind == Enum.MessageType.MessageError and not text:find("DnsResolve") and not text:find("HttpError") then log(text) end end)
local R = game:GetService("ReplicatedStorage")
local f = R:WaitForChild("AdminFunction", 20)
local panel = player.PlayerGui:WaitForChild("AdminPanel", 20)
log("panel " .. tostring(panel))
task.wait(6)
local me = player.UserId
local function c(...) local r = f:InvokeServer(...) log(r and r.note or "nil") return r end
for i, m in ipairs({{"Hedgehog", "", "Starstruck"}, {"Frog", "", "Frozen"}, {"Toucan", "", "Shocked"}, {"Camel", "", "Candied"}, {"Walrus", "", "Cursed"}, {"Otter", "Gold", "Starstruck"}, {"Red Panda", "Rainbow", "Cursed"}, {"Moonfire Kitsune", "", "Starstruck"}}) do c("pet", me, m[1], m[2], m[3], 1) end
logs = {}
local cam = workspace.CurrentCamera
local function look(a, b) cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CFrame.lookAt(a, b) end
player.PlayerGui.TrapHud.Enabled = false
look(Vector3.new(-123, 34, -76), Vector3.new(-123, 21, -102))
task.wait(7)
player.PlayerGui.TrapHud.Enabled = true
panel.Enabled = true
task.wait(1) _G.AdminTest("pets") task.wait(5) _G.AdminTest("pick") task.wait(5) c("event", nil, "star", 1) _G.AdminTest("events") task.wait(5)
panel.Enabled = false
c("stop")
player.Character.HumanoidRootPart.CFrame = CFrame.new(0, 25, 70)
look(Vector3.new(0, 44, 50), Vector3.new(0, 24, 120))
for _, k in ipairs({"star", "storm", "snow", "candy", "blood"}) do c("event", nil, k, 1) log(k) task.wait(12) end
c("stop") log("END")
