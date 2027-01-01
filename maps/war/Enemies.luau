-- The enemy soldiers. They look for you, hide behind cover, peek, aim, shoot, work the bolt, duck when you shoot close to them,
-- and come around the side when you stay in one place too long. All the numbers are in War/Settings, under Enemy
local RS, SS, Players, PFS, Tween = game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), game:GetService("Players"), game:GetService("PathfindingService"), game:GetService("TweenService")
local War = RS:WaitForChild("War")
local S, Rifle = require(War.Settings), require(War.Rifle)
local E = S.Enemy
local GRAY = S.Map == "GrayRoom" -- the practice room, or the trench
local room = workspace:WaitForChild(S.Map)
local walls = GRAY and room or room:WaitForChild("Walls")
local folder = workspace:FindFirstChild("Enemies") or Instance.new("Folder")
folder.Name = "Enemies" folder.Parent = workspace
local FLAT = Vector3.new(1, 0, 1)
local rng = Random.new()
local list = {}
local function wrap(a) return (a + math.pi) % (2 * math.pi) - math.pi end
local function between(r) return rng:NextNumber(r[1], r[2]) end

-- rays that only see the world, not soldiers
local world = RaycastParams.new()
local function refresh()
	local skip = {folder, room:FindFirstChild("Pass")}
	for _, p in Players:GetPlayers() do if p.Character then table.insert(skip, p.Character) end end
	world.FilterDescendantsInstances = skip
end
local function open(a, b) return workspace:Raycast(a, b - a, world) == nil end

-- a living player's root, and the two spots of the body that can be seen
local function body(p)
	local c = p.Character
	local h, r = c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
	if not (h and r) or h.Health <= 0 then return end
	if GRAY and r.Position.X > 22 then return end -- the practice side: he can't find you there
	local prone = c:GetAttribute("Stance") == "Prone"
	return r, r.Position + Vector3.new(0, prone and 0 or 1.5, 0), r.Position, c
end
local function alive(e) return e.model.Parent and e.human.Health > 0 end
local function eye(e) return e.root.Position + Vector3.new(0, 1.5, 0) end

-- acting
local LOW = {Stand = 0, Crouch = 1.6}
local function stance(e, s) if e.stance ~= s then e.stance = s e.model:SetAttribute("Stance", s) end end
local function aim(e, on) if e.aiming ~= on then e.aiming = on if e.glint then e.glint.Enabled = on end e.model:SetAttribute("Aiming", on) if not on then e.model:SetAttribute("Pitch", 0) end end end
local function pause(e, t, stop)
	local last = os.clock() + t
	while alive(e) and os.clock() < last do
		if stop and stop() then return true end
		task.wait(0.05)
	end
	return not alive(e)
end
-- Moving: the thinking part only says where to (e.want) and how fast (e.pace). The driver at the end gives him weight:
-- he speeds up, slows down and turns little by little
local function halt(e) e.want, e.pace = Vector3.zero, 0 end
local BODY = {AgentRadius = GRAY and 1.8 or 1.1, AgentHeight = 5, AgentCanJump = false}
local wires = {}
for _, w in GRAY and {} or room.Pass:GetChildren() do if w.Name == "Wire" then table.insert(wires, w) end end
local towns = {} -- every town that stands on the island, and its battle
if not GRAY then for _, B in require(War.Battles) do local f = workspace:FindFirstChild(B.folder) if f then table.insert(towns, {data = B, folder = f, mid = Vector3.new(B.at[1], B.y, B.at[2])}) end end end
local function townAt(at) for _, t in towns do if ((t.mid - at) * FLAT).Magnitude < 420 then return t end end end
for _, t in towns do
	t.fences = {}
	local f = room.Pass:FindFirstChild(t.data.folder)
	for _, w in f and f:GetChildren() or {} do if w.Name == "Fence" or w.Name == "Rail" or w.Name == "Net" then table.insert(t.fences, w) end end
end
-- barbed wire: bullets go through it, people don't
local function wired(a, b)
	local near = townAt(a)
	for _, w in near and near.fences or wires do
		if (w.Position - a).Magnitude > w.Size.X / 2 + 12 + (b - a).Magnitude then continue end
		local p, q = w.CFrame:PointToObjectSpace(a), w.CFrame:PointToObjectSpace(b)
		local t0, t1 = 0, 1
		for _, k in {{p.X, q.X - p.X, w.Size.X / 2 + 1.2}, {p.Z, q.Z - p.Z, w.Size.Z / 2 + 1.2}} do
			if math.abs(k[2]) < 0.01 then if math.abs(k[1]) > k[3] then t0 = 2 end
			else
				local m, n = (-k[3] - k[1]) / k[2], (k[3] - k[1]) / k[2]
				t0, t1 = math.max(t0, math.min(m, n)), math.min(t1, math.max(m, n))
			end
		end
		if t0 <= t1 and t0 > 0 then return true end
	end
	return false
end
local function clear(a, b) -- wide enough for his shoulders
	local hit = workspace:Spherecast(a - Vector3.new(0, GRAY and 1.2 or 1.6, 0), 1.1, (b - a) * FLAT, world)
	if hit and hit.Normal.Y < 0.55 then return false end -- a slope is fine, a wall isn't
	-- what touches him already is missed by the wide check, so one thin line as well
	hit = workspace:Raycast(a - Vector3.new(0, 1.9, 0), (b - a) * FLAT, world)
	if hit and hit.Normal.Y < 0.55 then return false end
	return not wired(a, b)
