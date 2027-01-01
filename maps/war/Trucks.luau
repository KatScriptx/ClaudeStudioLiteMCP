-- The trucks: where they stand, who sits where, and who may drive. The driving itself is in War/Drive
local RS, Players, Run = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("RunService")
local War = RS:WaitForChild("War")
local S, Drive = require(War:WaitForChild("Settings")), require(War:WaitForChild("Drive"))
local event = War:WaitForChild("Truck")
local template = game:GetService("ServerStorage"):WaitForChild("WarTruck")
local folder = Instance.new("Folder") folder.Name = "Trucks" folder.Parent = workspace
local NAMES = {"Driver", "Front", "Bed", "Bed", "Bed", "Bed"}
local trucks, moving = {}, {}
local land = RaycastParams.new()
land.FilterType, land.FilterDescendantsInstances, land.IgnoreWater = Enum.RaycastFilterType.Include, {workspace.Terrain}, true

local function ground(x, z)
	local hit = workspace:Raycast(Vector3.new(x, 400, z), Vector3.new(0, -600, 0), land)
	return hit and hit.Position or Vector3.new(x, 0, z)
end
local function park(t)
	Drive.stop(t.model)
	t.model.Body.Anchored = true
end
local function home(t)
	local h = t.home
	local turn = CFrame.Angles(0, math.rad(h[3]), 0)
	local p = {}
	for i, w in Drive.Wheels do local at = turn * w p[i] = ground(h[1] + at.X, h[2] + at.Z) end
	local front, back, left, right = (p[1] + p[2]) / 2, (p[3] + p[4]) / 2, (p[1] + p[3]) / 2, (p[2] + p[4]) / 2
	local look, side = (front - back).Unit, (right - left).Unit
	local up = side:Cross(look).Unit
	local mid = (front + back) / 2
	park(t)
	t.model.Body.CFrame = CFrame.fromMatrix(mid, look:Cross(up), up) * Drive.Body
end
-- who sits there. Somebody who died doesn't count
local function sitter(s) local h = s.Occupant return h and h.Health > 0 and h:IsDescendantOf(workspace) and h or nil end
local function riders(t) local n = 0 for _, s in t.seats do if sitter(s) then n += 1 end end return n end
-- nobody at the wheel: it rolls out, and then it stands still
local function release(t)
	local body = t.model.Body
	if body.Anchored then return end
	body:SetNetworkOwner(nil)
	local run = {}
	t.run = run
	local state, began = {}, os.clock()
	while t.run == run and not sitter(t.seats[1]) do
		Drive.step(t.model, Run.PreSimulation:Wait(), 0, 0, true, state)
		local fast = body.AssemblyLinearVelocity.Magnitude
		if os.clock() - began > 0.5 and fast < 1.2 or os.clock() - began > 7 then park(t) break end
	end
end
-- a free place next to the truck to get out
local function outside(t, i)
	local o = Drive.origin(t.model)
	local side = t.seats[i].Position
	side = o:PointToObjectSpace(side).X < 0 and -1 or 1
	local box = OverlapParams.new() box.FilterDescendantsInstances = {folder}
	local z = i <= 2 and -1.5 or 7
	for _, at in {Vector3.new(side * 7, 0, z), Vector3.new(-side * 7, 0, z), Vector3.new(0, 0, 14), Vector3.new(side * 7, 0, 12), Vector3.new(0, 0, -14)} do
		local p = o * (at + Vector3.new(0, 6, 0))
		local hit = workspace:Raycast(p, Vector3.new(0, -16, 0), land)
		if hit then
			p = hit.Position + Vector3.new(0, 3.2, 0)
			local free = true
			for _, x in workspace:GetPartBoundsInBox(CFrame.new(p), Vector3.new(3, 4.6, 3), box) do if x.CanCollide and x ~= workspace.Terrain then free = false break end end
			if free then return p end
		end
	end
	return o * Vector3.new(0, 14, 0)
end
local function sit(t, i, human)
	local c = human.Parent
	t.seats[i]:Sit(human)
	c:SetAttribute("Seat", NAMES[i])
	local player = Players:GetPlayerFromCharacter(c)
	if i == 1 and player then
		t.run = nil
		local body = t.model.Body
		body.Anchored = false
		pcall(function() body:SetNetworkOwner(player) end)
		t.model:SetAttribute("On", true)
		for _, l in t.lights do l.Enabled = true end
	end
end
local function seatChanged(t, i)
	local seat = t.seats[i]
	local now = sitter(seat)
	local was = t.who[i]
	t.who[i] = now
	if was and was ~= now then
		local c = was.Parent
		if i == 1 then
			t.model:SetAttribute("On", false)
			t.model:SetAttribute("Steer", 0)
			for _, l in t.lights do l.Enabled = false end
			task.spawn(release, t)
		end
		if c and c.Parent and not moving[c] then
			c:SetAttribute("Seat", nil)
			if was.Health > 0 then
				local p = outside(t, i)
				local look = Drive.origin(t.model).LookVector * Vector3.new(1, 0, 1)
				task.wait()
				c:PivotTo(CFrame.lookAt(p, p + look))
				local root = c:FindFirstChild("HumanoidRootPart")
				if root then root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero end
			end
		end
	end
