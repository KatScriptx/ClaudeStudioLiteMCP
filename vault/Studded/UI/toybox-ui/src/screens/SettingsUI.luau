-- Settings: small tall window, one row per setting (icon, name, hint, ON/OFF button). Values live in player attributes "Set_<key>".
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local new = M.new
local T = {}
T.ICON = {Gear = "rbxassetid://124331924736766", Music = "rbxassetid://124496008605478", Sfx = "rbxassetid://94659535052457", Vfx = "rbxassetid://135141386631584", Pets = "rbxassetid://106374404816658", Low = "rbxassetid://131389088670356"}
T.ROWS = {
	{"Music", "Music", "Background songs", true},
	{"Sfx", "Sound FX", "Clicks, coins and hits", true},
	{"Vfx", "Effects", "Particles and auras", true},
	{"Pets", "Show Pets", "Other players' pets", true},
	{"Low", "Low Graphics", "Faster on phones", false},
}
function T.build()
	local W, H = 460, 620
	local gui, pop, keep = K.shell({name = "Settings", client = "SettingsClient", W = W, H = H, title = "Settings", titleW = 260,
		icon = T.ICON.Gear, head = K.cs("C9D3E0", "8A9BB4", "5A6A86")})
	for i, r in T.ROWS do
		local y = 122 + (i - 1) * 98
		local row = K.panel(pop, "Row" .. r[1], UDim2.fromOffset(20, y), Vector2.new(W - 40, 84), K.C.dark, 3, 0.9)
		row:SetAttribute("Key", r[1]); row:SetAttribute("Default", r[4])
		K.icon(row, T.ICON[r[1]] or T.ICON.Gear, 62, UDim2.fromOffset(44, 42), 6, -6).Name = "Icon"
		M.text(row, r[2], 28, {name = "Name", pos = UDim2.fromOffset(84, 8), size = UDim2.fromOffset(200, 38), alignX = Enum.TextXAlignment.Left, z = 7, w = 2.5})
		M.text(row, r[3], 17, {name = "Hint", pos = UDim2.fromOffset(84, 44), size = UDim2.fromOffset(210, 26), alignX = Enum.TextXAlignment.Left, z = 7, w = 1.5, color = Color3.fromHex("B9C6DD")})
		K.button(row, "Toggle", UDim2.fromOffset(W - 40 - 118, 16), Vector2.new(104, 52), r[4] and K.C.buy or K.C.close, r[4] and "ON" or "OFF", 26, 7)
	end
	return K.finish(gui, keep)
end
return T
