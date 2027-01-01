local get, base = ...
assert(game.Name == "Nations of Warfare", "wrong place: " .. game.Name)
local RS, SS, SP = game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer
local function new(class, props, parent) local o = Instance.new(class) for k, v in props do o[k] = v end o.Parent = parent return o end
local function clear(parent, name) local o = parent:FindFirstChild(name) if o then o:Destroy() end end
local code = {}
for _, f in {"Settings", "Rifle", "Server", "Poses", "Pose", "Client", "Enemies", "Health"} do
	code[f] = get(base .. f .. ".luau")
	assert(#code[f] > 500 and loadstring(code[f]), "bad " .. f)
end
-- scripts
clear(RS, "War")
local War = new("Folder", {Name = "War"}, RS)
for _, n in {"Shoot", "Shown", "Hit", "Act", "Hurt", "Noise"} do new("RemoteEvent", {Name = n}, War) end
for _, n in {"Settings", "Rifle", "Pose"} do new("ModuleScript", {Name = n, Source = code[n]}, War) end
clear(SS, "WarServer") new("Script", {Name = "WarServer", Source = code.Server}, SS)
clear(SS, "WarEnemies") new("Script", {Name = "WarEnemies", Source = code.Enemies}, SS)
local SCS = SP.StarterCharacterScripts
clear(SCS, "Health") new("Script", {Name = "Health", Source = code.Health}, SCS)
game:GetService("Players").RespawnTime = 3.5
local SPS = SP.StarterPlayerScripts
clear(SPS, "WarClient") new("LocalScript", {Name = "WarClient", Source = code.Client}, SPS)
clear(SPS, "WarPoses") new("LocalScript", {Name = "WarPoses", Source = code.Poses}, SPS)
SP.CameraMode = Enum.CameraMode.LockFirstPerson

-- the classic blocky R6 soldier
local COAT, COAT2, SKIN, LEATHER, STEEL = Color3.fromRGB(84, 92, 78), Color3.fromRGB(70, 77, 66), Color3.fromRGB(234, 192, 134), Color3.fromRGB(92, 60, 40), Color3.fromRGB(78, 84, 82)
local F, SM = Enum.Material.Fabric, Enum.Material.SmoothPlastic
local function soldier(name, coat, coat2, angry)
	local m = Instance.new("Model") m.Name = name
	local function limb(n, size, at, color, mat)
		return new("Part", {Name = n, Size = size, CFrame = CFrame.new(at), Color = color, Material = mat or F, TopSurface = "Smooth", BottomSurface = "Smooth"}, m)
	end
	local root = limb("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), coat) root.Transparency = 1
	local torso = limb("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), coat)
	local head = limb("Head", Vector3.new(2, 1, 1), Vector3.new(0, 4.5, 0), SKIN, SM)
	new("SpecialMesh", {MeshType = Enum.MeshType.Head, Scale = Vector3.new(1.25, 1.25, 1.25)}, head)
	local ra = limb("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), coat)
	local la = limb("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), coat)
	local rl = limb("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), coat2)
	local ll = limb("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), coat2)
	local function joint(n, parent, a, b, c0, c1) new("Motor6D", {Name = n, Part0 = a, Part1 = b, C0 = c0, C1 = c1}, parent) end
	local flat = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)
	joint("RootJoint", root, root, torso, flat, flat)
	joint("Neck", torso, torso, head, CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0), CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0))
	joint("Right Shoulder", torso, torso, ra, CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	joint("Left Shoulder", torso, torso, la, CFrame.new(-1, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(0.5, 0.5, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	joint("Right Hip", torso, torso, rl, CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0), CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, 0, 0))
	joint("Left Hip", torso, torso, ll, CFrame.new(-1, -1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(-0.5, 1, 0, 0, 0, -1, 0, 1, 0, 1, 0, 0))
	-- the gear
	local function gear(n, on, size, at, color, mat, tag, shape)
		local p = new("Part", {Name = n, Size = size, Color = color, Material = mat, CanCollide = false, CanTouch = false, Massless = true, TopSurface = "Smooth", BottomSurface = "Smooth"}, m)
		if shape then p.Shape = shape end
		p.CFrame = on.CFrame * at
		new("Weld", {Part0 = on, Part1 = p, C0 = at}, p)
		if tag then p:SetAttribute(tag, true) end
		if tag == "Below" then p:SetAttribute("Body", true) end
		return p
	end
	local turn = CFrame.Angles(0, 0, math.rad(90))
	if angry then
		-- deep eyes under slanted brows, a scowl, dirt. The open mouth shows when he charges
		local D, W, INK = Color3.fromRGB(88, 54, 40), Color3.fromRGB(236, 230, 214), Color3.fromRGB(20, 14, 12)
		local function f(n, w, h, x, y, z, turnBy, color, hide) local p = gear(n, head, Vector3.new(w, h, 0.05), CFrame.new(x, y, -0.6 - z) * CFrame.Angles(0, 0, math.rad(turnBy)), color, SM, "Head") if hide then p.Transparency = 1 end if color == W then p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(150, 146, 132) end return p end
		for _, k in {-1, 1} do
			f("Face", 0.33, 0.25, 0.235 * k, 0.08, 0, 0, D)
			f("Face", 0.25, 0.12, 0.235 * k, 0.055, 0.012, 9 * k, W)
			f("Face", 0.08, 0.12, 0.2 * k, 0.055, 0.02, 0, INK)
			f("Face", 0.4, 0.11, 0.235 * k, 0.165, 0.03, 24 * k, INK)
			f("Face", 0.06, 0.2, 0.06 * k, 0.15, 0.01, -14 * k, D)
			f("Face", 0.05, 0.24, 0.36 * k, -0.2, 0, 24 * k, D)
			f("MouthShut", 0.21, 0.055, 0.09 * k, -0.3, 0.01, -22 * k, INK)
		end
		f("Face", 0.3, 0.07, -0.3, -0.12, 0, -12, D)
		-- a faint light on his face while he charges, so you see it in the dark
		local glow = gear("FaceLight", head, Vector3.new(0.1, 0.1, 0.1), CFrame.new(0, -0.5, -1.7), D, SM, "Head")
		glow.Transparency = 1 glow.CanQuery = false
		new("PointLight", {Color = Color3.fromRGB(255, 214, 180), Range = 4.5, Brightness = 1.1, Shadows = false, Enabled = false}, glow)
		f("MouthOpen", 0.42, 0.34, 0, -0.29, 0.01, 0, INK, true)
		f("MouthOpen", 0.36, 0.07, 0, -0.165, 0.02, 0, W, true)
		f("MouthOpen", 0.3, 0.06, 0, -0.42, 0.02, 0, W, true)
	else for _, f in {{-0.2, 0.1, 0.1, 0.2}, {0.2, 0.1, 0.1, 0.2}, {0, -0.24, 0.3, 0.05}} do
		gear("Face", head, Vector3.new(f[3], f[4], 0.04), CFrame.new(f[1], f[2], -0.61), Color3.fromRGB(34, 28, 24), SM, "Head")
	end end
	gear("HelmetBrim", head, Vector3.new(0.12, 1.95, 1.95), CFrame.new(0, 0.36, 0) * turn, STEEL, Enum.Material.Metal, "Head", "Cylinder")
	new("SpecialMesh", {MeshType = Enum.MeshType.Sphere}, gear("HelmetDome", head, Vector3.new(1.46, 0.95, 1.46), CFrame.new(0, 0.42, 0), STEEL, Enum.Material.Metal, "Head"))
	gear("Collar", torso, Vector3.new(1.3, 0.22, 1.12), CFrame.new(0, 0.95, 0), coat2, F, "Body")
	gear("Belt", torso, Vector3.new(2.08, 0.24, 1.1), CFrame.new(0, -0.62, 0), LEATHER, SM, "Below")
	gear("Buckle", torso, Vector3.new(0.3, 0.26, 0.06), CFrame.new(0, -0.62, -0.56), Color3.fromRGB(176, 148, 84), Enum.Material.Metal, "Below")
	for _, x in {-0.72, -0.42, 0.42, 0.72} do gear("Pouch", torso, Vector3.new(0.26, 0.34, 0.2), CFrame.new(x, -0.66, -0.62), LEATHER, SM, "Below") end
	for _, x in {-0.55, 0.55} do gear("Strap", torso, Vector3.new(0.16, 1.55, 1.06), CFrame.new(x, 0.25, 0), LEATHER, SM, "Body") end
	for i = 0, 3 do gear("Button", torso, Vector3.new(0.09, 0.09, 0.05), CFrame.new(0, 0.62 - i * 0.32, -0.52), Color3.fromRGB(176, 148, 84), Enum.Material.Metal, "Body") end
	gear("Pack", torso, Vector3.new(1.3, 1.15, 0.5), CFrame.new(0, 0.2, 0.76), Color3.fromRGB(112, 96, 70), F, "Body")
	gear("Roll", torso, Vector3.new(1.6, 0.4, 0.4), CFrame.new(0, 0.9, 0.78), Color3.fromRGB(98, 84, 62), F, "Body", "Cylinder")
	for _, l in {rl, ll} do
		gear("Skirt", l, Vector3.new(1.06, 0.85, 1.1), CFrame.new(0, 0.6, 0), coat, F, "Below")
		gear("Boot", l, Vector3.new(1.05, 0.5, 1.12), CFrame.new(0, -0.76, -0.03), Color3.fromRGB(46, 36, 30), SM, "Below")
	end
	for _, a in {ra, la} do gear("Hand", a, Vector3.new(1.02, 0.36, 1.02), CFrame.new(0, -0.83, 0), SKIN, SM) end
	new("Humanoid", {Name = "Humanoid", RigType = Enum.HumanoidRigType.R6, DisplayDistanceType = "None", HealthDisplayType = "AlwaysOff"}, m)
	m.PrimaryPart = root
	return m, root
end
local SRV = game.ServerStorage
clear(SRV, "EnemySoldier") soldier("EnemySoldier", Color3.fromRGB(112, 98, 74), Color3.fromRGB(92, 80, 60), true).Parent = SRV
clear(SRV, "WarShot") new("BindableEvent", {Name = "WarShot"}, SRV)
clear(SP, "StarterCharacter")
soldier("StarterCharacter", COAT, COAT2).Parent = SP
SP.LoadCharacterAppearance = false

-- the gray room
clear(workspace, "GrayRoom")
local room = new("Folder", {Name = "GrayRoom"}, workspace)
local G1, G2, G3 = Color3.fromRGB(120, 122, 124), Color3.fromRGB(96, 98, 101), Color3.fromRGB(140, 142, 144)
local function box(n, size, at, color, mat, turn) return new("Part", {Name = n, Size = size, CFrame = CFrame.new(at) * (turn or CFrame.identity), Color = color or G1, Material = mat or Enum.Material.Concrete, Anchored = true, TopSurface = "Smooth", BottomSurface = "Smooth"}, room) end
local function sign(text, at, size)
	local p = box("Sign", Vector3.new(size or 6, 2, 0.2), at, Color3.fromRGB(40, 41, 43), SM, CFrame.Angles(0, math.pi, 0))
	local g = new("SurfaceGui", {Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40}, p)
	new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(230, 226, 214)}, g)
end
box("Floor", Vector3.new(110, 2, 330), Vector3.new(0, -1, -120), G1)
for i = 0, 15 do box("Line", Vector3.new(110, 0.05, 0.3), Vector3.new(0, 0.02, 30 - i * 20), G2, SM) end
box("WallL", Vector3.new(2, 24, 330), Vector3.new(-56, 11, -120), G3)
box("WallR", Vector3.new(2, 24, 330), Vector3.new(56, 11, -120), G3)
box("WallBack", Vector3.new(114, 24, 2), Vector3.new(0, 11, 46), G3)
box("WallEnd", Vector3.new(114, 24, 2), Vector3.new(0, 11, -286), G2)
-- the left side: cover for you and the enemy. Low walls hide you when you crouch, tall ones when you walk
local BROWN = Color3.fromRGB(104, 86, 66)
local function cover(w, x, z, turn, tall) local p = box(tall and "Tall" or "Cover", Vector3.new(w, tall and 9 or 4, 2), Vector3.new(x, tall and 4.5 or 2, z), G2, nil, CFrame.Angles(0, math.rad(turn or 0), 0)) if not tall then p:SetAttribute("Cover", true) end end
box("Counter", Vector3.new(16, 3, 1.5), Vector3.new(0, 1.5, -2), BROWN, Enum.Material.WoodPlanks)
for _, c in {{-30, -16, 0}, {12, -24, 0}, {-10, -32, 20}, {-44, -40, 90}, {-28, -48, 0}, {8, -52, -15}, {-10, -66, 0}, {14, -78, 0}, {-34, -74, 15}, {-20, -92, 0}, {4, -100, 10}, {-44, -98, 0}, {-8, -122, 0}, {14, -118, 90}, {-32, -124, -10}} do cover(c[1] == -10 and 9 or 7, c[1], c[2], c[3]) end
for _, c in {{-20, -32, 90}, {-50, -60, 0}, {0, -80, 90}, {-24, -110, 90}, {12, -64, 0}} do cover(10, c[1], c[2], c[3], true) end
box("ArenaEnd", Vector3.new(77, 16, 2), Vector3.new(-16.5, 8, -150), G3)
-- the right side: practice. The enemy doesn't come here
box("Divider", Vector3.new(1.5, 12, 278), Vector3.new(22, 6, -147), G3)
box("Counter", Vector3.new(14, 3, 1.5), Vector3.new(32, 1.5, -14), BROWN, Enum.Material.WoodPlanks)
sign("PRACTICE", Vector3.new(32, 7, -9.5), 8)
local starts = new("Folder", {Name = "EnemySpawns"}, room)
for _, x in {-44, -16, 12} do new("Part", {Name = "Start", Size = Vector3.new(3, 0.1, 3), Position = Vector3.new(x, 0.1, -143), Anchored = true, Transparency = 1, CanCollide = false, CanQuery = false}, starts) end
-- mud on the left, a low tunnel and a ladder on the right
local mudPart = box("Mud", Vector3.new(16, 0.3, 46), Vector3.new(-44, 0.1, 5), Color3.fromRGB(74, 56, 42), Enum.Material.Mud) mudPart:SetAttribute("Mud", true)
sign("MUD", Vector3.new(-44, 4.5, -19), 5)
box("TunnelL", Vector3.new(1, 4, 22), Vector3.new(36, 2, 8), G2) box("TunnelR", Vector3.new(1, 4, 22), Vector3.new(44, 2, 8), G2)
box("TunnelTop", Vector3.new(9, 1, 22), Vector3.new(40, 4.9, 8), G2)
sign("CROUCH", Vector3.new(40, 6.6, 19.2), 6)
box("Ledge", Vector3.new(12, 10, 12), Vector3.new(48, 5, 30), G2)
new("TrussPart", {Name = "Ladder", Size = Vector3.new(2, 12, 2), CFrame = CFrame.new(41, 6, 30), Anchored = true, Color = Color3.fromRGB(104, 76, 52), Material = Enum.Material.Wood}, room)
-- targets
local targets = new("Folder", {Name = "Targets"}, room)
local RED, RED2 = Color3.fromRGB(106, 104, 98), Color3.fromRGB(86, 84, 80)
for i, t in {{30, -46}, {36, -74}, {33, -114, 6}, {28, -164}, {36, -234}} do
	local m, r = soldier("Target" .. i, RED, RED2)
	m.Humanoid:Destroy()
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CanCollide = false end end
	r.Anchored = true
	local shift = CFrame.new(t[1], 0, t[2]) * CFrame.Angles(0, math.pi, 0)
	for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CFrame = shift * d.CFrame end end
	m:SetAttribute("Target", true) m:SetAttribute("Health", 100) m:SetAttribute("Down", false) m:SetAttribute("X", t[1])
	if t[3] then m:SetAttribute("Moves", t[3]) end
	m.Parent = targets
	sign((math.abs(t[2]) - 14) .. "", Vector3.new(t[1] + 5, 1, t[2]), 2.6)
end
local bp = workspace:FindFirstChild("Baseplate") if bp then bp.CFrame = CFrame.new(0, -20, 0) bp.Transparency = 1 bp.CanCollide = false for _, d in bp:GetChildren() do if d:IsA("Texture") or d:IsA("Decal") then d.Transparency = 1 end end end
local sp = workspace:FindFirstChildOfClass("SpawnLocation") or new("SpawnLocation", {Anchored = true}, workspace)
sp.Size = Vector3.new(8, 0.2, 8) sp.CFrame = CFrame.new(0, 0.1, 14) sp.Transparency = 1 sp.CanCollide = false sp.Duration = 0
for _, d in sp:GetChildren() do if d:IsA("Decal") then d:Destroy() end end
-- a gray, cloudy light
local L = game.Lighting
L.ClockTime, L.Brightness, L.OutdoorAmbient, L.Ambient = 17.2, 1, Color3.fromRGB(108, 112, 116), Color3.fromRGB(84, 87, 90)
L.ExposureCompensation, L.ShadowSoftness = 0.3, 0.8
L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = 0, 0.3
clear(L, "WarColor") new("ColorCorrectionEffect", {Name = "WarColor", Saturation = -0.35, Contrast = 0.08, TintColor = Color3.fromRGB(255, 250, 240)}, L)
for _, e in L:GetChildren() do if e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") then e.Enabled = false end end
local at = L:FindFirstChildOfClass("Atmosphere") or new("Atmosphere", {}, L)
at.Density, at.Haze, at.Color, at.Decay, at.Glare, at.Offset = 0.72, 6, Color3.fromRGB(122, 126, 130), Color3.fromRGB(84, 87, 90), 0, 0
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(0, 34, 30), Vector3.new(-16, 0, -60))
return "ok, parts " .. #room:GetDescendants()
