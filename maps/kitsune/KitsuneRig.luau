-- Moves the Moonfire Kitsune. Every part turns around its own joint and carries the parts after it.
-- Rig.new(model) reads the model once, rig:pose(...) puts it in a pose. The joints are the "Joint" attributes on its groups
local Rig = {}
Rig.__index = Rig
local sin, cos, rad, max = math.sin, math.cos, math.rad, math.max
local PARENT = {Ruff = "Body", Collar = "Ruff", Charm = "Ruff", Head = "Ruff", Jaw = "Head", EarL = "Head", EarR = "Head", Body = "", LegFLUp = "", LegFRUp = "", LegBLUp = "", LegBRUp = "",
	LegFLLow = "LegFLUp", LegFRLow = "LegFRUp", LegBLLow = "LegBLUp", LegBRLow = "LegBRUp"}
local ORDER = {"Body", "Ruff", "Collar", "Charm", "Head", "Jaw", "EarL", "EarR", "LegFLUp", "LegFLLow", "LegFRUp", "LegFRLow", "LegBLUp", "LegBLLow", "LegBRUp", "LegBRLow"}
for i = 1, 9 do
	local n = "Tail" .. i
	PARENT[n .. "Base"], PARENT[n .. "Mid"], PARENT[n .. "Tip"] = "Body", n .. "Base", n .. "Mid"
	for _, k in {"Base", "Mid", "Tip"} do table.insert(ORDER, n .. k) end
end
-- Where each tail sits in the fan: 0 is the middle, -4 and 4 are the lowest ones
local FAN = {0, 1, 2, 3, 4, -1, -2, -3, -4}

function Rig.new(model)
	local root = model:WaitForChild("Root")
	local self = setmetatable({root = root, parts = {}, info = {}, frames = {}, joints = {}}, Rig)
	local size = model:GetScale()
	for _, name in ORDER do
		local group = model:WaitForChild(name)
		self.joints[name] = group:GetAttribute("Joint") * size
		for _, p in group:GetChildren() do
			table.insert(self.parts, p)
			table.insert(self.info, {name, root.CFrame:ToObjectSpace(p.CFrame)})
		end
	end
	return self
end

-- at: where the root is, t: seconds, walk: 0 standing to 1 walking, step: how far the legs are, howl: 0 to 1
function Rig:pose(at, t, walk, step, howl)
	local still = 1 - walk
	local a = {} -- degrees: up and down, left and right, roll
	local breath, look = sin(t * 1.7), sin(t * 0.45) * sin(t * 0.21 + 1)
	local bounce = math.abs(sin(step)) * 0.14 * walk
	a.Body = {breath * 0.5 * still + sin(step * 2) * 1.2 * walk + howl * 3, sin(step) * 1.5 * walk, sin(step) * 1.5 * walk}
	a.Ruff = {breath * 1.3 * still - sin(step * 2) * 1.5 * walk + howl * 12, look * 9 * still * (1 - howl), 0}
	a.Collar = {-breath * 0.8 - howl * 3, 0, 0}
	a.Charm = {-sin(t * 1.7 - 0.6) * 2 * still + sin(step * 2 - 0.8) * 9 * walk - howl * 16, 0, sin(t * 1.2) * 2 + sin(step - 0.8) * 6 * walk}
	a.Head = {-breath * 0.8 * still + howl * 30, look * 15 * still * (1 - howl), look * 4 * still}
	a.Jaw = {-max(0, sin(t * 0.8)) * 2 - howl * 20, 0, 0}
	local flick = max(0, sin(t * 0.9) - 0.93) * 14 * sin(t * 22) -- now and then an ear twitches
	a.EarL = {howl * 16 + walk * 7 + sin(t * 1.3) * 2, 0, flick * 9}
	a.EarR = {howl * 16 + walk * 7 + sin(t * 1.3 + 1) * 2, 0, max(0, sin(t * 0.7 + 2) - 0.93) * -126 * sin(t * 22)}
	for leg, off in {LegFL = 0, LegBR = 0.25, LegFR = math.pi, LegBL = math.pi + 0.25} do
		local p = step - off
		local front = leg:sub(4, 4) == "F"
		a[leg .. "Up"] = {sin(p) * (front and 23 or 21) * walk + (front and 0 or 2 * walk), 0, 0}
		a[leg .. "Low"] = {-max(0, cos(p)) * (front and 42 or 26) * walk, 0, 0}
	end
	for i, f in FAN do
		-- a wave that goes through the fan. Neighbors move almost the same, so they don't go through each other
		local w, u = t * (1.25 + 0.5 * walk) - f * 0.38, t * 1.05 - math.abs(f) * 0.35
		local n, big = "Tail" .. i, 1 + 0.25 * walk
		a[n .. "Base"] = {sin(u) * 3.5 * big + walk * 6 + howl * 4, 0, sin(w) * 3 * big + f * (0.7 * breath * 0.5 + howl * 1.6 - walk * 0.8)}
		a[n .. "Mid"] = {sin(u - 0.7) * 5 * big + walk * 3, 0, sin(w - 0.7) * 4.5 * big}
		a[n .. "Tip"] = {sin(u - 1.4) * 8 * big + howl * 6, 0, sin(w - 1.4) * 7 * big}
	end
	local base = at * CFrame.new(0, bounce, 0)
	local moved = {[""] = base}
	for _, name in ORDER do
		local j, r = self.joints[name], a[name]
		moved[name] = moved[PARENT[name]] * CFrame.new(j) * CFrame.Angles(rad(r[1]), rad(r[2]), rad(r[3])) * CFrame.new(-j)
	end
	for i, d in self.info do self.frames[i] = moved[d[1]] * d[2] end
	workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Rig
