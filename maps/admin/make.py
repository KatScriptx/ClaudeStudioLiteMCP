t=open('../trade/TrapServer.luau').read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a[:100]); t=t.replace(a,b)
one('''	tag(m.PrimaryPart, Kinds.Name(kind, info.name .. " " .. m.Name) .. "  $" .. info.value * Kinds.Mult(kind) .. "/s", kind and Kinds.List[kind].Color or info.color)
''','''	tag(m.PrimaryPart, Kinds.Name(kind, info.name .. " " .. m.Name) .. "  $" .. info.value * Kinds.Mult(kind) .. "/s", Kinds.Color(kind) or info.color)
''')
one('local function nearestWild(','''-- an event changes a pet that walks around
local function mutate(w, mut)
	local base = Kinds.Split(w.kind)
	w.kind = Kinds.Join(base, mut)
	local m, info = w.model, TIERS[w.tier]
	Kinds.Paint(m, mut)
	Kinds.Sparkle(m.PrimaryPart, mut)
	m:SetAttribute("Kind", w.kind)
	local label = m.PrimaryPart:FindFirstChildOfClass("BillboardGui").TextLabel
	label.Text = Kinds.Name(w.kind, info.name .. " " .. m.Name) .. "  $" .. info.value * Kinds.Mult(w.kind) .. "/s"
	label.TextColor3 = Kinds.Color(w.kind)
end
-- an extra pet from the admin panel. It leaves after 10 minutes, and the world keeps its own pets
local function spawnPet(zone, tier, name, kind)
	local model = makePet(tier, Vector3.zero, name, kind)
	local w = {model = model, zone = zone, tier = tier, kind = kind, pos = randomPoint(zone), goal = randomPoint(zone), rest = 0, leaves = os.clock() + 600}
	model:PivotTo(CFrame.new(w.pos + Vector3.new(0, 2.4 * TIERS[tier].size, 0)))
	table.insert(wild, w)
end

local function nearestWild(''')
one('local DAILY = 20 * 3600','''-- events (the script EventServer, what everybody sees is in the script EventShow) and the admin panel
local SSS = game:GetService("ServerScriptService")
local Events = require(RS.Modules:WaitForChild("GameEvents"))
local function sayAll(text) for player in pairs(data) do say(player, text) end end
local events = require(SSS:WaitForChild("EventServer"))({
	Events = Events, Kinds = Kinds, wild = wild, mutate = mutate, sayAll = sayAll, all = function(...) remote:FireAllClients(...) end,
	places = function() local out = {} for player in pairs(data) do local root = rootOf(player) if root then table.insert(out, root.Position) end end return out end,
	near = function(zone, text)
		for player in pairs(data) do
			local root = rootOf(player)
			if root and root.Position.Z >= zone.start and root.Position.Z < zone.start + zone.length then say(player, text) end
		end
	end,
})
local admin = require(SSS:WaitForChild("AdminServer"))({
	data = data, Kinds = Kinds, Events = Events, TIERS = TIERS, Species = PetModels.Species, zones = zones, wild = wild, events = events, say = say, sayAll = sayAll, sfx = sfx, save = save,
	addPet = addPet, makePet = makePet, spawnPet = spawnPet, pushAll = trade.pushAll,
	commas = function(n)
		local str, k = string.format("%d", n), nil
		repeat str, k = str:gsub("^(%d+)(%d%d%d)", "%1,%2") until k == 0
		return str
	end,
})

local DAILY = 20 * 3600''')
one('		trade.pushAll()\n','		trade.pushAll()\n		task.spawn(admin.welcome, player)\n')
open('TrapServer.luau','w').write(t)
