-- Animates every Moonfire Kitsune on this screen: breathing, looking around, tails, a howl and walking.
-- It walks when its Root moves. With the "Stroll" attribute on, it walks a small circle by itself now and then
local Rig = require(game:GetService("ReplicatedStorage"):WaitForChild("Modules"):WaitForChild("KitsuneRig"))
local FAR = 220 -- farther than this from the camera it stands still
local STRIDE = 1.1 -- how fast the legs go for each stud, so the feet don't slide
local RADIUS, WALK, LOOP = 6, 10, 24 -- the circle, how long it takes, and how often
local list = {}
local function smooth(x) x = math.clamp(x, 0, 1) return x * x * (3 - 2 * x) end

local function add(model)
	if list[model] then return end
	list[model] = true
	local ok, rig = pcall(Rig.new, model)
	if not ok then list[model] = nil warn("Kitsune: " .. tostring(rig)) return end
	list[model] = {rig = rig, home = rig.root.CFrame, last = rig.root.Position, t = math.random() * 3, walk = 0, step = 0}
end

game:GetService("RunService").RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	for model, e in list do
		if e == true then continue end
		local root = e.rig.root
		if not root:IsDescendantOf(workspace) then list[model] = nil continue end
		if cam and (root.Position - cam.CFrame.Position).Magnitude > FAR then continue end
		e.t += dt
		local howl = 0
		if model:GetAttribute("Stroll") then
			local now = e.t % LOOP
			howl = smooth((now - 5) / 0.9) * (1 - smooth((now - 7.8) / 0.8))
			local k = math.clamp((now - 12) / WALK, 0, 1)
			local a = (k - math.sin(2 * math.pi * k) / (2 * math.pi) * 0.85) * 2 * math.pi -- starts and stops slowly
			root.CFrame = e.home * CFrame.new(RADIUS * (1 - math.cos(a)), 0, -RADIUS * math.sin(a)) * CFrame.Angles(0, -a, 0)
		end
		local moved = ((root.Position - e.last) * Vector3.new(1, 0, 1)).Magnitude
		e.last = root.Position
		if moved > 15 then moved = 0 end
		local speed = moved / math.max(dt, 1 / 240)
		e.walk += (math.clamp(speed / 3, 0, 1) - e.walk) * (1 - math.exp(-dt * 8))
		e.step += moved * STRIDE / model:GetScale()
		e.rig:pose(root.CFrame, e.t, e.walk, e.step, howl)
	end
end)

while true do
	for _, m in workspace:GetDescendants() do
		if m:IsA("Model") and m:GetAttribute("Rig") == "Kitsune" then task.spawn(add, m) end
	end
	task.wait(5)
end
