local RS = game:GetService("RunService")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local P = gui:WaitForChild("Window").Pop
local card = P.Card
-- ponytail: equipped set lives on this client only; real pets + equip must come from the server (profile + remote) before shipping
local MAX = 4
local RAR = {
	Common = {"EDEDED", "B5B5B5", "808080"}, Rare = {"86DCFF", "3FA8F2", "2276D4"}, Epic = {"D7A6FF", "9C55F0", "6A28C8"},
	Legendary = {"FFE27A", "FFB52E", "E8801A"}, Mythic = {"FF9AB8", "FF4F7E", "C81E4E"}, Uncommon = {"A6F57A", "4CCB3A", "2A9A24"}, Secret = {"6B5BFF", "3A2A9A", "15103A"},
}
local function cs(t) return ColorSequence.new({ColorSequenceKeypoint.new(0, Color3.fromHex(t[1])), ColorSequenceKeypoint.new(0.5, Color3.fromHex(t[2])), ColorSequenceKeypoint.new(1, Color3.fromHex(t[3]))}) end
local GREEN, RED = cs({"C9FF92", "66E63C", "2FB21F"}), cs({"FF8A8A", "FF4545", "D81E1E"})
local tiles, equipped, sel = {}, {}, nil
for _, t in P.Grid:GetChildren() do if t:IsA("TextButton") then table.insert(tiles, t) end end
table.sort(tiles, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
-- rarity effects: each tier adds a layer. Rare+ breathing halo, Epic+ second halo, Legendary+ twinkling sparkles, Mythic+ colour shimmer, Secret rainbow
local TIER = {Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7}
local GLOW = "rbxassetid://140407248526351"
local rainbow = {}
local function glow(p, name, col, size, tr, z, at)
	local g = Instance.new("ImageLabel"); g.Name = name; g.Image = GLOW; g.ImageColor3 = col; g.ImageTransparency = tr; g.BackgroundTransparency = 1
	g.AnchorPoint = Vector2.new(0.5, 0.5); g.Position = at; g.Size = UDim2.fromOffset(size, size); g.ZIndex = z; g.Parent = p
	return g
end
local function breathe(g, size, tr, t)
	if S.reduced() then return end
	local TS = game:GetService("TweenService")
	TS:Create(g, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Size = UDim2.fromOffset(size, size), ImageTransparency = tr}):Play()
end
local function sparkle(p, at, r, big, z)
	-- four-point star from two faded bars (no rotation, no image): grows, fades, hops to a new spot
	local s = Instance.new("Frame"); s.Name = "FX_Sparkle"; s.BackgroundTransparency = 1; s.AnchorPoint = Vector2.new(0.5, 0.5); s.Size = UDim2.new(); s.ZIndex = z; s.Parent = p
	for _, v in {Vector2.new(0.16, 1), Vector2.new(1, 0.16)} do
		local b = Instance.new("Frame"); b.BackgroundColor3 = Color3.new(1, 1, 1); b.BorderSizePixel = 0; b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = UDim2.fromScale(0.5, 0.5); b.Size = UDim2.fromScale(v.X, v.Y); b.ZIndex = z; b.Parent = s
		local gr = Instance.new("UIGradient"); gr.Rotation = v.X < 1 and 90 or 0
		gr.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)}); gr.Parent = b
	end
	task.spawn(function()
		task.wait(math.random() * 1.5)
		while s.Parent do
			local a = math.random() * math.pi * 2; local d = r * (0.45 + math.random() * 0.55)
			s.Position = at + UDim2.fromOffset(math.cos(a) * d, math.sin(a) * d * 0.8)
			local k = big * (0.7 + math.random() * 0.5)
			S.tw(s, 0.35, {Size = UDim2.fromOffset(k, k)}, Enum.EasingStyle.Back).Completed:Wait()
			S.tw(s, 0.4, {Size = UDim2.new()}, Enum.EasingStyle.Quad, Enum.EasingDirection.In).Completed:Wait()
			task.wait(0.3 + math.random() * 1.2)
		end
	end)
end
local function rarityFx(p, rarity, at, scale, z)
	for _, o in p:GetChildren() do if o.Name:match("^FX_") then o:Destroy() end end
	rainbow[p] = nil
	local tier, c = TIER[rarity] or 1, RAR[rarity] or RAR.Common
	local c1, c2 = Color3.fromHex(c[1]), Color3.fromHex(c[2])
	if tier >= 3 then local h = glow(p, "FX_Halo", c2, 104 * scale, 0.4, z, at); breathe(h, (tier >= 5 and 150 or 132) * scale, tier >= 5 and 0 or 0.1, tier >= 5 and 1.1 or 1.4) end
	if tier >= 4 then local h = glow(p, "FX_Halo2", c1, 160 * scale, 0.75, z, at); breathe(h, 118 * scale, 0.3, 1.9) end
	if tier >= 5 and not S.reduced() then for _ = 1, (tier >= 6 and 5 or 3) do sparkle(p, at, 46 * scale, 20 * scale, z + 6) end end
	if tier >= 6 then for _, o in p:GetChildren() do if o.Name:match("^FX_Halo") then
		game:GetService("TweenService"):Create(o, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {ImageColor3 = o.ImageColor3 == c2 and c1 or c2}):Play() end end end
	if tier >= 7 then rainbow[p] = true end
