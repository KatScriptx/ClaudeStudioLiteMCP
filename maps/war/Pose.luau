-- Works out how a blocky R6 soldier stands. Both hands really hold the rifle: first the rifle gets a place, then the arms reach for it.
-- solve(state) gives the Transform of every joint. state numbers go from 0 to 1, angles are in radians
local Pose = {}
local sin, cos, rad, max, min, abs = math.sin, math.cos, math.rad, math.max, math.min, math.abs
local A = CFrame.Angles
local V = Vector3.new
local BIG = 1.25 -- the rifle of a soldier is this much bigger than the one in Rifle
local GRIP, BOLT, CLIP = V(0, -0.37, 0.42) * BIG, V(0.27, -0.2, 0.36) * BIG, V(0, 0.05, -0.2) * BIG
local FLAT = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
local RIGHT = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0)
local LEFT = CFrame.new(0, 0, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0)
Pose.Base = CFrame.new(0, 0, -0.9) -- where the rifle is without any pose

-- the rifle, seen from the torso. grip: where the right hand is, way: where the barrel points
local function hold(grip, way, up)
	local r = CFrame.lookAt(Vector3.zero, way, up or Vector3.yAxis)
	return r + (grip - r * GRIP)
end
-- turns the arm so the hand gets to the goal. The shoulder moves along a bit when it is too far
local function reach(side, goal)
	local pivot, rest = V(side, 0.5, 0), V(0.5 * side, -1.4, 0)
	local way = goal - pivot
	local far = way.Magnitude
	local shift = way.Unit * math.clamp(far - 1.45, -0.25, 0.55)
	local a, b = rest.Unit, way.Unit
	local axis = a:Cross(b)
	local turn = axis.Magnitude > 1e-4 and CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(a:Dot(b), -1, 1))) or CFrame.identity
	return turn + shift
end
local function mix(a, b, k) return a + (b - a) * k end

