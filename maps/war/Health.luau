-- You heal slowly when nobody hits you for a few seconds. (The name Health replaces Roblox's own healing script)
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("War"):WaitForChild("Settings"))
local human = script.Parent:WaitForChild("Humanoid")
local last, before = 0, human.Health
human.HealthChanged:Connect(function(h) if h < before then last = os.clock() end before = h end)
while human.Health > 0 do
	local dt = task.wait(0.1)
	if human.Health > 0 and human.Health < human.MaxHealth and os.clock() - last > S.HealAfter then human.Health = math.min(human.MaxHealth, human.Health + S.Heal * dt) end
end
