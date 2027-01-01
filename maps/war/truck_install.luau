-- base: this folder on GitHub. what: "scripts" or "all". test: adds the test script
local base, what, test = ...
assert(game.Name == "Nations of Warfare", game.Name)
local Http = game:GetService("HttpService")
local function get(f) local s = Http:GetAsync(base .. f) local ok, e = loadstring(s, f) assert(ok, f .. ": " .. tostring(e)) return s end
local RS, SSS, SPS, Store = game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts, game.ServerStorage
local War = RS.War
local src = {}
for _, f in {"Settings", "Drive", "Trucks", "Truck", "Map", "Client", "Server", "Pose", "Poses"} do src[f] = get(f .. ".luau") end
if not Store:FindFirstChild("Backup_BeforeTruck") then
	local f = Instance.new("Folder") f.Name = "Backup_BeforeTruck"
	for _, s in {War.Settings, War.Pose, SSS.WarServer, SPS.WarClient, SPS.WarPoses} do local x = s:Clone() if x:IsA("BaseScript") then x.Enabled = false end x.Parent = f end
	f.Parent = Store
end
local function put(parent, name, class, source)
	local s = parent:FindFirstChild(name)
	if s then s.Source = source return end
	s = Instance.new(class) s.Name, s.Source, s.Parent = name, source, parent
end
if not War:FindFirstChild("Truck") then local e = Instance.new("RemoteEvent") e.Name, e.Parent = "Truck", War end
put(War, "Settings", "ModuleScript", src.Settings)
put(War, "Pose", "ModuleScript", src.Pose)
put(War, "Drive", "ModuleScript", src.Drive)
put(SSS, "WarServer", "Script", src.Server)
put(SSS, "WarTrucks", "Script", src.Trucks)
put(SPS, "WarClient", "LocalScript", src.Client)
put(SPS, "WarPoses", "LocalScript", src.Poses)
put(SPS, "WarTruck", "LocalScript", src.Truck)
put(SPS, "WarMap", "LocalScript", src.Map)
local out = what == "all" and loadstring(get("truck.luau"))(base, 90977361094016, true) or ""
local o = SPS:FindFirstChild("Test_DeleteMe") if o then o:Destroy() end
workspace:SetAttribute("TestStick", nil)
o = SSS:FindFirstChild("Test_DeleteMe") if o then o:Destroy() end
if test then put(SPS, "Test_DeleteMe", "LocalScript", get("test/Client_DeleteMe.luau")) put(SSS, "Test_DeleteMe", "Script", get("test/Server_DeleteMe.luau")) end
return "installed " .. what .. (test and " TEST " or " ") .. tostring(out)
