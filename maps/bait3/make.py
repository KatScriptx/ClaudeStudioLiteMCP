B='/home/claude/maprepo/maps/bait2/'
class Ed:
    def __init__(s,n): s.t=open(B+n+'.luau').read()
    def one(s,a,b):
        assert s.t.count(a)==1,(s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def cut(s,a,b,new=''):
        assert s.t.count(a)==1,(s.t.count(a),a[:90]); i=s.t.index(a); j=s.t.index(b,i); s.t=s.t[:i]+new+s.t[j:]
S=Ed('TrapServer')
S.cut('-- Opens a crate: first one you already have','-- the Kitsune comes to somebody with a Moon Berry','''-- a free place on the floor for the crates: in front of the player, or else next to him
local function crateSpot(root, n)
	local cols = n <= 3 and n or 5
	local rows = math.ceil(n / cols)
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.zAxis
	local from = Vector3.new(root.Position.X, TOP, root.Position.Z)
	local params = OverlapParams.new()
	params.RespectCanCollide = true
	params.FilterType = Enum.RaycastFilterType.Exclude
	local chars = {}
	for _, p in ipairs(Players:GetPlayers()) do if p.Character then table.insert(chars, p.Character) end end
	params.FilterDescendantsInstances = chars
	for _, turn in ipairs({0, 40, -40, 80, -80, 125, -125, 180}) do
		local dir = CFrame.Angles(0, math.rad(turn), 0):VectorToWorldSpace(look)
		local mid = from + dir * (11 + (rows - 1) * 3.5) + Vector3.new(0, 4.5, 0)
		if #workspace:GetPartBoundsInBox(CFrame.lookAt(mid, mid + dir), Vector3.new(cols * 6.2 + 3, 6, rows * 7), params) == 0 then return from + dir * 11, dir end
	end
	return from + look * 11, look
end

-- Opens 1 to 10 crates: first the ones you already have, for the others you pay. The script CrateShow lets it look good
local function openCrates(player, d, root, kind, n)
	local crate = Baits.Crates[kind]
	n = tonumber(n)
	if not (crate and d.ready and root and n and n >= 1 and n <= 10 and n % 1 == 0) or os.clock() - (d.openedAt or 0) < 1 then return end
	if d.trap or d.carry then return "Finish catching your pet first!" end
	local have = math.min(d.crates[kind] or 0, n)
	local cost = (n - have) * (crate.Cash or 0)
	if have < n and not crate.Cash then return "Get a " .. crate.Name .. " in the Shop first." end
	if d.cash.Value < cost then return "Not enough cash yet." end
	d.crates[kind] = (d.crates[kind] or 0) - have
	d.cash.Value -= cost
	d.openedAt = os.clock()
	local got, best = {}, nil
	local most = Baits.NEED[#Baits.NEED]
	for i = 1, n do
		local roll, key = rng:NextNumber() * 100, crate.Secret[1]
		for _, item in ipairs(crate.Items) do
			if roll < item[2] then key = item[1] break end
			roll -= item[2]
		end
		local bait, before = Baits.List[key], d.lures[key] or 0
		local spare = before >= most and Baits.SPARE[bait.Tier] or nil
		if spare then d.cash.Value += spare else d.lures[key] = before + 1 end
		if not d.using then d.using = key end
		got[i] = {key = key, before = before, count = d.lures[key], spare = spare}
		if not best or bait.Tier > best.Tier then best = bait end
	end
	local at, dir = crateSpot(root, n)
	local safe = true -- with a guardian running around you need your own camera
	for _, z in ipairs(zones) do if z.chasing and root.Position.Z > z.start - LAND and root.Position.Z < z.start + z.length + LAND then safe = false end end
	remote:FireAllClients("opened", {player = player.UserId, crate = kind, got = got, left = d.crates[kind], at = at, dir = dir, camera = safe})
	if best.Tier >= 5 then
		task.delay(3 + n * 0.3, function() for other in pairs(data) do say(other, player.DisplayName .. " got a " .. best.Name:upper() .. " from a crate!") end end)
	end
end

''')
S.one('''		note = openCrate(player, d, action:sub(6))
''','''		local kind, n = action:match("^open:(%a+):(%d+)$")
		if kind then note = openCrates(player, d, root, kind, n) end
''')
open('TrapServer.luau','w').write(S.t)

H=Ed('TrapHud')
H.cut('				local have = item.Crate and item.Amount == 1 and','				t.Text = (item.Count and','''				local have = item.Crate and myCrates[item.Crate] or 0
				local canOpen = item.Crate and not item.Cash and have >= (item.Amount > 1 and 2 or 1) -- Golden Crates you already bought
				if item.Crate and not item.Cash and state and state.shop.noRandom then soon = true end -- this player may not buy random things
				if canOpen then soon = false end
				paint(b, owned and {"FFE36B", "FF9F14"} or soon and {"8C9BB8", "4C5A78"} or {"C9FF92", "66E63C", "2FB21F"})
				if canOpen then t.Text = "OPEN " .. (item.Amount > 1 and math.min(have, 10) or 1) return end
				if item.Cash then
					local cost = math.max(0, item.Amount - have) * item.Cash
					t.Text = os.clock() < poor and "Not enough!" or item.Amount .. "x  " .. (cost > 0 and "$" .. commas(cost) or "FREE!")
					return
				end
''')
H.cut('				if item.Crate and item.Amount == 1 and (myCrates','				elseif item.Id == 0 then','''				local have = item.Crate and myCrates[item.Crate] or 0
				if item.Cash then
					if cashValue.Value < math.max(0, item.Amount - have) * item.Cash then poor = os.clock() + 1.5 t.Text = "Not enough!" else call("open:" .. item.Crate .. ":" .. item.Amount) end
				elseif item.Crate and have >= (item.Amount > 1 and 2 or 1) then
					call("open:" .. item.Crate .. ":" .. (item.Amount > 1 and math.min(have, 10) or 1))
''')
H.one('''		RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind) if kind == "opened" then task.delay(0.2, call, "state") end end)
''','')
H.one('Shop = {robux, fillShop}, Baits = {bag, fillBag}}\n','''Shop = {robux, fillShop}, Baits = {bag, fillBag}}
	-- crates open on the floor, so the windows go away
	RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, info)
		if kind ~= "opened" or info.player ~= player.UserId then return end
		open = nil
		for _, m in pairs(mine) do m[1].hide() end
		task.delay(0.3, call, "state")
	end)
''')
open('TrapHud.luau','w').write(H.t)
I=Ed('ShopItems')
I.one('''		wood1 = {Kind = "crate", Cash = 500, Name = "Bait Crate", Crate = "wood", Amount = 1},
''','''		wood1 = {Kind = "crate", Cash = 500, Name = "Bait Crate", Crate = "wood", Amount = 1},
		wood3 = {Kind = "crate", Cash = 500, Name = "3 Bait Crates", Crate = "wood", Amount = 3},
		wood10 = {Kind = "crate", Cash = 500, Name = "10 Bait Crates", Crate = "wood", Amount = 10},
''')
open('ShopItems.luau','w').write(I.t)
J=Ed('Baits'); J.one('Buy = {"wood1"}','Buy = {"wood1", "wood3", "wood10"}'); open('Baits.luau','w').write(J.t)
