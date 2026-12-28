-- Quests: daily quest rows (icon, title, progress bar, reward, GO / Claim), reset timer. Client tracks progress.
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new, hex = M.new, Color3.fromHex
local Q = {}
Q.LIST = {
	{id = "run", icon = "rbxassetid://88613768130850", title = "Run on a treadmill", goal = 300, unit = "s", reward = 10},
	{id = "buy", icon = "rbxassetid://77689842675584", title = "Buy a treadmill", goal = 1, reward = 25},
	{id = "play", icon = "rbxassetid://109263089239848", title = "Play for 10 minutes", goal = 600, unit = "s", reward = 15},
	{id = "run2", kind = "run", icon = "rbxassetid://82448039577598", title = "Run for 15 minutes", goal = 900, unit = "s", reward = 40},
	{id = "buy3", kind = "buy", icon = "rbxassetid://135411772831771", title = "Buy 3 treadmills", goal = 3, reward = 60},
	{id = "play30", kind = "play", icon = "rbxassetid://79466628555036", title = "Play for 30 minutes", goal = 1800, unit = "s", reward = 50},
}
Q.C = {row = K.cs("9EF2F5", "3DCDD6", "1597A8"), go = K.cs("86DCFF", "3FA8F2", "2276D4")}
function Q.build()
	local W, H = 900, 566
	local gui, pop, keep = K.shell({name = "Quests", client = "QuestsClient", W = W, H = H, title = "Quests", titleW = 260,
		icon = "rbxassetid://132069584048529", head = K.cs("A6FBFF", "3DCDD6", "0F8C9E")})
	K.icon(pop, "rbxassetid://109263089239848", 54, UDim2.fromOffset(520, 51), 6, 8).Name = "Clock"
	M.text(pop, "Resets in 00:00", 24, {name = "Reset", pos = UDim2.fromOffset(554, 30), size = UDim2.fromOffset(240, 44), alignX = Enum.TextXAlignment.Left, z = 5, w = 3})
	-- scrolling list (rows keep fixed offsets; padding leaves room for their shadows)
	local list = new("ScrollingFrame", pop, {Name = "List", Position = UDim2.fromOffset(14, 120), Size = UDim2.fromOffset(872, 432), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 8, ScrollBarImageColor3 = hex("3DCDD6"), ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 3,
		CanvasSize = UDim2.fromOffset(0, 8 + #Q.LIST * 142 + 8)})
	for k, q in Q.LIST do
		local r = K.panel(list, "Quest" .. k, UDim2.fromOffset(10, 8 + (k - 1) * 142), Vector2.new(840, 126), Q.C.row, 3, 0.86)
		r:SetAttribute("Quest", q.id); r:SetAttribute("Kind", q.kind or q.id); r:SetAttribute("Goal", q.goal); r:SetAttribute("Unit", q.unit or "")
		r.LayoutOrder = k
		local tile = K.panel(r, "Tile", UDim2.fromOffset(14, 13), Vector2.new(100, 100), K.C.dark, 4, 0.86)
		K.icon(tile, q.icon, 82, UDim2.fromOffset(50, 50), 6, -6)
		M.text(r, q.title, 28, {name = "Title", pos = UDim2.fromOffset(132, 12), size = UDim2.fromOffset(440, 40), alignX = Enum.TextXAlignment.Left, z = 7, w = 3})
		local bar = new("Frame", r, {Name = "Bar", Position = UDim2.fromOffset(132, 62), Size = UDim2.fromOffset(440, 40), BackgroundColor3 = hex("10303A"), BorderSizePixel = 0, ZIndex = 5, ClipsDescendants = true})
		M.stroke(bar, Color3.new(0, 0, 0), 4)
		local fill = new("Frame", bar, {Name = "Fill", Size = UDim2.fromScale(0.02, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 5})
		K.grad(fill, K.C.gold)
		M.text(bar, "0 / " .. q.goal, 22, {name = "Label", z = 7, w = 2.5})
		-- reward chip
		K.icon(r, "rbxassetid://136245131144281", 56, UDim2.fromOffset(618, 76), 7, 8).Name = "RewardIcon"
		M.text(r, "+" .. q.reward, 26, {name = "Reward", pos = UDim2.fromOffset(588, 18), size = UDim2.fromOffset(60, 34), z = 8, w = 3})
		local b = K.button(r, "Action", UDim2.fromOffset(666, 33), Vector2.new(156, 60), Q.C.go, "GO", 28, 6)
		K.soft(r, 8, 0.25)
	end
	return K.finish(gui, keep)
end
return Q
