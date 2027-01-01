local base, test = ...
local Http = game:GetService("HttpService")
local function get(f)
	local s = Http:GetAsync(base .. f)
	local good, problem = loadstring(s, f)
	assert(good, f .. ": " .. tostring(problem))
	return s
end
local RS, SSS, SP, Store = game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts, game.ServerStorage
local src = {}
for _, f in {"PetKinds", "GameEvents", "PetShine", "TradeHub", "EventServer", "AdminServer", "EventShow", "AdminPanel"} do src[f] = get(f .. ".luau") end
if test then src.AdminPanel = get("test/AdminPanel_test.luau") end
src.TrapServer = get(test and "test/TrapServer_test.luau" or "TrapServer.luau")
if not Store:FindFirstChild("Backup_BeforeAdmin") then
	local f = Instance.new("Folder")
	f.Name = "Backup_BeforeAdmin"
	for _, s in {SSS.TrapServer, SP.TradeHub, SP.PetShine, RS.Modules.PetKinds} do local c = s:Clone() if c:IsA("BaseScript") then c.Enabled = false end c.Parent = f end
	f.Parent = Store
end
local function put(parent, name, class)
	local s = parent:FindFirstChild(name)
	if not s then s = Instance.new(class) s.Name = name s.Source = src[name] s.Parent = parent else s.Source = src[name] end
end
put(RS.Modules, "PetKinds", "ModuleScript")
put(RS.Modules, "GameEvents", "ModuleScript")
put(SSS, "EventServer", "ModuleScript")
put(SSS, "AdminServer", "ModuleScript")
for _, n in {"PetShine", "TradeHub", "EventShow"} do put(SP, n, "LocalScript") end
put(SSS, "TrapServer", "Script")

-- the panel, from pieces of Astra's hub
local old = Store:FindFirstChild("AdminPanel")
if old then old:Destroy() end
local gui = game.StarterGui.PetTradingHub:Clone()
gui.Name, gui.Enabled, gui.ResetOnSpawn, gui.DisplayOrder = "AdminPanel", false, false, 110
local pop = gui.Window.Pop
local code = Instance.new("LocalScript")
code.Name, code.Source = "AdminPanel", src.AdminPanel
local function piece(o, name) local c = o:Clone() c.Name = name c.Parent = code return c end
local function empty(o, keep) for _, c in o:GetChildren() do if c:IsA("GuiObject") and not table.find(keep, c.Name) then c:Destroy() end end end
piece(pop.Requests.All, "Tab")
piece(pop.Confirmation.Confirm, "Big")
local card = piece(pop.YourOffer.Ice, "Card")
card:FindFirstChild("Remove"):Destroy()
piece(pop.Requests["@Orbit"], "Player")
empty(piece(pop.YourOffer, "Panel"), {"Studs", "Edge"})
empty(piece(pop.Requests.Search, "Search"), {"Studs", "Edge"})
empty(pop.Requests, {"Studs", "Edge", "Title"})
pop.Requests.Title.Text = "Players"
for _, n in {"YourOffer", "TheirOffer", "Confirmation", "Wallet"} do pop[n]:Destroy() end
pop.Title.Text = "Admin Panel"
for _, o in pop.TitleIcon:GetDescendants() do if o:IsA("ImageLabel") then o.Image = "rbxassetid://124086486336630" end end
pop.TitleIcon.Image = "rbxassetid://124086486336630"
pop.Close.Position = UDim2.new(1, -62, 0, 51)
code.Parent = gui
gui.Parent = Store
local t = SP:FindFirstChild("Test_DeleteMe")
if t then t:Destroy() end
if test then local s = Instance.new("LocalScript") s.Name = "Test_DeleteMe" s.Source = get("test/Client_DeleteMe.luau") s.Parent = SP end
return "installed " .. (test and "TEST" or "REAL")
