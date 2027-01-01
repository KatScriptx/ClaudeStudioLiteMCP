-- Shiny, Gold and Rainbow pets, and mutations from events. Mult: how much more cash they earn. One: 1 of this many wild pets is one
-- A kind is a text: "Gold", "Starstruck", or both: "Gold+Starstruck". Both count: 4 x 6 = 24 times the cash
local K = {}
K.List = {
	Shiny = {Mult = 2, One = 20, Text = "SHINY", Color = Color3.fromRGB(150, 235, 255)},
	Gold = {Mult = 4, One = 60, Text = "GOLD", Color = Color3.fromRGB(255, 205, 60)},
	Rainbow = {Mult = 10, One = 250, Text = "RAINBOW", Color = Color3.fromRGB(255, 130, 220)},
}
K.Order = {"Rainbow", "Gold", "Shiny"} -- the rarest is rolled first

function K.Roll(rng)
	for _, kind in ipairs(K.Order) do if rng:NextInteger(1, K.List[kind].One) == 1 then return kind end end
end

-- mutations. The pet's own colours are mixed with Dark (for its dark blocks) and Light. Mix: how much of it
local rgb = Color3.fromRGB
K.Muts = {
	Frozen = {Mult = 3, Text = "FROZEN", Color = rgb(150, 228, 255), Dark = rgb(58, 128, 196), Light = rgb(216, 244, 255), Mix = 0.75, Icon = 89504304993019},
	Shocked = {Mult = 4, Text = "SHOCKED", Color = rgb(255, 222, 70), Dark = rgb(38, 52, 130), Light = rgb(255, 230, 84), Mix = 0.75},
	Candied = {Mult = 5, Text = "CANDIED", Color = rgb(255, 140, 200), Dark = rgb(255, 104, 176), Light = rgb(255, 236, 246), Stripe = rgb(140, 226, 204), Mix = 0.8, Icon = 77050530750144},
	Starstruck = {Mult = 6, Text = "STARSTRUCK", Color = rgb(192, 160, 255), Dark = rgb(42, 28, 112), Light = rgb(158, 128, 246), Mix = 0.75, Icon = 76860407531483},
	Cursed = {Mult = 8, Text = "CURSED", Color = rgb(255, 92, 100), Dark = rgb(20, 14, 24), Light = rgb(158, 26, 44), Mix = 0.82},
}
K.MutOrder = {"Frozen", "Shocked", "Candied", "Starstruck", "Cursed"}

-- "Gold+Starstruck" gives "Gold", "Starstruck"
function K.Split(kind)
	local base, mut
	for part in string.gmatch(kind or "", "[^+]+") do
		if K.List[part] then base = part elseif K.Muts[part] then mut = part end
	end
	return base, mut
end
function K.Join(base, mut) return base and mut and base .. "+" .. mut or base or mut end
function K.Mult(kind)
	local base, mut = K.Split(kind)
	return (base and K.List[base].Mult or 1) * (mut and K.Muts[mut].Mult or 1)
end
function K.Text(kind)
	local base, mut = K.Split(kind)
	return (mut and K.Muts[mut].Text or "") .. (base and mut and " " or "") .. (base and K.List[base].Text or "")
end
function K.Color(kind)
	local base, mut = K.Split(kind)
	return mut and K.Muts[mut].Color or base and K.List[base].Color
end
function K.Name(kind, name) local text = K.Text(kind) return text ~= "" and text .. " " .. name or name end

-- the parts that get a new colour: the body blocks ("..._stud"). Not the outline, eyes, nose and mouth
local KEEP = {"line", "eye", "dark", "black", "glow", "white", "pink", "root"}
local function body(p)
	if p.Transparency >= 1 or p.Name == "Root" then return false end
	if p.Name:sub(-5) == "_stud" then return true end
	if p.Name:sub(-6) == "_plain" then return p.Name:sub(1, 4) ~= "Head" end
	local name = p.Name:lower()
	for _, word in ipairs(KEEP) do if name:find(word) then return false end end
	return true
