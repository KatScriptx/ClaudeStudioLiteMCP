local P = game:GetService("Players")
task.wait(12)
local p = P:GetPlayers()[1]
p.Character.Humanoid.MaxHealth = 1e5 p.Character.Humanoid.Health = 1e5
local t = workspace.Trucks.Truck1
t.Seat4:Sit(p.Character.Humanoid) p.Character:SetAttribute("Seat", "Bed")
local o
repeat task.wait(0.2) until t.Seat1.Occupant
local e = workspace.Enemies:GetChildren()[2]
task.wait(3)
for i = 1, 12 do -- keeps one soldier in the way
	if e.Humanoid.Health <= 0 then break end
	local b = t.Body
	e:PivotTo(CFrame.new((b.CFrame * CFrame.new(0, 1, -24)).Position))
	task.wait(1.2)
end
task.wait(3)
p.Character.Humanoid.Health = 0