function Pose.solve(s)
	local aim, run, walk, crouch, prone, charge, push, dead = s.aim, s.run, s.walk, s.crouch, s.prone, s.charge, s.push, s.dead
	local up = (1 - prone) * (1 - dead)
	local p, t = s.phase, s.t
	local swing, lift = sin(p), cos(p)
	local breath = sin(t * 1.9)

	-- the body
	local yaw = rad(38) * aim * (1 - charge) + rad(52) * charge - rad(34) * push + rad(9) * swing * walk * (1 - aim) * (1 - charge)
	yaw *= up
	local hips = yaw -- the legs follow this, the shoulders are further in a turn
	local twist = s.twist * up
	yaw += twist
	local lean = s.leanF + (rad(7) * walk + rad(13) * run) * (1 - aim * 0.8) + rad(20) * charge + rad(22) * push + rad(24) * crouch * (1 - aim * 0.6) + rad(5) * aim + breath * rad(1) * (1 - walk)
	lean = lean * up - rad(16) * s.flinch * up
	local roll = (s.leanR + rad(3) * swing * walk + s.flinch * rad(9) * s.side) * up
	local bob = abs(lift) * mix(0.1, 0.26, run) * walk - 0.08 * walk - crouch * 0.1 - push * 0.35
	local M = CFrame.new(0, bob * up - 0.35 * prone, -(0.5 * charge + 1.5 * push) * up + 0.3 * s.flinch) * A(-lean - rad(86) * prone, 0, 0) * A(0, -yaw, 0) * A(0, 0, roll)
	local Rt = M.Rotation
	local back = Rt:Inverse()

	-- the head looks where the soldier looks, and lies on the rifle when aiming
	local look = s.pitch * up
	local free = (1 - aim) * (1 - charge)
	local turn = -s.glance * free - twist * (1 - free)
	local gaze = A(0, -twist, 0) -- the rifle points where the shoulders go
	local H = A(look - rad(10) * charge + rad(8) * aim * -1, turn, 0) * A(0, 0, -rad(13) * aim)
	local N = dead > 0 and A(rad(-12), rad(38), rad(14)) or (prone > 0.5 and back * A(0, 0, 0) or back * H)
	N += V(0.05 * aim, -0.05 * aim - 0.12 * crouch, -0.1 * charge - 0.12 * crouch)

	-- the rifle: walking, running, hiding, aiming, charging
	local ready = hold(V(0.8, -0.5 + breath * 0.02, -0.75), V(-0.8, 0.38, -0.46))
	local running = hold(V(0.74, -0.4, -0.84) + V(0.05 * swing, 0.1 * abs(lift), 0), V(-0.64, 0.7, -0.32))
	local hide = hold(V(0.62, -0.62, -0.95), V(-0.38, 0.9, -0.2))
	local ahead = back * gaze * V(0, sin(look), -cos(look))
	local aiming = hold(V(0.05, 1.0, -0.86), ahead, back * V(0, 1, 0))
	local low = back * gaze * V(0, mix(0.1, 0.02, push), -1)
	local charging = hold(V(0.66, -0.5, -0.74) + back * V(0, 0.06 * lift, 0) + low * (1.05 * push), low, back * V(0, 1, 0))
	local G = ready:Lerp(running, max(run, walk * 0.3)):Lerp(hide, crouch):Lerp(aiming, max(aim, prone)):Lerp(charging, charge)
	local fore = mix(mix(mix(1.45, 1.5, run), 1.2, crouch), 1.3, max(aim, charge))
	-- working the bolt and loading: the rifle tips over and the right hand goes there
	local busy = max(s.bolt, s.load)
	G = G * CFrame.new(0, -0.1 * busy, 0) * A(rad(-9) * s.bolt + rad(12) * s.load, 0, rad(-16) * busy)
	local hand = GRIP:Lerp(BOLT + V(0, 0, 0.34 * s.slide), s.bolt):Lerp(CLIP + V(0, 0.45 * s.slide, 0), s.load)
	if dead > 0 then G = G:Lerp(CFrame.new(2.1, 0.1, 0.38) * A(rad(-90), 0, 0) * A(0, 0, rad(80)) * CFrame.new(0, 0, 0), dead) end

	local RA, LA = reach(1, G * hand), reach(-1, G * (GRIP + V(0, 0, -fore)))
	if dead > 0 then RA, LA = RA:Lerp(A(rad(-8), 0, rad(58)), dead), LA:Lerp(A(rad(-6), 0, rad(-96)), dead) end

	-- the legs stay under the soldier when the body turns or leans. The one in the air gets lifted
	-- leaning into a turn goes through the whole body, down to the feet
	local stand = back * A(-s.leanF * 0.4, 0, s.leanR * 0.85 * up) * A(0, -hips * 0.55 * (1 - walk) - s.heading * 0.85 - twist * 0.15, 0)
	local big = rad(mix(30, 47, run)) * walk
	local function leg(side)
		local k = swing * side
		local a = k * big - side * rad(9) * aim * (1 - walk) - side * rad(5) * (1 - walk) * (1 - aim)
		a = mix(a, side * -rad(40), push) -- a big step into the stab
		local raise = max(0, lift * side) * mix(0.16, 0.42, run) * walk
		-- crouching: the legs go up into the body, one in front and one behind
		a = mix(a, a * 0.6 + rad(side > 0 and -48 or 56), crouch)
		raise += (side > 0 and 0.86 or 0.95) * crouch
		local L = (stand * A(a, 0, 0)) + V(0, raise, (side > 0 and 0.1 or -0.25) * crouch)
		if prone > 0 then L = L:Lerp(A(k * rad(16) * walk, 0, rad(7) * side), prone) end
		if dead > 0 then L = L:Lerp(side > 0 and A(rad(28), 0, rad(9)) or A(rad(-4), 0, rad(-16)), dead) end
		return L
	end
	local function joint(k, m) return k:Inverse() * m * k end
	return {R = joint(FLAT, M), N = joint(FLAT, N), RS = joint(RIGHT, RA), LS = joint(LEFT, LA), RH = joint(RIGHT, leg(1)), LH = joint(LEFT, leg(-1)), G = Pose.Base:Inverse() * G}
end
-- a soldier who does nothing
function Pose.rest() return {aim = 0, run = 0, walk = 0, crouch = 0, prone = 0, charge = 0, push = 0, dead = 0, leanF = 0, leanR = 0, glance = 0, twist = 0, heading = 0, phase = 0, t = 0, pitch = 0, flinch = 0, side = 1, bolt = 0, load = 0, slide = 0} end
return Pose
