-- just enough of Roblox's Vector3 and CFrame to run War/Pose outside the game
local V = {} V.__index = function(a, k)
	if k == "Magnitude" then return math.sqrt(a.X * a.X + a.Y * a.Y + a.Z * a.Z) elseif k == "Unit" then local m = a.Magnitude return V.new(a.X / m, a.Y / m, a.Z / m) end
	return rawget(V, k)
end
function V.new(x, y, z) return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, V) end
V.__add = function(a, b) return V.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return V.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__unm = function(a) return V.new(-a.X, -a.Y, -a.Z) end
V.__mul = function(a, b) if type(a) == "number" then a, b = b, a end if type(b) == "number" then return V.new(a.X * b, a.Y * b, a.Z * b) end return V.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
V.__div = function(a, b) return V.new(a.X / b, a.Y / b, a.Z / b) end
function V.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function V.Cross(a, b) return V.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
function V.Lerp(a, b, t) return a + (b - a) * t end
V.zero, V.yAxis = V.new(), V.new(0, 1, 0)
local C = {}
local function make(p, m) return setmetatable({p = p, m = m}, C) end
local I = {1, 0, 0, 0, 1, 0, 0, 0, 1}
C.__index = function(a, k)
	local m = a.m
	if k == "Position" then return a.p elseif k == "Rotation" then return make(V.new(), m) elseif k == "LookVector" then return V.new(-m[3], -m[6], -m[9]) elseif k == "UpVector" then return V.new(m[2], m[5], m[8]) elseif k == "RightVector" then return V.new(m[1], m[4], m[7]) end
	return rawget(C, k)
end
local function mul(a, b) local r = {} for i = 0, 2 do for j = 1, 3 do r[i * 3 + j] = a[i * 3 + 1] * b[j] + a[i * 3 + 2] * b[3 + j] + a[i * 3 + 3] * b[6 + j] end end return r end
local function app(m, v) return V.new(m[1] * v.X + m[2] * v.Y + m[3] * v.Z, m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z) end
C.__mul = function(a, b) if getmetatable(b) == V then return app(a.m, b) + a.p end return make(app(a.m, b.p) + a.p, mul(a.m, b.m)) end
C.__add = function(a, v) return make(a.p + v, a.m) end
C.__sub = function(a, v) return make(a.p - v, a.m) end
function C.new(x, y, z, ...) if x == nil then return make(V.new(), I) end if type(x) == "table" then return make(x, I) end local r = {...} return make(V.new(x, y, z), #r == 9 and r or I) end
function C.Inverse(a) local m = a.m local t = {m[1], m[4], m[7], m[2], m[5], m[8], m[3], m[6], m[9]} return make(-app(t, a.p), t) end
function C.fromMatrix(p, x, y, z) return make(p, {x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z}) end
function C.Angles(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	return make(V.new(), mul(mul({1, 0, 0, 0, cx, -sx, 0, sx, cx}, {cy, 0, sy, 0, 1, 0, -sy, 0, cy}), {cz, -sz, 0, sz, cz, 0, 0, 0, 1}))
end
function C.fromAxisAngle(u, a) local c, s = math.cos(a), math.sin(a) local t = 1 - c local x, y, z = u.X, u.Y, u.Z
	return make(V.new(), {t * x * x + c, t * x * y - s * z, t * x * z + s * y, t * x * y + s * z, t * y * y + c, t * y * z - s * x, t * x * z - s * y, t * y * z + s * x, t * z * z + c}) end
function C.lookAt(a, b, up) local z = (a - b).Unit local x = (up or V.yAxis):Cross(z) x = x.Magnitude > 1e-6 and x.Unit or V.new(1, 0, 0) return C.fromMatrix(a, x, z:Cross(x), z) end
function C.Lerp(a, b, t)
	local r = mul(C.Inverse(make(V.new(), a.m)).m, b.m)
	local ang = math.acos(math.max(-1, math.min(1, (r[1] + r[5] + r[9] - 1) / 2)))
	local rot = make(V.new(), I)
	if ang > 1e-5 then local ax = V.new(r[8] - r[6], r[3] - r[7], r[4] - r[2]) if ax.Magnitude > 1e-6 then rot = C.fromAxisAngle(ax.Unit, ang * t) end end
	return make(a.p:Lerp(b.p, t), mul(a.m, rot.m))
end
C.identity = C.new()
return {V = V, C = C}
