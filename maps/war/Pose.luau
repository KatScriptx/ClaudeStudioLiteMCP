-- How a blocky R6 soldier moves. Used by WarPoses for everybody on the screen.
-- step(s, dt, i) looks at what he does and moves the springs and the feet on. solve(s) gives the Transform of every joint.
-- Feet: a foot on the ground stays exactly where it is until the next step. The body moves over it, like with real legs.
-- Hands: the rifle gets a place first, then both hands reach for it.
local Pose = {}
local sin, cos, rad, max, min, abs, pi, exp, clamp = math.sin, math.cos, math.rad, math.max, math.min, math.abs, math.pi, math.exp, math.clamp
local A = CFrame.Angles
local V = Vector3.new
local FLAT3 = V(1, 0, 1)
local BIG = 1.25 -- the rifle of a soldier is this much bigger than the one in Rifle
local GRIP, BOLT, CLIP = V(0, -0.37, 0.42) * BIG, V(0.27, -0.2, 0.36) * BIG, V(0, 0.05, -0.2) * BIG
local FLAT = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
local RIGHT = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
local LEFT = CFrame.new(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
local TAU = pi * 2
Pose.Base = CFrame.new(0, 0, -0.9) -- where the rifle is without any pose

local function mix(a, b, k) return a + (b - a) * k end
local function ease(x) x = clamp(x, 0, 1) return x * x * (3 - 2 * x) end
local function wrap(a) return (a + pi) % TAU - pi end
local function hump(x) return x > 0 and x < 1 and sin(x * pi) or 0 end -- up and down again
local function flat(x) return x > 0 and x < 1 and ease(min(x, 1 - x) * 5) or 0 end -- quickly up, stays, down
-- slow wandering between -1 and 1, different for every soldier
local function drift(t, seed) return (sin(t * 0.9 + seed) + sin(t * 1.73 + seed * 2.3) * 0.6 + sin(t * 2.9 + seed * 4.1) * 0.3) / 1.9 end

-- a soldier who does nothing
function Pose.new(seed)
	return {aim = 0, run = 0, walk = 0, crouch = 0, prone = 0, charge = 0, push = 0, dead = 0, leanF = 0, leanR = 0, glance = 0, twist = 0, pitch = 0, flinch = 0, side = 1, bolt = 0, load = 0, slide = 0, kick = 0, bob = 0,
		phase = 0, t = (seed or 0) * 7, seed = seed or 0, speeds = {}, rate = 0, ground = -3, feet = {}, cf = CFrame.new(), steps = 0, sway = 0, gunX = 0, gunY = 0}
end

-- a damped spring. loose below 1 goes a bit too far and comes back
local function spring(s, name, want, fast, loose, dt)
	local v = s.speeds[name] or 0
	for _ = 1, 2 do
		local h = dt / 2
		v += ((want - s[name]) * fast * fast - v * 2 * loose * fast) * h
		s[name] += v * h
	end
	s.speeds[name] = v
end

-- where a foot rests when he stands still, seen from the body. Right is 1, left is -1
local function home(s, side)
	local x, z, h = 0.52, side > 0 and 0.12 or -0.1, 0
	z = mix(z, side > 0 and 0.5 or -0.5, s.aim) x = mix(x, 0.6, s.aim)
	-- low: the left foot in front, the right knee on the ground
	x = mix(x, side > 0 and 0.62 or 0.55, s.crouch) z = mix(z, side > 0 and 1.45 or -0.95, s.crouch) h = (side > 0 and 0.34 or 0) * s.crouch
	return V(x * side, 0, z), h
end

-- i: cf (root), vel, ground (height of the floor), look (yaw he wants to face), glance, stance, aiming, charging, dead, pitch,
-- shot, load, stab, hit (seconds since), loadTime
function Pose.step(s, dt, i)
	local vel = i.vel * FLAT3
	local speed = i.dead and 0 or vel.Magnitude
	s.t += dt
	s.cf = i.cf
	s.ground = i.ground - i.cf.Position.Y
	local function go(name, want, fast) s[name] += (want - s[name]) * (1 - exp(-dt * fast)) end
	local moving = speed > 1.1
	go("walk", clamp(speed / 4, 0, 1), 10)
	go("run", clamp((speed - 7.5) / 6, 0, 1), 7)
	spring(s, "crouch", i.stance == "Crouch" and 1 or 0, 11, 0.85, dt)
	spring(s, "aim", i.aiming and 1 or 0, 13, 0.8, dt)
	go("prone", i.stance == "Prone" and 1 or 0, 9)
	go("charge", i.charging and 1 or 0, 8)
	go("dead", i.dead and 1 or 0, 9)
	go("pitch", i.pitch or 0, 12)

	-- leaning into starting, braking and turning
	s.smooth = (s.smooth or vel):Lerp(vel, 1 - exp(-dt * 5))
	local l = i.cf.LookVector
	local yaw = math.atan2(-l.X, -l.Z)
	local turn = A(0, yaw, 0)
	local push = turn:Inverse() * (vel - s.smooth)
	spring(s, "leanF", clamp(-push.Z * 0.045, -0.3, 0.34), 8, 0.7, dt)
	spring(s, "leanR", clamp(-push.X * 0.05, -0.36, 0.36), 8, 0.7, dt)
	-- turning: the eyes first, then the shoulders, the feet last
	s.rate += (wrap(yaw - (s.yaw or yaw)) / max(dt, 1 / 240) - s.rate) * (1 - exp(-dt * 12))
	s.yaw = yaw
	local lead = i.look and -wrap(i.look - yaw) or clamp(-s.rate * 0.12, -0.6, 0.6) -- to the right is plus
	if i.dead then lead = 0 end
	local big = clamp((abs(lead) - 0.3) / 0.5, 0, 1)
	local glance = (i.glance or 0) + drift(s.t * 0.5, s.seed) * (moving and 0.1 or 0.3)
	spring(s, "glance", clamp(glance + (lead - glance) * big, -1.3, 1.3), 13, 0.8, dt)
	spring(s, "twist", clamp(lead * 0.6, -0.85, 0.85), 9.5, 0.75, dt)

	-- things that happen once
	local b = ((i.shot or 9) - 0.3) / 0.8
	s.bolt, s.slide = flat(b), hump(b)
	s.kick = (i.shot or 9) < 0.5 and exp(-i.shot * 11) * min(1, i.shot * 40) or 0
	local lo = (i.load or 99) / (i.loadTime or 2.7)
	s.load = flat(lo)
	if s.load > 0 then s.slide = abs(sin(lo * pi * 3)) end
	local u = i.stab or 9
	s.push = u > 0.7 and 0 or u < 0.13 and ease(u / 0.13) or ease(1 - (u - 0.25) / 0.45)
	s.flinch = (i.hit or 9) < 0.5 and exp(-i.hit * 7) * min(1, i.hit * 25) * (1 - s.dead) or 0

	-- the steps
	local quick = clamp((speed - 3) / 12, 0, 1)
	local across = speed > 0.5 and abs((turn:Inverse() * vel.Unit).X) or 0 -- 1 when he goes sideways: shorter steps
	local time = mix(0.84, 0.6, quick) * mix(1, 0.82, s.crouch) * mix(1, 0.72, across)
	local duty = mix(0.62, 0.42, s.run) -- how much of the time a foot is on the ground
	s.time, s.duty = time, duty
	if moving then
		if not s.moving then -- the foot that is behind goes first
			local way = vel.Unit
			local fr, fl = s.feet[1], s.feet[-1]
			if fr and fl then s.phase = (fr.pos - fl.pos):Dot(way) < 0 and duty or (duty + 0.5) % 1 end
		end
		s.phase = (s.phase + dt / time) % 1
	end
	s.moving = moving
	local here = i.cf.Position * FLAT3
	for _, side in {1, -1} do
		local rest, restH = home(s, side)
		local spot = here + turn * rest
		local f = s.feet[side]
		if not f or (f.pos - here).Magnitude > 6 then f = {pos = spot, h = restH, yaw = yaw, t = 1} s.feet[side] = f end
		local other = s.feet[-side]
		if moving then
			f.t = 1
			local p = (s.phase + (side > 0 and 0 or 0.5)) % 1
			if p < duty then
				if f.air then f.air = false s.steps += 1 end
				f.h += (0 - f.h) * (1 - exp(-dt * 30))
			else
				local k = (p - duty) / (1 - duty)
				if not f.air then f.air, f.from, f.k0, f.h0 = true, f.pos, k, f.h end
				k = clamp((k - f.k0) / max(1 - f.k0, 0.15), 0, 1)
				-- where it lands: in front of where the body will be by then
				local wide = mix(0.46, 0.3, s.run)
				local land = here + turn * V(wide * side, 0, 0) + vel * ((1 - k) * (1 - f.k0) * (1 - duty) * time + duty * time * 0.43)
				-- the legs never cross
				local p2 = turn:Inverse() * (land - here)
				land = here + turn * V(side * max(p2.X * side, 0.24), 0, p2.Z)
				f.pos = f.from:Lerp(land, ease(k))
				f.h = mix(f.h0, 0, k) + sin(pi * k ^ 0.85) * mix(0.26, 0.62, s.run)
				f.yaw += wrap(yaw - f.yaw) * (1 - exp(-dt * 14))
			end
		else
			-- standing: one foot at a time steps back to its place when he turned or stopped
			local far, off = (spot - f.pos).Magnitude, abs(wrap(yaw - f.yaw))
			if f.air then f.air = false f.t, f.from, f.h0, f.y0 = 0.25, f.pos, f.h, f.yaw end
			if f.t >= 1 and (far > 0.42 or off > 0.5 or abs(f.h - restH) > 0.15) and (not other or other.t > 0.75) then f.t, f.from, f.h0, f.y0 = 0, f.pos, f.h, f.yaw end
			if f.t < 1 then
				f.t = min(1, f.t + dt / mix(0.27, 0.2, clamp(far - 0.5, 0, 1)))
				local k = ease(f.t)
				f.pos = f.from:Lerp(spot, k)
				f.h = mix(f.h0, restH, k) + sin(pi * f.t) * min(0.3, 0.1 + far * 0.2)
				f.yaw = f.y0 + wrap(yaw - f.y0) * k
				if f.t >= 1 then s.steps += 1 end
			end
		end
	end
	-- the rifle is heavy: it comes a bit later than the body
	local m = s.phase * TAU
	spring(s, "gunX", sin(m) * mix(0.07, 0.2, s.run) * s.walk, 11, 0.6, dt)
	spring(s, "gunY", cos((s.phase - duty / 2) * TAU * 2) * mix(0.03, 0.1, s.run) * s.walk, 16, 0.6, dt)
end

-- the rifle, seen from the torso. grip: where the right hand is, way: where the barrel points
local function hold(grip, way, up)
	local r = CFrame.lookAt(Vector3.zero, way, up or Vector3.yAxis)
	return r + (grip - r * GRIP)
end
-- turns the arm so the hand gets to the goal. The shoulder moves along a bit when it is too far or too close
local function reach(side, goal)
	local pivot, rest = V(side, 0.5, 0), V(0.5 * side, -1.4, 0)
	local way = goal - pivot
	local far = way.Magnitude
	local shift = way.Unit * clamp(far - 1.45, -0.45, 0.5)
	local a, b = rest.Unit, way.Unit
	local axis = a:Cross(b)
	local turn = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(clamp(a:Dot(b), -1, 1))) or CFrame.identity
	return turn + shift
