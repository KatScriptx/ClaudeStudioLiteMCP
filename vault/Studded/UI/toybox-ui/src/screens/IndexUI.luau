-- Index: every treadmill by rarity; found ones in colour, the rest locked silhouettes (client decides from GymOwned).
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new, hex = M.new, Color3.fromHex
local I = {}
I.STARS = {Common = "rbxassetid://115300858417725", Uncommon = "rbxassetid://119722055590328", Rare = "rbxassetid://87525393024431", Epic = "rbxassetid://90713783341736",
	Legendary = "rbxassetid://100407563910767", Mythic = "rbxassetid://137928719725866", Secret = "rbxassetid://128842337304448", All = "rbxassetid://88251876852077"}
function I.build(lineup)
	local W, H = 900, 620
	local gui, pop, keep = K.shell({name = "Index", client = "IndexClient", W = W, H = H, title = "Index", titleW = 200, icon = "rbxassetid://88251876852077",
		head = K.cs("C2FF96", "5CD63A", "239A1A")})
	-- completion bar in the header
	local bar = new("Frame", pop, {Name = "Progress", Position = UDim2.fromOffset(300, 18), Size = UDim2.fromOffset(480, 44), BackgroundColor3 = hex("12301A"), BorderSizePixel = 0, ZIndex = 4, ClipsDescendants = true})
	M.stroke(bar, Color3.new(0, 0, 0), 4)
	local fill = new("Frame", bar, {Name = "Fill", Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 4})
	K.grad(fill, K.C.gold)
	M.text(bar, "0 / 0 Found", 24, {name = "Label", z = 6, w = 3})
	M.text(pop, "Find them all for a Secret reward!", 20, {name = "Hint", pos = UDim2.fromOffset(300, 64), size = UDim2.fromOffset(480, 28), z = 5, w = 2.5})
	K.icon(pop, "rbxassetid://94922324878489", 58, UDim2.fromOffset(300, 40), 7, 8).Name = "Trophy"
	-- rarity filter chips
	local list = {"All", table.unpack(K.ORDER)}
	for k, r in list do
		local seq = r == "All" and K.C.gold or K.RARITY[r][1]
		local c = K.button(pop, "Chip_" .. r, UDim2.fromOffset(24, 128 + (k - 1) * 58), Vector2.new(186, 50), seq, nil, nil, 3)
		c.Studs:Destroy()
		M.text(c, r, 20, {name = "Label", pos = UDim2.fromOffset(54, 0), size = UDim2.new(1, -58, 1, 0), alignX = Enum.TextXAlignment.Left, z = 7, w = 2.5})
		K.icon(c, I.STARS[r], 40, UDim2.fromOffset(28, 25), 5, -8)
		K.tight(c, 3)
	end
	-- grid
	local sc = new("ScrollingFrame", pop, {Name = "Grid", Position = UDim2.fromOffset(226, 128), Size = UDim2.fromOffset(652, 470), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 8, ScrollBarImageColor3 = hex("5CD63A"), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 3, ScrollingDirection = Enum.ScrollingDirection.Y})
	new("UIGridLayout", sc, {CellSize = UDim2.fromOffset(118, 150), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder})
	new("UIPadding", sc, {PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4)})
	local items = {}
	for _, m in lineup:GetChildren() do if m:IsA("Model") then table.insert(items, m) end end
	local rank = {} for i, r in K.ORDER do rank[r] = i end
	table.sort(items, function(a, b)
		local ra, rb = rank[a:GetAttribute("Rarity")] or 0, rank[b:GetAttribute("Rarity")] or 0
		if ra ~= rb then return ra < rb end
		return a.Name < b.Name
	end)
	for i, m in items do
		local r = m:GetAttribute("Rarity") or "Common"
		local t = K.panel(sc, "Tile_" .. m.Name, UDim2.new(), Vector2.new(118, 150), (K.RARITY[r] or K.RARITY.Common)[1], 4, 0.84)
		t.LayoutOrder = i
		t:SetAttribute("Rarity", r); t:SetAttribute("Item", m.Name)
		local vp = M.view(t, m, UDim2.fromOffset(110, 104), UDim2.fromOffset(4, 8), 5, "View")
		M.text(t, m.Name, 17, {name = "Label", pos = UDim2.new(0, 0, 1, -38), size = UDim2.new(1, 0, 0, 30), z = 7, w = 2.5})
		K.icon(t, I.STARS[r], 30, UDim2.fromOffset(20, 20), 7, -10).Name = "Star"
	end
	return K.finish(gui, keep)
end
return I
