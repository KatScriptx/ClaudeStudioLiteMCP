local base, test = ...
local Http = game:GetService("HttpService")
local function get(f)
	local s = Http:GetAsync(base .. f)
	local good, problem = loadstring(s, f)
	assert(good, f .. ": " .. tostring(problem))
	return s
end
local SSS, SP, Store = game.ServerScriptService, game.StarterPlayer.StarterPlayerScripts, game.ServerStorage
local server, hud, tut = get(test and "test/TrapServer_test.luau" or "TrapServer.luau"), get("TrapHud.luau"), get("Tutorial.luau")
if not Store:FindFirstChild("Backup_BeforePickup") then
	local f = Instance.new("Folder")
	f.Name = "Backup_BeforePickup"
	for _, s in {SSS.TrapServer, SP.TrapHud, SP.Tutorial, SP.PetAnimator} do local c = s:Clone() c.Enabled = false c.Parent = f end
	f.Parent = Store
end
SSS.TrapServer.Source, SP.TrapHud.Source, SP.Tutorial.Source = server, hud, tut
-- a pet on your head doesn't walk in the air
local a = SP.PetAnimator.Source
local old = 'pet.speed = pet.place == "cage" and 0'
if a:find(old, 1, true) then
	local i, j = a:find(old, 1, true)
	a = a:sub(1, i - 1) .. 'pet.speed = (pet.place == "cage" or pet.place == "hold") and 0' .. a:sub(j + 1)
	assert(loadstring(a))
	SP.PetAnimator.Source = a
end
assert(a:find('pet.place == "hold"', 1, true), "animator")
local t = SP:FindFirstChild("Test_DeleteMe")
if t then t:Destroy() end
if test then local s = Instance.new("LocalScript") s.Name = "Test_DeleteMe" s.Source = get("test/Client_DeleteMe.luau") s.Parent = SP end
return "installed " .. (test and "TEST" or "REAL")
