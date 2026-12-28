-- Shop screen (Free Reward family, cyan theme): side tabs, featured offer, 3 product cards per tab.
local M = require(script.Parent:WaitForChild("ToyboxBase"))
local new, hex, stroke = M.new, Color3.fromHex, M.stroke
local S = {}
local W, H, HH = 900, 600, 102
local BLACK = Color3.new(0, 0, 0)
S.ICONS = {bag = "rbxassetid://100502433134221", cash = "rbxassetid://77689842675584", treadmill = "rbxassetid://88613768130850",
	strength = "rbxassetid://121134385003943", speed = "rbxassetid://124057758130514", lock = "rbxassetid://81851082928770",
	coins = "rbxassetid://78190095108772", bolt = "rbxassetid://82448039577598", moneybag = "rbxassetid://135411772831771"}
local I = S.ICONS
-- each tab: featured offer + 3 cards {title, icon, price, best?}. ProductId attrs are 0 until the products exist.
S.PAGES = {
	{name = "Treadmills", icon = I.treadmill,
		feat = {title = "Starter Pack", sub = "Treadmill + 25K Cash + 2x Speed", icons = {I.treadmill, I.cash, I.bolt}, price = 99},
		cards = {{"Rare", I.treadmill, 49}, {"Epic", I.treadmill, 149}, {"Secret", I.lock, 499, true}}},
	{name = "Boosts", icon = I.bolt,
		feat = {title = "2x Speed Forever", sub = "Run twice as fast, for good!", icons = {I.bolt, I.speed}, price = 399},
		cards = {{"2x Speed", I.speed, 29}, {"2x Power", I.strength, 29}, {"2x Cash", I.coins, 49, true}}},
	{name = "Cash", icon = I.cash,
		feat = {title = "Mega Cash Pack", sub = "Huge cash boost to start strong!", icons = {I.cash, I.moneybag, I.coins}, price = 199},
		cards = {{"+5K", I.coins, 25}, {"+25K", I.cash, 99}, {"+100K", I.moneybag, 299, true}}},
}
local function cs(...)
	local k, a = {}, {...}
	for i, h in a do table.insert(k, ColorSequenceKeypoint.new((i - 1) / (#a - 1), hex(h))) end
	return ColorSequence.new(k)
end
local function grad(o, seq) local g = o:FindFirstChildOfClass("UIGradient") or new("UIGradient", o, {}); g.Color = seq; g.Rotation = 90; return g end
S.C = {
	head = cs("A6F2FF", "38BBF8", "1670D8"), body = cs("2A3F62", "1F3050", "16233D"),
	tab = cs("2E6FC4", "1F57A8", "17418A"), tabOn = cs("FFF08A", "FFC93A", "F59A12"),
	feat = cs("FFC46A", "FF9A30", "F0661A"), card = cs("86DCFF", "3FA8F2", "2276D4"),
	buy = cs("C9FF92", "66E63C", "2FB21F"), close = cs("FF4545", "FF1F1F", "E00000"), best = cs("FFF08A", "FFC93A", "F59A12"),
}
local function panel(p, name, pos, size, seq, z, studT)
	local f = new("Frame", p, {Name = name, Position = pos, Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, ClipsDescendants = true})
	stroke(f, BLACK, 4); grad(f, seq)
	M.studs(f, size.X, size.Y, 22, nil, z).ImageTransparency = studT or 0.82
	return f
end
local function button(p, name, pos, size, seq, label, ts, z)
	local b = new("TextButton", p, {Name = name, Text = "", AutoButtonColor = false, Position = pos, Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, ZIndex = z, ClipsDescendants = true})
	stroke(b, BLACK, 4); grad(b, seq)
	M.studs(b, size.X, size.Y, 22, nil, z).ImageTransparency = 0.8
	local hi = new("Frame", b, {Name = "Hi", Size = UDim2.new(1, 0, 0.45, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z})
	new("UIGradient", hi, {Rotation = 90, Transparency = NumberSequence.new(0.7, 1)})
	new("Frame", b, {Name = "Base", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, math.floor(size.Y * 0.12)),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = z})
	if label then M.text(b, label, ts, {name = "Label", z = z + 2, w = math.clamp(ts * 0.08, 2.5, 4.5)}) end
	new("UIScale", b, {Name = "Press"})
	return b
end
local function icon(p, img, px, pos, z, rot, anchor)
	local i = M.icon(p, img, px, pos, {anchor = anchor or Vector2.new(0.5, 0.5), rot = rot or 0, z = z})
	M.iconOutline(i, px > 80 and 3 or 2.5)
	return i
end
local function rays(p, pos, px, col, t, z)
	return new("ImageLabel", p, {Name = "Rays", Image = "rbxassetid://101267161684975", ImageColor3 = hex(col), ImageTransparency = t, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(px, px), ZIndex = z})
end

local function page(pop, d)
	local pg = new("Frame", pop, {Name = "Page_" .. d.name, Position = UDim2.fromOffset(24, 130), Size = UDim2.fromOffset(852, 446), BackgroundTransparency = 1, ZIndex = 3, Visible = false})
	-- featured offer
	local f = panel(pg, "Featured", UDim2.fromOffset(0, 0), Vector2.new(852, 180), S.C.feat, 3, 0.84)
	rays(f, UDim2.fromOffset(600, 98), 760, "FFE0A6", 0.35, 3)
	M.text(f, d.feat.title, 40, {name = "Title", pos = UDim2.fromOffset(24, 14), size = UDim2.fromOffset(400, 50), alignX = Enum.TextXAlignment.Left, z = 6})
	M.text(f, d.feat.sub, 22, {name = "Sub", pos = UDim2.fromOffset(24, 62), size = UDim2.fromOffset(400, 30), alignX = Enum.TextXAlignment.Left, z = 6, w = 2.5})
	for k, img in d.feat.icons do icon(f, img, 78, UDim2.fromOffset(66 + (k - 1) * 92, 132), 6, (k % 2 == 0) and 6 or -6) end
	local fb = button(f, "Buy", UDim2.fromOffset(610, 90), Vector2.new(208, 80), S.C.buy, "R$ " .. d.feat.price, 38, 6)
	fb:SetAttribute("ProductId", 0)
	local tag = button(f, "Limited", UDim2.fromOffset(706, 14), Vector2.new(126, 44), S.C.close, "LIMITED!", 22, 7)
	tag.Rotation = 4; tag.Active = false
	-- cards
	for k, c in d.cards do
		local x = (k - 1) * 291
		local card = panel(pg, "Card" .. k, UDim2.fromOffset(x, 216), Vector2.new(270, 230), S.C.card, 3, 0.82)
		rays(card, UDim2.fromOffset(135, 104), 480, "BDEBFF", 0.4, 3)
		M.text(card, c[1], 32, {name = "Title", pos = UDim2.fromOffset(0, 10), size = UDim2.new(1, 0, 0, 40), z = 6})
		icon(card, c[2], 100, UDim2.fromOffset(135, 104), 6, -6)
		local b = button(card, "Buy", UDim2.fromOffset(20, 160), Vector2.new(230, 56), S.C.buy, "R$ " .. c[3], 30, 6)
		b:SetAttribute("ProductId", 0)
		if c[4] then
			local best = button(pg, "Best" .. k, UDim2.fromOffset(x + 135, 198), Vector2.new(150, 38), S.C.best, "BEST VALUE", 18, 8)
			best.AnchorPoint = Vector2.new(0.5, 0.5); best.Rotation = -4; best.Active = false
		end
	end
	return pg
end

function S.build()
	local sg = game:GetService("StarterGui")
	local keep = sg:FindFirstChild("Shop") and sg.Shop:FindFirstChild("ShopClient")
	if keep then keep.Parent = nil end
	if sg:FindFirstChild("Shop") then sg.Shop:Destroy() end
	local gui = new("ScreenGui", nil, {Name = "Shop", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 7, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
	gui:SetAttribute("Modal", true)
	local win = new("Frame", gui, {Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 1})
	grad(win, S.C.body)
	new("UIScale", win, {Name = "Fit"})
	stroke(win, BLACK, 5)
	do local bs = M.studs(win, W, H - HH, 22, nil, 0); bs.ImageTransparency = 0.93; bs.Size = UDim2.new(1, 0, 1, -HH); bs.Position = UDim2.fromOffset(0, HH) end
	local pop = new("Frame", win, {Name = "Pop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1})
	new("UIScale", pop, {Name = "PopScale"})
	-- header
	local head = new("Frame", pop, {Name = "Header", Size = UDim2.new(1, 0, 0, HH), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, ClipsDescendants = true})
	grad(head, S.C.head)
	M.studs(head, W, HH, 22, nil, 2).ImageTransparency = 0.8
	M.bands(head, 2)
	new("Frame", head, {Name = "TopLine", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = hex("DDFAFF"), BackgroundTransparency = 0.25, BorderSizePixel = 0, ZIndex = 2})
	new("Frame", pop, {Name = "Divider", Position = UDim2.fromOffset(0, HH), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 3})
	icon(pop, I.bag, 88, UDim2.fromOffset(60, 52), 5, -6).Name = "TitleIcon"
	M.text(pop, "Shop", 56, {name = "Title", pos = UDim2.fromOffset(114, 6), size = UDim2.fromOffset(420, 90), alignX = Enum.TextXAlignment.Left, z = 5, w = 4.5})
	local x = button(pop, "Close", UDim2.fromOffset(W - 95, 12), Vector2.new(82, 78), S.C.close, "X", 50, 5)
	x.Studs:Destroy(); x.Hi:Destroy(); x.Base:Destroy()
	-- tabs
	for k, d in S.PAGES do
		local tw = d.name == "Treadmills" and 196 or 158
		local tx = 268 + ({0, 204, 370})[k]
		local t = button(pop, "Tab_" .. d.name, UDim2.fromOffset(tx, 22), Vector2.new(tw, 60), S.C.tab, nil, nil, 4)
		t.Studs:Destroy(); t.Base:Destroy()
		M.text(t, d.name, 24, {name = "Label", pos = UDim2.fromOffset(62, 0), size = UDim2.new(1, -68, 1, 0), alignX = Enum.TextXAlignment.Left, z = 9, w = 2.5})
		icon(t, d.icon, 50, UDim2.fromOffset(28, 30), 6, -8)
		page(pop, d)
	end
	S.finish(gui)
	M.center(gui)
	local bad = M.checkCenter(gui)
	if #bad > 0 then warn("[UI] not centred: " .. table.concat(bad, ", ")) end
	if keep then keep.Parent = gui end
	gui.Parent = sg
	return gui
end

-- finishing pass: drop shadows, black outlines on a top layer, sparkles
local function softShadow(o, dy, alpha)
	-- blurred shadow image: its inner rect sits 64 px in, so pad 64 each side
	return new("ImageLabel", o.Parent, {Name = o.Name .. "_Shadow", Image = "rbxassetid://128798997810646", ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(64, 64, 192, 192),
		ImageColor3 = Color3.fromHex("05081A"), ImageTransparency = alpha or 0.35, BackgroundTransparency = 1, AnchorPoint = o.AnchorPoint, Rotation = o.Rotation,
		Position = o.Position + UDim2.fromOffset(-64 + 128 * o.AnchorPoint.X, -64 + 128 * o.AnchorPoint.Y + dy), Size = o.Size + UDim2.fromOffset(128, 128), ZIndex = math.max(o.ZIndex - 1, 0)})
end
local function tightShadow(o, dy, alpha)
	-- same blurred image at half slice scale: shorter blur that hugs the object
	return new("ImageLabel", o.Parent, {Name = o.Name .. "_Shadow", Image = "rbxassetid://128798997810646", ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(64, 64, 192, 192), SliceScale = 0.5, ImageColor3 = Color3.fromHex("05081A"), ImageTransparency = alpha or 0.2,
		BackgroundTransparency = 1, AnchorPoint = o.AnchorPoint, Rotation = o.Rotation,
		Position = o.Position + UDim2.fromOffset(-32 + 64 * o.AnchorPoint.X, -32 + 64 * o.AnchorPoint.Y + dy), Size = o.Size + UDim2.fromOffset(64, 64),
		ZIndex = math.max(o.ZIndex - 1, 0)})
end
local function shadow(o, dy) return softShadow(o, dy, 0.25) end
function S.finish(gui)
	local win = gui.Window
	local pop = win.Pop
	local ws = softShadow(win, 14, 0.1)
	new("UIScale", ws, {Name = "Fit"})
	for _, c in pop:GetChildren() do
		if c.Name:find("^Tab_") then tightShadow(c, 4) end
		if c.Name:find("^Page_") then
			for _, p in c:GetChildren() do if p:IsA("GuiObject") and not p.Name:find("^Best") then shadow(p, 8) end end
			tightShadow(c.Featured.Buy, 4); tightShadow(c.Featured.Limited, 3)
			for k = 1, 3 do tightShadow(c["Card" .. k].Buy, 4); local b = c:FindFirstChild("Best" .. k); if b then tightShadow(b, 3) end end
			-- sparkles on the featured offer
			local sp = new("Folder", c.Featured, {Name = "Sparkles"})
			for i, p in {{360, 34}, {470, 150}, {560, 60}, {330, 120}, {640, 36}} do
				local s0 = new("Frame", sp, {Name = "Spark" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(12, 12),
					Rotation = 45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5})
				new("Frame", s0, {Name = "V", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.35, 0, 2.2, 0), Rotation = -45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5})
				new("Frame", s0, {Name = "H", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(2.2, 0, 0.35, 0), Rotation = -45, BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5})
				new("UIScale", s0, {Name = "Tw"})
			end
		end
	end
	for _, d in gui:GetDescendants() do
		if d:IsA("UIStroke") then
			d.Color = BLACK; d.Transparency = 0
			if d.ApplyStrokeMode == Enum.ApplyStrokeMode.Border and d.Parent:IsA("GuiObject") and d.Parent.Name ~= "Edge" then
				local o = d.Parent
				local top = o.ZIndex
				for _, c in o:GetDescendants() do if c:IsA("GuiObject") then top = math.max(top, c.ZIndex) end end
				local e = new("Frame", o, {Name = "Edge", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = top + 1})
				d.Parent = e
				if o.ClipsDescendants and o.Name ~= "Window" then d.BorderStrokePosition = Enum.BorderStrokePosition.Inner
				elseif o.Name == "Window" then d.BorderStrokePosition = Enum.BorderStrokePosition.Inner; d.Thickness = 5
				else d.BorderStrokePosition = Enum.BorderStrokePosition.Center; d.Thickness = math.floor(d.Thickness * 1.5 + 0.5) end
			end
		end
	end
end
return S
