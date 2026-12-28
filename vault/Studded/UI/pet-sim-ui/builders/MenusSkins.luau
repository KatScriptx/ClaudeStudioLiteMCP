-- MenusSkins: each screen gets its own colours + background pattern (run after the windows exist).
-- Needs: gui (StarterGui.Menus). Pattern = CanvasGroup "Pattern" in Body.Back > Frame "Drift" (client scrolls it by attr Step).
local function rgb(h) return Color3.fromHex(h) end
local function seq(t)
	local k = {}
	for i, h in t do k[i] = ColorSequenceKeypoint.new((i - 1) / (#t - 1), rgb(h)) end
	return ColorSequence.new(k)
end
local SKINS = {
	Settings  = { back = { "7CC8FF", "3E96F0", "1F64C8" }, panel = { "24566E", "173A4D", "102A39" }, ink = "0E1E40", pat = "diamonds" },
	Quests    = { back = { "C4FF8A", "62D44A", "2C9A34" }, panel = { "21583A", "163F2A", "0D2A1C" }, ink = "0B2A12", pat = "diamonds" },
	Updates   = { back = { "FFB0DC", "F2589F", "B81E6C" }, panel = { "5C2249", "421836", "2B0E23" }, ink = "3A0624", pat = "diamonds" },
	Inventory = { back = { "FFDA86", "FF9C30", "D9600E" }, panel = { "5C3519", "432512", "2B170A" }, ink = "3A1A04", pat = "diamonds" },
	Daily     = { back = { "D8B0FF", "9C5EFF", "6A2ED8" }, panel = { "3C2672", "2A1B54", "1B1038" }, ink = "1E0A44", pat = "diamonds" },
	Rebirth   = { back = { "FFEA80", "FFB52B", "E0780E" }, panel = { "5E2020", "421616", "2A0C0C" }, ink = "3A1404", pat = "diamonds" },
	Codes     = { back = { "92FFEA", "2ED8C0", "0E9898" }, panel = { "135058", "0D3A40", "08262C" }, ink = "042A2C", pat = "diamonds" },
}
local function bit(p, x, y, w, h, rot, round)
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3 = 0, Color3.new(1, 1, 1)
	f.AnchorPoint, f.Position, f.Size, f.Rotation = Vector2.new(0.5, 0.5), UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), rot or 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
	end
	f.Parent = p
end
-- each draws a tile-able pattern over 840 x 700 and returns its repeat step (the client scrolls by that much)
local DRAW = {
	stripes = function(d) for i = -8, 30 do bit(d, i * 46, 350, 18, 1100, 35) end return 46 / math.cos(math.rad(35)) end,
	dots = function(d)
		for r = -1, 16 do for c = -1, 20 do bit(d, c * 48 + (r % 2) * 24, r * 42, 12, 12, 0, true) end end
		return 48
	end,
	checker = function(d)
		for r = -1, 18 do for c = -1, 22 do if (r + c) % 2 == 0 then bit(d, c * 40, r * 40, 40, 40) end end end
		return 80
	end,
	diamonds = function(d)
		for r = -1, 14 do for c = -1, 18 do bit(d, c * 52 + (r % 2) * 26, r * 52, 16, 16, 45) end end
		return 52
	end,
	zigzag = function(d)
		for r = -1, 14 do for c = -1, 22 do bit(d, c * 40, r * 52 + 10, 30, 7, c % 2 == 0 and 30 or -30, true) end end
		return 80
	end,
}
for key, s in SKINS do
	local win = gui:FindFirstChild("Window_" .. key)
	if win then
		local body = win.Body
		local back = body.Back
		back.UIGradient.Color = seq(s.back)
		back.UIStroke.Color = rgb(s.ink)
		body.Panel.UIGradient.Color = seq(s.panel)
		body.Panel.UIStroke.Color = rgb(s.ink)
		body.Panel.Texture.ImageColor3 = rgb(s.back[1])
		for _, t in { body.Title, body.TitleShadow } do t.UIStroke.Color = rgb(s.ink) end
		body.TitleShadow.TextColor3 = rgb(s.ink)
		local old = back:FindFirstChild("Pattern")
		if old then old:Destroy() end
		back.Texture.Visible = s.pat == "stars"
		if s.pat ~= "stars" then
			local cg = Instance.new("CanvasGroup")
			cg.Name, cg.Size, cg.BackgroundTransparency = "Pattern", UDim2.fromScale(1, 1), 1
			cg.ZIndex, cg.GroupTransparency = back.Texture.ZIndex, s.pat == "rays" and 0.6 or 0.7
			back.UICorner:Clone().Parent = cg
			-- fade the pattern out toward the bottom so the title area pops
			local g = Instance.new("UIGradient")
			g.Rotation, g.Transparency = 90, NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0.55) })
			g.Parent = cg
			local d = Instance.new("Frame")
			d.Name, d.BackgroundTransparency, d.Size = "Drift", 1, UDim2.fromOffset(840, 700)
			d.Parent = cg
			if s.pat == "rays" then
				local r = Instance.new("ImageLabel")
				r.Name, r.BackgroundTransparency, r.Image = "Rays", 1, "rbxassetid://101267161684975"
				r.AnchorPoint, r.Position, r.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.45), UDim2.fromOffset(1100, 1100)
				r.Parent = cg
				d:Destroy()
			else
				d:SetAttribute("Step", DRAW[s.pat](d))
			end
			cg.Parent = back
		end
	end
end
-- Daily cards: a different colour per day (day 7 stays gold)
local DAYC = { { "B6F58A", "5FCB3A", "2F8F22" }, { "9CF2FF", "38C8E8", "1490B8" }, { "9CDCFF", "4FA8F5", "2A6FD6" },
	{ "D2A6FF", "9A5CFF", "6A2ED8" }, { "FFA6D8", "F25AB0", "C02880" }, { "FFC08A", "FF8A3A", "D9560E" } }
local dw = gui:FindFirstChild("Window_Daily")
if dw then for i, c in DAYC do dw.Body.Panel["Day" .. i].UIGradient.Color = seq(c) end end
