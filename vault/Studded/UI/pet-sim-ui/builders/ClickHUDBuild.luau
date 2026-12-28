-- ClickHUD builder (Edit time; run via loadstring(src)(name?)). Bottom-centre HUD:
--   CashPill  = gold glossy pill, coin icon hanging off the left end, Amount label.
-- Names are a contract with ClickHUDClient: Root/Fit, CashPill/Pop/Amount/Coin.
local K = require(game.ServerStorage.ShopUIKit:Clone())
local new, corner, stroke, grad, frame, text, image = K.new, K.corner, K.stroke, K.grad, K.frame, K.text, K.image
local WHITE, INK, rgb = K.WHITE, K.INK, K.rgb
local COIN = "rbxassetid://123354190295979" -- art/icons/coin_flat.png (icons/coin_flat.py)

local NAME = ... or "ClickHUD"
local SG = game:GetService("StarterGui")
local old = SG:FindFirstChild(NAME)
if old then old:Destroy() end
local gui = new("ScreenGui", nil, { Name = NAME, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 5,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local root = frame(gui, "Root", 0, 0, 440, 60, WHITE, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18),
	BackgroundTransparency = 1 })
new("UIScale", root, { Name = "Fit" })

-- soft glass sheen that fades out downward (no hard band edge)
local function sheen(p, r, frac)
	local g = frame(p, "Gloss", 3, 3, 0, 0, WHITE, { Size = UDim2.new(1, -6, frac or 0.5, 0), BackgroundTransparency = 0.45, ZIndex = 2 })
	corner(g, r)
	new("UIGradient", g, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(0.6, 0.7), NumberSequenceKeypoint.new(1, 1) }) })
	return g
end

-- cash pill
local pill = frame(root, "CashPill", 0, 0, 220, 50, WHITE, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 26) })
corner(pill, "full")
stroke(pill, 4)
grad(pill, { "FFF08A", "FFC23A", "E8900E" }, 90)
new("UIScale", pill, { Name = "Pop" })
sheen(pill, "full", 0.45)
local amt = text(pill, "Amount", "$0", 40, 6, 0, 0, 30, { Size = UDim2.new(1, -54, 1, -12), TextScaled = true,
	TextXAlignment = Enum.TextXAlignment.Center })
amt.UIStroke.Thickness, amt.UIStroke.Color = 3, rgb("6A3A00")
image(pill, "Coin", COIN, 0, 0, 72, 72, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, -2), Rotation = -8, ZIndex = 4 })

gui.Parent = SG
return gui
