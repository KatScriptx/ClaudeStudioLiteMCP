-- base: this folder on GitHub. ids: the pieces, or nothing for only the scripts. only: see towns.luau
local base, ids, only = ...
assert(game.Name == "Nations of Warfare", game.Name)
local Http = game:GetService("HttpService")
local function get(f) local s = Http:GetAsync(base .. f) local ok, e = loadstring(s, f) assert(ok, f .. ": " .. tostring(e)) return s end
local RS, SSS, SPS, Store = game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts, game.ServerStorage
local put = {{RS.War, "Settings", "Settings"}, {RS.War, "Battles", "Battles"}, {SSS, "WarEnemies", "Enemies"}, {SSS, "WarServer", "Server"}, {SPS, "WarTown", "Town"}, {SPS, "WarMap", "Map"}, {SPS, "WarClient", "Client"}}
for _, p in put do p[4] = get(p[3] .. ".luau") end
if not Store:FindFirstChild("Backup_BeforeThreeTowns") then
	local f = Instance.new("Folder") f.Name = "Backup_BeforeThreeTowns"
	for _, p in put do local s = p[1]:FindFirstChild(p[2]) if s then local x = s:Clone() if x:IsA("BaseScript") then x.Enabled = false end x.Parent = f end end
	f.Parent = Store
end
do -- a script that was added to the list later
	local f, s = Store.Backup_BeforeThreeTowns, SPS.WarClient
	if not f:FindFirstChild("WarClient") then local x = s:Clone() x.Enabled = false x.Parent = f end
end
for _, p in put do
	local s = p[1]:FindFirstChild(p[2])
	if not s then s = Instance.new("ModuleScript") s.Name, s.Parent = p[2], p[1] end
	s.Source = p[4]
end
if ids then loadstring(get("towns.luau"))(function(u) return Http:GetAsync(u) end, base, ids, only) end
return "installed"
