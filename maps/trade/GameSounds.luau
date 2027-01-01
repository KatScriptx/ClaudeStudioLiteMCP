-- Every sound in the game except the crates (those are in CrateShow). Turn things up or down in SOUNDS.
-- All sounds are free to use: Roblox's own, Pro Sound Effects, and SFXMint (CC0).
-- TrapServer sends "sfx" and a name for things that only you hear. The rest is heard by everybody nearby
local RS, Run = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local player = game:GetService("Players").LocalPlayer
local remote = RS:WaitForChild("TrapEvent")
local map = workspace:WaitForChild("TrapMap")
local MASTER = 1 -- 0.5 makes everything half as loud
local CLICK_LOUD = 0.22

-- {sound, how loud, speed, second where it starts}
local SOUNDS = {
	click = {9112751731, CLICK_LOUD, 1.1, 0.05}, -- a cute little bubble
	no = {92746228622205, 1.3, 1, 0},
	-- the trap
	set = {9125405369, 1.3, 1, 0.14}, -- a rope under tension
	slamWood = {9120871246, 0.32, 0.9, 0.48},
	slamMetal = {9126003568, 0.28, 0.9, 0.48},
	thud = {75933898077522, 3, 0.9, 0},
	catch = {92299772821202, 0.9, 1, 0},
	miss = {92746228622205, 1.6, 0.75, 0},
	calm = {9120921318, 1.1, 1.15, 0.4}, -- the pet shakes the trap
	calmed = {132676875202671, 0.4, 1.1, 0},
	-- pets and cash
	home = {91975674162777, 0.55, 1, 0},
	lost = {92746228622205, 1.6, 0.6, 0},
	steal = {139884340107342, 0.7, 1.2, 0},
	stolen = {84368590644686, 0.5, 1, 0},
	cash = {102557144914102, 4, 1, 0.1},
	coin = {98938715566015, 0.4, 1, 0},
	upgrade = {101414155440266, 1.5, 1, 0},
	rebirth = {91975674162777, 0.6, 0.75, 0},
	buy = {79265118434163, 5, 1, 0},
	-- trading
	ask = {92299772821202, 0.8, 1.3, 0},
	traded = {79265118434163, 5, 1.1, 0},
	potion = {111710648282134, 1.1, 0.9, 0.2},
	away = {92299772821202, 0.7, 1.2, 0},
	caught = {91731770085593, 2.5, 0.9, 0},
	-- guardians
	snore = {9114663862, 0.3, 0.8, 0.2},
	stir = {9113634952, 2, 0.8, 0},
	step = {75933898077522, 2.2, 0.8, 0},
	visit = {111710648282134, 1.2, 1.2, 0.2},
}
local ROAR = {
	Bull = {9113627181, 2.2, 0.9, 0.22},
	Gorilla = {9114630281, 1.3, 0.85, 0.07},
	SunLion = {9116302511, 0.9, 0.95, 0.08},
	Crocodile = {9120042606, 1, 0.7, 0.44},
	FrostMammoth = {9114300941, 1.4, 0.8, 0.17},
	EmberDragon = {9113980319, 2.4, 0.7, 0.12},
	BrambleBear = {9120038597, 0.5, 0.8, 0.4},
}

-- where: nothing = only in your ears, a Vector3 = a place in the world, a part = it moves along
local function play(s, where, loud, speed, far)
	if type(s) == "string" then s = SOUNDS[s] end
	local o = Instance.new("Sound")
	o.SoundId, o.Volume, o.PlaybackSpeed = "rbxassetid://" .. s[1], s[2] * (loud or 1) * MASTER, s[3] * (speed or 1)
	o.RollOffMode, o.RollOffMinDistance, o.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, (far or 160) * 0.2, far or 160
	local holder = o
	if typeof(where) == "Vector3" then
		holder = Instance.new("Part")
		holder.Name, holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.Transparency, holder.Size, holder.Position = "SoundSpot", true, false, false, false, 1, Vector3.one, where
		o.Parent = holder
		holder.Parent = workspace
	else
		o.Parent = where or SoundService
	end
	o:Play()
	if s[4] > 0 then o.TimePosition = s[4] end
	task.delay(6, function() holder:Destroy() end)
	return o
