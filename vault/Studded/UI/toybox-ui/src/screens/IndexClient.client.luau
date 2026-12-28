local RS, HttpService, Players = game:GetService("RunService"), game:GetService("HttpService"), game:GetService("Players")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("ScreenMotion"))
local gui = script.Parent
local P = gui:WaitForChild("Window").Pop
local player = Players.LocalPlayer
local tiles, chips = {}, {}
for _, t in P.Grid:GetChildren() do if t:IsA("Frame") then table.insert(tiles, t) end end
for _, c in P:GetChildren() do if c.Name:find("^Chip_") and not c.Name:find("_Shadow$") then chips[c.Name:sub(6)] = c end end
local DARK = S and nil
local function owned()
	local ok, t = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("GymOwned") or "{}")
	local set = {}
	if ok then for _, k in t do if type(k) == "table" then for n, v in k do if v then set[n] = true end end end end end
	return set
end
-- found = full colour; not found = black silhouette, "???", dark tile
local base = {}
local function paint()
	local own, n = owned(), 0
	for _, t in tiles do
		local g = t:FindFirstChildOfClass("UIGradient")
		base[t] = base[t] or g.Color
		local found = own[t:GetAttribute("Item")] == true
		if found then n += 1 end
		g.Color = found and base[t] or ColorSequence.new(Color3.fromHex("3A4258"), Color3.fromHex("1E2436"))
		t.View.ImageColor3 = found and Color3.new(1, 1, 1) or Color3.new(0, 0, 0)
		t.View.ImageTransparency = found and 0 or 0.15
		t.Label.Text = found and t:GetAttribute("Item") or "???"
	end
	P.Progress.Label.Text = n .. " / " .. #tiles .. " Found"
	local fill = P.Progress.Fill
	fill.AnchorPoint, fill.Position = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5) -- grows from the left (build centres every anchor)
	fill.Visible = n > 0
	S.tw(fill, 0.5, {Size = UDim2.fromScale(n / #tiles, 1)})
end
player:GetAttributeChangedSignal("GymOwned"):Connect(paint)
-- filter chips: the picked one stays big, the rest a little smaller
local picked
local function pick(r)
	picked = r
	for n, c in chips do S.tw(S.scaler(c), 0.25, {Scale = n == r and 1.06 or 0.94}, Enum.EasingStyle.Back) end
	local k = 0
	for _, t in tiles do
		local show = r == "All" or t:GetAttribute("Rarity") == r
		t.Visible = show
		if show and not S.reduced() then
			k += 1
			local s = S.scaler(t); s.Scale = 0.6
			task.delay(k * 0.025, function() S.tw(s, 0.35, {Scale = 1}, Enum.EasingStyle.Back) end)
		end
	end
	P.Grid.CanvasPosition = Vector2.zero
end
for r, c in chips do S.press(c, function() pick(r) end, 1.1) end
for _, t in tiles do
	t.MouseEnter:Connect(function() S.tw(S.scaler(t), 0.15, {Scale = 1.06}, Enum.EasingStyle.Back) end)
	t.MouseLeave:Connect(function() S.tw(S.scaler(t), 0.15, {Scale = 1}) end)
end
local chipList = {}
for _, r in {"All", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret"} do if chips[r] then table.insert(chipList, chips[r]) end end
local api = S.window(gui, Vector2.new(980, 700), function() paint(); S.cascade(chipList, 0.035); task.delay(0.3, function() pick(picked or "All") end) end)
local hudBtn = S.hudBtn(gui.Parent, "HUD", "OpenIndex") -- your rail ScreenGui + square names
if hudBtn then S.hud(hudBtn, gui) end
-- idle: title icon + trophy wiggle, stars on visible tiles sway
RS.RenderStepped:Connect(function()
	if not api.open or S.reduced() then return end
	local t = os.clock()
	P.TitleIcon.Rotation = -6 + math.sin(t * 2.4) * 7
	P.Trophy.Rotation = 8 + math.sin(t * 3) * 8
end)
