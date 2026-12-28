--!nonstrict
-- Folk Toybox base primitives.
local M = {}
M.FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
M.INK = Color3.new(0, 0, 0)

local function new(c, p, props) local o = Instance.new(c) for k, v in props or {} do o[k] = v end o.Parent = p return o end
M.new = new
local function stroke(o, c, w, ctx) return new("UIStroke", o, {Color = c or M.INK, Thickness = w, LineJoinMode = Enum.LineJoinMode.Round,
	ApplyStrokeMode = ctx and Enum.ApplyStrokeMode.Contextual or Enum.ApplyStrokeMode.Border}) end
M.stroke = stroke

function M.short(n)
	local s, i = {"", "K", "M", "B", "T"}, 1
	while n >= 1000 and i < #s do n /= 1000; i += 1 end
	return (n < 10 and i > 1 and ("%.1f"):format(n):gsub("%.0$", "") or tostring(math.floor(n))) .. s[i]
end

-- white Montserrat Heavy with a black outline. Outline capped at 8.5% of the text size: thicker fills the holes in o / a / e.
function M.text(p, str, size, o)
	o = o or {}
	local t = new("TextLabel", p, {Name = o.name or "Text", Text = str, FontFace = M.FONT, TextSize = size, TextColor3 = o.color or Color3.new(1, 1, 1),
		BackgroundTransparency = 1, Size = o.size or UDim2.fromScale(1, 1), Position = o.pos or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero,
		TextXAlignment = o.alignX or Enum.TextXAlignment.Center, ZIndex = o.z or 5, Rotation = o.rot or 0})
	stroke(t, M.INK, math.min(o.w or math.clamp(size * 0.09, 2, 4.5), math.max(1.5, size * 0.085)), true)
	return t
end

-- whole studs edge to edge: pick stud counts per axis that keep studs square, stretch the tile a hair (no cut studs)
function M.studs(o, w, h, tile, dark, z)
	local st = tile * 1.5
	local cols, rows, best = 1, 1, math.huge
	local r0 = math.max(1, math.floor(h / st + 0.5))
	for r = math.max(1, r0 - 1), r0 + 1 do
		local sy = h / r
		local c = math.max(1, math.floor(w / sy + 0.5))
		local err = math.abs(w / c - sy) / sy + 0.25 * math.abs(sy - st) / st
		if err < best then best, cols, rows = err, c, r end
	end
	return new("ImageLabel", o, {Name = "Studs", Image = "rbxassetid://6927295847", ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(w / cols * 4, h / rows * 4),
		ImageTransparency = 0.4, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z or o.ZIndex})
end
-- diagonal glass bands across a header
function M.bands(o, z)
	for i, b in {{0.22, 46}, {0.31, 18}, {0.62, 30}} do
		new("Frame", o, {Name = "Band" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(b[1], 0.5), Size = UDim2.new(0, b[2], 1.6, 0), Rotation = 18,
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0, ZIndex = z})
	end
end
function M.icon(p, img, px, pos, o)
	o = o or {}
	return new("ImageLabel", p, {Name = o.name or "Icon", Image = img, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(px, px), Position = pos or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero, Rotation = o.rot or 0, ZIndex = o.z or 6})
end
-- black outline round an icon: 8 black copies px out, the art ("Art") on top
function M.iconOutline(icon, px)
	px = px or 3
	if icon:FindFirstChild("Art") then return icon end
	for i = 1, 8 do
		local a = math.rad(i * 45)
		new("ImageLabel", icon, {Name = "Ink" .. i, Image = icon.Image, ImageColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ScaleType = icon.ScaleType,
			Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(math.cos(a) * px, math.sin(a) * px), ZIndex = icon.ZIndex})
	end
	new("ImageLabel", icon, {Name = "Art", Image = icon.Image, BackgroundTransparency = 1, ScaleType = icon.ScaleType, Size = UDim2.fromScale(1, 1), ZIndex = icon.ZIndex})
	icon.ImageTransparency = 1
	return icon
