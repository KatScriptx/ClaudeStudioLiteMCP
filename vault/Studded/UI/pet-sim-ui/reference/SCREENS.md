# Screens and their name contracts

Clients find pieces by name. Rename something in a builder and you must rename it in the client.

## ClickHUD (`builders/ClickHUDBuild.luau`, `client/ClickHUDClient.luau`)

`ClickHUD > Root (Fit) > CashPill (Pop) > Amount, Coin, Gloss`.
Data: player attribute `Cash` (server). World click / tap fires `ReplicatedStorage.Click`.

## EggShop (`builders/EggShopBuild.luau`, `client/EggShopClient.luau`)

`EggShop > OpenButton (Fit) > Face`, `Dim`, `Window (Fit) > Body (Pop)`:
- header: `Title`, `Tabs > Tab_<Name> > On, Icon, Label` (+ the client's sliding pill), `Currency > Amount, Plus`, `Close`.
- `Page_Featured` (default): featured carousel card (FEATURED PASS chip, title, desc, price buttons, art, page dots + arrows),
  two offer cards (Chronos Egg "From 399", Secret Hunter SALE with struck price), wide Chronos Egg EXCLUSIVE card
  (art box with LIMITED! tag, lineup of 5 pets with odds coloured by rarity, You have N + Open, 1 / 3 / 10 Eggs price rows, BEST VALUE).
- `Page_Eggs`, `Page_Passes`, `Page_Tokens`: grids of cards in the same anatomy.
Purchases: `onBuy(id, btn)` at the top of the client is the single hook. Wire product ids there (MarketplaceService
PromptProductPurchase / PromptGamePassPurchase) and grant on the server via ProcessReceipt. Prices shown are sample data.

## Menus (`builders/MenusBuild.luau`, `client/MenusClient.luau`)

`Menus > Open_<Key>` (HUD squares, attr `Menu`) + `Dim` + `Window_<Key> (Fit) > Body (Pop) > Back (Pattern), Title, Close, Panel`.
Keys: Settings, Quests, Updates, Inventory, Daily, Rebirth, Codes.

| Screen | Panel contents | Data |
|---|---|---|
| Settings 700 x 560 | 5 row cards: Music + Sfx sliders, Low Graphics / Show Other Pets / Notifications toggles | SoundGroups Music / SFX; save via server if wanted |
| Quests | timer tag "Resets in", 4 quest rows: icon box, title, progress bar "n / goal", reward gem +N, Go (grey) / Claim! (lime) | sample data: wire to a server quest service |
| Updates | scrolling list of version cards: Update N tag, date, title, bullet lines, NEW! tilted tag on the newest | edit the list in the builder |
| Inventory | 4-wide tile grid (rarity gradient tile, pet art, multiplier, green tick if equipped), Equipped n/4 + n/50 tags, detail pane (art on rays, name, rarity pill, stats, Equip / Unequip) | sample data |
| Daily | Day1..7 cards (`Claim`, `Veil`, `Done` tick, coin art, amount); day 7 wide gold Mega Chest; "Day n / 7" tag | `Menus` RF "Daily"; attrs `DailyDay`, `DailyDone` |
| Rebirth | Now / After cards (x mult, "Cash per click"; After has RayClip.Rays), Arrow, Cost bar (`Bar.Fill`, `Bar.Count`), Note, `Go` with Shine | `Menus` RF "Rebirth"; attr `Rebirths`; cost `100 * 3^r` |
| Codes | Hint, `Well.Box` TextBox, `Redeem` with Shine, `Feedback` | `Menus` RF "Code"; codes table on the server |

## Server (`server/ClickServer.luau`)

Creates `ReplicatedStorage.Click` (RemoteEvent) and `ReplicatedStorage.Menus` (RemoteFunction, 0.4 s throttle per player).
Click (max ~14/s): +(1 + Rebirths) cash, +1 XP, level up at `Level * 10`. Rebirth: needs `100 * 3^Rebirths` cash, resets cash.
Daily: rewards 50 / 100 / 250 / 500 / 1000 / 2500 / 10000. ClickServer saves `ClaimedDay` + `LastClaim` (UTC day number) and
derives `DailyDay` / `DailyDone` from them: claimed yesterday -> next day (7 wraps to 1), missed a day -> day 1, claimed today
-> done. It re-derives on join, every 120 s (rolls over at UTC midnight for players online) and before each claim.
Codes: LAUNCH 500, EGGS 1000, CHRONOS 2500, once per player; used codes are saved. Purchases: see `reference/SERVER.md`.