end
for n, h in S.Truck.Homes do
	local m = template:Clone()
	m.Name = "Truck" .. n
	local t = {model = m, home = h, seats = {}, who = {}, lights = {}, alone = 0, wet = 0}
	for i = 1, 6 do t.seats[i] = m["Seat" .. i] end
	for _, d in m:GetDescendants() do if d:IsA("SpotLight") then table.insert(t.lights, d) end end
	m.Parent = folder
	trucks[m] = t
	home(t)
	for i, s in t.seats do s:GetPropertyChangedSignal("Occupant"):Connect(function() seatChanged(t, i) end) end
end
-- he died or left the game: his seat is free again. The old seat can keep holding on to him, so a new one comes in its place
local function vacate(human)
	for _, t in trucks do
		for i, s in t.seats do
			if s.Occupant ~= human and t.who[i] ~= human then continue end
			local new = s:Clone()
			new:ClearAllChildren()
			s.Name = "Old"
			new.Parent = t.model
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1, w.Parent = t.model.Body, new, new
			t.seats[i] = new
			new:GetPropertyChangedSignal("Occupant"):Connect(function() seatChanged(t, i) end)
			s:Destroy()
			seatChanged(t, i)
		end
	end
end

local function leave(human)
	local weld = human.SeatPart and human.SeatPart:FindFirstChild("SeatWeld")
	if weld then weld:Destroy() end
	human.Sit = false
end
event.OnServerEvent:Connect(function(player, what, value)
	local c = player.Character
	local human, root = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
	if not (human and root) or human.Health <= 0 then return end
	local seat = human.SeatPart
	local mine = seat and trucks[seat.Parent]
	if what == "in" then
		local t = trucks[value]
		if not t or moving[c] or (root.Position - t.model.Body.Position).Magnitude > 24 then return end
		if mine then
			-- from the back to the empty seat at the wheel
			if mine ~= t or sitter(t.seats[1]) then return end
			moving[c] = true
			leave(human)
			task.wait(0.15)
			if human.Health > 0 and not sitter(t.seats[1]) then sit(t, 1, human) end
			task.wait(0.1)
			moving[c] = nil
			return
		end
		for i, s in t.seats do if not sitter(s) then sit(t, i, human) return end end
	elseif what == "out" and mine then leave(human)
	elseif what == "steer" and mine and seat == mine.seats[1] and type(value) == "number" and value == value then mine.model:SetAttribute("Steer", math.clamp(value, -1, 1))
	elseif what == "horn" and mine and seat == mine.seats[1] and os.clock() - (mine.horn or 0) > 0.5 then
		mine.horn = os.clock()
		for _, p in Players:GetPlayers() do if p ~= player then event:FireClient(p, "horn", mine.model) end end
	end
end)
-- dead in the truck: out of the seat
local function watch(player)
	player.CharacterAdded:Connect(function(c)
		local human = c:WaitForChild("Humanoid")
		human.Died:Once(function() vacate(human) c:SetAttribute("Seat", nil) end)
	end)
	player.CharacterRemoving:Connect(function(c) local h = c:FindFirstChildOfClass("Humanoid") if h then vacate(h) end end)
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do watch(p) end

-- enemies in front of a fast truck
task.spawn(function()
	while true do
		task.wait(0.08)
		local enemies = workspace:FindFirstChild("Enemies")
		if not enemies then continue end
		for m, t in trucks do
			local driver = sitter(t.seats[1])
			if not driver or m.Body.AssemblyLinearVelocity.Magnitude < 15 then continue end
			local o = Drive.origin(m)
			for _, e in enemies:GetChildren() do
				local r, h = e:FindFirstChild("HumanoidRootPart"), e:FindFirstChildOfClass("Humanoid")
				if not (r and h) or h.Health <= 0 then continue end
				local p = o:PointToObjectSpace(r.Position)
				if math.abs(p.X) < 5 and p.Z > -13 and p.Z < 11 and p.Y > -2 and p.Y < 8 then
					h.Health = 0
					War.Noise:FireAllClients("thud", e)
					local player = Players:GetPlayerFromCharacter(driver.Parent)
					if player then War.Hit:FireClient(player, "truck", true, 0) end
				end
			end
		end
	end
end)
-- once a second: where everybody is (for the map), and trucks nobody needs go back to their place
while true do
	task.wait(1)
	local at = {}
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then at[p] = r.Position p:SetAttribute("At", r.Position) end
	end
	for m, t in trucks do
		local p = m.Body.Position
		m:SetAttribute("At", p)
		t.wet = p.Y < S.Truck.Sea and t.wet + 1 or 0
		if t.wet > 4 then -- it sank
			for _, s in t.seats do if s.Occupant then leave(s.Occupant) end end
			task.wait(0.3)
			t.run = nil
			home(t)
			t.wet = 0
		end
		local near = math.huge
		for _, q in at do near = math.min(near, (q - p).Magnitude) end
		local away = (Vector3.new(p.X, 0, p.Z) - Vector3.new(t.home[1], 0, t.home[2])).Magnitude > 30
		t.alone = riders(t) == 0 and away and near > 170 and t.alone + 1 or 0
		if t.alone > S.Truck.Return then t.alone = 0 t.run = nil home(t) end
	end
end