end
for _, t in tiles do rarityFx(t, t:GetAttribute("Rarity"), UDim2.fromOffset(61, 60), 1, 4) end
local function count() local n = 0 for _ in equipped do n += 1 end return n end
local function setIcon(holder, img) for _, c in holder:GetChildren() do if c:IsA("ImageLabel") then c.Image = img end end end
local function paint()
	for _, t in tiles do t.Equipped.Visible = equipped[t] == true end
	P.Equipped.Label.Text = count() .. " / " .. MAX .. " Equipped"
	if sel then
		local on = equipped[sel] == true
		card.Equip.Label.Text = on and "Unequip" or "Equip"
		card.Equip:FindFirstChildOfClass("UIGradient").Color = on and RED or GREEN
	end
end
local function hideCard()
	if not card.Visible then return end
	local s = S.scaler(card)
	S.tw(s, 0.16, {Scale = 0.7}, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Connect(function() if s.Scale < 0.75 then card.Visible = false; P.PickHint.Visible = true end end)
	for _, o in tiles do S.tw(S.scaler(o), 0.2, {Scale = 1}) end
	sel = nil
end
local function select(t)
	if t == sel and card.Visible then hideCard(); return end -- tap the open dragon again to close its card
	sel = t
	P.PickHint.Visible = false
	local pop = S.scaler(card)
	if S.reduced() then pop.Scale = 1 else pop.Scale = 0.6; S.tw(pop, 0.38, {Scale = 1}, Enum.EasingStyle.Back) end
	card.Visible = true
	for _, o in tiles do
		local on = o == t
		S.tw(S.scaler(o), 0.2, {Scale = on and 1.06 or 1}, Enum.EasingStyle.Back)
		S.tw(o.Aura, 0.2, {ImageTransparency = on and 0 or 0.05, Size = UDim2.fromOffset(on and 140 or 128, on and 140 or 128)})
	end
	card:FindFirstChild("Name").Text = t:GetAttribute("Pet") -- card.Name is the Instance name, not the label
	card.Rarity.Text = t:GetAttribute("Rarity")
	card.Rarity.TextColor3 = Color3.fromHex((RAR[t:GetAttribute("Rarity")] or RAR.Common)[1])
	card:FindFirstChildOfClass("UIGradient").Color = cs(RAR[t:GetAttribute("Rarity")] or RAR.Common)
	card.Stats.Label.Text = "x" .. t:GetAttribute("Boost") .. " Speed"
	setIcon(card.Icon, t.Icon.Art.Image)
	rarityFx(card, t:GetAttribute("Rarity"), UDim2.fromOffset(145, 186), 1.9, card.Icon.ZIndex - 1)
	if not S.reduced() then local s = S.scaler(card.Icon); s.Scale = 0.5; S.tw(s, 0.4, {Scale = 1}, Enum.EasingStyle.Back) end
	paint()
end
for _, t in tiles do
	t.MouseEnter:Connect(function() if t ~= sel then S.tw(S.scaler(t), 0.15, {Scale = 1.05}, Enum.EasingStyle.Back) end end)
	t.MouseLeave:Connect(function() if t ~= sel then S.tw(S.scaler(t), 0.15, {Scale = 1}) end end)
	t.Activated:Connect(function() select(t) end)
end
S.press(card.Equip, function()
	if not sel then return end
	if equipped[sel] then equipped[sel] = nil
	elseif count() < MAX then equipped[sel] = true; S.burst(card, card.Icon.Position, 14)
	else S.tw(S.scaler(P.Equipped), 0.1, {Scale = 1.15}).Completed:Connect(function() S.tw(S.scaler(P.Equipped), 0.3, {Scale = 1}, Enum.EasingStyle.Back) end) end
	S.sweep(card.Equip); paint()
end, 1.05)
S.press(P.EquipBest, function()
	local list = table.clone(tiles)
	table.sort(list, function(a, b) return a:GetAttribute("Boost") > b:GetAttribute("Boost") end)
	table.clear(equipped)
	for i = 1, math.min(MAX, #list) do equipped[list[i]] = true end
	S.sweep(P.EquipBest); paint()
end, 1.06)
local api = S.window(gui, Vector2.new(980, 680), function()
	sel = nil; card.Visible = false; P.PickHint.Visible = true -- each open starts with no card; tap a dragon to pop it up
	S.cascade(tiles, 0.03)
end)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenBackpack") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
RS.RenderStepped:Connect(function(dt)
	if not api.open or S.reduced() then return end
	local t = os.clock()
	for p in rainbow do for _, o in p:GetChildren() do if o.Name:match("^FX_Halo") then o.ImageColor3 = Color3.fromHSV((t * 0.25 + (o.Name == "FX_Halo2" and 0.5 or 0)) % 1, 0.55, 1) end end end
	P.TitleIcon.Rotation = -6 + math.sin(t * 2.4) * 7
	
	card.Icon.Rotation = -6 + math.sin(t * 2) * 5
	card.Icon.Position = UDim2.fromOffset(145, 186 + math.sin(t * 2.6) * 5)
	for k, o in tiles do o.Icon.Rotation = -6 + math.sin(t * 2 + k) * 5; o.Icon.Position = UDim2.fromOffset(61, 60 + math.sin(t * 2.4 + k) * 3) end
end)