end

-- load them when you join, so the first one isn't late
task.spawn(function()
	local all = {}
	for _, list in ipairs({SOUNDS, ROAR}) do
		for _, s in pairs(list) do
			local o = Instance.new("Sound")
			o.SoundId = "rbxassetid://" .. s[1]
			table.insert(all, o)
		end
	end
	pcall(function() game:GetService("ContentProvider"):PreloadAsync(all) end)
end)

-- every button clicks
local pg = player:WaitForChild("PlayerGui")
local lastClick = 0
local function button(b)
	if not b:IsA("GuiButton") or b:FindFirstAncestor("TouchGui") then return end
	b.Activated:Connect(function()
		if os.clock() - lastClick < 0.05 then return end
		lastClick = os.clock()
		play("click", nil, 1, 0.94 + math.random() * 0.12)
	end)
end
pg.DescendantAdded:Connect(button)
for _, b in ipairs(pg:GetDescendants()) do button(b) end

-- things TrapServer tells us
local rattle
local function rattling(on)
	if on and not rattle then
		rattle = play("calm")
		rattle.Looped = true
	elseif not on and rattle then
		rattle:Destroy()
		rattle = nil
	end
end
remote.OnClientEvent:Connect(function(kind, data, more)
	if kind == "sfx" then
		if SOUNDS[data] then play(data, nil, more) end
		if data == "cash" then play("coin") end
	elseif kind == "ui" then
		rattling(data.button == "CALM IT!")
	elseif kind == "visit" then
		play("visit", data)
	end
end)

-- traps in the world: one is set up, or it falls down
map.ChildAdded:Connect(function(o)
	if o.Name == "Cage" and o:IsA("Model") then
		play("set", o:GetPivot().Position, 1, 0.95 + math.random() * 0.1)
	elseif o.Name == "CageDust" then
		play(o:GetAttribute("Metal") and "slamMetal" or "slamWood", o.Position)
		play("thud", o.Position)
	end
end)

-- guardians: they snore, mumble, roar and stomp
local guards = {}
local function guard(look)
	local kind = look:GetAttribute("Kind")
	local link = look:WaitForChild("Guard", 20)
	if not (link and ROAR[kind]) then return end
	local big = look:GetAttribute("Scale") or 1
	table.insert(guards, {kind = kind, link = link, state = "sleep", breath = math.random() * 4, walked = 0, deep = math.clamp(1.15 - big * 0.12, 0.7, 1.1)})
end
local looks = workspace:WaitForChild("GuardianLooks")
looks.ChildAdded:Connect(guard)
for _, look in ipairs(looks:GetChildren()) do task.spawn(guard, look) end

Run.Heartbeat:Connect(function(dt)
	if rattle and rattle.TimePosition > 2.2 then rattle.TimePosition = SOUNDS.calm[4] end -- its start is silent
	local cam = workspace.CurrentCamera
	local ear = cam and cam.CFrame.Position or Vector3.zero
	for _, g in ipairs(guards) do
		local torso = g.link.Value
		if not (torso and torso.Parent) then continue end
		local state = torso:GetAttribute("State") or "sleep"
		if state ~= g.state then
			g.state = state
			if state == "wake" then
				-- its mouth opens half a second after it starts getting up
				task.delay(0.5, function() if torso.Parent then play(ROAR[g.kind], torso, 1, 0.97 + math.random() * 0.06, 320) end end)
			elseif state == "stir" then
				play("stir", torso, 1, g.deep)
			end
		end
		if state == "sleep" then
			g.breath -= dt
			if g.breath <= 0 then
				g.breath = 4.2 + math.random() * 0.8
				if (torso.Position - ear).Magnitude < 90 then play("snore", torso, 1, g.deep, 90) end
			end
		elseif state == "chase" or state == "return" then
			local step = g.last and ((torso.Position - g.last) * Vector3.new(1, 0, 1)).Magnitude or 0
			if step < 20 then g.walked += step end
			if g.walked > 9 then
				g.walked = 0
				play("step", torso, state == "chase" and 1 or 0.5, g.deep * (0.92 + math.random() * 0.16), 200)
			end
		end
		g.last = torso.Position
	end
end)
