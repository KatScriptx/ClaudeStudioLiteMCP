-- StarterPlayerScripts LocalScript: give every ViewportFrame in PlayerGui its camera back.
local fix = require(game:GetService("ReplicatedStorage"):WaitForChild("ViewportCamera"))
local pg = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
for _, d in pg:GetDescendants() do fix(d) end
pg.DescendantAdded:Connect(fix)
