-- The old town, only on your screen: the sails of the windmill turn slowly
local Run = game:GetService("RunService")
local town = workspace:WaitForChild("Town", 60)
if not town then return end
local sails, home, angle = {}, nil, 0
local function look()
	local f = town:FindFirstChild("Sails")
	sails = f and f:GetChildren() or {}
end
Run.Heartbeat:Connect(function(dt)
	angle += dt * 0.35
	for _, p in sails do
		local rest = p:GetAttribute("Rest")
		if not rest then rest = p.CFrame p:SetAttribute("Rest", rest) end
		local axle = p:GetAttribute("Axle")
		if axle then p.CFrame = axle * CFrame.Angles(0, 0, angle) * axle:ToObjectSpace(rest) end
	end
end)
while true do look() task.wait(3) end -- pieces that were far away come in later
