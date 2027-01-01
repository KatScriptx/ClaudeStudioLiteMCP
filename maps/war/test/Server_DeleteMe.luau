local P = game:GetService("Players")
task.wait(50)
local p = P:GetPlayers()[1]
local t = workspace.Trucks.Truck2
p.Character:PivotTo(t.Body.CFrame + Vector3.new(0, 12, 0))
task.wait(1)
t.Seat4:Sit(p.Character.Humanoid) p.Character:SetAttribute("Seat", "Bed")
