-- ClickServer (ServerScriptService): owns player data. Click = +cash (x rebirths) and +1 XP; level N needs 10*N XP.
-- Menus RemoteFunction: Rebirth, Daily (claim today's reward), Code (redeem).
-- Saves to DataStore "PetSimUI_v1" (key "u_<userId>"): load on join (3 tries), autosave every 120 s, save on leave
-- and on shutdown. If the load fails the player plays unsaved (attribute Loaded stays false) so a bad read never
-- overwrites a good save. Studio: Game Settings > Security > "Enable Studio Access to API Services" to test saving.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local remote = Instance.new("RemoteEvent")
remote.Name = "Click"
remote.Parent = RS
local fn = Instance.new("RemoteFunction")
fn.Name = "Menus"
fn.Parent = RS

local DAILY = { 50, 100, 250, 500, 1000, 2500, 10000 } -- keep in step with MenusBuild
local CODES = { LAUNCH = 500, EGGS = 1000, CHRONOS = 2500 }
-- saved attributes and their defaults (ShopServer's grants Gems / ChronosEggs live here too)
local SAVED = { Cash = 0, Level = 1, XP = 0, Rebirths = 0, Gems = 0, ChronosEggs = 0, ClaimedDay = 0, LastClaim = 0 }
local function rebirthCost(r) return 100 * 3 ^ r end
local function today() return math.floor(os.time() / 86400) end -- UTC day number

-- Daily streak from what was saved (pure, so calling it any number of times is safe):
-- claimed today -> show that day as done; claimed yesterday -> next day (7 wraps to 1); else day 1.
local function rollDaily(claimedDay, lastClaim, now)
	if lastClaim == now then return math.max(claimedDay, 1), true end
	if lastClaim == now - 1 then return claimedDay % 7 + 1, false end
	return 1, false
end

local ok, store = pcall(DataStoreService.GetDataStore, DataStoreService, "PetSimUI_v1")
if not ok then store = nil warn("[ClickServer] DataStore unavailable: playing unsaved") end

local last, lastFn, used = {}, {}, {}
local function save(p)
	if not store or not p:GetAttribute("Loaded") then return end
	local data = { Codes = used[p] or {} }
	for k in SAVED do data[k] = p:GetAttribute(k) end
	for i = 1, 3 do
		local okSave, err = pcall(store.UpdateAsync, store, "u_" .. p.UserId, function() return data end)
		if okSave then return end
		warn("[ClickServer] save failed", p.Name, err)
		task.wait(i * 2)
	end
end
local function applyDaily(p) -- DailyDay / DailyDone are what the Daily screen reads
	local day, done = rollDaily(p:GetAttribute("ClaimedDay"), p:GetAttribute("LastClaim"), today())
	p:SetAttribute("DailyDay", day)
	p:SetAttribute("DailyDone", done)
end
local function setup(p)
	local data, loaded = nil, false
	if store then
		for i = 1, 3 do
			local okLoad, res = pcall(store.GetAsync, store, "u_" .. p.UserId)
			if okLoad then data, loaded = res, true break end
			task.wait(i)
		end
		if not loaded then warn("[ClickServer] load failed for", p.Name, "- playing unsaved") end
	end
	if not p.Parent then return end
	data = data or {}
	for k, v in SAVED do p:SetAttribute(k, data[k] or v) end
	used[p] = data.Codes or {}
	applyDaily(p)
	p:SetAttribute("Loaded", loaded)
end
Players.PlayerAdded:Connect(setup)
for _, p in Players:GetPlayers() do task.spawn(setup, p) end
Players.PlayerRemoving:Connect(function(p)
	save(p)
	last[p], lastFn[p], used[p] = nil, nil, nil
end)
game:BindToClose(function()
	local left = 0
	for _, p in Players:GetPlayers() do
		left += 1
		task.spawn(function() save(p) left -= 1 end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 25 do task.wait(0.2) end
end)
task.spawn(function()
	while true do
		task.wait(120)
		for _, p in Players:GetPlayers() do
			if p:GetAttribute("XP") then applyDaily(p) end -- rolls the daily over at UTC midnight for players online
			task.spawn(save, p)
		end
	end
end)

remote.OnServerEvent:Connect(function(p)
	local now = os.clock()
	if now - (last[p] or 0) < 0.07 or not p:GetAttribute("XP") then return end -- max ~14 clicks a second
	last[p] = now
	local level, xp = p:GetAttribute("Level"), p:GetAttribute("XP") + 1
	if xp >= level * 10 then level, xp = level + 1, 0 end
	p:SetAttribute("Level", level)
	p:SetAttribute("XP", xp)
	p:SetAttribute("Cash", p:GetAttribute("Cash") + 1 + p:GetAttribute("Rebirths"))
end)

fn.OnServerInvoke = function(p, action, arg)
	if type(action) ~= "string" then return false, "?" end
	local now = os.clock()
	if now - (lastFn[p] or 0) < 0.4 or not p:GetAttribute("Cash") then return false, "Slow down!" end
	lastFn[p] = now
	local cash = p:GetAttribute("Cash")
	if action == "Rebirth" then
		local r = p:GetAttribute("Rebirths")
		if cash < rebirthCost(r) then return false, "Not enough cash" end
		p:SetAttribute("Cash", 0)
		p:SetAttribute("Rebirths", r + 1)
		return true
	elseif action == "Daily" then
		applyDaily(p)
		local d = p:GetAttribute("DailyDay")
		if p:GetAttribute("DailyDone") or not DAILY[d] then return false, "Come back tomorrow!" end
		p:SetAttribute("Cash", cash + DAILY[d])
		p:SetAttribute("ClaimedDay", d)
		p:SetAttribute("LastClaim", today())
		applyDaily(p)
		task.spawn(save, p)
		return true, DAILY[d]
	elseif action == "Code" then
		if type(arg) ~= "string" or #arg > 30 then return false, "Invalid code" end
		local code = (arg:upper():gsub("%s", ""))
		used[p] = used[p] or {}
		if used[p][code] then return false, "Already redeemed!" end
		local v = CODES[code]
		if not v then return false, "Invalid code" end
		used[p][code] = true
		p:SetAttribute("Cash", cash + v)
		task.spawn(save, p)
		return true, "+" .. v .. " Cash!"
	end
	return false, "?"
end

-- self-check of the streak rule (runs at server start; errors loudly if someone breaks it)
do
	local function day(...) return (rollDaily(...)) end
	assert(day(0, 0, 500) == 1, "daily: first ever = day 1")
	assert(day(3, 499, 500) == 4 and day(7, 499, 500) == 1, "daily: next day / wraps after 7")
	assert(day(5, 497, 500) == 1, "daily: missed day resets")
	assert(day(4, 500, 500) == 4 and select(2, rollDaily(4, 500, 500)) == true, "daily: same day shows done")
end
