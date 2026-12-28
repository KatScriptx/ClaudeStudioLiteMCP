-- Backpack: pet grid (4 across) + selected pet card with rays, stats, Equip; header shows equipped count + Equip Best.
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new, hex = M.new, Color3.fromHex
local B = {}
-- icon ids filled in after upload (dragon icons from ChatGPT)
B.ICON = {Leaf = "rbxassetid://87372913966344", Fire = "rbxassetid://134959789913546", Ice = "rbxassetid://73722901556698", Shadow = "rbxassetid://122723258773716"}
B.PETS = {
	{"Leaf Dragon", "Leaf", "Common", 1.2}, {"Leaf Dragon", "Leaf", "Common", 1.2}, {"Fire Dragon", "Fire", "Rare", 1.8},
	{"Ice Dragon", "Ice", "Epic", 2.5}, {"Fire Dragon", "Fire", "Rare", 1.8}, {"Shadow Dragon", "Shadow", "Legendary", 4},
	{"Ice Dragon", "Ice", "Epic", 2.5}, {"Leaf Dragon", "Leaf", "Common", 1.2}, {"Shadow Dragon", "Shadow", "Mythic", 7.5},
	{"Fire Dragon", "Fire", "Rare", 1.8},
}
B.SLOTS, B.EQUIP_MAX = 40, 4
function B.build()
	local W, H = 900, 600
	local gui, pop, keep = K.shell({name = "Backpack", client = "BackpackClient", W = W, H = H, title = "Pets", titleW = 200,
		icon = "rbxassetid://78304869865198", head = K.cs("E2B8FF", "A65CF5", "6A28C8")})
	-- header chips: equipped + storage
	local function chip(name, x, w, txt)
		local c = K.panel(pop, name, UDim2.fromOffset(x, 26), Vector2.new(w, 50), K.C.dark, 4, 0.88)
		M.text(c, txt, 20, {name = "Label", pos = UDim2.fromOffset(12, 0), size = UDim2.new(1, -24, 1, 0), z = 7, w = 2})
		return c
	end
	chip("Equipped", 286, 196, "0 / " .. B.EQUIP_MAX .. " Equipped")
	chip("Storage", 494, 132, #B.PETS .. " / " .. B.SLOTS)
	local eb = K.button(pop, "EquipBest", UDim2.fromOffset(640, 24), Vector2.new(150, 54), K.C.gold, "Equip Best", 22, 5)
	K.tight(eb, 3)
	-- grid
	local sc = new("ScrollingFrame", pop, {Name = "Grid", Position = UDim2.fromOffset(18, 122), Size = UDim2.fromOffset(556, 462), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 8, ScrollBarImageColor3 = hex("A65CF5"), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3,
		ScrollingDirection = Enum.ScrollingDirection.Y})
	new("UIGridLayout", sc, {CellSize = UDim2.fromOffset(122, 136), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder})
	new("UIPadding", sc, {PaddingTop = UDim.new(0, 10), PaddingLeft = UDim.new(0, 14), PaddingBottom = UDim.new(0, 12)})
	for i, p in B.PETS do
		local r = p[3]
		-- no box: a rarity aura + soft floor shadow per pet; the whole cell is the click target
		local col = hex(K.RARITY[r][2])
		local t = new("TextButton", sc, {Name = "Pet" .. i, Text = "", AutoButtonColor = false, BackgroundTransparency = 1, ZIndex = 4, LayoutOrder = i})
		for k, v in {Pet = p[1], Kind = p[2], Rarity = r, Boost = p[4]} do t:SetAttribute(k, v) end
		new("ImageLabel", t, {Name = "Aura", Image = "rbxassetid://140407248526351", ImageColor3 = col, ImageTransparency = 0.05, BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(61, 60), Size = UDim2.fromOffset(128, 128), ZIndex = 4})
		new("ImageLabel", t, {Name = "Floor", Image = "rbxassetid://128798997810646", ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.35, BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(61, 104), Size = UDim2.fromOffset(110, 34), ZIndex = 4})
		K.icon(t, B.ICON[p[2]], 96, UDim2.fromOffset(61, 60), 6, -6)
		M.text(t, "x" .. p[4], 22, {name = "Boost", pos = UDim2.fromOffset(0, 108), size = UDim2.new(1, 0, 0, 28), z = 8, w = 2.5, color = col})
		local ck = new("Frame", t, {Name = "Equipped", Position = UDim2.fromOffset(88, 4), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 9, Visible = false})
		new("UICorner", ck, {CornerRadius = UDim.new(0.5, 0)})
		M.stroke(ck, Color3.new(0, 0, 0), 3); K.grad(ck, K.C.buy)
		M.text(ck, "E", 18, {name = "Label", z = 10, w = 2})
	end
	-- selected pet card
	local card = K.panel(pop, "Card", UDim2.fromOffset(592, 122), Vector2.new(290, 462), K.RARITY.Epic[1], 3, 0.84)
	K.rays(card, UDim2.fromOffset(145, 170), 560, "FFFFFF", 0.62, 3)
	M.text(pop, "Tap a dragon", 28, {name = "PickHint", pos = UDim2.fromOffset(592, 323), size = UDim2.new(0, 290, 0, 60), z = 7, w = 3}) -- shown while no card is open
	M.text(card, "Ice Dragon", 34, {name = "Name", pos = UDim2.fromOffset(0, 12), size = UDim2.new(1, 0, 0, 44), z = 7, w = 3})
	M.text(card, "Epic", 26, {name = "Rarity", pos = UDim2.fromOffset(0, 52), size = UDim2.new(1, 0, 0, 34), z = 7, w = 2.5})
	K.icon(card, B.ICON.Ice, 190, UDim2.fromOffset(145, 186), 6, -6)
	local st = K.panel(card, "Stats", UDim2.fromOffset(20, 298), Vector2.new(250, 64), K.C.dark, 6, 0.88)
	K.icon(st, "rbxassetid://124057758130514", 46, UDim2.fromOffset(36, 32), 8, -8).Name = "StatIcon"
	M.text(st, "x2.5 Speed", 28, {name = "Label", pos = UDim2.fromOffset(66, 0), size = UDim2.new(1, -76, 1, 0), alignX = Enum.TextXAlignment.Left, z = 9, w = 3})
	local eq = K.button(card, "Equip", UDim2.fromOffset(20, 380), Vector2.new(250, 64), K.C.buy, "Equip", 32, 6)
	card.Visible = false -- pops up when a dragon is tapped (BackpackClient)
	return K.finish(gui, keep)
end
return B
