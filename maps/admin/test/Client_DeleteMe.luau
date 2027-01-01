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
c("cash", me, 5000000) c("cash", me, -1000) c("cash", me, 0/0) c("rebirth", me, 1) c("rebirth", me, 5)
c("pet", me, "Hedgehog", "", "Starstruck", 1) c("pet", me, "Frog", "", "Frozen", 1) c("pet", me, "Toucan", "", "Shocked", 1) c("pet", me, "Camel", "", "Candied", 1) c("pet", me, "Walrus", "", "Cursed", 1) c("pet", me, "Otter", "Gold", "Starstruck", 1) c("pet", me, "Red Panda", "Rainbow", "Cursed", 1) c("pet", me, "Moonfire Kitsune", "", "Starstruck", 1)
c("pet", me, "Nope", "", "", 1) c("pet", 12345, "Frog", "", "", 1)
c("spawn", nil, 1, "Flamingo", "", "Candied", 5) c("spawn", nil, 9, "Flamingo", "", "", 5)
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.CFrame = CFrame.lookAt(Vector3.new(-123, 36, -74), Vector3.new(-123, 21, -104))
task.wait(6)
cam.CameraType = Enum.CameraType.Custom
panel.Enabled = true
