-- base: this folder on GitHub. asset: the five treadmills
local base, asset = ...
assert(game.Name == "Trap A Pet", game.Name)
local Http = game:GetService("HttpService")
local function get(f) local s = Http:GetAsync(base .. f) local good, problem = loadstring(s, f) assert(good, f .. ": " .. tostring(problem)) return s end
local RS, SSS, SP, Store = game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts, game.ServerStorage
local src = {server = get("TrapServer.luau"), mills = get("TreadmillServer.luau"), list = get("Treadmills.luau"), client = get("TreadmillClient.luau"), admin = get("AdminServer.luau"), panel = get("AdminPanel.luau")}
if not Store:FindFirstChild("Backup_BeforeTreadmills") then
	local c = SSS.TrapServer:Clone()
	c.Name, c.Enabled = "Backup_BeforeTreadmills", false
	c.Parent = Store
end
if asset then
	local pieces = loadstring(get("MillPieces.luau"))()
	local model = game:GetService("InsertService"):LoadAsset(asset)
	local parts = {}
	for _, p in model:GetDescendants() do
		if p:IsA("MeshPart") then parts[p.Name] = p elseif p:IsA("SpecialMesh") then error("special mesh") end
	end
	local old = Store:FindFirstChild("Treadmills") if old then old:Destroy() end
	local all = Instance.new("Folder") all.Name = "Treadmills"
	local function new(class, props, parent) local o = Instance.new(class) for k, v in props do o[k] = v end o.Parent = parent return o end
	local wrong = {}
	for kind, list in pieces do
		local m = new("Model", {Name = kind}, all)
		for _, q in list do
			local p = parts[q[1]]
			if not p then table.insert(wrong, q[1]) continue end
			local r, g, b = q[1]:match("_(%d+)_(%d+)_(%d+)$")
			p = p:Clone()
			for _, x in p:GetChildren() do x:Destroy() end
			if (p.Size - q[3]).Magnitude > 0.3 then table.insert(wrong, q[1] .. " " .. tostring(p.Size)) end
			p.Name, p.Size, p.CFrame, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = q[1]:match("^%a+_(%w+)_"), q[3], CFrame.new(q[2]) * CFrame.Angles(0, math.pi, 0), true, false, false, false
			p.Color, p.Material = Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)), q[4] and Enum.Material.Neon or Enum.Material.SmoothPlastic
			p.TextureID = ""
			p.Parent = m
		end
		local hide = {Anchored = true, Transparency = 1, CastShadow = false, CanTouch = false}
		local function solid(size, at) local p = new("Part", hide, m) p.Name, p.Size, p.CFrame = "Solid", size, CFrame.new(at) return p end
		solid(Vector3.new(7.2, 1.16, 11.2), Vector3.new(0, 0.58, 0.1))
		solid(Vector3.new(7, 7.4, 1.4), Vector3.new(0, 3.7, -4.9))
		for s = -1, 1, 2 do solid(Vector3.new(0.9, 3.4, 4), Vector3.new(s * 3.05, 2.9, -2.6)) end
		-- the screen: it shows the speed of the owner
		local turn = CFrame.new(0, 6.1, -4.1) * CFrame.Angles(-0.38, 0, 0)
		local p = new("Part", hide, m)
		p.Name, p.Size, p.CFrame, p.CanCollide, p.CanQuery = "Screen", Vector3.new(5.4, 1.7, 0.05), turn * CFrame.new(0, 0, 0.76), false, false
		local s = new("SurfaceGui", {Name = "Gui", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50, LightInfluence = 0, MaxDistance = 120}, p)
		local font = Font.new("rbxasset://fonts/families/FredokaOne.json")
		new("TextLabel", {Name = "Word", BackgroundTransparency = 1, Size = UDim2.fromScale(0.42, 0.4), Position = UDim2.fromScale(0.04, 0.14), FontFace = font, TextScaled = true, TextColor3 = Color3.fromRGB(130, 200, 235), Text = "SPEED", TextXAlignment = Enum.TextXAlignment.Left}, s)
		new("TextLabel", {Name = "Speed", BackgroundTransparency = 1, Size = UDim2.fromScale(0.48, 0.62), Position = UDim2.fromScale(0.48, 0.04), FontFace = font, TextScaled = true, TextColor3 = Color3.fromRGB(140, 250, 255), Text = "--", TextXAlignment = Enum.TextXAlignment.Right}, s)
		local bar = new("Frame", {Name = "Bar", Size = UDim2.fromScale(0.92, 0.17), Position = UDim2.fromScale(0.04, 0.74), BackgroundColor3 = Color3.fromRGB(44, 56, 80), BorderSizePixel = 0}, s)
		new("Frame", {Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(70, 210, 255), BorderSizePixel = 0}, bar)
		m:SetAttribute("Stripe", kind == "Legendary" and Color3.fromRGB(226, 84, 76) or kind == "Secret" and Color3.fromRGB(96, 76, 160) or Color3.fromRGB(74, 78, 94))
		m.WorldPivot = CFrame.new()
	end
	model:Destroy()
	assert(#wrong == 0, "wrong: " .. table.concat(wrong, ", "):sub(1, 900))
	all.Parent = Store
end
local function put(class, name, parent, s)
	local o = parent:FindFirstChild(name) or Instance.new(class)
	o.Name, o.Source, o.Parent = name, s, parent
end
put("ModuleScript", "Treadmills", RS.Modules, src.list)
put("ModuleScript", "TreadmillServer", SSS, src.mills)
put("LocalScript", "TreadmillClient", SP, src.client)
SSS.AdminServer.Source, Store.AdminPanel:FindFirstChild("AdminPanel", true).Source = src.admin, src.panel
SSS.TrapServer.Source = src.server
return "installed"
