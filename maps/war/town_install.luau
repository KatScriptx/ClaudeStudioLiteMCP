-- base: this folder on GitHub. what: "scripts", or "all" to build the town again too. test: true adds the two test scripts
local base, what, test = ...
assert(game.Name == "Nations of Warfare", game.Name)
local Http = game:GetService("HttpService")
local function get(f) local s = Http:GetAsync(base .. f) local ok, e = loadstring(s, f) assert(ok, f .. ": " .. tostring(e)) return s end
local RS, SSS, SPS, Store = game.ReplicatedStorage, game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts, game.ServerStorage
local a, b, c = get("Settings.luau"), get("Enemies.luau"), get("Town.luau")
if not Store:FindFirstChild("Backup_BeforeTownBattle") then
	local f = Instance.new("Folder") f.Name = "Backup_BeforeTownBattle"
	for _, s in {RS.War.Settings, SSS.WarEnemies, SPS.WarTown} do local x = s:Clone() if x:IsA("BaseScript") then x.Enabled = false end x.Parent = f end
	f.Parent = Store
end
RS.War.Settings.Source, SSS.WarEnemies.Source, SPS.WarTown.Source = a, b, c
for _, p in {SSS, SPS} do local o = p:FindFirstChild("Test_DeleteMe") if o then o:Destroy() end end
if test then
	local s = Instance.new("Script") s.Name, s.Source, s.Parent = "Test_DeleteMe", get("test/Server_DeleteMe.luau"), SSS
	local l = Instance.new("LocalScript") l.Name, l.Source, l.Parent = "Test_DeleteMe", get("test/Client_DeleteMe.luau"), SPS
end
if what == "all" then
	loadstring(get("town.luau"))(function(u) return Http:GetAsync(u) end, base, {89062343759008, 108486451268817, 122864561060743, 127405809039396})
	for _ = 1, 24 do task.wait(1) local t = workspace.Terrain:GetAttribute("Town") if t:sub(1, 4) == "done" or t:sub(1, 5) == "ERROR" then break end end
end
return "installed " .. what .. (test and " TEST" or "") .. " " .. tostring(workspace.Terrain:GetAttribute("Town"))
