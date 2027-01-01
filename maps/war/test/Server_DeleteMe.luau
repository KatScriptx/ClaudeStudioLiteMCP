local P = game:GetService("Players")
P.PlayerAdded:Connect(function(p) p.CharacterAdded:Connect(function(c) local h = c:WaitForChild("Humanoid") h.MaxHealth, h.Health = 1e5, 1e5 end) end)
task.wait(17)
P:GetPlayers()[1].Character.Humanoid.Health = 0
