-- The enemy soldiers. They look for you, hide behind cover, peek, aim, shoot, work the bolt, duck when you shoot close to them,
-- and come around the side when you stay in one place too long. All the numbers are in War/Settings, under Enemy
local RS, SS, Players, PFS, Tween = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), game:GetService("Players"), game:GetService("PathfindingService"), game:GetService("TweenService")
local War = RS:WaitForChild("War")
local S, Rifle = require(War.Settings), require(War.Rifle)
local E = S.Enemy
local room = workspace:WaitForChild("GrayRoom")
local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
folder.Name = "Enemies" folder.Parent = workspace
local FLAT = Vector3.new(1, 0, 1)
local rng = Random.new()
local list = {}
local function between(r) return rng:NextNumber(r[1], r[2]) end

-- rays that only see the world, not soldiers
local world = RaycastParams.new()
local function refresh()
	local skip = {folder}
	for _, p in Players:GetPlayers() do if p.Character then table.insert(skip, p.Character) end end
	world.FilterDescendantsInstances = skip
end
local function open(a, b) return workspace:Raycast(a, b - a, world) == nil end

-- a living player's root, and the two spots of the body that can be seen
local function body(p)
	local c = p.Character
	local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
	if not (h and r) or h.Health <= 0 then return end
	if r.Position.X > 22 then return end -- the practice side: he can't find you there
	local prone = c:GetAttribute("Stance") == "Prone"
	return r, r.Position + Vector3.new(0, prone and 0 or 1.5, 0), r.Position, c
end
local function alive(e) return e.model.Parent and e.human.Health > 0 end
local function eye(e) return e.root.Position + Vector3.new(0, 1.5, 0) end

-- acting
local LOW = {Stand = 0, Crouch = 1.6}
local function stance(e, s) if e.stance ~= s then e.stance = s e.model:SetAttribute("Stance", s) e.human.HipHeight = -LOW[s] end end
local function aim(e, on) if e.aiming ~= on then e.aiming = on e.model:SetAttribute("Aiming", on) if not on then e.model:SetAttribute("Pitch", 0) end end end
local function pause(e, t, stop)
	local last = os.clock() + t
	while alive(e) and os.clock() < last do
		if stop and stop() then return true end
		task.wait(0.05)
	end
	return not alive(e)
