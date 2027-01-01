import shutil
B='/home/claude/maprepo/maps/bait3/'
class Ed:
    def __init__(s,n): s.t=open(B+n+'.luau').read()
    def one(s,a,b):
        assert s.t.count(a)==1,(s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def cut(s,a,b,new=''):
        assert s.t.count(a)==1,(s.t.count(a),a[:90]); i=s.t.index(a); j=s.t.index(b,i); s.t=s.t[:i]+new+s.t[j:]
S=Ed('TrapServer')
S.cut('-- a free place on the floor for the crates','-- Opens 1 to 10 crates','''-- Places on the floor where crates stand right now, so new ones land next to them. {mid, dir, w, d, player, till}
local crateSpots = {}
local function spotsTouch(a, b)
	local gap = b.mid - a.mid
	local ar, br = a.dir:Cross(Vector3.yAxis), b.dir:Cross(Vector3.yAxis)
	for _, axis in ipairs({a.dir, ar, b.dir, br}) do
		local reach = (a.w * math.abs(ar:Dot(axis)) + a.d * math.abs(a.dir:Dot(axis)) + b.w * math.abs(br:Dot(axis)) + b.d * math.abs(b.dir:Dot(axis))) / 2
		if math.abs(gap:Dot(axis)) >= reach - 0.1 then return false end
	end
	return true
end

-- a free place on the floor: in front of the player, else behind the crates that are there, else next to him. Gives the spot and how many rows it is back
local function crateSpot(root, n)
	local cols = n <= 3 and n or 5
	local rows = math.ceil(n / cols)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	local from = Vector3.new(root.Position.X, TOP, root.Position.Z)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local chars = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(chars, p.Character) end end
	params.FilterDescendantsInstances = chars
	local now = os.clock()
	for i = #crateSpots, 1, -1 do if crateSpots[i].till < now then table.remove(crateSpots, i) end end
	for pass = 1, 2 do -- first a really empty place, then one with only things you can walk through
		for _, turn in ipairs({0, 40, -40, 80, -80, 125, -125, 180}) do
			local dir = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(look)
			for back = 0, turn == 0 and 5 or 2 do
				local spot = {mid = from + dir * (11 + back * 7 + (rows - 1) * 3.5), dir = dir, w = cols * 6.2, d = rows * 7}
				local free = true
				for _, other in ipairs(crateSpots) do if spotsTouch(spot, other) then free = false break end end
				if free then
					local box = spot.mid + Vector3.new(0, 4.5, 0)
					for _, p in ipairs(workspace:GetPartBoundsInBox(CFrame.lookAt(box, box + dir), Vector3.new(spot.w + 3, 6, spot.d), params)) do
						if p.CanCollide or pass == 1 and p.Transparency < 1 then free = false break end
					end
				end
				if free then return spot, back end
			end
		end
	end
	return {mid = from + look * (11 + (rows - 1) * 3.5), dir = look, w = cols * 6.2, d = rows * 7}, 0
end
local function crateSpotsGone(player)
	local had = false
	for i = #crateSpots, 1, -1 do if crateSpots[i].player == player then table.remove(crateSpots, i) had = true end end
	return had
end

''')
S.one('	local at, dir = crateSpot(root, n)\n','''	local spot, back = crateSpot(root, n)
	spot.player, spot.till = player, os.clock() + 15 + n * 0.6
	table.insert(crateSpots, spot)
	for _, s in ipairs(crateSpots) do if s.player == player then s.till = math.max(s.till, spot.till) end end -- they stay until the last ones are done
''')
S.one('left = d.crates[kind], at = at, dir = dir, camera = safe})','left = d.crates[kind], at = spot.mid - spot.dir * (spot.d - 7) / 2, dir = spot.dir, back = back, camera = safe})')
S.one('''	if action == "upgrade" then
		local nextCage = CAGES[d.cage + 1]
''','''	if action == "collected" then
		-- he picked up his crates: everybody sees that
		if crateSpotsGone(player) then remote:FireAllClients("collected", player.UserId) end
		return
	end
	if action == "upgrade" then
		local nextCage = CAGES[d.cage + 1]
''')
S.one('	data[player] = nil\n	showPen(d.slot)\n','	data[player] = nil\n	crateSpotsGone(player)\n	showPen(d.slot)\n')
open('TrapServer.luau','w').write(S.t)

C=Ed('CrateShow')
C.one('''local function make(class, props, parent)
''','''-- {sound, how loud, speed, where it starts}. All are free to use: Roblox's own, Pro Sound Effects, and SFXMint (CC0)
local SOUNDS = {
	fall = {"rbxasset://sounds/swoosh.wav", 0.3, 0.8, 0},
	land = {"rbxassetid://9120871246", 0.35, 1, 0.48}, -- a wood log
	shake = {"rbxassetid://9120921318", 1.3, 1, 0.4}, -- rattling wood
	boing = {"rbxassetid://75198513397313", 2.5, 1.15, 0}, -- the lid
	pop = {"rbxassetid://132676875202671", 0.45, 1, 0},
	rare = {"rbxassetid://91975674162777", 0.5, 1, 0},
	secret = {"rbxassetid://92299772821202", 1, 1, 0},
	magic = {"rbxassetid://111710648282134", 0.9, 1.2, 0.2},
	collect = {"rbxassetid://98938715566015", 0.3, 1, 0},
}

local function make(class, props, parent)
''')
C.one('''-- a list of {part, where, size}. move puts''','''-- plays a sound at a place in the world, so you also hear other players' crates, but softer
local function sound(name, at, loud, speed, looped)
	local s = SOUNDS[name]
	local p = part(Vector3.one, CFrame.new(at), WHITE, {Transparency = 1, Name = "Sound"})
	local o = make("Sound", {SoundId = s[1], Volume = s[2] * (loud or 1), PlaybackSpeed = s[3] * (speed or 1), RollOffMinDistance = 35, RollOffMaxDistance = 160, RollOffMode = Enum.RollOffMode.InverseTapered, Looped = looped == true}, p)
	o:Play()
	if s[4] > 0 then o.TimePosition = s[4] end
	if not looped then task.delay(5, function() p:Destroy() end) end
	return o, p
end
task.spawn(function()
	local all = {}
	for _, s in pairs(SOUNDS) do table.insert(all, make("Sound", {SoundId = s[1]}, folder)) end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(all) end)
end)

-- a list of {part, where, size}. move puts''')
C.cut('local shows = {} -- one for each player\n','	-- the best one opens last\n','''local MOST = 30 -- crates of one player at the same time
local STAY = 12 -- seconds they stay after the last one opened
local keep = false -- AGAIN was tapped: the camera stays until the next crates come
local shows = {} -- for each player a list: every time he opens some, they come to the ones that are still there
local function collect(id)
	local any
	for _, s in ipairs(table.clone(shows[id] or {})) do any = s.stop() or any end
	return any
end
local function open(info)
	local mine = info.player == player.UserId
	if not mine and (cam.CFrame.Position - info.at).Magnitude > SEE then return end
	local all = shows[info.player] or {}
	shows[info.player] = all
	local me = {count = #info.got, dir = info.dir, cols = #info.got <= 3 and #info.got or 5}
	local count = me.count
	for i = #all, 1, -1 do -- too many: the oldest ones go to the player
		count += all[i].count
		if count > MOST then all[i].stop() end
	end
	table.insert(all, me)
	if mine then noButtons() end

''')
C.one('		crates[i] = {\n','		local line = (info.back or 0) + row\n		crates[i] = {\n')
C.one('up = 5.6 + row * 4.4,','up = 5.6 + (line > 0 and 4.4 + math.min(line - 1, 4) * 1.5 or 0),')
C.cut('	if mine and info.camera then\n','	local started = os.clock()\n','''	if mine and info.camera then
		-- everything in the same direction has to fit
		local lines, wide = (info.back or 0) + rows, cols
		for _, s in ipairs(all) do if s.dir:Dot(info.dir) > 0.99 then wide = math.max(wide, s.cols) end end
		local front = info.at - info.dir * (info.back or 0) * 7
		local one = lines == 1 and wide == 1
		local mid = front + info.dir * ((lines - 1) * 3.5) + V(0, lines > 1 and 4.6 or one and 5.2 or 3.4, 0)
		local from = front - info.dir * (11 + wide * 2.7 + math.max(0, lines - 2) * 1.5) + V(0, lines > 1 and 19 + (lines - 2) * 5 or one and 8.5 or 9 + wide, 0)
			+ (one and info.dir:Cross(V(0, 6, 0)) or V(0, 0, 0)) -- one crate: from the side, so that you are not in front of it
		takeCamera(CFrame.lookAt(from, mid))
	end

''')
C.one('''	local ending, buttons
	local link
''','''	local ending, buttons
	local link
	local middle = info.at + info.dir * ((rows - 1) * 3.5) + V(0, 2, 0)
	local rattle, rattleAt = nil, nil
	me.done = started + lastOpen
	sound("fall", middle)
''')
C.cut('	function me.stop(now)\n','	local function popOpen(c)\n','''	function me.stop(now)
		if now then
			link:Disconnect()
			if rattleAt then rattleAt:Destroy() end
			for _, c in ipairs(crates) do clear(c.body) clear(c.lid) if c.list then clear(c.list) end c.glow:Destroy() if c.sign then c.sign:Destroy() end end
			local k = table.find(all, me)
			if k then table.remove(all, k) end
			if #all == 0 and shows[info.player] == all then
				shows[info.player] = nil
				if mine and not keep then noButtons() giveCamera() end
			end
		elseif not ending then
			ending = os.clock()
			for i = 0, math.min(n, 4) - 1 do task.delay(0.12 + i * 0.07, sound, "collect", middle, 1 / math.sqrt(math.min(n, 4)), 1 + i * 0.12) end
			for _, c in ipairs(crates) do if c.sign then c.sign:Destroy() c.sign = nil end end
			return true
		end
	end

''')
C.one('''		local at = c.cf.Position
		splash(at + V(0, 3.4, 0)''','''		local at = c.cf.Position
		-- each one a bit higher than the one before
		sound("boing", at, many and 0.5 or 1, 0.95 + math.random() * 0.15)
		sound("pop", at, 1, many and 0.9 + c.turn * 0.06 or 0.95 + c.turn * 0.12)
		if c.bait.Tier >= 5 then sound("secret", at) sound("magic", at) elseif c.bait.Tier == 4 then sound("rare", at, many and 0.7 or 1) end
		splash(at + V(0, 3.4, 0)''')
C.one('		glow.Color = crates[i].color\n','		crates[i].turn = i\n		glow.Color = crates[i].color\n')
C.one('					c.landed = true\n','					c.landed = true\n					sound("land", c.cf.Position, 1 / math.sqrt(n), 0.9 + math.random() * 0.25)\n')
C.one('		for _, c in ipairs(crates) do\n			local s = t - c.drop\n','		local shaking = 0\n		for _, c in ipairs(crates) do\n			local s = t - c.drop\n')
C.one('				local a = k * k\n','				local a = k * k\n				shaking = math.max(shaking, a)\n')
i=C.t.index('		if not mine then\n			if t > lastOpen + 3'); j=C.t.index('			buttons = true\n',i)
C.t=C.t[:i]+'''		-- one rattle for all of them, louder and faster until the last one is open
		if shaking > 0.02 and not ending then
			if not rattle then rattle, rattleAt = sound("shake", middle, 0, 1, true) end
			rattle.Volume, rattle.PlaybackSpeed = SOUNDS.shake[2] * (0.15 + 0.85 * shaking), SOUNDS.shake[3] * (0.9 + 0.35 * shaking)
			if rattle.TimePosition > 2.2 then rattle.TimePosition = SOUNDS.shake[4] end -- the start of it is silent
		elseif rattle then
			rattle.Volume = math.max(0, rattle.Volume - dt * 5)
		end
		-- the newest ones decide when all are done
		if ending then return end
		local done = 0
		for _, s in ipairs(all) do done = math.max(done, s.done) end
		if os.clock() > done + STAY then
			me.stop()
		elseif mine and all[#all] == me and os.clock() > done + 0.75 and not buttons then
'''+C.t[j:]
C.one('			ok.Activated:Connect(function() me.stop() end)\n','''			ok.Activated:Connect(function()
				noButtons()
				collect(player.UserId)
				RS.TrapEvent:FireServer("collected")
			end)
''')
C.one('''					busy = true
					local state = hud:InvokeServer("open:" .. info.crate .. ":" .. again)
''','''					busy = true
					local state
					if cost > 0 and player.leaderstats.Cash.Value < cost then
						state = {note = true}
					else
						keep = true
						collect(player.UserId) -- these are yours, now the next ones
						RS.TrapEvent:FireServer("collected")
						state = hud:InvokeServer("open:" .. info.crate .. ":" .. again)
						keep = false
						task.delay(1, function() if not shows[player.UserId] then noButtons() giveCamera() end end)
					end
''')
C.cut('		elseif t > lastOpen + 12 then\n','		end\n	end)\nend\n')
C.one('if kind == "opened" then open(info) elseif','if kind == "opened" then open(info) elseif kind == "collected" then collect(info) elseif')
open('CrateShow.luau','w').write(C.t)
for n in ('TrapHud','ShopItems','Baits'): shutil.copy(B+n+'.luau',n+'.luau')