end

function Pose.solve(s)
	local aim, run, walk, crouch, prone, charge, push, dead = s.aim, s.run, s.walk, s.crouch, s.prone, s.charge, s.push, s.dead
	local up = (1 - prone) * (1 - dead)
	local t, still = s.t, 1 - walk
	local m = s.phase * TAU
	local swing = sin(m + 0.3) -- plus: the right foot is in front
	local breath = sin(t * mix(1.7, 2.6, charge))
	local stand = still * (1 - crouch) * (1 - aim)

	-- the body. It is lowest when a running foot takes the weight, and highest when a walking leg is straight
	local beat = cos((s.phase - s.duty / 2) * TAU * 2)
	local bob = (beat * mix(0.05, -0.17, run) - mix(0.05, 0.16, run)) * walk
	local hips = rad(34) * aim * (1 - charge) + rad(40) * charge - rad(34) * push
	local yaw = hips + s.twist + rad(mix(5, 10, run)) * swing * walk * (1 - aim) + drift(t * 0.35, s.seed + 3) * rad(7) * stand
	yaw *= up
	local lean = (rad(5) * walk + rad(12) * run) * (1 - aim * 0.7) + rad(27) * charge + rad(14) * push + rad(20) * crouch * (1 - aim * 0.5) + rad(6) * aim + breath * rad(1.3) * still
	lean = (lean + s.leanF - rad(20) * s.flinch - rad(5) * s.kick + beat * rad(2.5) * run * walk) * up
	local roll = (s.leanR - rad(mix(2, 3.5, run)) * swing * walk + s.flinch * rad(12) * s.side + drift(t * 0.3, s.seed) * rad(2.2) * stand) * up
	local shiftX = (drift(t * 0.3, s.seed) * 0.12 * stand - 0.07 * sin(m) * walk * (1 - run)) * up
	local M = CFrame.new(shiftX, (bob - 0.1 * s.flinch - 0.06 * aim - 0.35 * push) * up - 0.35 * prone, (0.25 * s.flinch + 0.12 * s.kick - 0.35 * charge - 1.3 * push - 0.35 * crouch * (1 - aim * 0.6)) * up)
		* A(-lean - rad(86) * prone, 0, 0) * A(0, -yaw, 0) * A(0, 0, roll)
	local back = M.Rotation:Inverse()

	-- the head stays level and looks where the soldier looks. Aiming, it lies on the rifle
	local look = (s.pitch + drift(t * 0.8, s.seed + 9) * rad(0.5) * aim) * up
	local free = (1 - aim) * (1 - charge)
	local nod = drift(t * 0.45, s.seed + 5) * rad(5) * still * free - rad(3) * walk * free
	local H = A(look + nod - rad(4) * charge - rad(8) * aim, -s.glance * free - s.twist * (1 - free), 0) * A(0, 0, -rad(12) * aim + roll * 0.3)
	local N = dead > 0 and A(rad(-12), rad(38), rad(14)) or back * (prone > 0.5 and CFrame.identity or H)
	N += V(0.05 * aim, -0.05 * aim - 0.1 * crouch, -0.1 * charge - 0.1 * crouch)

	-- the rifle: standing, running, hiding, aiming, charging
	local gaze = A(0, -s.twist, 0)
	local sag = breath * 0.025 * still
	local ready = hold(V(0.5, -0.72 + sag + s.gunY, -0.92), V(-0.66, 0.1, -0.74))
	local running = hold(V(0.42 + s.gunX, -0.62 + s.gunY, -0.98), V(-0.66 + s.gunX * 0.5, 0.52, -0.54))
	local hide = hold(V(0.42, -0.6 + sag, -1.02), V(-0.3, 0.88, -0.36 + drift(t * 0.5, s.seed + 2) * 0.05))
	local wobble = A(drift(t * 1.1, s.seed + 11) * rad(0.7), drift(t * 0.9, s.seed + 13) * rad(0.9), 0)
	local ahead = back * gaze * wobble * V(0, sin(look + s.kick * 0.16), -cos(look))
	local aiming = hold(V(0.05, 1.0 - 0.05 * s.kick, -0.86 + 0.28 * s.kick), ahead, back * V(0, 1, 0))
	local low = back * gaze * V(0, mix(0.16, 0.06, push), -1)
	local charging = hold(V(0.98, -0.62 + s.gunY * 1.4, -0.3) + low * (1.05 * push), low, back * V(0, 1, 0))
	local G = ready:Lerp(running, max(run, walk * 0.35)):Lerp(hide, clamp(crouch, 0, 1)):Lerp(aiming, clamp(max(aim, prone), 0, 1.05)):Lerp(charging, charge)
	local fore = mix(mix(mix(1.3, 1.25, run), 1.15, crouch), mix(1.3, 1.65, charge), clamp(max(aim, charge), 0, 1))
	-- working the bolt and loading: the rifle tips over and the right hand goes there
	local busy = max(s.bolt, s.load)
	G = G * CFrame.new(0, -0.1 * busy, 0) * A(rad(-9) * s.bolt + rad(12) * s.load, 0, rad(-16) * busy)
	local hand = GRIP:Lerp(BOLT + V(0, 0, 0.34 * s.slide), s.bolt):Lerp(CLIP + V(0, 0.45 * s.slide, 0), s.load)
	if dead > 0 then G = G:Lerp(CFrame.new(2.1, 0.1, 0.38) * A(rad(-90), 0, 0) * A(0, 0, rad(80)), dead) end
	local RA, LA = reach(1, G * hand), reach(-1, G * (GRIP + V(0, 0, -fore)))
	if dead > 0 then RA, LA = RA:Lerp(A(rad(-8), 0, rad(58)), dead), LA:Lerp(A(rad(-6), 0, rad(-96)), dead) end

	-- the legs go from the hips to where the feet are
	local toRoot = A(0, -(s.yaw or 0), 0)
	local here = s.cf.Position * FLAT3
	local function leg(side)
		local L
		local top = V(0.5 * side, -1, 0) -- the middle of the top of the leg, from the torso
		local f = s.feet[side]
		if f and dead < 1 and prone < 1 then
			local hip = M * top
			local p = toRoot * (f.pos - here)
			local foot = V(p.X, s.ground + f.h, p.Z - 1.3 * push * (side < 0 and 1 or 0))
			-- low above the ground the leg goes up into the body, and keeps its direction steady
			local from = V(hip.X, max(hip.Y, foot.Y + 1.35), hip.Z)
			local down = (foot - from).Unit
			local far = (foot - hip).Magnitude
			local middle = far > 2.28 and hip + (foot - hip).Unit * 1.28 or foot - down
			local fy = clamp(wrap(f.yaw - (s.yaw or 0)), -1.2, 1.2)
			local yv = -down
			local x = yv:Cross(V(sin(fy), 0, cos(fy))).Unit
			local R = back * CFrame.fromMatrix(Vector3.zero, x, yv, x:Cross(yv))
			L = R + (M:Inverse() * middle - V(side, -1, 0) - R * V(-0.5 * side, -1, 0))
		end
		if prone > 0 then local lie = A(swing * side * rad(16) * walk, 0, rad(7) * side) L = L and L:Lerp(lie, prone) or lie end
		if dead > 0 then local lie = side > 0 and A(rad(28), 0, rad(9)) or A(rad(-4), 0, rad(-16)) L = L and L:Lerp(lie, dead) or lie end
		return L or CFrame.identity
	end
	local function joint(k, c) return k:Inverse() * c * k end
	return {R = joint(FLAT, M), N = joint(FLAT, N), RS = joint(RIGHT, RA), LS = joint(LEFT, LA), RH = joint(RIGHT, leg(1)), LH = joint(LEFT, leg(-1)), G = Pose.Base:Inverse() * G}, M, N, RA, LA, leg(1), leg(-1), G
