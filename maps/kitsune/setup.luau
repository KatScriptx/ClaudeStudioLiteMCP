local HttpGet, base = ...
local JOINTS = {Tail1Base = Vector3.new(-0.000, 3.830, 2.242), Tail1Mid = Vector3.new(-0.000, 5.912, 3.956), Tail1Tip = Vector3.new(-0.000, 7.172, 4.694), Tail2Base = Vector3.new(-0.000, 3.830, 2.242), Tail2Mid = Vector3.new(-1.071, 5.817, 3.910), Tail2Tip = Vector3.new(-1.718, 6.964, 4.683), Tail3Base = Vector3.new(-0.000, 3.830, 2.242), Tail3Mid = Vector3.new(-2.099, 5.034, 4.188), Tail3Tip = Vector3.new(-3.191, 5.852, 5.090), Tail4Base = Vector3.new(-0.000, 3.830, 2.242), Tail4Mid = Vector3.new(-2.391, 4.032, 4.466), Tail4Tip = Vector3.new(-3.658, 4.364, 5.496), Tail5Base = Vector3.new(-0.000, 3.830, 2.242), Tail5Mid = Vector3.new(-2.000, 3.078, 4.633), Tail5Tip = Vector3.new(-3.129, 2.870, 5.740), Tail6Base = Vector3.new(-0.000, 3.830, 2.242), Tail6Mid = Vector3.new(1.071, 5.817, 3.910), Tail6Tip = Vector3.new(1.718, 6.964, 4.683), Tail7Base = Vector3.new(-0.000, 3.830, 2.242), Tail7Mid = Vector3.new(2.099, 5.034, 4.188), Tail7Tip = Vector3.new(3.191, 5.852, 5.090), Tail8Base = Vector3.new(-0.000, 3.830, 2.242), Tail8Mid = Vector3.new(2.391, 4.032, 4.466), Tail8Tip = Vector3.new(3.658, 4.364, 5.496), Tail9Base = Vector3.new(-0.000, 3.830, 2.242), Tail9Mid = Vector3.new(2.000, 3.078, 4.633), Tail9Tip = Vector3.new(3.129, 2.870, 5.740), Body = Vector3.new(0.000, 3.580, 0.042), Ruff = Vector3.new(0.000, 4.080, -1.458), Collar = Vector3.new(0.000, 4.080, -1.458), Charm = Vector3.new(0.000, 4.430, -3.318), Head = Vector3.new(0.000, 6.180, -1.958), Jaw = Vector3.new(0.000, 5.830, -2.358), EarL = Vector3.new(-0.600, 7.130, -2.058), EarR = Vector3.new(0.600, 7.130, -2.058), LegFLUp = Vector3.new(-0.660, 3.580, -1.558), LegBLUp = Vector3.new(-0.660, 3.580, 1.392), LegFLLow = Vector3.new(-0.620, 1.330, -1.738), LegBLLow = Vector3.new(-0.660, 1.330, 2.122), LegFRUp = Vector3.new(0.660, 3.580, -1.558), LegBRUp = Vector3.new(0.660, 3.580, 1.392), LegFRLow = Vector3.new(0.620, 1.330, -1.738), LegBRLow = Vector3.new(0.660, 1.330, 2.122)}

local src = game:GetObjects("rbxassetid://89926714307706")[1]
local pet = Instance.new("Model") pet.Name = "Moonfire Kitsune"
local C = {mid = {36, 42, 76}, midL = {48, 56, 94}, navy = {22, 26, 44}, violet = {118, 62, 182}, silver = {226, 228, 238}, silverD = {200, 204, 222}, charm = {130, 142, 165}, teal = {0, 190, 170}, eye = {0, 190, 170}, black = {16, 18, 28}, rope = {30, 32, 44}}
local groups, n = {}, 0
for _, p in src:GetDescendants() do
	if p:IsA("BasePart") then
		n += 1
		local g, tone = p.Name:match("^(%w+)_(%w+)_%d+_%d+_%d+")
		if not groups[g] then groups[g] = Instance.new("Model") groups[g].Name = g groups[g].Parent = pet groups[g]:SetAttribute("Joint", JOINTS[g]) end
		p.Anchored = true p.CanCollide = false p.CanTouch = false p.CanQuery = false p.Massless = true
		p.Material = (tone == "teal" or tone == "eye" or tone == "charm") and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Color = Color3.fromRGB(table.unpack(C[tone]))
		p.Name = tone p.Parent = groups[g]
	end
end
src:Destroy()
for name in JOINTS do assert(groups[name], "no " .. name) end
local cf, size = pet:GetBoundingBox()
local head, body = groups.Head:GetBoundingBox().Position, groups.Body:GetBoundingBox().Position
local at = Vector3.new(body.X, cf.Y - size.Y / 2, body.Z)
local root = Instance.new("Part") root.Name = "Root" root.Size = Vector3.one root.Transparency = 1 root.Anchored = true root.CanCollide = false root.CanTouch = false root.CanQuery = false
root.CFrame = CFrame.lookAt(at, at + (head - body) * Vector3.new(1, 0, 1)) root.Parent = pet
pet.PrimaryPart = root
pet:SetAttribute("Rig", "Kitsune") pet:SetAttribute("Stroll", true)
pet.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
pet:PivotTo(CFrame.new(47, 20, -45))
root.CFrame = CFrame.new(47, 20, -45) -- RuStudio leaves it behind
local function script(class, name, parent, file)
	local source = HttpGet(base .. file)
	assert(#source > 1000 and not source:find("^404"), "no " .. file)
	local s = parent:FindFirstChild(name) or Instance.new(class)
	s.Name = name s.Source = source s.Parent = parent
end
script("ModuleScript", "KitsuneRig", game.ReplicatedStorage.Modules, "KitsuneRig.luau")
script("LocalScript", "KitsuneAnimator", game.StarterPlayer.StarterPlayerScripts, "KitsuneAnimator.luau")
for _, o in workspace:GetChildren() do if o.Name == "Moonfire Kitsune" or (o.Name == "MoonfireKitsune" and o:IsA("MeshPart")) then o:Destroy() end end
pet.Parent = workspace
return "parts " .. n .. " size " .. tostring(size)
