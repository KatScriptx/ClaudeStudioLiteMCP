-- Folk Toybox: blank screen template. Copy this to start a new screen; rename "Template" everywhere.
-- Edit mode: require(clone.TemplateUI).build() -> StarterGui.Template (keeps its TemplateClient on rebuild).
local K = require(script.Parent:WaitForChild("ScreenKit"))
local M = K.M
local T = {}
function T.build()
	local W, H = 760, 520 -- design size in px; S.window fits it to any screen
	-- shell = window, studded coloured header, divider, title icon, title, red X (named Close)
	local gui, pop, keep = K.shell({name = "Template", client = "TemplateClient", W = W, H = H, title = "Template", titleW = 320,
		icon = "rbxassetid://132412812403924", head = K.cs("A8F4FF", "3CC8E0", "1C8FB0")})
	-- content lives in pop, below the header (K.HH = 102) with 24 px gutters
	local card = K.panel(pop, "Card", UDim2.fromOffset(24, K.HH + 24), Vector2.new(W - 48, 260), K.C.dark, 3, 0.9)
	K.rays(card, UDim2.fromOffset(110, 130), 420, "FFF3CF", 0.75, 3)
	K.icon(card, "rbxassetid://136245131144281", 120, UDim2.fromOffset(110, 130), 6, -6).Name = "Icon"
	M.text(card, "Big Reward", 40, {name = "Title", pos = UDim2.fromOffset(220, 60), size = UDim2.fromOffset(460, 50), alignX = Enum.TextXAlignment.Left, z = 7})
	M.text(card, "Say what it does in one line", 22, {name = "Desc", pos = UDim2.fromOffset(220, 120), size = UDim2.fromOffset(460, 32),
		alignX = Enum.TextXAlignment.Left, z = 7, w = 2, color = Color3.fromHex("B9C6DD")})
	local buy = K.button(pop, "Action", UDim2.fromOffset(W / 2 - 140, H - 24 - 76), Vector2.new(280, 76), K.C.buy, "Claim!", 34, 4)
	K.tight(buy, 4) -- free-standing button: tight shadow (never on X or buttons inside a coloured card)
	K.soft(card, 8, 0.25)
	return K.finish(gui, keep) -- edges on top, centred anchors (warns "[UI] not centred" if something is off), parent
end
return T