end
-- sitting in the truck. kind: "Driver" has his hands on the wheel and the rifle on his back, the others hold it. steer: -1 to 1
function Pose.sit(kind, steer, seed)
	local t = os.clock() + (seed or 0)
	local drives = kind == "Driver"
	local M = A(rad(drives and -2 or 1) + sin(t * 2.1) * rad(0.6), 0, rad(-2.5) * steer)
	local N = A(rad(-2), -steer * 0.45 + (drives and 0 or drift(t * 0.3, seed or 0) * 0.5), 0)
	local G, RA, LA
	if drives then
		G = CFrame.new(0, 0.05, 1.3) * A(0, 0, rad(-28)) * A(rad(90), 0, 0)
		local wheel = CFrame.new(0, 0.05, -2) * A(rad(57), 0, 0) * A(0, -steer * 0.8, 0)
		RA, LA = reach(1, wheel * V(0.82, 0, -0.1)), reach(-1, wheel * V(-0.82, 0, -0.1))
	else
		G = hold(V(0.46, -0.42, -1.02), V(-0.42, 0.84, -0.34))
		RA, LA = reach(1, G * GRIP), reach(-1, G * (GRIP + V(0, 0, -1.15)))
	end
	local function joint(k, c) return k:Inverse() * c * k end
	return {R = joint(FLAT, M), N = joint(FLAT, N), RS = joint(RIGHT, RA), LS = joint(LEFT, LA), RH = joint(RIGHT, A(rad(88), 0, rad(3))), LH = joint(LEFT, A(rad(88), 0, rad(-3))), G = Pose.Base:Inverse() * G}
end
return Pose
