// Extra tools: pets, maps, sound, effects, animation. Game changes go through run_script, so the user taps Run.
const { z } = require("zod");

const hex = z.string().regex(/^#[0-9a-fA-F]{6}$/);
const path = z.string().regex(/^[\w \/]+$/).describe("Object path like Workspace/Pet");

// Shared Luau helpers
const HELPERS = `
local function C(h) return Color3.fromRGB(tonumber(h:sub(2,3),16), tonumber(h:sub(4,5),16), tonumber(h:sub(6,7),16)) end
local function part(parent, name, size, pos, color, shape)
	local p = Instance.new(shape == "wedge" and "WedgePart" or "Part")
	p.Name, p.Size, p.Position, p.Color, p.Anchored = name, size, pos, C(color), true
	p.TopSurface = Enum.SurfaceType.Studs
	p.Parent = parent
	return p
end
local function find(path)
	local o = game
	for n in path:gmatch("[^/]+") do o = assert(o:FindFirstChild(n), "Not found: " .. path) end
	return o
end
local spawnPart = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
local base = spawnPart and spawnPart.Position or Vector3.new(0, 1, 0)
`;

function pet(o) {
  return HELPERS + `
local m = Instance.new("Model") m.Name = "${o.name}"
local o = base + Vector3.new(8, 0, 0)
local function P(n, sx, sy, sz, x, y, z, c, s) return part(m, n, Vector3.new(sx, sy, sz), o + Vector3.new(x, y, z), c, s) end
local main, accent, body = "${o.color}", "${o.accent}", "${o.body}"
local w, h, d = 3, 2.5, 3.5
if body == "tall" then h, d = 3.5, 2.5 elseif body == "chunky" then w, h = 4, 3 end
local torso = P("Body", w, h, d, 0, 1 + h/2, 0, main)
m.PrimaryPart = torso
P("Belly", w - 1, h - 1, 0.2, 0, 1 + h/2 - 0.3, -d/2 - 0.1, accent)
local hy, hz = 1 + h + 1.2, -d/2 + 0.5
P("Head", 3.6, 2.8, 3, 0, hy, hz, main)
for _, s in ipairs({-1, 1}) do
	P("Eye", 0.7, 0.9, 0.2, s*0.9, hy + 0.1, hz - 1.6, "#1b1b24")
	P("Shine", 0.25, 0.25, 0.1, s*0.9 - 0.15, hy + 0.35, hz - 1.75, "#ffffff")
	P("Blush", 0.5, 0.25, 0.1, s*1.4, hy - 0.6, hz - 1.55, "#ff9bb0")
	P("Foot", 1, 1, 1.3, s*(w/2 - 0.6), 0.5, -d/2 + 0.8, accent)
	P("Foot", 1, 1, 1.3, s*(w/2 - 0.6), 0.5, d/2 - 0.8, accent)
	local ears = "${o.ears}"
	if ears == "long" then P("Ear", 0.8, 2.6, 0.6, s*1.1, hy + 2.7, hz, main)
	elseif ears == "pointed" then P("Ear", 1.2, 1.4, 0.8, s*1.2, hy + 2.1, hz, main, "wedge")
	else P("Ear", 1.2, 0.9, 0.6, s*1.3, hy + 1.85, hz, main) end
end
local tail = "${o.tail}"
if tail == "fluffy" then P("Tail", 1.6, 1.6, 2, 0, 1 + h*0.7, d/2 + 1, main) P("TailTip", 1.2, 1.2, 0.8, 0, 1 + h*0.7 + 0.4, d/2 + 2.3, accent)
elseif tail == "long" then P("Tail", 0.7, 0.7, 3, 0, 1 + h*0.5, d/2 + 1.5, accent)
else P("Tail", 1, 1, 0.8, 0, 1 + h*0.5, d/2 + 0.4, accent) end
m.Parent = workspace
`;
}

function map(o) {
  return HELPERS + `
local rng = Random.new(${o.seed})
local m = Instance.new("Model") m.Name = "${o.theme}_${o.seed}"
local size = ${o.size}
local o = base + Vector3.new(0, -1, -size/2 - 40)
local function P(n, sx, sy, sz, x, y, z, c, s) return part(m, n, Vector3.new(sx, sy, sz), o + Vector3.new(x, y, z), c, s) end
local function tree(x, z)
	local t = rng:NextInteger(5, 8)
	P("Trunk", 2, t, 2, x, t/2, z, "#8a5a32")
	P("Leaves", 7, 3, 7, x, t + 1.5, z, "#4cb848")
	P("LeavesTop", 4, 2, 4, x, t + 4, z, "#6fd45a")
end
local function house(x, z, c)
	P("Walls", 14, 9, 12, x, 4.5, z, c)
	P("Roof", 16, 2, 14, x, 10, z, "#c0453a")
	P("RoofTop", 11, 2, 9, x, 12, z, "#d9584b")
	local face = x > 0 and -7.1 or 7.1
	P("Door", 0.4, 7, 4, x + face, 3.5, z, "#6b4326")
end
if "${o.theme}" == "obby" then
	local y, z = 2, size/2
	P("Start", 14, 1, 14, 0, y, z, "#4cb848")
	z = z - 12
	for i = 1, math.floor(size / 10) do
		y = y + rng:NextInteger(0, 2)
		P("Step" .. i, rng:NextInteger(4, 7), 1, 5, rng:NextInteger(-6, 6), y, z, i % 2 == 0 and "#4f7cff" or "#ffb340")
		z = z - 9
	end
	P("Finish", 14, 1, 14, 0, y, z - 6, "#ffd83d")
else
	P("Ground", size, 2, size, 0, -1, 0, "#6cc24a")
	P("Path", 24, 0.4, size, 0, 0.2, 0, "#d9c8a0")
	if "${o.theme}" == "village" then
		local colors = {"#f2e3c2", "#a9d3f5", "#f5b9a9"}
		for z = -size/2 + 16, size/2 - 16, 28 do
			for _, s in ipairs({-1, 1}) do house(s*28, z, colors[rng:NextInteger(1, 3)]) end
		end
	else
		P("Plaza", 48, 0.5, 48, 0, 0.3, 0, "#b9bfc9")
		P("Monument", 8, 4, 8, 0, 2.5, 0, "#8d95a3")
		P("Spire", 3, 16, 3, 0, 12, 0, "#ffd83d")
	end
	for i = 1, math.floor(size / 6) do
		local s = rng:NextInteger(1, 2) == 1 and -1 or 1
		tree(s * rng:NextInteger(44, math.max(45, math.floor(size/2) - 4)), rng:NextInteger(math.floor(-size/2) + 4, math.floor(size/2) - 4))
	end
end
m.Parent = workspace
`;
}

const VFX = {
  sparkle: { rate: 20, life: 1, speed: 3, size: 0.4, accel: 0 },
  fire: { rate: 60, life: 0.8, speed: 5, size: 1.5, accel: 4 },
  smoke: { rate: 15, life: 3, speed: 2, size: 3, accel: 2 },
  coins: { rate: 25, life: 1.2, speed: 12, size: 0.6, accel: -30 },
  aura: { rate: 40, life: 1.5, speed: 1, size: 0.8, accel: 3 },
};

function vfx(o) {
  const p = VFX[o.preset];
  return HELPERS + `
local t = find("${o.target}")
if t:IsA("Model") then t = t.PrimaryPart or t:FindFirstChildWhichIsA("BasePart", true) end
assert(t and t:IsA("BasePart"), "Target needs a part")
local e = Instance.new("ParticleEmitter")
e.Name = "VFX_${o.preset}"
e.Rate, e.Lifetime, e.Speed = ${p.rate}, NumberRange.new(${p.life}), NumberRange.new(${p.speed})
e.Size = NumberSequence.new(${p.size}, 0)
e.Color = ColorSequence.new(C("${o.color}"))
e.Acceleration = Vector3.new(0, ${p.accel}, 0)
e.SpreadAngle = Vector2.new(35, 35)
e.LightEmission = ${o.preset === "smoke" ? 0 : 0.7}
e.Parent = t
`;
}

function animate(o) {
  return HELPERS + `
local t = find("${o.target}")
local s = Instance.new("Script")
s.Name = "Animate_${o.preset}"
s.Source = [==[
local t = script.Parent
local start = t:GetPivot()
local kind, speed = "${o.preset}", ${o.speed}
local time = 0
game:GetService("RunService").Heartbeat:Connect(function(dt)
	time = time + dt * speed
	if kind == "bob" then t:PivotTo(start + Vector3.new(0, math.sin(time * 3), 0))
	elseif kind == "spin" then t:PivotTo(start * CFrame.Angles(0, time * 2, 0))
	elseif kind == "sway" then t:PivotTo(start * CFrame.Angles(0, 0, math.sin(time * 2) * 0.15))
	else t:PivotTo(start + Vector3.new(0, math.abs(math.sin(time * 5)) * 2, 0)) end
end)
]==]
s.Parent = t
`;
}

async function findSfx({ query }) {
  const reply = (text) => ({ content: [{ type: "text", text }] });
  try {
    const key = process.env.SFXMINT_API_KEY;
    const res = await fetch(`https://sfxmint.com/api/v1/search?q=${encodeURIComponent(query)}&limit=5`, {
      headers: key ? { Authorization: `Bearer ${key}` } : {},
      signal: AbortSignal.timeout(20000),
    });
    const body = await res.text();
    return reply(res.ok ? body.slice(0, 4000) : `SFXMint returned ${res.status}: ${body.slice(0, 500)}`);
  } catch (e) {
    return reply("Couldn't reach SFXMint: " + e.message);
  }
}

module.exports = (server) => {
  // Reuse run_script so this file doesn't need server.js internals
  const run = (code, extra) => {
    const tool = server._registeredTools.run_script;
    return (tool.handler || tool.callback)({ code }, extra);
  };

  server.tool("make_pet", "Build a studded blocky pet in the game from choices. User taps Run", {
    name: z.string().regex(/^[\w ]+$/).default("Pet"),
    body: z.enum(["round", "tall", "chunky"]).default("round"),
    ears: z.enum(["short", "pointed", "long"]).default("pointed"),
    tail: z.enum(["stub", "fluffy", "long"]).default("fluffy"),
    color: hex.default("#f28c38"),
    accent: hex.default("#fff2df"),
  }, (o, extra) => run(pet(o), extra));

  server.tool("make_map", "Build a small studded map beside the spawn. User taps Run", {
    theme: z.enum(["village", "lobby", "obby"]),
    size: z.number().int().min(120).max(300).default(160),
    seed: z.number().int().min(1).max(99999).default(1),
  }, (o, extra) => run(map(o), extra));

  server.tool("find_sfx", "Search SFXMint for free CC0 sound effects", { query: z.string().min(1).max(100) }, findSfx);

  server.tool("make_vfx", "Add a particle effect to a part or model. User taps Run", {
    target: path,
    preset: z.enum(["sparkle", "fire", "smoke", "coins", "aura"]),
    color: hex.default("#ffd83d"),
  }, (o, extra) => run(vfx(o), extra));

  server.tool("animate", "Add a looping animation script to a model or part. User taps Run", {
    target: path,
    preset: z.enum(["bob", "spin", "sway", "bounce"]),
    speed: z.number().min(0.1).max(5).default(1),
  }, (o, extra) => run(animate(o), extra));
};
