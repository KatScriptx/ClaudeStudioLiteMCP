-- ShopServer (ServerScriptService): pays out ShopCatalog purchases.
-- Products: ProcessReceipt, deduped by PurchaseId in DataStore "ShopReceipts_v1" (Roblox's recommended pattern),
-- grants = player attributes (ClickServer saves them). Returns NotProcessedYet if anything fails, so Roblox retries.
-- Passes: checked on join and when bought in-game -> attribute Pass_<Key> = true.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local DataStoreService = game:GetService("DataStoreService")
local Catalog = require(game:GetService("ReplicatedStorage"):WaitForChild("ShopCatalog"))

local byProduct, byPass = {}, {}
for key, e in Catalog do
	if (e.Product or 0) > 0 then byProduct[e.Product] = e end
	if (e.Pass or 0) > 0 then byPass[e.Pass] = key end
end

local ok, receipts = pcall(DataStoreService.GetDataStore, DataStoreService, "ShopReceipts_v1")
if not ok then receipts = nil warn("[ShopServer] no DataStore (enable Studio API access); purchases can't be deduped") end

MarketplaceService.ProcessReceipt = function(info)
	local entry = byProduct[info.ProductId]
	local player = Players:GetPlayerByUserId(info.PlayerId)
	if not entry or not player or not player:GetAttribute("Loaded") then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- unknown product / player gone / save not loaded: retry later
	end
	local key = info.PlayerId .. "_" .. info.PurchaseId
	if receipts then
		local seen, done = pcall(receipts.GetAsync, receipts, key)
		if not seen then return Enum.ProductPurchaseDecision.NotProcessedYet end
		if done then return Enum.ProductPurchaseDecision.PurchaseGranted end
	end
	for attr, n in entry.Grant or {} do
		player:SetAttribute(attr, (player:GetAttribute(attr) or 0) + n)
	end
	if receipts and not pcall(receipts.SetAsync, receipts, key, true) then
		-- granted but not recorded: undo so a retry can't double-pay
		for attr, n in entry.Grant or {} do player:SetAttribute(attr, (player:GetAttribute(attr) or 0) - n) end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function checkPasses(player)
	for id, key in byPass do
		local owns, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, id)
		if owns and has then player:SetAttribute("Pass_" .. key, true) end
	end
end
Players.PlayerAdded:Connect(checkPasses)
for _, p in Players:GetPlayers() do task.spawn(checkPasses, p) end
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	if bought and byPass[id] then player:SetAttribute("Pass_" .. byPass[id], true) end
end)