end
-- A place on the route some studs further than where he is, so he cuts corners in a curve
local function ahead(points, at, index, reach)
	local from = at
	for i = index, #points do
		local to = points[i]
		local d = ((to - from) * FLAT).Magnitude
		if d >= reach then return from + (to - from).Unit * reach end
		reach -= d
		from = to
	end
	return points[#points]
end
-- Goes there, around walls. Gives back true when he arrived. watch: keeps his eyes on you while he moves
local function go(e, goal, speed, stop, watch, low)
	e.face = watch and e.spot or nil
	stance(e, low and "Crouch" or "Stand")
	local start = e.root.Position
	local points = {goal}
	if ((start - goal) * FLAT).Magnitude > 7 or math.abs(start.Y - 3 - goal.Y) > 2.2 and math.abs(start.Y - goal.Y) > 2.2 or not clear(start, goal) then
		local path = PFS:CreatePath(BODY)
		local ok = pcall(path.ComputeAsync, path, start, goal)
		if ok and path.Status == Enum.PathStatus.Success then
			points = {}
			for i, w in path:GetWaypoints() do if i > 1 then table.insert(points, w.Position) end end
			if #points == 0 then points = {goal} end
		end
	end
	local hurt = e.human.Health < 50 and 0.82 or 1
	local index, best, since = 1, math.huge, os.clock()
	local rush, rushAt = rng:NextNumber(0.85, 1.08), os.clock() + rng:NextNumber(0.7, 1.8) -- the speed is never the same for long
	local scare, jink, jinkAt = e.scares, 0, 0
	local arrived = false
	while alive(e) do
		local at = e.root.Position
		-- on to the next point of the route: early when the way there is free, so he takes the corner in a curve
		while index < #points do
			local d = ((points[index] - at) * FLAT).Magnitude
			if d < 1.1 or (d < 3 and clear(at, points[index + 1])) then index += 1 else break end
		end
		local left, from = 0, at
		for i = index, #points do left += ((points[i] - from) * FLAT).Magnitude from = points[i] end
		if left < 0.9 then arrived = true break end
		if left < best - 0.4 then best, since = left, os.clock() end
		if os.clock() - since > 1.5 then break end -- stuck
		if stop and stop() then break end
		local now = os.clock()
		if now > rushAt then rush, rushAt = rng:NextNumber(0.78, 1.1), now + rng:NextNumber(0.5, 1.7) end
		-- a bullet close by: he swerves
		if e.scares ~= scare then scare, jink, jinkAt, rush = e.scares, rng:NextNumber() < 0.5 and -1 or 1, now + rng:NextNumber(0.35, 0.7), 1.15 end
		local reach = math.min(left, speed > 10 and 6.5 or 3.5)
		local aimAt = ahead(points, at, index, reach)
		while reach > 1.5 and not clear(at, aimAt) do reach *= 0.55 aimAt = ahead(points, at, index, reach) end
		if reach <= 1.5 and index < #points and not clear(at, aimAt) then aimAt = points[index] end
		local way = (aimAt - at) * FLAT
		way = way.Magnitude > 0.05 and way.Unit or e.want
		-- nobody runs in a straight line
		local free = math.clamp((left - 5) / 8, 0, 1)
		local turn = math.noise(now * 0.55, e.seed) * 0.55 * free
		if now < jinkAt then turn += jink * 0.75 * free end
		local other = CFrame.Angles(0, turn, 0) * way
		if clear(at, at + other * 4) then way = other end
		-- slower before a sharp corner and at the end
		local later = (ahead(points, aimAt, math.min(index + 1, #points), 5) - aimAt) * FLAT
		local bend = later.Magnitude > 1 and way.Magnitude > 0.5 and math.clamp(1.15 - math.acos(math.clamp(later.Unit:Dot(way), -1, 1)) * 0.42, 0.55, 1) or 1
		e.want = way
		e.pace = speed * hurt * rush * bend * math.clamp(left / (speed * 0.42), 0.3, 1)
		task.wait(0.05)
	end
	halt(e)
	return arrived
end

-- cover: every spot behind a low wall where he is hidden when he crouches, and can shoot when he stands up
local spots = {}
local function ground(at) -- the floor under a place
	local hit = workspace:Raycast(at + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), world)
	return hit and hit.Position or at
end
refresh()
for _, p in walls:GetChildren() do
	if p:GetAttribute("Cover") then
		for _, side in {-1, 1} do for _, x in {-0.3, 0, 0.3} do
			local at = ground((p.CFrame * CFrame.new(x * p.Size.X, 0, side * (p.Size.Z / 2 + 1.7))).Position)
			table.insert(spots, {part = p, key = p, side = side, at = at, home = GRAY and at.Z < -40})
		end end
	end
end
-- his own trench: the wooden step behind the sandbags
if not GRAY then
	for _, p in room.Spots:GetChildren() do table.insert(spots, {key = p, at = p.Position, along = p.CFrame.RightVector, home = true}) end
end
for _, t in towns do -- the cover in each town
	t.streets = {}
	for _, f in t.folder:GetChildren() do
		for _, p in f:GetChildren() do
			if p:GetAttribute("Cover") then
				for _, side in {-1, 1} do for _, x in {-0.3, 0, 0.3} do
					table.insert(t.streets, {part = p, key = p, side = side, at = ground((p.CFrame * CFrame.new(x * p.Size.X, 0, side * (p.Size.Z / 2 + 1.7))).Position), home = true})
				end end
			end
		end
	end
end
-- another place behind the same wall
local function shuffle(s)
	if not s.part then return s.at + s.along * rng:NextNumber(-2, 2) end
	local w = s.part.Size.X / 2 - 0.8
	return ground((s.part.CFrame * CFrame.new(rng:NextNumber(-w, w), 0, s.side * (s.part.Size.Z / 2 + 1.7))).Position)
end
-- Does this wall itself hide him? (A wall close to you doesn't count: you only have to step around it)
local function hides(s, danger)
	local from = s.at + Vector3.new(0, 2.6, 0)
	local way = (danger + Vector3.new(0, 1, 0) - from)
	local hit = workspace:Raycast(from, way.Unit * math.min(5, way.Magnitude), world)
	return hit ~= nil and (s.part == nil or hit.Instance == s.part)
end
local function choose(e, around)
	local danger = e.spot
	local me, best, bestScore = e.root.Position * FLAT, nil, -math.huge
	local line = (me - danger * FLAT)
	line = line.Magnitude > 1 and line.Unit or Vector3.zAxis
	local head = danger + Vector3.new(0, 1, 0)
	for _, s in e.spots or spots do
		local away = (s.at - danger) * FLAT
		local d = away.Magnitude
		if d < 20 or d > 150 or s.key == e.lastCover then continue end
		-- never past you, and not through the space right in front of you
		local road = s.at * FLAT - me
		local k = math.clamp((danger * FLAT - me):Dot(road) / math.max(road:Dot(road), 0.01), 0, 1)
		local pass = (me + road * k - danger * FLAT).Magnitude
		if pass < 15 and pass < (me - danger * FLAT).Magnitude - 2 then continue end
		local taken = false
		for _, o in list do if o ~= e and o.cover == s then taken = true end end
		if taken or not hides(s, danger) then continue end -- he would be seen there
		local score = (s.along and (e.bold and 0 or 55) or 0) - -- from his own trench, or brave: over the top
			 (s.at * FLAT - me).Magnitude * (around and 0.7 or 1.1) - math.abs(d - (around and 34 or 48)) * 0.5 + rng:NextNumber(0, 14)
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
	-- he aims at the part of you that he can really see
	local want
	for _, spot in {(head + chest) / 2, head + Vector3.new(0, 0.1, 0), chest} do if open(from, spot) then want = spot break end end
	local covered = want == nil -- all behind something: the bullet goes into your cover
	want = want or head
	local small = want ~= (head + chest) / 2 -- only a bit of you shows
	local far = (want - from).Magnitude
	local speed = (r.AssemblyLinearVelocity * FLAT).Magnitude
	local chance = (E.Hit + math.min(e.streak, 3) * 0.05 - far / 800 - speed * E.HitMoving - (c:GetAttribute("Stance") == "Prone" and 0.12 or 0)) * e.skill
	if small then chance -= 0.1 end
	if e.human.Health < 50 then chance -= 0.08 end
	if e.town and workspace:GetServerTimeNow() - (c:GetAttribute("HurtAt") or 0) < 1.6 then chance *= 0.3 end -- you get a moment to find cover
	local hits = rng:NextNumber() < math.clamp(chance, 0.06, 0.8)
	if e.streak == 0 and far > E.Warning then hits = false end
	e.streak += 1
	e.ammo -= 1
	e.shotAt = os.clock()
	local way = (want - from).Unit
	local right = way:Cross(Vector3.yAxis).Unit
	local off = hits and right * rng:NextNumber(-0.3, 0.3) or right * (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(2.2, 3.1) + Vector3.new(0, rng:NextNumber(-0.4, 0.9), 0)
	way = (want + off - from).Unit
	local hit = workspace:Raycast(from, way * 600, world)
	local stop = hit and (hit.Position - from).Magnitude or 400
	-- who is in the way, in front of the wall
	local who
	for _, p in Players:GetPlayers() do
		if p.Character then
			local part, at = Rifle.strike(from, way, p.Character)
			if part and at < stop then stop, who = at, p.Character end
		end
	end
	War.Shown:FireAllClients(e.model, from + way * 2.7 - Vector3.new(0, 0.3, 0), from + way * stop)
	local human = who and who:FindFirstChildOfClass("Humanoid")
	local landed = human ~= nil and human.Health > 0
	e.model:SetAttribute("LastShot", string.format("%s%s%s %s", hits and "aimed" or "missed", covered and " covered" or "", landed and " HIT" or "", landed and "" or hit and hit.Instance.Name or "air"))
	if landed then
		human:TakeDamage(e.damage)
		who:SetAttribute("HurtAt", workspace:GetServerTimeNow())
		War.Hurt:FireClient(Players:GetPlayerFromCharacter(who), from)
	end
end

-- Where he can look around the end of his wall, or nothing
local function corner(e, s)
	local p, best, bestD = s.part, nil, 9
	if not p then return end
	for _, x in {-1, 1} do
		local at = ground((p.CFrame * CFrame.new(x * (p.Size.X / 2 + 1.5), 0, s.side * (p.Size.Z / 2 + 1.1))).Position)
		local d = ((at - e.root.Position) * FLAT).Magnitude
		if d < bestD and open(at + Vector3.new(0, 3, 0), e.spot + Vector3.new(0, 1, 0)) then best, bestD = at, d end
	end
	return best
end
-- Looks out, aims and shoots: over the wall, or with a step around its end. Gives back what happened
local function peek(e, s)
	local scare = e.scares
	local function scared() return e.scares ~= scare end
	local home = e.root.Position
	local out = s and (s.peek or rng:NextNumber() < 0.6 and corner(e, s))
	local low = out and not s.peek and rng:NextNumber() < 0.45
	aim(e, true)
	if out then go(e, out, 6.5, scared, true, low) else stance(e, "Stand") end
	e.face = e.spot
	local what = "nothing"
	if pause(e, between(E.LookTime), function() return scared() or e.sees end) and not scared() and alive(e) then
		repeat
			what = "saw"
			-- not seen for a moment while aiming: he keeps his sights there a bit longer
			local lost
			local broke = pause(e, between(e.sniper and S.Town.SniperAim or E.AimTime) / e.skill * (e.streak > 0 and 0.8 or 1), function()
				if e.sees then lost = nil else lost = lost or os.clock() end
				return scared() or (lost and os.clock() - lost > 0.9)
			end)
			if broke or not e.sees then break end
			fire(e)
			what = "shot"
			-- a brave soldier stays out, and moves a few steps sideways while he works the bolt
			local stay = e.ammo > 0 and rng:NextNumber() < E.Brave
			if stay then
				local away = (e.root.Position - e.spot) * FLAT
				local to = e.root.Position + (away.Magnitude > 1 and away.Unit:Cross(Vector3.yAxis) * rng:NextNumber(2, 5) * (rng:NextNumber() < 0.5 and -1 or 1) or Vector3.zero)
				if clear(e.root.Position, to) then go(e, to, 5.5, scared, true, low) end
				e.face = e.spot
				pause(e, math.max(0.1, e.shotAt + S.BoltTime + 0.15 - os.clock()), scared)
			end
		until not stay or scared() or not alive(e)
	end
	if scared() then what = "scared" end
	aim(e, false)
	if out and alive(e) then go(e, home, what == "scared" and 13 or 8, nil, true, what ~= "scared") end
	stance(e, "Crouch")
	e.face = e.spot
	return what
end

-- Yells and runs straight at you with the bayonet. Shooting him twice, or once in the head, stops him
local function charge(e, quick)
	e.model:SetAttribute("Doing", "charge")
	e.chargedAt = os.clock()
	aim(e, false)
	stance(e, "Stand")
	e.face = e.spot
	War.Noise:FireAllClients("yell", e.model)
	-- he already comes at you while he yells
	e.model:SetAttribute("Charging", true)
	local first = (e.spot - e.root.Position) * FLAT
	if first.Magnitude > 6 then e.want, e.pace = first.Unit, 6 end
	if pause(e, quick and 0.15 or 0.4) then return end
	e.face = nil
	local function run(goal, free)
		local way = (goal - e.root.Position) * FLAT
		if way.Magnitude < 0.1 then return end
		e.want, e.pace = CFrame.Angles(0, math.noise(os.clock() * 1.5, e.seed) * 1.7 * free, 0) * way.Unit, E.ChargeSpeed
	end
	e.model:SetAttribute("Charging", true)
	local last, path, step, asked = os.clock() + 7, nil, 2, 0
	local best, since = math.huge, os.clock()
	while alive(e) and os.clock() < last do
		local r, head, _, c = body(e.target)
		if not r then break end
		local to = r.Position
		local d = ((to - e.root.Position) * FLAT).Magnitude
		if d < 5.5 and math.abs(to.Y - e.root.Position.Y) < 5 then
			e.pace = 9
			e.model:SetAttribute("Stab", os.clock())
			War.Noise:FireAllClients("stab", e.model)
			task.wait(0.16)
			local again = body(e.target)
			halt(e)
			if alive(e) and again and ((again.Position - e.root.Position) * FLAT).Magnitude < 6.5 then
				c:FindFirstChildOfClass("Humanoid"):TakeDamage(E.Stab)
				War.Hurt:FireClient(e.target, e.root.Position)
			end
			pause(e, 0.35)
			e.model:SetAttribute("Charging", false)
			pause(e, 0.4)
			last = os.clock() -- one stab, then he backs off to cover
			break
		end
		if open(e.root.Position, to) and clear(e.root.Position, to) then path = nil run(to, math.clamp((d - 12) / 20, 0, 1))
		else
			if not path or os.clock() - asked > 1 then
				asked = os.clock()
				local p = PFS:CreatePath(BODY)
				local ok = pcall(p.ComputeAsync, p, e.root.Position, to)
				path, step = ok and p.Status == Enum.PathStatus.Success and p:GetWaypoints() or {}, 2
			end
			while path[step] do
				local away = ((path[step].Position - e.root.Position) * FLAT).Magnitude
				if away < 1.1 or (away < 3 and path[step + 1] and clear(e.root.Position, path[step + 1].Position)) then step += 1 else break end
			end
			if not path[step] then break end
			run(path[step].Position, 0)
		end
		if d < best - 0.5 then best, since = d, os.clock() end
		if os.clock() - since > 2.5 then break end
		task.wait(0.05)
	end
	if alive(e) then e.model:SetAttribute("Charging", false) halt(e) end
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
	local s
	local from = e.near or spots
	for _ = 1, 30 do s = from[rng:NextInteger(1, math.max(#from, 1))] if s and s.home then break end end
	local stop = function() return e.aware end
	if s and s.home then
		-- now and then he stops halfway and listens
		local mid = rng:NextNumber() < 0.5 and os.clock() + rng:NextNumber(1.5, 4)
		go(e, s.at, E.Walk * rng:NextNumber(0.8, 1.1), function() return e.aware or (mid and os.clock() > mid) end)
		if mid and not e.aware and alive(e) then
			e.face = e.root.Position + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-0.3, 1)).Unit * 20
			pause(e, rng:NextNumber(0.7, 1.8), stop)
			if not e.aware then go(e, s.at, E.Walk, stop) end
		end
	end
	-- on guard at the sandbags: he looks over at your side
	if s and s.along and not e.aware and alive(e) and ((s.at - e.root.Position) * FLAT).Magnitude < 2 then
		local watch = os.clock() + rng:NextNumber(4, 10)
		while os.clock() < watch and alive(e) and not e.aware do
			e.face = e.root.Position + Vector3.new(rng:NextNumber(-0.8, 0.8), 0, 1).Unit * 30
			pause(e, rng:NextNumber(1, 2.4), stop)
		end
		e.face = nil
	end
	pause(e, rng:NextNumber(0.6, 2.6), stop)
end
local function search(e)
	aim(e, true)
	local there = go(e, e.spot, E.Walk, function() return e.sees or os.clock() - e.scaredAt < 0.2 end)
	if e.sees or os.clock() - e.scaredAt < 0.5 or not alive(e) then return end
	if there then
		for _ = 1, 3 do
			e.face = e.root.Position + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * 20
			if pause(e, rng:NextNumber(0.5, 1.4), function() return e.sees end) then return end
		end
	end
	aim(e, false)
	e.face = nil
	if os.clock() - e.seenAt > 8 then e.aware, e.streak, e.notice = false, 0, 0 end
end
local function far(e) return ((e.spot - e.root.Position) * FLAT).Magnitude end
local function ready(e) return e.ammo > 0 and os.clock() - e.shotAt > S.BoltTime end
-- You are in the open and he has a bullet: he stops, aims and shoots, and keeps shooting. Sidesteps while he works the bolt
local function duel(e)
	e.model:SetAttribute("Doing", "duel")
	local scare = e.scares
	local function scared() return e.scares ~= scare end
	local low = far(e) > 22 and rng:NextNumber() < 0.5 -- down on one knee he is a smaller target
	aim(e, true)
	stance(e, low and "Crouch" or "Stand")
	local what = "done"
	while alive(e) do
		e.face = e.spot
		local lost
		local t = between(E.AimTime) / e.skill * math.clamp(far(e) / 40, 0.55, 1) * (e.streak > 0 and 0.8 or 1)
		pause(e, t, function()
			e.face = e.spot
			if e.sees then lost = nil else lost = lost or os.clock() end
			if scared() then what = "scared" elseif lost and os.clock() - lost > 0.8 then what = "lost" elseif far(e) < 8 and os.clock() - e.chargedAt > 3 then what = "close" end
			return what ~= "done"
		end)
		if what ~= "done" or not alive(e) then break end
		if not e.sees then what = "lost" break end
		fire(e)
		if e.ammo < 1 then what = "empty" break end
		if rng:NextNumber() < (e.clear and 0.15 or 0.5) then break end -- now and then another place
		local away = (e.root.Position - e.spot) * FLAT
		if away.Magnitude > 1 then
			local to = e.root.Position + away.Unit:Cross(Vector3.yAxis) * rng:NextNumber(2, 5) * (rng:NextNumber() < 0.5 and -1 or 1) + away.Unit * rng:NextNumber(-2, 1)
			if clear(e.root.Position, to) then go(e, to, 6, scared, true, low) end
		end
		e.face = e.spot
		if pause(e, math.max(0.1, e.shotAt + S.BoltTime + 0.1 - os.clock()), scared) then what = "scared" break end
	end
	aim(e, false)
	return what
end
local function fight(e)
	local now, d = os.clock(), far(e)
	local hurt = e.human.Health < 50
	if e.sees then
		if d < 14 then
			-- face to face: bayonet or a fast shot, and never turning his back
			if now - e.chargedAt > 3 and (not ready(e) or d < 8 or rng:NextNumber() < 0.5) then charge(e, true)
			elseif ready(e) then duel(e)
			else
				e.model:SetAttribute("Doing", "back off")
				local away = (e.root.Position - e.spot) * FLAT
				local to = e.root.Position + (away.Magnitude > 0.5 and away.Unit or Vector3.zAxis) * 6
				if clear(e.root.Position, to) then go(e, to, 8, nil, true) else pause(e, 0.2) end
				if e.ammo < 1 and alive(e) then War.Noise:FireAllClients("clip", e.model) pause(e, S.ReloadTime) e.ammo = S.Magazine end
			end
			return
		end
		if wantsCharge(e) then charge(e) return end
		if ready(e) and e.clear and now > e.coverUntil and now - e.scaredAt > 1.1 and (d < 60 or rng:NextNumber() < 0.6) and (not hurt or rng:NextNumber() < 0.35) then
			local what = duel(e)
			if not alive(e) then return end
			if what == "lost" and not hurt and rng:NextNumber() < 0.6 then e.model:SetAttribute("Doing", "hunt") search(e) return end
			if what ~= "close" then e.coverUntil = os.clock() + (what == "done" and 1.5 or 3) end
			return
		end
	elseif wantsCharge(e) then charge(e) return end
	-- on the way to cover: when you stand there wide open, he stops and shoots instead of running by
	local function tempted()
		if not e.sees then return false end
		if far(e) < 14 then return true end
		return e.clear and far(e) < 60 and ready(e) and os.clock() > e.coverUntil and os.clock() - e.scaredAt > 1.1 and e.human.Health >= 50
	end
	e.model:SetAttribute("Doing", "cover")
	aim(e, false)
	local camping = os.clock() - e.spotSince > E.Patience
	-- you stay in one place: now and then he comes for you. Otherwise he keeps shooting from his trench
	if camping then e.spotSince, e.bold = os.clock(), rng:NextNumber() < E.Bold end
	local s = choose(e, camping and (GRAY or e.bold))
	if s then
		e.cover, e.lastCover = s, s.key
		-- on a long way he may stop low for a look at you, and then run on
		local long = ((s.at - e.root.Position) * FLAT).Magnitude
		local look = long > 30 and rng:NextNumber() < 0.45 and os.clock() + rng:NextNumber(0.7, 1.4)
		-- you moved, and now he would sit on your side of the wall: he changes his mind while he runs
		local wrong = false
		local function bad() if not wrong and not hides(s, e.spot) then wrong = true end return wrong end
		local there = go(e, s.at, E.Run, function() return bad() or tempted() or (look and os.clock() > look) end)
		if wrong or (not there and tempted()) then e.lastCover = nil return end
		if look and not there and alive(e) then
			stance(e, "Crouch")
			e.face = e.spot
			pause(e, rng:NextNumber(0.35, 0.9), function() return os.clock() - e.scaredAt < 0.2 end)
			there = go(e, s.at, E.Run, function() return bad() or tempted() end)
			if wrong or (not there and tempted()) then e.lastCover = nil return end
		end
		if not there then pause(e, 0.2) return end
		stance(e, "Crouch")
		e.face = e.spot
	else
		-- no good wall around: low for a moment, then he fights right here
		stance(e, "Crouch")
		e.lastCover = nil
		if e.sees and e.ammo > 0 then e.face, e.coverUntil = e.spot, 0 pause(e, rng:NextNumber(0.25, 0.6)) return end
	end
	local blind = 0
	for _ = 1, rng:NextInteger(2, 4) do
		local health = e.human.Health
		if e.ammo < 1 then
			War.Noise:FireAllClients("clip", e.model)
			pause(e, S.ReloadTime)
			e.ammo = S.Magazine
		end
		local wait = between(E.HideTime) / e.skill
		if os.clock() - e.scaredAt < 1.5 then wait += between(E.ScaredTime) end
		-- you came around his wall: no more hiding there
		local found = pause(e, math.max(wait, e.shotAt + S.BoltTime + 0.1 - os.clock()), function() return s and e.sees and not hides(s, e.spot) end)
		if not alive(e) then return end
		if found then e.lastCover = nil return end
		-- along the wall to another place, so you never know where he comes up
		if s and rng:NextNumber() < 0.6 then
			go(e, shuffle(s), 5, nil, true, true)
			e.face = e.spot
			if not alive(e) then return end
		end
		if not s and e.sees then return end -- no wall here: stand up and fight
		local what = peek(e, s)
		if what == "shot" and rng:NextNumber() < 0.25 then return end -- shot and gone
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

-- the window shooters and the sniper. They hide next to a window, step in front of it, shoot, and step away
local function window(e) -- the window that looks at you, or a random one
	local best, bestScore = nil, -math.huge
	for _, s in e.posts do
		local score = rng:NextNumber(0, 6) - (s.at - e.root.Position).Magnitude * 0.25
		if e.aware then
			local way = (e.spot - s.peek) * FLAT
			score += way.Magnitude > 1 and way.Unit:Dot(s.out) * 20 or 0
			if open(s.peek + Vector3.new(0, 4.5, 0), e.spot + Vector3.new(0, 1, 0)) then score += 40 end
		elseif s.watch then score += 12 end
		if score > bestScore then best, bestScore = s, score end
	end
	return best
end
local function hold(e)
	if e.sees and far(e) < 15 and math.abs(e.spot.Y - e.root.Position.Y) < 7 then return fight(e) end -- you are in his room
	if not e.aware then
		local s = window(e)
		go(e, s.peek, E.Walk * 0.8, function() return e.aware end)
		local till = os.clock() + rng:NextNumber(4, 11)
		while os.clock() < till and alive(e) and not e.aware do
			e.face = e.root.Position + CFrame.Angles(0, rng:NextNumber(-0.75, 0.75), 0) * s.out * 30
			pause(e, rng:NextNumber(1, 2.6), function() return e.aware end)
		end
		return
	end
	e.model:SetAttribute("Doing", "window")
	local s = window(e)
	if s ~= e.cover or ((s.at - e.root.Position) * FLAT).Magnitude > 1.6 then
		e.cover = s
		aim(e, false)
		go(e, s.at, 11, nil, true, true)
		if not alive(e) then return end
	end
	stance(e, "Crouch")
	e.face = e.spot
	if e.ammo < 1 then
		War.Noise:FireAllClients("clip", e.model)
		pause(e, S.ReloadTime)
		e.ammo = S.Magazine
	end
	local wait = between(E.HideTime) / e.skill
	if os.clock() - e.scaredAt < 1.5 then wait += between(E.ScaredTime) end
	if pause(e, math.max(wait, e.shotAt + S.BoltTime + 0.2 - os.clock()), function() return e.sees and far(e) < 14 end) then return end
	peek(e, s)
	if alive(e) and os.clock() - e.seenAt > 16 then e.aware, e.streak, e.notice, e.face = false, 0, 0, nil end
end
-- somebody comes looking for you when nothing happens
local function hunt(e)
	e.hunt = false
	e.model:SetAttribute("Doing", "hunt")
	go(e, e.spot, E.Walk * 1.35, function() return e.sees or os.clock() - e.scaredAt < 0.3 end)
end

local template = SS:WaitForChild("EnemySoldier")
-- place: where he stands up. more: what is different about him. gone: runs when he is dead
local function soldier(name, place, more, rest, gone)
	local m = template:Clone()
	m.Name = name
	local human, root = m.Humanoid, m.HumanoidRootPart
	human.BreakJointsOnDeath, human.RequiresNeck = false, false
	-- only his body bumps into things, so he steps up stairs and edges
	for _, n in {"Left Leg", "Right Leg", "Left Arm", "Right Arm"} do m[n].CanCollide = false end
	human.MaxHealth, human.Health = 100, 100
	human.JumpPower = 0
	human.AutoRotate = false
	for _, st in {"Climbing", "FallingDown", "Ragdoll", "Jumping", "Swimming"} do human:SetStateEnabled(Enum.HumanoidStateType[st], false) end
	m:SetAttribute("Stance", "Stand")
	m:SetAttribute("Helmet", true)
	m:PivotTo(place + Vector3.new(0, 3.1, 0))
	Rifle.give(m, true)
	m.Parent = folder
	pcall(function() root:SetNetworkOwner(nil) end)
	local now = os.clock()
	local e = {bold = rng:NextNumber() < E.Bold, model = m, human = human, root = root, stance = "Stand", aiming = false, aware = false, sees = false, spot = root.Position, seenAt = now, spotSince = now, anchor = root.Position,
		scares = 0, scaredAt = 0, want = Vector3.zero, pace = 0, vel = Vector3.zero, turn = 0, hip = 0, look = root.Orientation.Y / 180 * math.pi, sent = 99, sentAt = 0, clear = false, coverUntil = 0, sights = 0, dodgeAt = between(E.DodgeAfter), dodgeNext = 0, dodgeUntil = 0, dodge = Vector3.zero, sharp = 0, dip = 1, turnA = 0, glance = 0, glanceAt = 0, seed = rng:NextNumber(0, 500), streak = 0, ammo = S.Magazine, shotAt = 0, chargedAt = 0, notice = 0, skill = E.Skill, damage = E.Damage, sight = E.Sight, hear = E.Hear}
	for k, x in more do e[k] = x end
	table.insert(list, e)
	local before = 100
	human.HealthChanged:Connect(function(h)
		if h < before then e.vel *= 0.35 e.scares += 1 e.scaredAt = os.clock() e.aware = true end
		before = h
	end)
	human.Died:Once(function()
		table.remove(list, table.find(list, e))
		m:SetAttribute("Dead", true) m:SetAttribute("Charging", false) m:SetAttribute("Aiming", false) m:SetAttribute("Stance", "Stand")
		root.Anchored = true
		local foot = CFrame.new(ground(root.Position - Vector3.new(0, 2, 0))) * root.CFrame.Rotation
		Tween:Create(root, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {CFrame = foot * CFrame.Angles(math.rad(88), 0, 0) * CFrame.new(0, 3, 0) + Vector3.new(0, 0.6, 0)}):Play()
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end
		if gone then task.spawn(gone) end
		task.wait(rest)
		m:Destroy()
	end)
	task.spawn(function()
		while alive(e) do
			local ok, err = pcall(function() if e.aware then if not e.woke then e.woke, e.spotSince = true, os.clock() end end if e.asleep then pause(e, 1) elseif e.posts then hold(e) elseif e.hunt and not e.sees then hunt(e) elseif e.aware then fight(e) else e.woke = false wander(e) end end)
			if not ok then warn("Enemy: " .. tostring(err)) task.wait(1) end
			task.wait()
		end
	end)
	return e
end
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
	soldier("Enemy" .. n, CFrame.new(best.Position) * CFrame.Angles(0, math.pi, 0), {}, E.Respawn, function() task.wait(E.Respawn) spawnOne(n) end)
end

-- what they see: 10 times a second
task.spawn(function()
	while true do
		refresh()
		local now = os.clock()
		for _, e in list do
			if not alive(e) then continue end
			-- nobody close to the town: they don't have to think
			if e.town then
				e.asleep = true
				for _, p in Players:GetPlayers() do local r = body(p) if r and (r.Position - e.root.Position).Magnitude < 420 then e.asleep = false end end
				if e.asleep then continue end
			end
			local at, look = eye(e), (e.root.CFrame * CFrame.Angles(0, -e.glance, 0)).LookVector -- where the head points
			local seen, seenD, seenSpot
			for _, p in Players:GetPlayers() do
				local r, head, chest, c = body(p)
				if not r then continue end
				local way = head - at
				local d = way.Magnitude
				-- close by he hears or feels you, also behind him. Sneaking helps
				local st = c:GetAttribute("Stance")
				local near = e.aware and 32 or (st == "Crouch" or st == "Prone") and 7 or (r.AssemblyLinearVelocity * FLAT).Magnitude > 14 and 30 or 16
				if d > e.sight or (d > near and (way * FLAT).Unit:Dot(look) < (e.aware and 0.1 or 0.35)) then continue end
				if open(at, head) or open(at, chest) then
					if not seenD or d < seenD then seen, seenD, seenSpot = p, d, r.Position end
				end
			end
			if seen and not e.aware then
				-- he needs a moment to notice you: longer when you are far or low
				local st = seen.Character:GetAttribute("Stance")
				e.notice += 0.1 * (st == "Prone" and 0.35 or st == "Crouch" and 0.6 or 1) * math.clamp(70 / seenD, 0.5, 2.5) * e.skill
				if e.notice >= 1 then e.aware = true end
			elseif not seen then e.notice = math.max(0, e.notice - 0.03) end
			e.sees = seen ~= nil and e.aware
			if seen and e.aware then
				if e.target ~= seen or now - e.seenAt > 12 then e.streak = 0 end
				e.target, e.spot, e.seenAt = seen, seenSpot, now
				e.clear = open(at, seenSpot - Vector3.new(0, 1, 0)) -- nothing in front of you: wide open
				if (e.anchor - seenSpot).Magnitude > 14 then e.anchor, e.spotSince = seenSpot, now end
			end
			-- you aim at him: after a moment he notices, and jumps aside before you shoot
			local r, _, _, c = nil, nil, nil, nil
			if e.target then r, _, _, c = body(e.target) end
			if r and e.sees and c:GetAttribute("Aiming") then
				local way = (r.CFrame * CFrame.Angles(c:GetAttribute("Pitch") or 0, 0, 0)).LookVector
				local to = e.root.Position - (r.Position + Vector3.new(0, 1.5, 0))
				e.sights = way:Dot(to.Unit) > math.cos(math.atan2(2.6, to.Magnitude)) and e.sights + 0.1 or 0
				if e.sights >= e.dodgeAt and now > e.dodgeNext and not e.posts then
					e.sights, e.dodgeAt = 0, between(E.DodgeAfter) / e.skill
					e.dodgeNext = now + between(E.DodgeRest)
					if rng:NextNumber() < E.Dodge then
						local right = (to * FLAT).Unit:Cross(Vector3.yAxis) * (rng:NextNumber() < 0.5 and -1 or 1)
						if not clear(e.root.Position, e.root.Position + right * 5) then right = -right end
						if clear(e.root.Position, e.root.Position + right * 5) then
							e.dodge, e.dodgeUntil = right, now + rng:NextNumber(0.3, 0.5)
							e.model:SetAttribute("Dodges", (e.model:GetAttribute("Dodges") or 0) + 1)
						end
					end
				end
			else e.sights = 0 end
			if e.target and not body(e.target) then e.sees = false if now - e.seenAt > 3 then e.aware, e.target, e.streak, e.notice = false, nil, 0, 0 end end
		end
		task.wait(0.1)
	end
end)
-- the driver: gives his moves weight
game:GetService("RunService").Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	for _, e in list do
		if not alive(e) then continue end
		-- where he wants to look: at you, or where he wants to run. His eyes and shoulders go there first, his legs follow
		local to = e.face and (e.sees and e.aiming and e.target and body(e.target) or e.face)
		if typeof(to) == "Instance" then to = to.Position end
		local toWay = to and (to - e.root.Position) * FLAT
		local wish = toWay and toWay.Magnitude > 1 and toWay or not to and e.pace > 0 and e.want.Magnitude > 0.1 and e.want or nil
		if wish then
			local yaw = math.atan2(-wish.X, -wish.Z)
			if math.abs(wrap(yaw - e.look)) > 0.7 and not e.aiming then e.sharp = 1 end
			e.look = yaw
			if math.abs(wrap(yaw - e.sent)) > 0.05 and os.clock() - e.sentAt > 0.05 then e.sent, e.sentAt = yaw, os.clock() e.model:SetAttribute("Look", yaw) end
		end
		e.sharp *= math.exp(-dt * 1.3)
		-- running into a sharp turn: he drops some speed, and his weight carries him a bit further the old way
		local goal = e.want * e.pace
		local jump = os.clock() < e.dodgeUntil
		if jump then goal = (e.dodge + e.want * (e.pace > 8 and 0.8 or 0)).Unit * math.max(E.DodgeSpeed, e.pace) end
		local now = e.vel.Magnitude
		local bend = now > 2 and goal.Magnitude > 0.5 and math.acos(math.clamp(e.vel.Unit:Dot(goal.Unit), -1, 1)) or 0
		local dip = 1 - 0.42 * math.clamp((bend - 0.3) / 1.1, 0, 1)
		e.dip += (dip - e.dip) * (1 - math.exp(-dt * (dip < e.dip and 12 or 3))) -- fast down, slowly back up
		goal *= e.dip
		local grip = jump and 13 or goal.Magnitude < now and 7.5 or 4.6 -- speeding up takes a moment, braking is a bit faster
		e.vel = e.vel:Lerp(goal, 1 - math.exp(-dt * grip * (1 - 0.25 * math.clamp(bend / 1.4, 0, 1))))
		-- he doesn't walk into you: at arm's length he stops, and closer than that he steps back
		local you = e.target and body(e.target)
		if you then
			local gap = (e.root.Position - you.Position) * FLAT
			local near = gap.Magnitude
			if near < 4.2 then
				local out = near > 0.2 and gap.Unit or -e.root.CFrame.LookVector * FLAT
				local into = -e.vel:Dot(out)
				if into > 0 then e.vel += out * into end
				if near < 3.4 then e.vel += out * (3.4 - near) * 30 * dt end
			end
		end
		local speed = e.vel.Magnitude
		if speed > 0.35 then e.human.WalkSpeed = speed e.human:Move(e.vel.Unit) else e.human:Move(Vector3.zero) end
		-- down and up little by little
		e.hip += (LOW[e.stance] - e.hip) * (1 - math.exp(-dt * 8))
		if math.abs(e.human.HipHeight + e.hip) > 0.01 then e.human.HipHeight = -e.hip end
		-- turning is a spring: it eases in and out, and after a sharp turn he goes a few degrees too far and settles
		local feet = not to and speed > 1 and math.atan2(-e.vel.X, -e.vel.Z) or e.look
		local l = e.root.CFrame.LookVector
		local off = wrap(feet - math.atan2(-l.X, -l.Z))
		local w = e.aiming and 9 or 7.5
		local soft = e.aiming and 1 or 1.02 - 0.22 * math.min(1, e.sharp * 1.3)
		e.turnA += (off * w * w - e.turn * 2 * soft * w - e.turnA) * (1 - math.exp(-dt * 14))
		e.turn += e.turnA * dt
		if math.abs(e.turn) > 0.01 then e.root.CFrame *= CFrame.Angles(0, e.turn * dt, 0) end
		-- the head looks at you while he runs somewhere else, or around when he is calm
		e.glanceAt -= dt
		if e.glanceAt < 0 then
			e.glanceAt = 0.15
			local g = math.noise(os.clock() * 0.35, e.seed + 50) * 1.6
			if e.aware then
				local d = e.root.CFrame:PointToObjectSpace(e.spot)
				g = math.atan2(d.X, -d.Z)
				if math.abs(g) > 2 then g = 0 end
			end
			g = math.clamp(g, -1.15, 1.15)
			if math.abs(g - e.glance) > 0.08 then e.glance = g e.model:SetAttribute("Glance", g) end
		end
		if e.aiming and to then
			local pitch = math.atan2(to.Y - e.root.Position.Y, math.max(toWay.Magnitude, 1))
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
		if (from - head).Magnitude < e.hear and (not GRAY or from.X <= 22) then
			if not e.sees then e.spot = from - Vector3.new(0, 1.5, 0) + Vector3.new(rng:NextNumber(-4, 4), 0, rng:NextNumber(-4, 4)) e.target = e.target or player e.seenAt = math.max(e.seenAt, os.clock() - 3) end
			e.aware = true
		end
	end
end)
for i = 1, E.Count do task.delay(E.First, spawnOne, i) end

-- The battle for a town (War.Battles says who stands where). The screen looks at the attributes of its folder:
-- Left (how many), Hint (where the last ones are) and Captured
local function battle(t)
	local town, MID, B, streets = t.folder, t.mid, t.data, t.streets
	local C = S.Town
	local left = {}
	local function posts(house) -- its windows, with a place next to each one to hide
		local out = {}
		for _, p in town.Posts:GetChildren() do
			if p.Name ~= house then continue end
			for _, side in {-1, 1} do
				local function free(at) -- a floor under it and room for a soldier
					local hit = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -3.5, 0), world)
					if not hit or math.abs(hit.Position.Y - p.Position.Y) > 0.7 then return false end
					local o = OverlapParams.new() o.FilterDescendantsInstances = {folder}
					for _, x in workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 3.2, 0)), Vector3.new(1.7, 4, 1.7), o) do if x.CanCollide and x ~= workspace.Terrain then return false end end
					return true
				end
				local hide = (p.CFrame * CFrame.new(side * 3, 0, 0.1)).Position
				if free(p.Position) and free(hide) and open(p.Position + Vector3.new(0, 4.5, 0), p.Position + Vector3.new(0, 4.5, 0) + p.CFrame.LookVector * 9) then
					table.insert(out, {key = p, at = hide, peek = p.Position, out = p.CFrame.LookVector, floor = p:GetAttribute("Floor")})
				end
			end
		end
		return out
	end
	local function count()
		local n, hint = 0, {}
		for _, l in left do n += 1 if not table.find(hint, l) then table.insert(hint, l) end end
		town:SetAttribute("Hint", n <= 3 and table.concat(hint, ", ") or "")
		town:SetAttribute("Left", n)
		return n
	end
	local function captured()
		town:SetAttribute("Captured", true)
		local f = town:FindFirstChild("Flag")
		if not f then return end
		local function move(name, y, time) for _, p in f:GetChildren() do if p.Name == name then Tween:Create(p, TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {CFrame = p.CFrame + Vector3.new(0, y, 0)}):Play() end end end
		move("Enemy", -20.5, 3)
		task.wait(3.2)
		for _, p in f:GetChildren() do if p.Name == "Enemy" then p.Transparency = 1 elseif p.Name == "Yours" then p.Transparency = 0 end end
		move("Yours", 20.5, 4)
	end
	local nr = 0
	local function add(place, more, hint)
		nr += 1
		local id = nr
		more.town, more.skill, more.damage, more.sight, more.hear = t, C.Skill, C.Damage, more.sight or C.Sight, C.Hear
		left[id] = hint
		local e = soldier(B.name .. id, place, more, 30, function()
			left[id] = nil
			if count() == 0 then captured() end
		end)
		return e
	end
	local function guard(x, z, hint)
		local home = ground(MID + Vector3.new(x, 14, z))
		local all, near = {}, {}
		for _, s in streets do
			local d = ((s.at - home) * FLAT).Magnitude
			if d < 85 then table.insert(all, s) end
			if d < 45 then table.insert(near, s) end
		end
		add(CFrame.new(home) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), {spots = all, near = #near > 0 and near or all, guard = true}, hint)
	end
	-- a soldier in one of these houses. look: what his window should look at
	local used = {}
	local function shooter(houses, look, hint, sniper, floor)
		local best, bestScore, list
		look = MID + Vector3.new(look[1], 13, look[2])
		for _, h in houses do
			if used[h .. (floor or "")] then continue end
			local all = posts(h)
			for _, p in all do
				if floor and p.floor ~= floor then continue end
				local way = (look - p.peek) * FLAT
				local score = way.Unit:Dot(p.out) * 30 + rng:NextNumber(0, 25) + (p.floor == 1 and 12 or 0) + (open(p.peek + Vector3.new(0, 4.5, 0), look) and 30 or 0)
				p.watch = way.Unit:Dot(p.out) > 0.5
				if not best or score > bestScore then best, bestScore, list = p, score, all end
			end
		end
		if not best then warn("no window for " .. hint) return end
		used[best.key.Name .. (floor or "")] = true
		local same = {} -- he stays on his floor
		for _, p in list do if p.floor == best.floor then table.insert(same, p) end end
		local e = add(CFrame.lookAt(best.peek, best.peek + best.out), {posts = same, spots = {}, sniper = sniper, sight = sniper and C.SniperSight or nil}, hint)
		if sniper then
			local g = Instance.new("BillboardGui")
			g.Name, g.Size, g.LightInfluence, g.Enabled, g.StudsOffset, g.MaxDistance = "Glint", UDim2.fromScale(4.5, 4.5), 0, false, Vector3.new(0, 0.2, 0), 600
			local i = Instance.new("ImageLabel")
			i.BackgroundTransparency, i.Size, i.Image, i.ImageColor3, i.Parent = 1, UDim2.fromScale(1, 1), "rbxasset://textures/particles/sparkles_main.dds", Color3.fromRGB(255, 246, 214), g
			g.Parent = e.model.Head
			e.glint = g
		end
	end
	refresh()
	for _, g in B.guards do guard(g[1], g[2], g[3]) end
	for _, h in B.shooters do shooter(h[1], h[2], h[3], h.sniper, h.floor) task.wait() end
	town:SetAttribute("Captured", false)
	count()
	-- quiet for too long: the closest guard comes looking for you
	task.spawn(function()
		local calm = 0
		while not town:GetAttribute("Captured") do
			task.wait(1)
			local who, where
			for _, p in Players:GetPlayers() do local r = body(p) if r and ((r.Position - MID) * FLAT).Magnitude < 240 then who, where = p, r.Position end end
			local busy = who == nil
			for _, e in list do if e.town == t and alive(e) and e.sees then busy = true end end
			calm = busy and 0 or calm + 1
			if calm > C.Hunt then
				calm = 0
				local best
				for _, e in list do if e.town == t and e.guard and alive(e) and (not best or (e.root.Position - where).Magnitude < (best.root.Position - where).Magnitude) then best = e end end
				if best then best.target, best.spot, best.seenAt, best.hunt = who, where, os.clock(), true end
			end
		end
	end)
end
-- the soldiers of a town come when somebody gets close to it: that keeps the game fast
for _, t in towns do
	if not t.folder:FindFirstChild("Posts") then continue end
	t.folder:SetAttribute("Captured", false)
	t.folder:SetAttribute("Left", #t.data.guards + #t.data.shooters)
	task.spawn(function()
		while true do
			for _, p in Players:GetPlayers() do local r = body(p) if r and ((r.Position - t.mid) * FLAT).Magnitude < 520 then battle(t) return end end
			task.wait(1)
		end
	end)
end
