-- Folk Toybox: shared screen kit. Window shell, panels, buttons, icons, rays, soft/tight shadows, finishing pass.
-- Needs ToyboxBase (the base primitives) as a sibling ModuleScript.
local M = require(script.Parent:WaitForChild("ToyboxBase"))
local new, hex, stroke = M.new, Color3.fromHex, M.stroke
local K = {M = M}
local BLACK = Color3.new(0, 0, 0)
local SHADOW = "rbxassetid://128798997810646"
K.HH = 102
function K.cs(...)
	local k, a = {}, {...}
	for i, h in a do table.insert(k, ColorSequenceKeypoint.new((i - 1) / (#a - 1), hex(h))) end
	return ColorSequence.new(k)
end
function K.grad(o, seq) local g = o:FindFirstChildOfClass("UIGradient") or new("UIGradient", o, {}); g.Color = seq; g.Rotation = 90; return g end
K.C = {
	buy = K.cs("C9FF92", "66E63C", "2FB21F"), close = K.cs("FF4545", "FF1F1F", "E00000"), gold = K.cs("FFF08A", "FFC93A", "F59A12"),
	body = K.cs("2A3F62", "1F3050", "16233D"), dark = K.cs("3A4A66", "2C3A54", "222D44"),
}
K.RARITY = {
	Common = {K.cs("EDEDED", "B5B5B5", "808080"), "D9D9D9"}, Uncommon = {K.cs("A6F57A", "4CCB3A", "2A9A24"), "7CF25A"},
	Rare = {K.cs("86DCFF", "3FA8F2", "2276D4"), "5CC8FF"}, Epic = {K.cs("D7A6FF", "9C55F0", "6A28C8"), "C08CFF"},
	Legendary = {K.cs("FFE27A", "FFB52E", "E8801A"), "FFC93A"}, Mythic = {K.cs("FF9AB8", "FF4F7E", "C81E4E"), "FF6A93"},
	Secret = {K.cs("6B5BFF", "3A2A9A", "15103A"), "B9A8FF"},
}
K.ORDER = {"Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret"}
function K.panel(p, name, pos, size, seq, z, studT)
	local f = new("Frame", p, {Name = name, Position = pos, Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z, ClipsDescendants = true})
	stroke(f, BLACK, 4); K.grad(f, seq)
	M.studs(f, size.X, size.Y, 22, nil, z).ImageTransparency = studT or 0.82
	return f
end
function K.button(p, name, pos, size, seq, label, ts, z)
	local b = new("TextButton", p, {Name = name, Text = "", AutoButtonColor = false, Position = pos, Size = UDim2.fromOffset(size.X, size.Y), BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0, ZIndex = z, ClipsDescendants = true})
	stroke(b, BLACK, 4); K.grad(b, seq)
	M.studs(b, size.X, size.Y, 22, nil, z).ImageTransparency = 0.8
	local hi = new("Frame", b, {Name = "Hi", Size = UDim2.new(1, 0, 0.45, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = z})
	new("UIGradient", hi, {Rotation = 90, Transparency = NumberSequence.new(0.7, 1)})
	new("Frame", b, {Name = "Base", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, math.floor(size.Y * 0.12)),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = z})
	if label then M.text(b, label, ts, {name = "Label", z = z + 2, w = math.clamp(ts * 0.08, 2.5, 4.5)}) end
	new("UIScale", b, {Name = "Press"})
	return b
end
function K.icon(p, img, px, pos, z, rot, anchor)
	local i = M.icon(p, img, px, pos, {anchor = anchor or Vector2.new(0.5, 0.5), rot = rot or 0, z = z})
	M.iconOutline(i, px > 80 and 3 or 2.5)
	return i
end
function K.rays(p, pos, px, col, t, z)
	return new("ImageLabel", p, {Name = "Rays", Image = "rbxassetid://101267161684975", ImageColor3 = hex(col), ImageTransparency = t, BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(px, px), ZIndex = z})
end
-- shadows: soft (windows, big panels) and tight (small free-standing buttons, tiles). Never on X buttons or
-- buttons sitting inside a coloured panel (they darken the panel round the button).
local function shade(o, dy, alpha, pad, scale)
	return new("ImageLabel", o.Parent, {Name = o.Name .. "_Shadow", Image = SHADOW, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(64, 64, 192, 192), SliceScale = scale,
		ImageColor3 = hex("05081A"), ImageTransparency = alpha, BackgroundTransparency = 1, AnchorPoint = o.AnchorPoint, Rotation = o.Rotation,
		Position = o.Position + UDim2.fromOffset(-pad + 2 * pad * o.AnchorPoint.X, -pad + 2 * pad * o.AnchorPoint.Y + dy), Size = o.Size + UDim2.fromOffset(2 * pad, 2 * pad),
		ZIndex = math.max(o.ZIndex - 1, 0)})
end
function K.soft(o, dy, alpha) return shade(o, dy, alpha or 0.25, 64, 1) end
function K.tight(o, dy, alpha) return shade(o, dy, alpha or 0.2, 32, 0.5) end

-- window shell: header (colour ramp), studs, divider, title icon, title, X. Returns gui, pop, keep (the old client script).
function K.shell(o)
	local sg = game:GetService("StarterGui")
	local keep = sg:FindFirstChild(o.name) and sg[o.name]:FindFirstChild(o.client)
	if keep then keep.Parent = nil end
	if sg:FindFirstChild(o.name) then sg[o.name]:Destroy() end
	local W, H, HH = o.W, o.H, K.HH
	local gui = new("ScreenGui", nil, {Name = o.name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = o.order or 7, ZIndexBehavior = Enum.ZIndexBehavior.Sibling})
	gui:SetAttribute("Modal", true)
	local win = new("Frame", gui, {Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W, H),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.08, BorderSizePixel = 0, ZIndex = 1})
	K.grad(win, o.body or K.C.body)
	new("UIScale", win, {Name = "Fit"})
	stroke(win, BLACK, 5)
	do local bs = M.studs(win, W, H - HH, 22, nil, 0); bs.ImageTransparency = 0.93; bs.Size = UDim2.new(1, 0, 1, -HH); bs.Position = UDim2.fromOffset(0, HH) end
	local pop = new("Frame", win, {Name = "Pop", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1})
	new("UIScale", pop, {Name = "PopScale"})
	local head = new("Frame", pop, {Name = "Header", Size = UDim2.new(1, 0, 0, HH), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ZIndex = 2, ClipsDescendants = true})
	K.grad(head, o.head)
	M.studs(head, W, HH, 22, nil, 2).ImageTransparency = 0.8
	M.bands(head, 2)
	new("Frame", head, {Name = "TopLine", Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 2})
	new("Frame", pop, {Name = "Divider", Position = UDim2.fromOffset(0, HH), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 3})
	K.icon(pop, o.icon, 88, UDim2.fromOffset(60, 52), 5, -6).Name = "TitleIcon"
	M.text(pop, o.title, 56, {name = "Title", pos = UDim2.fromOffset(114, 6), size = UDim2.fromOffset(o.titleW or 300, 90), alignX = Enum.TextXAlignment.Left, z = 5, w = 4.5})
	local x = K.button(pop, "Close", UDim2.fromOffset(W - 95, 12), Vector2.new(82, 78), K.C.close, "X", 50, 5)
	x.Studs:Destroy(); x.Hi:Destroy(); x.Base:Destroy()
	return gui, pop, keep
end
-- finishing pass: window shadow, black outlines moved to a top "Edge" layer, centred anchors + check, parent
function K.finish(gui, keep)
	local win = gui:FindFirstChild("Window")
	if win then new("UIScale", K.soft(win, 14, 0.1), {Name = "Fit"}) end -- HUD guis have no window
	for _, d in gui:GetDescendants() do
		if d:IsA("UIStroke") then
			d.Color = BLACK; d.Transparency = 0
			if d.ApplyStrokeMode == Enum.ApplyStrokeMode.Border and d.Parent:IsA("GuiObject") and d.Parent.Name ~= "Edge" then
				local o = d.Parent
				local top = o.ZIndex
				for _, c in o:GetDescendants() do if c:IsA("GuiObject") then top = math.max(top, c.ZIndex) end end
				local e = new("Frame", o, {Name = "Edge", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = top + 1})
				local cr = o:FindFirstChildOfClass("UICorner"); if cr then cr:Clone().Parent = e end
				d.Parent = e
				if o.Name == "Window" then d.BorderStrokePosition = Enum.BorderStrokePosition.Inner; d.Thickness = 5
				elseif o.ClipsDescendants then d.BorderStrokePosition = Enum.BorderStrokePosition.Inner
				else d.BorderStrokePosition = Enum.BorderStrokePosition.Center; d.Thickness = math.floor(d.Thickness * 1.5 + 0.5) end
			end
		end
	end
	M.center(gui)
	local bad = M.checkCenter(gui)
	if #bad > 0 then warn("[UI] not centred: " .. table.concat(bad, ", ")) end
	if keep then keep.Parent = gui end
	gui.Parent = game:GetService("StarterGui")
	return gui
end
return K
