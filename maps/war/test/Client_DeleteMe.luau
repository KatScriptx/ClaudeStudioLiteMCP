local pl = game:GetService("Players").LocalPlayer
local g = Instance.new("ScreenGui") g.DisplayOrder = 900 g.ResetOnSpawn = false g.Parent = pl:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(330, 110) l.Position = UDim2.fromOffset(130, 60) l.TextSize = 13 l.TextWrapped = true l.Font = Enum.Font.Code l.BackgroundTransparency = 0.3 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Top l.Parent = g
local log = ""
local function say(s) log = log .. s .. "; " l.Text = log:sub(-420) end
game:GetService("LogService").MessageOut:Connect(function(t, k) if k == Enum.MessageType.MessageError and not t:find("DnsResolve") and not t:find("HttpError") then say("ERR " .. t:sub(1, 130)) end end)
local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
local event, Drive = War:WaitForChild("Truck"), require(War:WaitForChild("Drive"))
local t = workspace:WaitForChild("Trucks"):WaitForChild("Truck1")
local enter = pl.PlayerGui:WaitForChild("WarTruck"):WaitForChild("ENTER")
local function info() local c = pl.Character return "seat " .. tostring(c and c:GetAttribute("Seat")) .. " anch " .. tostring(t.Body.Anchored) .. " occ " .. tostring(t:FindFirstChild("Seat1") and t.Seat1.Occupant) .. " button " .. (enter.Visible and enter.Text or "no") end
local function tp(q) pl.Character:PivotTo(Drive.origin(q) * CFrame.new(-8, 4, 0)) task.wait(0.7) end
task.wait(8)
tp(t) event:FireServer("in", t) task.wait(2) say("1 " .. info())
workspace:SetAttribute("TestStick", Vector2.new(0, 1)) task.wait(4)
say("v " .. math.floor(t.Body.AssemblyLinearVelocity.Magnitude))
repeat task.wait() until not pl.Character or pl.Character.Humanoid.Health <= 0
workspace:SetAttribute("TestStick", nil)
task.wait(1.5) say("2 dead " .. info())
task.wait(8) say("3 " .. info())
tp(t) say("4 " .. info()) event:FireServer("in", t) task.wait(2) say("5 " .. info())
event:FireServer("out") task.wait(2.5) say("6 " .. info() .. " away " .. math.floor((pl.Character.HumanoidRootPart.Position - t.Body.Position).Magnitude))
t = workspace.Trucks.Truck2
tp(t) event:FireServer("in", t) task.wait(2) say("7 " .. info() .. " up " .. math.floor(Drive.origin(t).UpVector.Y * 100))
say("END")
