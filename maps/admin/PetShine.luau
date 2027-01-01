-- Rainbow pets slowly change colour, only on this screen and only when they are near
local RS, Run = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local Kinds = require(RS:WaitForChild("Modules"):WaitForChild("PetKinds"))
local map = workspace:WaitForChild("TrapMap")
local list = {}
local function add(m)
	if not m:IsA("Model") or Kinds.Split(m:GetAttribute("Kind")) ~= "Rainbow" then return end
	task.wait(0.5) -- its parts arrive a moment later
	local parts = {}
	for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") and p:GetAttribute("Hue") then table.insert(parts, p) end end
	list[m] = parts
end
map.ChildAdded:Connect(add)
for _, m in ipairs(map:GetChildren()) do task.spawn(add, m) end
local wait = 0
Run.Heartbeat:Connect(function(dt)
	wait += dt
	if wait < 0.08 then return end
	wait = 0
	local eye = workspace.CurrentCamera.CFrame.Position
	for m, parts in pairs(list) do
		if not m.Parent then list[m] = nil
		elseif parts[1] and (parts[1].Position - eye).Magnitude < 130 then
			local _, mut = Kinds.Split(m:GetAttribute("Kind"))
			Kinds.Rainbow(parts, os.clock(), mut)
		end
	end
end)