end
-- Walks or runs there, around walls. Gives back true when he arrived
local function go(e, goal, speed, stop)
	e.face = nil
	e.human.AutoRotate = true
	stance(e, "Stand")
	local hurt = e.human.Health < 50 and 0.8 or 1
	e.human.WalkSpeed = speed * hurt
	local path = PFS:CreatePath({AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false})
	local ok = pcall(path.ComputeAsync, path, e.root.Position, goal)
	local points = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {{Position = goal}}
	for i = (#points > 1 and 2 or 1), #points do
		local at = points[i].Position
		local best, since = math.huge, os.clock()
		while alive(e) do
			local left = ((at - e.root.Position) * FLAT).Magnitude
			if left < (i == #points and 0.8 or 1.6) then break end
			if left < best - 0.3 then best, since = left, os.clock() end
			if os.clock() - since > 1.2 then e.human:MoveTo(e.root.Position) return false end -- stuck
			if stop and stop() then e.human:MoveTo(e.root.Position) return false end
			e.human:MoveTo(at)
			task.wait(0.05)
		end
		if not alive(e) then return false end
	end
	e.human:MoveTo(e.root.Position)
	return true
end

-- cover: every spot behind a low wall where he is hidden when he crouches, and can shoot when he stands up
local spots = {}
for _, p in room:GetChildren() do
	if p:GetAttribute("Cover") then
		for _, side in {-1, 1} do for _, x in {-0.3, 0, 0.3} do
			table.insert(spots, {part = p, at = (p.CFrame * CFrame.new(x * p.Size.X, 0, side * (p.Size.Z / 2 + 1.7))).Position * FLAT})
		end end
	end
end
local function choose(e, around)
	local danger = e.spot
	local me, best, bestScore = e.root.Position * FLAT, nil, -math.huge
	local line = (me - danger * FLAT)
	line = line.Magnitude > 1 and line.Unit or Vector3.zAxis
	local head = danger + Vector3.new(0, 1, 0)
	for _, s in spots do
		local away = s.at - danger * FLAT
		local d = away.Magnitude
		if d < 20 or d > 150 or s.part == e.lastCover then continue end
		local taken = false
		for _, o in list do if o ~= e and o.cover == s then taken = true end end
		if taken or open(head, s.at + Vector3.new(0, 3, 0)) then continue end -- he would be seen there
		local score = -(s.at - me).Magnitude * 0.7 - math.abs(d - (around and 38 or 65)) * 0.5 + rng:NextNumber(0, 14)
		if open(head, s.at + Vector3.new(0, 4.6, 0)) then score += 30 end
		if around then score += math.deg(math.acos(math.clamp(away.Unit:Dot(line), -1, 1))) * 0.9 end
		if score > bestScore then best, bestScore = s, score end
	end
	return best
end

-- one shot. The first one lands next to you, as a warning
local function fire(e)
	local r, head, chest, c = body(e.target)
	if not r then return end
	local from = eye(e)
	local want = (head + chest) / 2
	local far = (want - from).Magnitude
	local speed = (r.AssemblyLinearVelocity * FLAT).Magnitude
	local chance = (E.Hit + e.streak * 0.08 - far / 700 - speed * 0.014 - (c:GetAttribute("Stance") == "Prone" and 0.12 or 0)) * E.Skill
	if e.human.Health < 50 then chance -= 0.08 end
	local hits = rng:NextNumber() < math.clamp(chance, 0.06, 0.8)
	if e.streak == 0 and far > 22 then hits = false end
	e.streak += 1
	e.ammo -= 1
	e.shotAt = os.clock()
	local way = (want - from).Unit
	local right = way:Cross(Vector3.yAxis).Unit
	local off = hits and right * rng:NextNumber(-0.35, 0.35) or right * (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(1.9, 3.4) + Vector3.new(0, rng:NextNumber(-0.6, 1.3), 0)
	way = (want + off - from).Unit
	local p = RaycastParams.new()
	p.FilterDescendantsInstances = {folder}
	local hit = workspace:Raycast(from, way * 600, p)
	War.Shown:FireAllClients(e.model, from + way * 2.7 - Vector3.new(0, 0.3, 0), hit and hit.Position or from + way * 400)
	local who = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	local human = who and who:FindFirstChildOfClass("Humanoid")
	if human and human.Health > 0 and Players:GetPlayerFromCharacter(who) then
		human:TakeDamage(E.Damage)
		who:SetAttribute("HurtAt", workspace:GetServerTimeNow())
		War.Hurt:FireClient(Players:GetPlayerFromCharacter(who), from)
	end
end

-- Stands up, looks, aims and shoots. Gives back what happened
local function peek(e)
	local scare = e.scares
	local function scared() return e.scares ~= scare end
	stance(e, "Stand")
	e.face = e.spot
	aim(e, true)
	local what = "nothing"
	if pause(e, between(E.LookTime), function() return scared() or e.sees end) and not scared() and alive(e) then
		repeat
			what = "saw"
			-- not seen for a moment while aiming: he keeps his sights there a bit longer
			local lost
			local broke = pause(e, between(E.AimTime) / E.Skill * (e.streak > 0 and 0.8 or 1), function()
				if e.sees then lost = nil else lost = lost or os.clock() end
				return scared() or (lost and os.clock() - lost > 0.9)
			end)
			if broke or not e.sees then break end
			fire(e)
			what = "shot"
			-- a brave soldier stays up and works the bolt there
			local stay = e.ammo > 0 and rng:NextNumber() < E.Brave
			if stay then pause(e, S.BoltTime + 0.15, scared) end
		until not stay or scared() or not alive(e)
	end
	if scared() then what = "scared" end
	aim(e, false)
	stance(e, "Crouch")
	return what
end

-- Yells and runs straight at you with the bayonet. Shooting him twice, or once in the head, stops him
local function charge(e)
	e.chargedAt = os.clock()
	aim(e, false)
	stance(e, "Stand")
	e.face = e.spot
	War.Noise:FireAllClients("yell", e.model)
	if pause(e, 0.55) then return end
	e.face = nil
	e.human.AutoRotate = true
	e.human.WalkSpeed = E.ChargeSpeed
	e.model:SetAttribute("Charging", true)
	local last, path, step, asked = os.clock() + 7, nil, 2, 0
	local best, since = math.huge, os.clock()
	while alive(e) and os.clock() < last do
		local r, head, _, c = body(e.target)
		if not r then break end
		local to = r.Position
		local d = ((to - e.root.Position) * FLAT).Magnitude
		if d < 5 and math.abs(to.Y - e.root.Position.Y) < 5 then
			e.model:SetAttribute("Stab", os.clock())
			War.Noise:FireAllClients("stab", e.model)
			task.wait(0.16)
			local again = body(e.target)
			if alive(e) and again and ((again.Position - e.root.Position) * FLAT).Magnitude < 6.5 then
				c:FindFirstChildOfClass("Humanoid"):TakeDamage(E.Stab)
				War.Hurt:FireClient(e.target, e.root.Position)
			end
			pause(e, 0.9)
			last = os.clock() -- one stab, then he backs off to cover
			break
		end
		if open(e.root.Position, to) then path = nil e.human:MoveTo(to)
		else
			if not path or os.clock() - asked > 1 then
				asked = os.clock()
				local p = PFS:CreatePath({AgentRadius = 1.8, AgentHeight = 5, AgentCanJump = false})
				local ok = pcall(p.ComputeAsync, p, e.root.Position, to)
				path, step = ok and p.Status == Enum.PathStatus.Success and p:GetWaypoints() or {}, 2
			end
			while path[step] and ((path[step].Position - e.root.Position) * FLAT).Magnitude < 2 do step += 1 end
			if not path[step] then break end
			e.human:MoveTo(path[step].Position)
		end
		if d < best - 0.5 then best, since = d, os.clock() end
		if os.clock() - since > 2.5 then break end
		task.wait(0.05)
	end
	if alive(e) then e.model:SetAttribute("Charging", false) e.human:MoveTo(e.root.Position) end
end
-- a good moment: you are hurt, you reload, or you hide too long in one place
local function wantsCharge(e)
	local r, _, _, c = body(e.target)
	if not r or os.clock() - e.chargedAt < E.ChargeRest or os.clock() - e.seenAt > 6 or e.human.Health < 40 then return false end
	local d = (r.Position - e.root.Position).Magnitude
	if d < E.ChargeFrom[1] or d > E.ChargeFrom[2] then return false end
	local weak = c:FindFirstChildOfClass("Humanoid").Health < 60 or os.clock() - (c:GetAttribute("ReloadAt") or 0) < 2 or os.clock() - e.spotSince > E.Patience
	return rng:NextNumber() < E.Charge * (weak and 1.5 or 0.35)
end

local function wander(e)
	aim(e, false)
	local s = spots[rng:NextInteger(1, #spots)]
	local stop = function() return e.aware end
	if s and s.at.Z < -40 then go(e, s.at, E.Walk, stop) end
	pause(e, rng:NextNumber(1, 3), stop)
end
local function search(e)
	aim(e, true)
	local there = go(e, e.spot, E.Walk, function() return e.sees or os.clock() - e.scaredAt < 0.2 end)
	if e.sees or os.clock() - e.scaredAt < 0.5 or not alive(e) then return end
	if there then
		for _ = 1, 3 do
			e.face = e.root.Position + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * 20
			if pause(e, 0.9, function() return e.sees end) then return end
		end
	end
	aim(e, false)
	e.face = nil
	if os.clock() - e.seenAt > 8 then e.aware, e.streak, e.notice = false, 0, 0 end
end
local function fight(e)
	if wantsCharge(e) then charge(e) if not alive(e) then return end end
	local camping = os.clock() - e.spotSince > E.Patience
	-- seen in the open and close: a fast shot before he runs
	if e.sees and (e.spot - e.root.Position).Magnitude < 45 and os.clock() - e.shotAt > S.BoltTime and e.ammo > 0 and rng:NextNumber() < 0.6 then
		peek(e)
		if not alive(e) then return end
	end
	local s = choose(e, camping)
	if s then
		e.cover, e.lastCover = s, s.part
		if camping then e.spotSince = os.clock() end
		if not go(e, s.at, E.Run) then pause(e, 0.2) return end
		stance(e, "Crouch")
		e.face = e.spot
	else
		stance(e, "Crouch")
		e.lastCover = nil
	end
	local blind = 0
	for _ = 1, rng:NextInteger(2, 4) do
		local health = e.human.Health
		if e.ammo < 1 then
			War.Noise:FireAllClients("clip", e.model)
			pause(e, S.ReloadTime)
			e.ammo = S.Magazine
		end
		local wait = between(E.HideTime) / E.Skill
		if os.clock() - e.scaredAt < 1.5 then wait += between(E.ScaredTime) end
		pause(e, math.max(wait, e.shotAt + S.BoltTime + 0.1 - os.clock()))
		if not alive(e) then return end
		-- you came around his cover
		if s and e.sees and open(eye(e) - Vector3.new(0, 0.3, 0), e.spot) then peek(e) return end
		local what = peek(e)
		if what == "nothing" then
			blind += 1
			if blind >= 2 then
				if os.clock() - e.seenAt > E.Lost then return search(e) end
				return
			end
		end
		if e.human.Health < health then return end -- hit: another cover
		if wantsCharge(e) then return end
		if os.clock() - e.spotSince > E.Patience then return end
	end
end

local template = SS:WaitForChild("EnemySoldier")
local function spawnOne(n)
	local starts = room.EnemySpawns:GetChildren()
	-- the start farthest from the players
	local best, bestD
	for _, s in starts do
		local d = math.huge
		for _, p in Players:GetPlayers() do local r = body(p) if r then d = math.min(d, (r.Position - s.Position).Magnitude) end end
		d += rng:NextNumber(0, 25)
		if not bestD or d > bestD then best, bestD = s, d end
	end
	local m = template:Clone()
	m.Name = "Enemy" .. n
	local human, root = m.Humanoid, m.HumanoidRootPart
	human.BreakJointsOnDeath, human.RequiresNeck = false, false
	human.MaxHealth, human.Health = 100, 100
	human.JumpPower = 0
	for _, st in {"Climbing", "FallingDown", "Ragdoll", "Jumping", "Swimming"} do human:SetStateEnabled(Enum.HumanoidStateType[st], false) end
	m:SetAttribute("Stance", "Stand")
	m:PivotTo(CFrame.new(best.Position + Vector3.new(0, 3.1, 0)) * CFrame.Angles(0, math.pi, 0))
	Rifle.give(m, true)
	m.Parent = folder
	pcall(function() root:SetNetworkOwner(nil) end)
	local now = os.clock()
	local e = {model = m, human = human, root = root, stance = "Stand", aiming = false, aware = false, sees = false, spot = root.Position, seenAt = now, spotSince = now, anchor = root.Position,
		scares = 0, scaredAt = 0, streak = 0, ammo = S.Magazine, shotAt = 0, chargedAt = 0, notice = 0}
	table.insert(list, e)
	local before = 100
	human.HealthChanged:Connect(function(h)
		if h < before then e.scares += 1 e.scaredAt = os.clock() e.aware = true end
		before = h
	end)
	human.Died:Once(function()
		table.remove(list, table.find(list, e))
		m:SetAttribute("Dead", true) m:SetAttribute("Charging", false) m:SetAttribute("Aiming", false) m:SetAttribute("Stance", "Stand")
		root.Anchored = true
		local foot = CFrame.new(root.Position.X, 0, root.Position.Z) * root.CFrame.Rotation
		Tween:Create(root, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {CFrame = foot * CFrame.Angles(math.rad(88), 0, 0) * CFrame.new(0, 3, 0) + Vector3.new(0, 0.6, 0)}):Play()
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end
		task.wait(E.Respawn)
		m:Destroy()
		spawnOne(n)
	end)
	task.spawn(function()
		while alive(e) do
			local ok, err = pcall(function() if e.aware then fight(e) else wander(e) end end)
			if not ok then warn("Enemy: " .. tostring(err)) task.wait(1) end
			task.wait()
		end
	end)
end

-- what they see: 10 times a second
task.spawn(function()
	while true do
		refresh()
		local now = os.clock()
		for _, e in list do
			if not alive(e) then continue end
			local at, look = eye(e), e.root.CFrame.LookVector
			local seen, seenD, seenSpot
			for _, p in Players:GetPlayers() do
				local r, head, chest, c = body(p)
				if not r then continue end
				local way = head - at
				local d = way.Magnitude
				if d > E.Sight or (way * FLAT).Unit:Dot(look) < (e.aware and 0.1 or 0.35) then continue end
				if open(at, head) or open(at, chest) then
					if not seenD or d < seenD then seen, seenD, seenSpot = p, d, r.Position end
				end
			end
			if seen and not e.aware then
				-- he needs a moment to notice you: longer when you are far or low
				local st = seen.Character:GetAttribute("Stance")
				e.notice += 0.1 * (st == "Prone" and 0.35 or st == "Crouch" and 0.6 or 1) * math.clamp(70 / seenD, 0.5, 2.5) * E.Skill
				if e.notice >= 1 then e.aware = true end
			elseif not seen then e.notice = math.max(0, e.notice - 0.03) end
			e.sees = seen ~= nil and e.aware
			if seen and e.aware then
				if e.target ~= seen or now - e.seenAt > 12 then e.streak = 0 end
				e.target, e.spot, e.seenAt = seen, seenSpot, now
				if (e.anchor - seenSpot).Magnitude > 14 then e.anchor, e.spotSince = seenSpot, now end
			end
			if e.target and not body(e.target) then e.sees = false if now - e.seenAt > 3 then e.aware, e.target, e.streak, e.notice = false, nil, 0, 0 end end
		end
		task.wait(0.1)
	end
end)
-- turning to where he looks
game:GetService("RunService").Heartbeat:Connect(function(dt)
	for _, e in list do
		if not (e.face and alive(e)) then continue end
		local to = e.sees and e.aiming and e.target and body(e.target) and e.target.Character.HumanoidRootPart.Position or e.face
		local way = (to - e.root.Position) * FLAT
		if way.Magnitude < 1 then continue end
		e.human.AutoRotate = false
		e.root.CFrame = e.root.CFrame:Lerp(CFrame.lookAt(e.root.Position, e.root.Position + way), 1 - math.exp(-dt * 7))
		if e.aiming then
			local pitch = math.atan2(to.Y - e.root.Position.Y, way.Magnitude)
			if math.abs((e.model:GetAttribute("Pitch") or 0) - pitch) > 0.02 then e.model:SetAttribute("Pitch", pitch) end
		end
	end
end)
-- your shots: they hear where you are, and a close one makes them duck
SS:WaitForChild("WarShot").Event:Connect(function(player, from, to)
	for _, e in list do
		if not alive(e) then continue end
		local head, line = eye(e), to - from
		local k = math.clamp((head - from):Dot(line) / math.max(line:Dot(line), 0.01), 0, 1)
		local close = (from + line * k - head).Magnitude
		if close < 6 or (to - e.root.Position).Magnitude < 7 then e.scares += 1 e.scaredAt = os.clock() end
		if (from - head).Magnitude < E.Hear and from.X <= 22 then
			if not e.sees then e.spot = from - Vector3.new(0, 1.5, 0) + Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4)) e.target = e.target or player e.seenAt = math.max(e.seenAt, os.clock() - 3) end
			e.aware = true
		end
	end
end)
for i = 1, E.Count do task.delay(E.First, spawnOne, i) end
