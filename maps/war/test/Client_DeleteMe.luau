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
event:FireServer("in", t) task.wait(4)
-- drive along the road: a pilot that follows points
local ROAD = {{-245, 1136}, {-212, 1107}, {-191, 1080}, {-163, 1062}, {-125, 1050}, {-65, 1044}, {16, 1036}, {93, 1019}, {171, 991}, {257, 971}, {344, 960}, {403, 969}, {460, 988}, {544, 1021}, {631, 1042}, {721, 1044}, {811, 1046}, {869, 1058}}
say("go")
local best, from = 0, os.clock()
for i, p in ROAD do
	local began = os.clock()
	while os.clock() - began < 9 do
		local o = Drive.origin(t)
		local d = o:PointToObjectSpace(Vector3.new(p[1], o.Y, p[2]))
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude < 16 then break end
		local a = math.atan2(d.X, -d.Z)
		local v = t.Body.AssemblyLinearVelocity.Magnitude best = math.max(best, v)
		workspace:SetAttribute("TestStick", Vector2.new(math.clamp(a * 2, -1, 1), v > 45 and math.abs(a) > 0.35 and 0 or 1))
		task.wait()
	end
	if os.clock() - began >= 9 then say("slow at " .. i) end
end
say(string.format("road %.0fs best %.0f", os.clock() - from, best))
workspace:SetAttribute("TestStick", Vector2.new(0, 0))
task.wait(3)
event:FireServer("out") task.wait(2) say("out, anchored " .. tostring(t.Body.Anchored) .. " me " .. tostring(pl.Character:GetAttribute("Seat")) .. " " .. math.floor((pl.Character.HumanoidRootPart.Position - t.Body.Position).Magnitude))
say("END")
