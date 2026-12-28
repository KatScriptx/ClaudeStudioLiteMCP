-- Daily Rewards: 7 days, today claimable, claimed/locked states, streak + next-day timer (client decides state).
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new, hex = M.new, Color3.fromHex
local D = {}
local IC = {coins = "rbxassetid://78190095108772", bolt = "rbxassetid://82448039577598", cash = "rbxassetid://77689842675584", gem = "rbxassetid://136245131144281",
	strength = "rbxassetid://121134385003943", moneybag = "rbxassetid://135411772831771", treadmill = "rbxassetid://88613768130850"}
D.DAYS = {{IC.coins, "+1K Cash"}, {IC.bolt, "2x Speed"}, {IC.cash, "+5K Cash"}, {IC.gem, "+10 Gems"}, {IC.strength, "2x Power"}, {IC.moneybag, "+25K Cash"}, {IC.treadmill, "Rare Treadmill"}}
D.C = {card = K.cs("FFE0A3", "FFB347", "E87A12"), big = K.cs("FFF08A", "FFC93A", "F59A12"), wait = K.cs("5A6680", "434E66", "323B50")}
function D.build()
	local W, H = 900, 548
	local gui, pop, keep = K.shell({name = "DailyRewards", client = "DailyRewardsClient", W = W, H = H, title = "Daily Rewards", titleW = 440,
		icon = "rbxassetid://76107714179216", head = K.cs("FFD08A", "FF9A30", "E0601A")})
	M.text(pop, "Streak: 0 days", 22, {name = "Streak", pos = UDim2.fromOffset(560, 20), size = UDim2.fromOffset(220, 32), alignX = Enum.TextXAlignment.Left, z = 5, w = 3})
	M.text(pop, "Next in 00:00", 22, {name = "Next", pos = UDim2.fromOffset(560, 52), size = UDim2.fromOffset(220, 32), alignX = Enum.TextXAlignment.Left, z = 5, w = 3})
	for k, d in D.DAYS do
		local big = k == 7
		local pos = big and UDim2.fromOffset(612, 128) or UDim2.fromOffset(24 + ((k - 1) % 3) * 196, 128 + math.floor((k - 1) / 3) * 204)
		local size = big and Vector2.new(264, 392) or Vector2.new(180, 188)
		local c = K.panel(pop, "Day" .. k, pos, size, big and D.C.big or D.C.card, 3, 0.84)
		c:SetAttribute("Day", k)
		K.rays(c, UDim2.fromOffset(size.X / 2, big and 180 or 92), big and 640 or 380, "FFF3CF", 0.45, 3)
		M.text(c, "Day " .. k, big and 30 or 22, {name = "Title", pos = UDim2.fromOffset(0, big and 12 or 8), size = UDim2.new(1, 0, 0, big and 44 or 30), z = 7, w = big and 3.5 or 2.5})
		K.icon(c, d[1], big and 170 or 84, UDim2.fromOffset(size.X / 2, big and 176 or 90), 6, -6)
		M.text(c, d[2], big and 26 or 18, {name = "Amount", pos = UDim2.fromOffset(0, big and 270 or 136), size = UDim2.new(1, 0, 0, big and 36 or 26), z = 7, w = 2.5})
		local b = K.button(c, "Claim", UDim2.fromOffset(big and 32 or 18, big and 316 or 0), Vector2.new(big and 200 or 144, big and 58 or 40), K.C.buy, "Claim!", big and 28 or 20, 6)
		if not big then b.Position = UDim2.fromOffset(18, 140); b.Visible = false end
		-- claimed veil + tick, locked veil
		local veil = new("Frame", c, {Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0B1020"), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 10, Visible = false})
		M.text(veil, "Claimed", big and 30 or 22, {name = "Label", z = 11, w = 3})
		K.tight(b, 3).Visible = b.Visible
		K.soft(c, 8, 0.25)
	end
	return K.finish(gui, keep)
end
return D
