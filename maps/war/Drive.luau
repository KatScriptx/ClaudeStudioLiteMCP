-- How the truck drives. It stands on four springs (rays to the ground), and the wheels push and hold it. Whoever owns the truck runs this:
-- the driver's device while somebody drives, the server for the short moment until an empty truck stands still
local Drive = {}
local S = require(script.Parent:WaitForChild("Settings")).Truck
local M = Enum.Material
Drive.Body = CFrame.new(0, 3.15, 0.2) -- the heavy part, seen from the middle of the truck on the ground
Drive.Wheels = {Vector3.new(-3.35, 1.75, -6.2), Vector3.new(3.35, 1.75, -6.2), Vector3.new(-3.3, 1.75, 5.6), Vector3.new(3.3, 1.75, 5.6)}
Drive.Radius = 1.75
local TOP, DROP = 3.6, 0.9 -- where a spring starts above the ground, and how far a wheel can hang down
-- how fast it can go, and how well it holds, on each ground
local ROAD, GRASS, MUD = {S.Speed, 115}, {S.Grass, 100}, {S.Mud, 62}
local GROUND = {[M.Mud] = MUD, [M.Snow] = MUD, [M.Sand] = {S.Mud * 1.15, 75}, [M.Water] = {8, 40}, [M.Grass] = GRASS, [M.LeafyGrass] = GRASS}
function Drive.origin(truck) return truck.Body.CFrame * Drive.Body:Inverse() end
function Drive.rays(truck)
	local p = RaycastParams.new()
	local skip = {truck.Parent, workspace:FindFirstChild("Enemies")}
	for _, q in game:GetService("Players"):GetPlayers() do if q.Character then table.insert(skip, q.Character) end end
	p.FilterDescendantsInstances = skip
	return p
end
function Drive.stop(truck) for i = 1, 4 do truck.Body["Push" .. i].Force = Vector3.zero end end
-- gas: -1 to 1, steer: -1 (left) to 1, brake: true or false. state: a table that stays the same while you drive
function Drive.step(truck, dt, gas, steer, brake, state)
	local body = truck.Body
	local o = Drive.origin(truck)
	local up, look = o.UpVector, o.LookVector
	local mass, g = body.AssemblyMass / 4, workspace.Gravity
	local speed = body.AssemblyLinearVelocity:Dot(look)
	local angle = math.rad(34 + (8 - 34) * math.clamp(math.abs(speed) / S.Speed, 0, 1) ^ 0.6) * steer
	local rays = state.rays
	if not rays or os.clock() - state.raysAt > 2 then rays = Drive.rays(truck) state.rays, state.raysAt = rays, os.clock() end
	local hits, kind, down = {}, nil, 0
	for i, w in Drive.Wheels do
		local hit = workspace:Raycast(o * Vector3.new(w.X, TOP, w.Z), -up * (TOP + DROP), rays)
		hits[i] = hit
		if hit then down += 1 local k = GROUND[hit.Material] or ROAD if not kind or k[1] < kind[1] then kind = k end end
	end
	kind = kind or ROAD
	state.top = (state.top or kind[1]) + (kind[1] - (state.top or kind[1])) * math.min(1, dt * 1.5)
	-- the engine and the brakes
	local a
	if brake then a = math.clamp(-speed * 6, -S.Brake, S.Brake)
	elseif gas > 0.05 then a = speed < -2 and S.Brake * 0.8 or S.Gas * gas * (1 - speed / state.top)
	elseif gas < -0.05 then a = speed > 2 and -S.Brake * 0.8 or S.Gas * gas * (1 + speed / 18)
	else a = math.abs(speed) < 3 and -speed * 5 or -speed * 0.35 end
	if speed > state.top then a = math.min(a, (state.top - speed) * 1.3) end
	for i, w in Drive.Wheels do
		local force, hit = body["Push" .. i], hits[i]
		if not hit then force.Force = Vector3.zero continue end
		local n = hit.Normal
		local v = body:GetVelocityAtPosition(o * Vector3.new(w.X, TOP, w.Z))
		local far = hit.Distance
		local touch = math.clamp((TOP + DROP - far) / 0.5, 0, 1)
		local lift = mass * math.clamp(g * touch + 95 * (TOP - far) - 10 * v:Dot(up), 0, g * 2.6)
		local way = i <= 2 and CFrame.fromAxisAngle(up, -angle):VectorToWorldSpace(look) or look
		way = (way - n * way:Dot(n)).Unit
		local side = way:Cross(n)
		local pull = n * (g * n.Y) - Vector3.new(0, g, 0) -- what a slope does
		local hold = math.clamp(-v:Dot(side) * 9 - pull:Dot(side), -kind[2], kind[2])
		local push = math.clamp(a - pull:Dot(way) * 0.92, -kind[2] * 1.1, kind[2] * 1.1)
		force.Force = up * lift + (side * hold + way * push) * mass * touch
	end
	-- on its side or roof: back on its wheels
	state.flip = (up.Y < 0.4 or down == 0 and body.AssemblyLinearVelocity.Magnitude < 2) and (state.flip or 0) + dt or 0
	if state.flip > 2 then
		state.flip = 0
		local _, yaw = o:ToOrientation()
		body.CFrame = CFrame.new(o.Position + Vector3.new(0, 3.5, 0)) * CFrame.Angles(0, yaw, 0) * Drive.Body
		body.AssemblyLinearVelocity, body.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end
	return speed, kind
end
return Drive
