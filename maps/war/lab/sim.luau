local R = require("./roblox")
local Vector3, CFrame = R.V, R.C
local Pose = require("./PoseLab")
local V = Vector3.new
local pi = math.pi
local function wrap(a) return (a + pi) % (2 * pi) - pi end
-- the same driver as WarEnemies
local function run(name, len, plan)
	local e = {pos = V(0, 3, 0), yaw = 0, vel = V(), turn = 0, turnA = 0, dip = 1, sharp = 0, look = 0, hip = 0}
	local s = Pose.new(1.3)
	local dt, slide, slideN, worst, deep, gap = 1 / 30, 0, 0, 0, 0, 0
	local prev, lastQ, snap, snapName = {}, {}, 0, ""
	for n = 0, len * 30 do
		local t = n * dt
		local o = {want = V(), pace = 0, stance = "Stand"}
		plan(t, o, e)
		local wish = o.face or (o.pace > 0 and o.want) or nil
		if wish then local y = math.atan2(-wish.X, -wish.Z) if math.abs(wrap(y - e.look)) > 0.7 and not o.aiming then e.sharp = 1 end e.look = y end
		for _ = 1, 2 do
			local h = dt / 2
			e.sharp *= math.exp(-h * 1.3)
			local goal, now = o.want * o.pace, e.vel.Magnitude
			local bend = now > 2 and goal.Magnitude > 0.5 and math.acos(math.clamp(e.vel.Unit:Dot(goal.Unit), -1, 1)) or 0
			local dip = 1 - 0.42 * math.clamp((bend - 0.3) / 1.1, 0, 1)
			e.dip += (dip - e.dip) * (1 - math.exp(-h * (dip < e.dip and 12 or 3)))
			goal *= e.dip
			e.vel = e.vel:Lerp(goal, 1 - math.exp(-h * (goal.Magnitude < now and 7.5 or 4.6) * (1 - 0.25 * math.clamp(bend / 1.4, 0, 1))))
			if e.vel.Magnitude > 0.35 then e.pos += e.vel * h end
			e.hip += ((o.stance == "Crouch" and 1.5 or 0) - e.hip) * (1 - math.exp(-h * 8))
			local feet = not o.face and e.vel.Magnitude > 1 and math.atan2(-e.vel.X, -e.vel.Z) or e.look
			local off = wrap(feet - e.yaw)
			local w = o.aiming and 9 or 7.5
			local soft = o.aiming and 1 or 1.02 - 0.22 * math.min(1, e.sharp * 1.3)
			e.turnA += (off * w * w - e.turn * 2 * soft * w - e.turnA) * (1 - math.exp(-h * 14))
			e.turn += e.turnA * h
			e.yaw += e.turn * h
		end
		local cf = CFrame.new(V(e.pos.X, 3 - e.hip, e.pos.Z)) * CFrame.Angles(0, e.yaw, 0)
		Pose.step(s, dt, {cf = cf, vel = e.vel.Magnitude > 0.35 and e.vel or V(), ground = 0, look = e.look, stance = o.stance, aiming = o.aiming, charging = o.charging, shot = o.shot, stab = o.stab, hit = o.hit, load = o.load, glance = o.glance})
		local _, M, N, RA, LA, RL, LL, G = Pose.solve(s)
		local T = cf * M
		local parts = {T, T * CFrame.new(0, 1, 0) * N * CFrame.new(0, 0.5, 0), T * CFrame.new(1, 0.5, 0) * RA * CFrame.new(0.5, -0.5, 0), T * CFrame.new(-1, 0.5, 0) * LA * CFrame.new(-0.5, -0.5, 0),
			T * CFrame.new(1, -1, 0) * RL * CFrame.new(-0.5, -1, 0), T * CFrame.new(-1, -1, 0) * LL * CFrame.new(0.5, -1, 0), T * G}
		-- real numbers: does the sole slide while it is on the ground, how far is it from the ground, how fast does anything snap
		for k, side in {[5] = 1, [6] = -1} do
			local sole = parts[k] * V(0, -1, 0)
			local f = s.feet[side]
			local planted = not f.air and f.t >= 1 and f.h < 0.02
			if planted and prev[k] then
				local d = ((sole - prev[k]) * V(1, 0, 1)).Magnitude / dt
				slide += d slideN += 1 worst = math.max(worst, d)
				deep = math.min(deep, sole.Y) gap = math.max(gap, sole.Y)
			end
			prev[k] = planted and sole or nil
		end
		for k, p in parts do
			if lastQ[k] then
				local r = (lastQ[k]:Inverse() * p).m
				local a = math.deg(math.acos(math.clamp((r[1] + r[5] + r[9] - 1) / 2, -1, 1))) / dt
				if a > snap then snap, snapName = a, k .. "@" .. string.format("%.2f", t) end
			end
			lastQ[k] = p
		end
		for k, p in parts do local m = p.m print("F", name, n, k, string.format("%.3f %.3f %.3f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f %.4f", p.p.X, p.p.Y, p.p.Z, m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9])) end
	end
	print("S", name, string.format("slide avg %.2f worst %.2f  sole %.2f..%.2f  fastest turn %.0f deg/s part %s", slide / math.max(slideN, 1), worst, deep, gap, snap, snapName))
end
local F, B, RT, LF = V(0, 0, -1), V(0, 0, 1), V(1, 0, 0), V(-1, 0, 0)
run("walk", 4, function(t, o) if t > 0.5 and t < 3 then o.want, o.pace = F, 6 end end)
run("run", 4, function(t, o) if t > 0.3 and t < 2.8 then o.want, o.pace = F, 15 * math.clamp((2.9 - t) * 2.2, 0.3, 1) end end)
run("turn90", 3, function(t, o) o.want, o.pace = t < 1.3 and F or RT, 15 end)
run("turn180", 3.2, function(t, o) o.want, o.pace = t < 1.3 and F or B, 15 end)
run("spot", 3, function(t, o) o.face = t < 0.5 and F or V(1, 0, 0.5) end)
run("peek", 4.5, function(t, o) o.face = F o.stance = (t < 1.2 or t > 3.3) and "Crouch" or "Stand" o.aiming = t > 1.1 and t < 3.3 o.shot = t > 2.4 and t - 2.4 or nil end)
run("strafe", 3, function(t, o) o.face, o.aiming = F, true if t > 0.4 and t < 2.2 then o.want, o.pace = LF, 5.5 end end)
run("sneak", 3.5, function(t, o) o.face, o.stance = F, "Crouch" if t > 0.6 and t < 2.8 then o.want, o.pace = RT, 5 end end)
run("charge", 2.6, function(t, o) o.charging = t > 0.2 if t > 0.5 and t < 1.9 then o.want, o.pace = F, 19.5 end o.stab = t > 1.75 and t - 1.75 or nil end)
run("back", 3, function(t, o) o.face, o.aiming = F, true if t > 0.4 and t < 2.3 then o.want, o.pace = B, 6 end end)
