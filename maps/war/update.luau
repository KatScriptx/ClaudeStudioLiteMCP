local get, base = ...
assert(game.Name == "Nations of Warfare", game.Name)
local SPS, War = game.StarterPlayer.StarterPlayerScripts, game.ReplicatedStorage.War
if not War:FindFirstChild("Pose") then local m = Instance.new("ModuleScript") m.Name = "Pose" m.Parent = War end
if not War:FindFirstChild("Noise") then local n = Instance.new("RemoteEvent") n.Name = "Noise" n.Parent = War end
for f, o in {Pose = War.Pose, Settings = War.Settings, Rifle = War.Rifle, Server = game.ServerScriptService.WarServer, Enemies = game.ServerScriptService.WarEnemies, Poses = SPS.WarPoses, Client = SPS.WarClient, Health = game.StarterPlayer.StarterCharacterScripts.Health} do
	local s = get(base .. f .. ".luau")
	assert(#s > 400 and loadstring(s), "bad " .. f)
	o.Source = s
end
for _, c in workspace:GetChildren() do if c.Name:sub(1, 8) == "LookTest" then c:Destroy() end end
return "updated"
