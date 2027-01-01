-- Shiny, Gold and Rainbow pets. Mult: how much more cash they earn. One: 1 of this many wild pets is one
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
function K.Mult(kind) return kind and K.List[kind] and K.List[kind].Mult or 1 end
function K.Name(kind, name) return kind and K.List[kind] and K.List[kind].Text .. " " .. name or name end

-- the parts that get a new colour: the body blocks ("..._stud"). Not the outline, eyes, nose and mouth
local KEEP = {"line", "eye", "dark", "glow", "white", "pink", "root"}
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
function K.Paint(model, kind)
	if not K.List[kind] then return end
	local list, lo, long = parts(model)
	-- a pet's own picture has its colour in it. StudSkin is only the edges of the studs, so every colour shows
	local skin = game:GetService("ReplicatedStorage"):FindFirstChild("StudSkin")
	for _, p in ipairs(list) do
		if p:IsA("MeshPart") and p.TextureID ~= "" then
			p.TextureID = ""
			if skin then skin:Clone().Parent = p end
		end
		local h, s, v = p.Color:ToHSV()
		if kind == "Gold" then
			p.Color = DARK:Lerp(LIGHT, math.clamp(v * (1 - s * 0.35), 0, 1))
		elseif kind == "Shiny" then
			-- another colour than its normal brothers
			p.Color = s < 0.14 and Color3.fromHSV(0.52, 0.16, math.min(1, v * 1.04)) or Color3.fromHSV((h + 0.5) % 1, math.clamp(s, 0.3, 0.8), math.clamp(v * 1.08, 0.3, 0.97))
		else
			p:SetAttribute("Hue", (p.Position.Z - lo) / long * 0.5 + v * 1.1)
			p:SetAttribute("Light", v)
			p.Color = Color3.fromHSV(p:GetAttribute("Hue"), 0.62, 0.55 + 0.4 * v)
		end
	end
end
-- moves the rainbow. list: the painted parts
function K.Rainbow(list, t)
	for _, p in ipairs(list) do p.Color = Color3.fromHSV((p:GetAttribute("Hue") + t * 0.16) % 1, 0.62, 0.55 + 0.4 * p:GetAttribute("Light")) end
end
function K.Sparkle(root, kind)
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparkle"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(K.List[kind].Color:Lerp(Color3.new(1, 1, 1), 0.35))
	e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 0)})
	e.Lifetime, e.Rate, e.Speed = NumberRange.new(0.8, 1.4), kind == "Rainbow" and 11 or 6, NumberRange.new(2.5, 4.5)
	e.SpreadAngle, e.Drag, e.LightEmission = Vector2.new(180, 180), 1.5, 0.4
	e.Parent = root
end
return K