end
-- a model in a ViewportFrame, framed from the front diagonal. Camera saved as CamCF/CamFov (rebuilt by ViewportCamera at runtime).
function M.view(p, model, size, pos, z, name)
	local vp = new("ViewportFrame", p, {Name = name or "View", BackgroundTransparency = 1, Size = size, Position = pos or UDim2.new(), ZIndex = z or 4,
		Ambient = Color3.fromRGB(170, 170, 185), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-0.5, -1, -0.7)})
	local m = model:Clone()
	for _, d in m:GetDescendants() do if d:IsA("BaseScript") then d:Destroy() end end
	m:PivotTo(CFrame.new())
	local cf, ext = m:GetBoundingBox()
	m:PivotTo(CFrame.new(-cf.Position))
	m.Name = "Model"
	m.Parent = vp
	local cam = new("Camera", vp, {FieldOfView = 34})
	cam.CFrame = CFrame.lookAt(Vector3.new(0.75, 0.42, -1).Unit * ext.Magnitude * 1.12, Vector3.zero)
	vp.CurrentCamera = cam
	vp:SetAttribute("CamCF", cam.CFrame); vp:SetAttribute("CamFov", cam.FieldOfView)
	return vp
end
-- black outline round a ViewportFrame model: 8 black silhouette copies. Never move the 3D per frame (copies lag): animate the 2D holder.
function M.outline(vp, px)
	px = px or 3
	for i = 1, 8 do
		local a = math.rad(i * 45)
		local c = vp:Clone()
		c.Name = vp.Name .. "_Outline" .. i
		c.ImageColor3 = Color3.new(0, 0, 0)
		c.Ambient, c.LightColor = Color3.new(0, 0, 0), Color3.new(0, 0, 0)
		c.Position = vp.Position + UDim2.fromOffset(math.cos(a) * px, math.sin(a) * px)
		c.ZIndex = math.max(vp.ZIndex - 1, 1)
		local cam = c:FindFirstChildOfClass("Camera"); if cam then c.CurrentCamera = cam end
		c.Parent = vp.Parent
	end
end
-- centre every anchor in place (no visual move) so scale/rotate animate from the middle. Skips layout-placed and AutomaticSize objects.
local function laidOut(o) local p = o.Parent; return p and (p:FindFirstChildOfClass("UIListLayout") or p:FindFirstChildOfClass("UIGridLayout")) ~= nil end
-- progress fills ("Fill") keep their left anchor: centred, they grow from the middle and show half at 100%
local function skip(d) return not d:IsA("GuiObject") or laidOut(d) or d.AutomaticSize ~= Enum.AutomaticSize.None or d.Name == "Fill" end
function M.center(root)
	local mid = Vector2.new(0.5, 0.5)
	for _, d in root:GetDescendants() do
		if not skip(d) and d.AnchorPoint ~= mid then
			local a, p, s = d.AnchorPoint, d.Position, d.Size
			d.Position = UDim2.new(p.X.Scale + (0.5 - a.X) * s.X.Scale, p.X.Offset + (0.5 - a.X) * s.X.Offset,
				p.Y.Scale + (0.5 - a.Y) * s.Y.Scale, p.Y.Offset + (0.5 - a.Y) * s.Y.Offset)
			d.AnchorPoint = mid
		end
	end
end
function M.checkCenter(root)
	local bad = {}
	for _, d in root:GetDescendants() do
		if not skip(d) and d.AnchorPoint ~= Vector2.new(0.5, 0.5) then table.insert(bad, d:GetFullName()) end
	end
	return bad
end
-- HUD rail square: 4x4 stud sheet (image 110613161164843), 5 studs per side, +1 outline, big icon with the label over it
function M.hudStuds(btn)
	local st = btn:FindFirstChild("Studs")
	if st then
		st.Image = "rbxassetid://110613161164843"
		st.TileSize = UDim2.fromOffset(btn.Size.X.Offset / 5 * 4, btn.Size.Y.Offset / 5 * 4)
		st.ImageTransparency = 0.78
	end
	local edge = btn:FindFirstChildOfClass("UIStroke") or (btn:FindFirstChild("Edge") and btn.Edge:FindFirstChildOfClass("UIStroke"))
	if edge and not btn:GetAttribute("HudStroked") then edge.Thickness += 1 end
	local lb = btn:FindFirstChild("Label")
	local ls = lb and lb:FindFirstChildOfClass("UIStroke")
	if ls and not btn:GetAttribute("HudStroked") then ls.Thickness += 0.75 end
	btn:SetAttribute("HudStroked", true)
	local ic = btn:FindFirstChild("Icon")
	if ic then ic.Size = UDim2.fromOffset(94, 94); ic.Position = UDim2.new(0.5, 0, 0, 46); ic.ZIndex = 6 end
	if lb then lb.ZIndex = 9; lb.Position = UDim2.new(0.5, 0, 1, -18) end
end
return M
