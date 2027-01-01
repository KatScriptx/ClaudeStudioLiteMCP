def load(p):
    global t; t=open(p).read()
def one(a,b):
    global t
    assert t.count(a)==1,(t.count(a),a[:90]); t=t.replace(a,b)
load('../admin/TrapServer.luau')
one('local function bank(player, d)\n','''-- Picking up one of your own pets: it sits on your head until you sell it at the SELL stand or put it back.
-- It stays in d.pets the whole time, so it keeps earning and it is always saved
local SELL_AT = Vector3.new(-46, TOP, 6) -- the SELL stand
local function flat(a, b) return ((a - b) * Vector3.new(1, 0, 1)).Magnitude end
local function pickUp(player, d, pet)
	local root = rootOf(player)
	local body = pet.model.PrimaryPart
	d.hold, d.holdRot = pet, pet.model:GetPivot().Rotation
	pet.model:SetAttribute("Place", "hold")
	pet.model:PivotTo(root.CFrame * CFrame.new(0, 2.6 + 2.4 * TIERS[pet.tier].size, 0))
	if not pet.model:GetAttribute("Rig") then -- the Kitsune is moved by the loop at the bottom instead
		local weld = Instance.new("WeldConstraint")
		weld.Name, weld.Part0, weld.Part1 = "HoldWeld", root, body
		weld.Parent = body
		body.Massless = true
		body.Anchored = false
	end
	say(player, "Carry it to the SELL stand, or put it back.")
	sfx(player, "set")
end
local function putBack(d)
	local pet = d.hold
	if not pet then return end
	d.hold = nil
	local body = pet.model.PrimaryPart
	if not (body and pet.model.Parent) then return end
	body.Anchored = true
	local weld = body:FindFirstChild("HoldWeld")
	if weld then weld:Destroy() end
	pet.model:SetAttribute("Place", nil)
	pet.model:PivotTo(CFrame.new(body.Position) * d.holdRot)
	tidyPen(d)
end
local function sellHeld(player, d)
	local pet = d.hold
	local k = pet and table.find(d.pets, pet)
	if not k then return end
	putBack(d)
	table.remove(d.pets, k)
	pet.model:Destroy()
	tidyPen(d)
	local cash = pet.value * 30
	d.cash.Value += cash
	sfx(player, "cash")
	return "Sold " .. Kinds.Name(pet.kind, pet.name) .. " for $" .. cash
end
-- your own pet that stands next to you
local function nearestOwn(d, position)
	local best, dist = nil, 10
	for _, pet in ipairs(d.pets) do
		local m = flat(pet.model:GetPivot().Position, position)
		if m < dist then best, dist = pet, m end
	end
	return best
end
local function shortCash(n)
	for _, u in ipairs({{1e9, "B"}, {1e6, "M"}, {1e4, "K"}}) do
		local by = u[2] == "K" and 1e3 or u[1]
		if n >= u[1] then return "$" .. math.floor(n / by * 10) / 10 .. u[2] end
	end
	return "$" .. n
end

local function bank(player, d)
''')
one('	if action ~= "main" then return end\n	if d.trap then\n','''	if action ~= "main" then return end
	if d.committing then return end
	if d.hold then
		if flat(root.Position, SELL_AT) < 20 then say(player, sellHeld(player, d) or "") else putBack(d) end
		return
	end
	if root.Position.Z < SAFE_Z and not d.trap and not d.carry then
		local pet = not d.trade and nearestOwn(d, root.Position)
		if pet then pickUp(player, d, pet) end
		return
	end
	if d.trap then
''')
one('		if root then listen(player, root, dt) end\n','''		if d.hold then
			if not root or d.trade or d.trap or d.carry or not table.find(d.pets, d.hold) then
				putBack(d)
			elseif root.Position.Z > SAFE_Z then
				putBack(d)
				say(player, "Your pet stays in the safe zone.")
			elseif d.hold.model:GetAttribute("Rig") then
				d.hold.model:PivotTo(root.CFrame * CFrame.new(0, 2.6 + 2.4 * TIERS[d.hold.tier].size, 0))
			end
		end
		if root then listen(player, root, dt) end
''')
one('		elseif root then\n			if findThief(player, root)','''		elseif d.hold then
			button = flat(root.Position, SELL_AT) < 20 and "SELL " .. shortCash(d.hold.value * 30) or "PUT BACK"
		elseif root and root.Position.Z < SAFE_Z then
			if not d.trade and nearestOwn(d, root.Position) then button = "PICK UP" end
		elseif root then
			if findThief(player, root)''')
one('tut = d.ready and d.tut and lesson(player, d, root, button) or nil})','hold = d.hold ~= nil,\n				tut = d.ready and (d.tut and lesson(player, d, root, button) or d.hold and {step = "sell", at = SELL_AT, tall = 14}) or nil})')
one('			local total = 0\n			for _, pet in ipairs(d.pets) do\n','''			if d.hold then -- only the one you carry
				note = sellHeld(player, d)
				return {note = note, sold = true}
			end
			local total = 0
			for _, pet in ipairs(d.pets) do
''')
# the early return above would leave out the numbers for the windows, so: no early return, a goto-free way
one('''			if d.hold then -- only the one you carry
				note = sellHeld(player, d)
				return {note = note, sold = true}
			end
			local total = 0
			for _, pet in ipairs(d.pets) do
				total += pet.value * 30
				pet.model:Destroy()
			end
			d.pets = {}
			d.cash.Value += total
			note = total > 0 and ("Sold for $" .. total) or "No pets to sell."
			sfx(player, total > 0 and "cash" or "no")
''','''			if d.hold then -- only the one you carry
				note = sellHeld(player, d)
			else
				local total = 0
				for _, pet in ipairs(d.pets) do
					total += pet.value * 30
					pet.model:Destroy()
				end
				d.pets = {}
				d.cash.Value += total
				note = total > 0 and ("Sold for $" .. total) or "No pets to sell."
				sfx(player, total > 0 and "cash" or "no")
			end
''')
open('TrapServer.luau','w').write(t)
load('../trade/TrapHud.luau')
one('local sellArmed = 0\nsell.Activated:Connect(function()\n','''local sellArmed = 0
local holding = false -- with a pet on your head Sell only sells that one
RS:WaitForChild("TrapEvent").OnClientEvent:Connect(function(kind, data) if kind == "ui" then holding = data.hold == true end end)
sell.Activated:Connect(function()
	if holding then
		sellArmed = 0
		call("sell")
		return
	end
''')
open('TrapHud.luau','w').write(t)
load('../trade/Tutorial.luau')
one('	label.Text = str\n','	banner.Visible = str ~= nil -- while you carry a pet to the SELL stand there is only the arrow\n	label.Text = str or ""\n')
open('Tutorial.luau','w').write(t)
