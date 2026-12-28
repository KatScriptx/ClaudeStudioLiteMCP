# Server: saving, daily streak, purchases

Two Scripts in ServerScriptService and one shared ModuleScript. The client never decides money: it asks, the server
checks and changes player attributes, the UI listens to the attributes.

| File | Where | Job |
|---|---|---|
| `server/ClickServer.luau` | ServerScriptService | Owns player data: load / save, clicks, levels, Rebirth, Daily, Codes |
| `server/ShopServer.luau` | ServerScriptService | Robux: developer product receipts + game pass ownership |
| `shared/ShopCatalog.luau` | ReplicatedStorage | Shop button `Buy` key -> product / pass id + what it grants. Read by both sides |

## Saving (ClickServer)

- DataStore `PetSimUI_v1`, key `u_<UserId>`, one table: every key of `SAVED` + `Codes` (used codes).
- Load on join with 3 tries. A failed load means the player plays **unsaved** (`Loaded` attribute false) so a bad
  read never overwrites a good save. ShopServer refuses receipts until `Loaded` is true (Roblox retries them later).
- Save on leave, every 120 s, on shutdown (`BindToClose`, waits up to 25 s), after a Daily claim and a code.
  `UpdateAsync` with 3 tries.
- New saved field = add it to `SAVED` with its default. Rename the store (`_v2`) only to wipe everyone.
- Studio: Game Settings > Security > Enable Studio Access to API Services, or every load "fails" (plays unsaved).
- Need session locking (two servers writing one player after a fast teleport)? Swap in ProfileStore; the attribute
  contract stays the same.

## Daily streak

Saved: `ClaimedDay` (1-7, the day last claimed) and `LastClaim` (UTC day number, `os.time() // 86400`).
`rollDaily` derives what the screen shows (`DailyDay`, `DailyDone`): same day -> done; yesterday -> next day (7 wraps
to 1); anything older -> day 1. It is pure, so calling it on join, every 120 s and before each claim is safe.
Self-checks at the bottom of ClickServer assert the rule on every server start.

## Purchases (ShopServer + ShopCatalog)

1. Creator Dashboard: make a Developer Product per consumable (gem packs, egg bundles) and a Game Pass per permanent perk.
2. Paste the ids into `ShopCatalog` (`Product = id` or `Pass = id`). 0 = not set up: the button flashes "Soon!".
3. Products grant through `Grant = { Attribute = amount }`, added to player attributes that ClickServer saves
   (`Gems`, `ChronosEggs`). New currency = add it to `SAVED` too.
4. Receipts are deduped in DataStore `ShopReceipts_v1` by `PlayerId_PurchaseId`; any failure returns
   `NotProcessedYet` so Roblox retries; a grant whose receipt can't be recorded is undone.
5. Passes set attribute `Pass_<Key>` = true on join and right after an in-game purchase. Gameplay reads that
   attribute (`player:GetAttribute("Pass_VIP")`). The shop button says "Owned!" instead of prompting again.
6. Only ONE script in the place may set `MarketplaceService.ProcessReceipt`. If the game already has one, merge
   the catalog lookup into it instead of installing ShopServer.

Not built (show "Soon!"): gifting (`MagicEggsGift`: a product whose receipt grants a pass to a chosen player) and the
gem-priced egg hatches (`Egg_<id>_1/_3/_Auto`: a server gem spend + pet roll). Add them to ShopServer when the game has pets.
Test purchases in Studio are free and real receipts go through the same path.
