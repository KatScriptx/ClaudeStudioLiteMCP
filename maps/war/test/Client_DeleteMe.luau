local pl = game:GetService("Players").LocalPlayer
local g = Instance.new("ScreenGui") g.DisplayOrder = 900 g.ResetOnSpawn = false g.Parent = pl:WaitForChild("PlayerGui")
local l = Instance.new("TextLabel") l.Size = UDim2.fromOffset(250, 120) l.Position = UDim2.fromOffset(120, 50) l.TextSize = 10 l.TextWrapped = true l.Font = Enum.Font.Code l.BackgroundTransparency = 0.4 l.BackgroundColor3 = Color3.new() l.TextColor3 = Color3.new(1, 1, 1) l.TextXAlignment = Enum.TextXAlignment.Left l.TextYAlignment = Enum.TextYAlignment.Top l.Parent = g
local n, fps, log = 0, 0, ""
game:GetService("RunService").RenderStepped:Connect(function() n += 1 end)
game:GetService("LogService").MessageOut:Connect(function(t, k) if (k == Enum.MessageType.MessageError or t:find("Truck:")) and not t:find("DnsResolve") and not t:find("HttpError") then log = log .. " ERR " .. t:sub(1, 130) end end)
task.spawn(function() while true do n = 0 task.wait(1) fps = n end end)
local War = game:GetService("ReplicatedStorage"):WaitForChild("War")
local event, Drive = War:WaitForChild("Truck"), require(War:WaitForChild("Drive"))
local t = workspace:WaitForChild("Trucks"):WaitForChild("Truck1")
task.spawn(function() while true do task.wait(0.15)
	local o = Drive.origin(t)
	local c = pl.Character
	l.Text = string.format("%d fps  v %.0f  up %.2f  at %d,%d,%d seat %s anch %s\n", fps, t.Body.AssemblyLinearVelocity.Magnitude, o.UpVector.Y, o.X, o.Y, o.Z, tostring(c and c:GetAttribute("Seat")), tostring(t.Body.Anchored)) .. log:sub(-420)
end end)
task.wait(7)
local function say(s) log = log .. "; " .. s end
local function tp(off) pl.Character:PivotTo(Drive.origin(t) * CFrame.new(off)) task.wait(0.6) end
tp(Vector3.new(-8, 4, 0))
say("button " .. tostring(pl.PlayerGui.WarTruck.ENTER.Visible) .. " " .. pl.PlayerGui.WarTruck.ENTER.Text)
War.Hit.OnClientEvent:Connect(function(k) say("hit " .. k) end)
while true do task.wait(0.5) local c = pl.Character local h = c and c:FindFirstChild("Humanoid") if h and h.Health <= 0 then say("dead, anchored " .. tostring(t.Body.Anchored) .. " occupant " .. tostring(t.Seat1.Occupant)) task.wait(3) end end
