-- Folk Toybox: HUD rail builder. 2 columns of studded 104 px squares on the right edge.
-- Edit mode: require(clone.HudRail).build() -> StarterGui.HUD (squares named Open<Key>; screen clients find them by name).
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new = M.new
local R = {}
-- {key, label, icon, colour ramp}; squares fill left column first, row by row. Swap icons for your own.
R.ITEMS = {
	{"Shop", "SHOP", "rbxassetid://100502433134221", K.cs("FFD08A", "FF9A30", "E0601A")},
	{"Backpack", "PETS", "rbxassetid://78304869865198", K.cs("E8B8FF", "B26CF0", "7A2FC8")},
	{"Index", "INDEX", "rbxassetid://88251876852077", K.cs("B8FF8A", "54D12F", "1EA81E")},
	{"Rewards", "GIFTS", "rbxassetid://132412812403924", K.cs("FFB0E0", "F05AB4", "C02A86")},
	{"Daily", "DAILY", "rbxassetid://76107714179216", K.cs("FFD08A", "FF9A30", "E0601A")},
	{"Quests", "QUESTS", "rbxassetid://132069584048529", K.cs("A8F4FF", "3CC8E0", "1C8FB0")},
	{"Settings", "SETTINGS", "rbxassetid://124331924736766", K.cs("E6ECF5", "A9B6C8", "6E7C92")},
	{"Free", "FREE", "rbxassetid://103876842715011", K.cs("C9FF92", "66E63C", "2FB21F")},
}
R.SIZE = 104 -- squares overlap their outlines by 7 px
function R.build(items)
	items = items or R.ITEMS
	local sg = game:GetService("StarterGui")
	local keep = sg:FindFirstChild("HUD") and sg.HUD:FindFirstChild("HudRailClient")
	if keep then keep.Parent = nil end
	if sg:FindFirstChild("HUD") then sg.HUD:Destroy() end
	local gui = new("ScreenGui", nil, {Name = "HUD", ResetOnSpawn = false, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets})
	local s, step = R.SIZE, R.SIZE - 7 -- neighbours overlap their outlines
	local rows = math.ceil(#items / 2)
	-- one holder carries the screen-fit UIScale (a GuiObject honours only one UIScale; squares keep theirs for press)
	local rail = new("Frame", gui, {Name = "Rail", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0),
		Size = UDim2.fromOffset(s + step, s + step * (rows - 1)), BackgroundTransparency = 1})
	new("UIScale", rail, {Name = "Fit"})
	for i, it in items do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local b = K.button(rail, "Open" .. it[1], UDim2.fromOffset(s / 2 + col * step, s / 2 + row * step), Vector2.new(s, s), it[4], nil, nil, 2)
		b.AnchorPoint = Vector2.new(0.5, 0.5) -- positions above are square centres
		b.Base:Destroy() -- rail squares: gloss top, no base band
		K.icon(b, it[3], 94, UDim2.new(0.5, 0, 0, 46), 6, -6).Name = "Icon"
		M.text(b, it[2], #it[2] > 6 and 20 or 26, {name = "Label", pos = UDim2.new(0.5, 0, 1, -18), size = UDim2.new(1, 0, 0, 30), anchor = Vector2.new(0.5, 0.5), z = 9})
		M.hudStuds(b)
	end
	return K.finish(gui, keep) -- edges on top, centred anchors, parent to StarterGui
end
return R
