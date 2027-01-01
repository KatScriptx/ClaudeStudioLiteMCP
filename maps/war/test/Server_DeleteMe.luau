local P = game:GetService("Players")
task.wait(12)
local p = P:GetPlayers()[1]
p.Character.Humanoid.MaxHealth = 1e5 p.Character.Humanoid.Health = 1e5
local t = workspace.Trucks.Truck1
t.Seat4:Sit(p.Character.Humanoid) p.Character:SetAttribute("Seat", "Bed")
local o
repeat task.wait(0.2) until t.Seat1.Occupant
task.wait(5)
p.Character.Humanoid.Health = 0
p.CharacterAdded:Once(function(c) local h = c:WaitForChild("Humanoid") h.MaxHealth, h.Health = 1e5, 1e5 end)
