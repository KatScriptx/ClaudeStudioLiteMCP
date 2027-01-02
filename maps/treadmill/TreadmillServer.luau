-- The treadmill next to every pen: who owns it, the training and the upgrades. Used by TrapServer
local RS = game:GetService("ReplicatedStorage")
local T = require(RS:WaitForChild("Modules"):WaitForChild("Treadmills"))
local Store = game:GetService("ServerStorage"):WaitForChild("Treadmills")
return function(ctx)
	local data = ctx.data
	local folder = Instance.new("Folder")
	folder.Name = "Treadmills"
	folder.Parent = ctx.map
	local stand = {} -- per pen: the treadmill that stands there
	local function spot(n) return Vector3.new(ctx.PEN_X[n], ctx.TOP, 0) + T.At end
	local function paint(s, d)
		local full = d and d.speed >= T.Max
		s.Speed.Text = d and string.format("%.1f", T.Start + d.speed) or "--"
		s.Bar.Fill.Size = UDim2.fromScale(d and math.clamp(d.speed / T.Max, 0.02, 1) or 0, 1)
		s.Word.Text = full and "MAX SPEED" or "SPEED"
	end
	local mills = {}
	-- the treadmill belongs to the player who has the pen
	function mills.show(slot)
		local n = slot % 4 + 1
		local owner
		for player, d in pairs(data) do if d.slot % 4 + 1 == n and (not owner or d.slot < data[owner].slot) then owner = player end end
		local tier = owner and data[owner].mill or 1
		local s = stand[n]
		if not s or s.tier ~= tier then
			if s then s.model:Destroy() end
			local m = Store[T.List[tier].name]:Clone()
			m.Name = "Treadmill" .. n
			m:PivotTo(CFrame.new(spot(n)))
			m.Parent = folder
			s = {model = m, tier = tier, screen = m.Screen.Gui}
			stand[n] = s
		end
		s.owner = owner
		s.model:SetAttribute("Owner", owner and owner.UserId or 0)
		s.model:SetAttribute("Running", owner ~= nil and data[owner].onMill == true)
		paint(s.screen, owner and data[owner])
		if owner then owner:SetAttribute("Mill", tier) owner:SetAttribute("MillPen", n) owner:SetAttribute("Speed", data[owner].speed) end
	end
	function mills.loaded(player, d, saved)
		d.speed = math.clamp(tonumber(saved.speed) or 0, 0, T.Max)
		d.mill = math.clamp(tonumber(saved.mill) or 1, 1, #T.List)
		mills.show(d.slot)
	end
	function mills.upgrade(player, d)
		local root = ctx.rootOf(player)
		local n = d.slot % 4 + 1
		local s, nextOne = stand[n], T.List[d.mill + 1]
		if not (root and s and s.owner == player and nextOne) or (root.Position - spot(n)).Magnitude > 30 then return end
		if d.cash.Value < nextOne.cost then ctx.say(player, "Not enough cash yet.") ctx.sfx(player, "no") return end
		d.cash.Value -= nextOne.cost
		d.mill += 1
		mills.show(d.slot)
		ctx.say(player, nextOne.name .. " Treadmill! You train faster now.")
		ctx.sfx(player, "upgrade")
	end
	-- the admin panel: n more or less speed
	function mills.give(player, d, n)
		d.speed = math.clamp(d.speed + n, 0, T.Max)
		player:SetAttribute("Speed", d.speed)
		local s = stand[d.slot % 4 + 1]
		if s and s.owner == player then paint(s.screen, d) end
		if not d.carry then ctx.retune(player) end
		return T.Start + d.speed
	end
	-- ten times a second for every player
	function mills.tick(player, d, root)
		local n = d.slot % 4 + 1
		local s = stand[n]
		local on = d.ready and root and s and s.owner == player and not (d.hold or d.carry or d.trap) and T.On(root.Position, spot(n)) or false
		if d.onMill ~= on then
			d.onMill, d.millAt = on, os.clock()
			if s and s.owner == player then s.model:SetAttribute("Running", on) end
		end
		if not on then return end
		local now = os.clock()
		if now - d.millAt < 0.5 then return end
		local dt = math.min(now - d.millAt, 2)
		d.millAt = now
		if d.speed >= T.Max then return end
		local was = d.speed
		-- the faster you are, the longer it takes
		d.speed = math.min(T.Max, was + T.List[d.mill].rate * (1 - was / (T.Max * 1.15)) * dt)
		player:SetAttribute("Speed", d.speed)
		paint(s.screen, d)
		if math.floor(was * 4) ~= math.floor(d.speed * 4) or d.speed == T.Max then ctx.retune(player) end
	end
	for n = 1, 4 do mills.show(n - 1) end
	return mills
end
