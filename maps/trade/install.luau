-- called with base (GitHub address of this folder) and test (true: the test version of TrapServer)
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
for _, f in {"PetKinds", "PetShine", "TradeServer", "TradeHub", "Tutorial", "GameMusic", "TrapHud", "GameSounds"} do src[f] = get(f .. ".luau") end
src.TrapServer = get(test and "test/TrapServer_test.luau" or "TrapServer.luau")
if test then src.TradeHub = get("test/TradeHub_test.luau") end
if not Store:FindFirstChild("Backup_BeforeTrading") then
	local f = Instance.new("Folder")
	f.Name = "Backup_BeforeTrading"
	for _, s in {SSS.TrapServer, SP.TrapHud, SP.GameSounds} do local c = s:Clone() c.Enabled = false c.Parent = f end
	game.StarterGui.PetTradingHub:Clone().Parent = f
	f.Parent = Store
end
local skin = RS:FindFirstChild("StudSkin") or Instance.new("SurfaceAppearance")
skin.Name, skin.ColorMap, skin.AlphaMode = "StudSkin", "rbxassetid://115837933652592", Enum.AlphaMode.Overlay
skin.Parent = RS
local look = workspace:FindFirstChild("KindTest_DeleteMe")
if look then look:Destroy() end
local function put(parent, name, class)
	local s = parent:FindFirstChild(name)
	if not s then s = Instance.new(class) s.Name = name s.Source = src[name] s.Parent = parent else s.Source = src[name] end
end
put(RS.Modules, "PetKinds", "ModuleScript")
put(SSS, "TradeServer", "ModuleScript")
for _, n in {"PetShine", "TradeHub", "Tutorial", "GameMusic", "TrapHud", "GameSounds"} do put(SP, n, "LocalScript") end
put(SSS, "TrapServer", "Script")
local old = SP:FindFirstChild("Test_DeleteMe")
if old then old:Destroy() end
if test then local s = Instance.new("LocalScript") s.Name = "Test_DeleteMe" s.Source = get("test/Client_DeleteMe.luau") s.Parent = SP end
return "installed " .. (test and "TEST" or "REAL")
