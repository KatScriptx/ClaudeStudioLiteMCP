-- Free Rewards: gifts that unlock with play time. Client runs the timers; granting is the server's job (not wired yet).
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new, hex = M.new, Color3.fromHex
local R = {}
local IC = {coins = "rbxassetid://78190095108772", bolt = "rbxassetid://82448039577598", cash = "rbxassetid://77689842675584", gifts = "rbxassetid://132412812403924",
	strength = "rbxassetid://121134385003943", moneybag = "rbxassetid://135411772831771", gemchest = "rbxassetid://79466628555036", treadmill = "rbxassetid://88613768130850"}
R.GIFTS = {
	{60, IC.coins, "+1K Cash"}, {180, IC.bolt, "2x Speed"}, {300, IC.cash, "+5K Cash"}, {600, IC.gifts, "Mystery Gift"},
	{900, IC.strength, "2x Power"}, {1200, IC.moneybag, "+25K Cash"}, {1800, IC.gemchest, "Gem Chest"}, {2700, IC.treadmill, "Rare Treadmill"},
}
R.C = {card = K.cs("FFC2EC", "FF7ACB", "D8389A"), wait = K.cs("5A6680", "434E66", "323B50")}
function R.build()
	local W, H = 900, 612
	local gui, pop, keep = K.shell({name = "FreeRewards", client = "FreeRewardsClient", W = W, H = H, title = "Free Rewards", titleW = 420,
		icon = "rbxassetid://132412812403924", head = K.cs("FFB8E8", "FF5FBF", "D21E88")})
	K.icon(pop, "rbxassetid://109263089239848", 54, UDim2.fromOffset(560, 51), 6, 8).Name = "Clock"
	M.text(pop, "Play to unlock!", 24, {name = "Hint", pos = UDim2.fromOffset(594, 30), size = UDim2.fromOffset(200, 44), alignX = Enum.TextXAlignment.Left, z = 5, w = 3})
	for k, g in R.GIFTS do
		local x, y = 24 + ((k - 1) % 4) * 218, 128 + math.floor((k - 1) / 4) * 240
		local c = K.panel(pop, "Gift" .. k, UDim2.fromOffset(x, y), Vector2.new(198, 220), R.C.card, 3, 0.84)
		c:SetAttribute("Seconds", g[1])
		K.rays(c, UDim2.fromOffset(99, 96), 420, "FFD8F2", 0.45, 3)
		M.text(c, g[3], 20, {name = "Title", pos = UDim2.fromOffset(0, 10), size = UDim2.new(1, 0, 0, 32), z = 7, w = 2.5})
		K.icon(c, g[2], 92, UDim2.fromOffset(99, 98), 6, -6)
		local b = K.button(c, "Claim", UDim2.fromOffset(14, 154), Vector2.new(170, 52), R.C.wait, "00:00", 26, 6)
		K.soft(c, 8, 0.25)
		K.tight(b, 3)
	end
	return K.finish(gui, keep)
end
return R
