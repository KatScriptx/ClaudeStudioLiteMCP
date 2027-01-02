-- The admin panel. Only the owner of the game and the people in ADMINS get it, and the server checks that again for every single command.
-- To add somebody: put his Roblox user id in the list, like {123456, 789}
local ADMINS = {1409958563} -- a1exsopro

return function(api)
	local data, Kinds, Events, TIERS = api.data, api.Kinds, api.Events, api.TIERS
	local MAX = 1e15
	local function isAdmin(player)
		if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then return true end
		return table.find(ADMINS, player.UserId) ~= nil
	end
	local remote = Instance.new("RemoteFunction")
	remote.Name = "AdminFunction"
	remote.Parent = game:GetService("ReplicatedStorage")

	local species = {} -- by name: {name, tier, world}
	local list = {}
	for _, sp in ipairs(api.Species) do
		if sp[9] then
			species[sp[1]] = {name = sp[1], tier = sp[2], world = sp[9]}
			table.insert(list, species[sp[1]])
		end
	end
	table.sort(list, function(a, b) if a.tier ~= b.tier then return a.tier < b.tier end return a.name < b.name end)
	local worlds = {}
	for i, z in ipairs(api.zones) do worlds[i] = z.biome end

	local function whole(n, lo, hi) return type(n) == "number" and n == n and n % 1 == 0 and n >= lo and n <= hi end
	local function kindOf(base, mut)
		return Kinds.Join(Kinds.List[base] and base or nil, Kinds.Muts[mut] and mut or nil)
	end
	-- the players a command is for
	local function targets(id)
		local out = {}
		for p, d in pairs(data) do if d.ready and not d.committing and (id == "all" or p.UserId == id) then table.insert(out, {p, d}) end end
		return out
	end
	local function who(list) return #list == 1 and list[1][1].DisplayName or #list .. " players" end
	local function after(p, d)
		api.pushAll()
		task.spawn(api.save, p, d)
	end

	local act = {}
	function act.cash(_, id, n)
		if not whole(n, -MAX, MAX) or n == 0 then return "That is not a good number." end
		local to = targets(id)
		for _, t in ipairs(to) do
			t[2].cash.Value = math.clamp(t[2].cash.Value + n, 0, MAX)
			api.say(t[1], n > 0 and "You got $" .. api.commas(n) .. "!" or "$" .. api.commas(-n) .. " was taken away.")
			if n > 0 then api.sfx(t[1], "cash") end
			after(t[1], t[2])
		end
		return (n > 0 and "Gave $" or "Took $") .. api.commas(math.abs(n)) .. (n > 0 and " to " or " from ") .. who(to), #to > 0
	end
	function act.rebirth(_, id, n)
		if n ~= 1 and n ~= -1 then return end
		local to = targets(id)
		for _, t in ipairs(to) do
			t[2].rebirths = math.clamp((t[2].rebirths or 0) + n, 0, 1000)
			if n > 0 then api.say(t[1], "You got a rebirth! More cash for every pet.") api.sfx(t[1], "rebirth") end
			after(t[1], t[2])
		end
		return (n > 0 and "+1 rebirth for " or "-1 rebirth for ") .. who(to), #to > 0
	end
	function act.speed(_, id, n)
		if not whole(n, -1000, 1000) or n == 0 then return end
		local to, now = targets(id), nil
		for _, t in ipairs(to) do
			now = api.speed(t[1], t[2], n)
			api.say(t[1], "Your speed is now " .. math.floor(now + 0.5) .. "!")
			if n > 0 then api.sfx(t[1], "upgrade") end
			after(t[1], t[2])
		end
		return #to == 1 and who(to) .. " now has " .. math.floor(now + 0.5) .. " speed" or "Changed the speed of " .. who(to), #to > 0
	end
	function act.pet(_, id, name, base, mut, count)
		local sp = species[name]
		if not sp or not whole(count, 1, 20) then return "Pick a pet first." end
		local kind, to, given = kindOf(base, mut), targets(id), 0
		for _, t in ipairs(to) do
			local p, d = t[1], t[2]
			local room = (d.big and 20 or 12) - #d.pets
			for _ = 1, math.min(count, room) do
				d.found = d.found or {}
				d.found[name] = true
				api.addPet(d, api.makePet(sp.tier, Vector3.zero, name, kind), sp.tier, name, kind)
				given += 1
			end
			if room > 0 then
				api.say(p, "You got a " .. Kinds.Name(kind, name) .. "!")
				api.sfx(p, "home")
			end
			after(p, d)
		end
		if #to > 0 and given == 0 then return "The pen is full." end
		return "Gave " .. given .. "x " .. Kinds.Name(kind, name) .. " to " .. who(to) .. (given < count * #to and " (the pen is full)" or ""), #to > 0
	end
	function act.spawn(player, _, world, name, base, mut, count)
		local sp, zone = species[name], type(world) == "number" and api.zones[world]
		if not sp or not zone or not whole(count, 1, 20) then return "Pick a pet and a world first." end
		local there = 0
		for _, w in ipairs(api.wild) do if w.zone == zone and w.leaves then there += 1 end end
		count = math.min(count, 25 - there)
		if count < 1 then return "There are enough extra pets in that world." end
		local kind = kindOf(base, mut)
		for _ = 1, count do api.spawnPet(zone, sp.tier, name, kind) end
		if sp.tier >= 5 or kind then api.sayAll("A " .. Kinds.Name(kind, name) .. " is in the " .. zone.biome .. " world!") end
		return "Spawned " .. count .. "x " .. Kinds.Name(kind, name) .. " in " .. zone.biome, true
	end
	function act.event(_, _, key, minutes)
		if not Events.List[key] or not whole(minutes, 1, 30) then return end
		api.events.start(key, minutes)
		return Events.List[key].Name .. " started for " .. minutes .. " min", true
	end
	function act.stop() api.events.stop() return "Event stopped", true end

	local function state()
		local players = {}
		for p, d in pairs(data) do
			if d.ready then table.insert(players, {id = p.UserId, name = p.DisplayName, user = p.Name, cash = d.cash.Value, rebirths = d.rebirths or 0, speed = api.WALK_SPEED + d.speed, pets = #d.pets, room = d.big and 20 or 12}) end
		end
		table.sort(players, function(a, b) return a.name < b.name end)
		return {players = players, species = list, worlds = worlds}
	end
	remote.OnServerInvoke = function(player, what, ...)
		if not isAdmin(player) or type(what) ~= "string" then return end
		local note, good
		if act[what] then
			note, good = act[what](player, ...)
			if good then print("[Admin] " .. player.Name .. ": " .. note) elseif good == false then note = "That player isn't here." end
		end
		local out = state()
		out.note, out.good = note, good == true
		return out
	end

	-- the panel itself is only ever sent to admins
	local A = {}
	function A.welcome(player)
		if not isAdmin(player) then return end
		local gui = game:GetService("ServerStorage"):FindFirstChild("AdminPanel")
		local pg = player:WaitForChild("PlayerGui", 20)
		if gui and pg and not pg:FindFirstChild("AdminPanel") then gui:Clone().Parent = pg end
	end
	return A
end
