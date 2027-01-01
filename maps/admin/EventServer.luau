-- Events: while one runs, wild pets get hit and mutate. TrapServer starts this. What the events are is in Modules.GameEvents
return function(api)
	local Events, Kinds, wild = api.Events, api.Kinds, api.wild
	local state = Instance.new("Folder") -- the script EventShow on every screen looks at this
	state.Name = "EventState"
	state.Parent = game:GetService("ReplicatedStorage")
	local E = {state = state}
	local run = 0
	local rng = Random.new()

	-- hits one wild pet. Half of the time one in a world where somebody is
	local function hit(key)
		local event = Events.List[key]
		local free, near = {}, {}
		for _, w in ipairs(wild) do
			local _, mut = Kinds.Split(w.kind)
			if not mut and w.tier < 7 then
				table.insert(free, w)
				for _, at in ipairs(api.places()) do if at.Z >= w.zone.start and at.Z < w.zone.start + w.zone.length then table.insert(near, w) break end end
			end
		end
		local from = #near > 0 and rng:NextNumber() < 0.5 and near or free
		if #from == 0 then return end
		local w = from[rng:NextInteger(1, #from)]
		api.all("strike", key, w.model, w.pos)
		task.wait(1.1) -- the time it falls
		if not table.find(wild, w) then return end -- somebody set a trap for it
		api.mutate(w, event.Mut)
		api.near(w.zone, Kinds.Name(event.Mut, w.model.Name) .. " in the " .. w.zone.biome .. " world!")
	end
	E.hit = hit

	function E.stop()
		run += 1
		state:SetAttribute("Event", nil)
	end
	function E.start(key, minutes)
		local event = Events.List[key]
		if not event then return end
		run += 1
		local me = run
		local ends = os.clock() + minutes * 60
		state:SetAttribute("Ends", workspace:GetServerTimeNow() + minutes * 60)
		state:SetAttribute("Event", key)
		api.sayAll(event.Name .. "! Wild pets can turn " .. Kinds.Muts[event.Mut].Text .. "!")
		task.spawn(function()
			task.wait(3)
			while run == me and os.clock() < ends do
				task.spawn(hit, key)
				task.wait(event.Every)
			end
			if run == me then
				E.stop()
				api.sayAll("The " .. event.Name .. " is over.")
			end
		end)
	end
	if Events.AUTO > 0 then
		task.spawn(function()
			while true do
				task.wait(Events.AUTO * 60)
				if not state:GetAttribute("Event") then E.start(Events.Order[rng:NextInteger(1, #Events.Order)], Events.AUTO_LENGTH) end
			end
		end)
	end
	return E
end