end
local function parts(model)
	local list, lo, hi = {}, math.huge, -math.huge
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and body(p) then
			table.insert(list, p)
			lo, hi = math.min(lo, p.Position.Z), math.max(hi, p.Position.Z)
		end
	end
	return list, lo, math.max(hi - lo, 0.1)
end

local DARK, LIGHT = Color3.fromRGB(176, 112, 16), Color3.fromRGB(255, 222, 110)
local function mix(color, m, i)
	local _, _, v = color:ToHSV()
	local to = m.Stripe and i % 3 == 0 and m.Stripe or m.Dark:Lerp(m.Light, math.clamp((v - 0.15) / 0.8, 0, 1))
	return color:Lerp(to, m.Mix)
end
-- a pet that is already there can get its mutation later: K.Paint(model, "Starstruck")
function K.Paint(model, kind)
	local base, mut = K.Split(kind)
	if not (base or mut) then return end
	local list, lo, long = parts(model)
	-- a pet's own picture has its colour in it. StudSkin is only the edges of the studs, so every colour shows
	local skin = game:GetService("ReplicatedStorage"):FindFirstChild("StudSkin")
	for i, p in ipairs(list) do
		if p:IsA("MeshPart") and p.TextureID ~= "" then
			p.TextureID = ""
			if skin then skin:Clone().Parent = p end
		end
		local h, s, v = p.Color:ToHSV()
		if base == "Gold" then
			p.Color = DARK:Lerp(LIGHT, math.clamp(v * (1 - s * 0.35), 0, 1))
		elseif base == "Shiny" then
			-- another colour than its normal brothers
			p.Color = s < 0.14 and Color3.fromHSV(0.52, 0.16, math.min(1, v * 1.04)) or Color3.fromHSV((h + 0.5) % 1, math.clamp(s, 0.3, 0.8), math.clamp(v * 1.08, 0.3, 0.97))
		elseif base then
			p:SetAttribute("Hue", (p.Position.Z - lo) / long * 0.5 + v * 1.1)
			p:SetAttribute("Light", v)
			p.Color = Color3.fromHSV(p:GetAttribute("Hue"), 0.62, 0.55 + 0.4 * v)
		end
		p:SetAttribute("Nr", i)
		if mut then p.Color = mix(p.Color, K.Muts[mut], i) end
	end
end
-- moves the rainbow. list: the painted parts. With a mutation half of its colour stays
function K.Rainbow(list, t, mut)
	for _, p in ipairs(list) do
		local c = Color3.fromHSV((p:GetAttribute("Hue") + t * 0.16) % 1, 0.62, 0.55 + 0.4 * p:GetAttribute("Light"))
		p.Color = mut and c:Lerp(mix(c, K.Muts[mut], p:GetAttribute("Nr") or 1), 0.6) or c
	end
end
local function emitter(root, name, color, rate, size, texture)
	local old = root:FindFirstChild(name)
	if old then old:Destroy() end
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = texture or "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, 0)})
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.8, 1.4), rate, NumberRange.new(2.5, 4.5)
	e.SpreadAngle, e.Drag, e.LightEmission = Vector2.new(180, 180), 1.5, texture and 0 or 0.4
	if texture then e.RotSpeed, e.Rotation = NumberRange.new(-90, 90), NumberRange.new(0, 360) end
	e.Parent = root
end
function K.Sparkle(root, kind)
	local base, mut = K.Split(kind)
	if base then emitter(root, "Sparkle", K.List[base].Color:Lerp(Color3.new(1, 1, 1), 0.35), base == "Rainbow" and 11 or 6, 0.75) end
	if mut then
		local m = K.Muts[mut]
		emitter(root, "MutSparkle", m.Icon and Color3.new(1, 1, 1) or m.Color, m.Icon and 5 or 9, m.Icon and 1 or 0.8, m.Icon and "rbxassetid://" .. m.Icon or nil)
	end
end
return K
