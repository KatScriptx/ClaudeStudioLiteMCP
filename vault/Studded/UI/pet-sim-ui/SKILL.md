---
name: folk-pet-sim-ui
description: Folk Pet Sim UI by LihFolk. Build Roblox simulator UI in the Pet Sim / "simulator UI" look - glossy candy-gradient cards and buttons with thick dark-ink outlines, a lip + gloss band + white inner rim on every button, Fredoka One white text with ink stroke and drop copy, tilted cartoon icons, spinning rays behind rewards, sliding lime tab pill on a navy rail, red tilted X, bouncy Back-eased motion. Ships a working kit (ShopUIKit helpers), 3 Edit-time builders (bottom HUD with a cash pill, Pet-Sim egg shop with tabs/featured carousel/offers, 7 menus: Settings, Quests, Updates, Inventory, Daily Rewards, Rebirth, Codes + a 2-column HUD rail), their clients and a server, one-paste installers, reference screenshots, icon art scripts and every lesson learned. Use when the user says folk pet sim ui, pet sim ui, simulator ui, "like pet simulator", egg shop, gem shop, glossy shop, candy buttons, "make a screen like the shop", a new menu in this game's style, a cash pill / HUD rail like this, or sends a Pet Sim style reference image.
---

# Folk Pet Sim UI

The look popularised by BIG Games' Pet Simulator and copied across simulator games. Every piece here was built,
screenshotted and tuned in a real place (Place1, Dec 2026) against a real Pet Sim reference. Copy it, don't reinvent it.

Look first: `screenshots/` has every finished screen (`hud`, `shop`, `settings`, `quests`, `inventory`, `daily`,
`rebirth`, `codes`, `updates`). Open the one closest to
what you're building before you write a Frame.

## Install into any place (2 minutes)

1. `py tools/bundle.py` writes `out/install_hud.luau`, `install_shop.luau`, `install_menus.luau`, `install_all.luau`.
2. Studio in **Edit** mode. Run one installer: paste into the command bar, or send it with MCP `execute_luau`
   (the full bundle is ~150k chars; send parts one at a time if the tool limit bites).
3. It creates `ServerStorage.ShopUIKit`, builds the screen into `StarterGui`, and writes its LocalScript into
   `StarterPlayerScripts` (and `ClickServer` into `ServerScriptService`; the shop also adds `ShopServer` +
   `ReplicatedStorage.ShopCatalog`). Re-running replaces only what it made. Before shipping: product / pass ids in
   `ShopCatalog`, and Studio API access on to test saving (`reference/SERVER.md`).
4. Order matters for a full set: **hud -> shop -> menus** (menus slot the shop's OpenButton into its HUD rail).
5. Remind the user to save (Ctrl+S). Play-test is theirs.

Parts depend on each other only by names: `MenusClient` waits for `PlayerGui.EggShop.OpenButton` (rail magnify) and
`EggShop.Window`; `ClickHUDClient` waits for `ReplicatedStorage.Click`, which `ClickServer` makes. Installing menus
without the shop leaves the rail magnify waiting (harmless). Want just one screen in another game? Install its part,
then delete the screens you don't want from its `Menus` gui and their names from `KEYS` in `MenusClient`.

Test a builder without touching the live screen: `loadstring(src)("Menus_Test")` builds a copy under that name.
Destroy it after the screenshot.

## Files

| Path | What |
|---|---|
| `kit/ShopUIKit.luau` | The style in code: tokens (`INK`, `LIME`, `FONT`, `ICON`) + `new corner stroke grad frame text image gloss shadow card button chip ring strike`. ModuleScript in ServerStorage; builders `require(ShopUIKit:Clone())` |
| `builders/ClickHUDBuild.luau` | Bottom-centre HUD: gold cash pill with coin |
| `builders/EggShopBuild.luau` | Shop 1090 x 610: floating title, tab rail with sliding lime pill, gem pill, tilted X, featured carousel, offer cards, wide Chronos Egg card, Eggs / Passes / Tokens pages, HUD Shop button |
| `builders/MenusBuild.luau` | 7 windows + 7 HUD squares (2 columns), per-screen skins inlined from `MenusSkins.luau` |
| `builders/MenusSkins.luau` | Per-screen palette + drifting background pattern (stars, stripes, dots, checker, diamonds, rays, zigzag) |
| `client/*.luau` | Open/close, fit, juice, cascades, idle motion, claim / coin-fly animations, server calls |
| `server/ClickServer.luau` | Player data with DataStore save (load retries, autosave, BindToClose), clicks, levels, RemoteFunction `Menus`: Rebirth, Daily (UTC streak), Code |
| `server/ShopServer.luau`, `shared/ShopCatalog.luau` | Robux: product receipts (deduped) + game passes; catalog maps each shop `Buy` key to its id and grant |
| `icons/cut_sheet.py`, `icons/recv_png.py` | Cut an AI icon sheet into 512 px icons (+ contact sheet); local receiver to save images from the browser |
| `icons/gen_fx.py` | Regenerates every effect image: shadow, glow, sparkle, star texture, rays |
| `icons/*_icon.py` | PIL scripts that drew the coin and code ticket icons (pattern for any new icon) |
| `art/sheets`, `art/icons`, `art/fx` | The 5 icon sheets as style references (1024 px), cut icons (256 px previews), coin, ticket, effect PNGs. Every one is already uploaded; ids in `reference/ICONS.md` |
| `tools/bundle.py` | Writes the one-paste installers in `out/` |
| `tools/ui_layout_check.luau`, `tools/phone_check.luau` | Layout gate at phone and desktop sizes over every screen |
| `reference/STYLE.md` | Tokens, anatomy of every primitive, text rules, sizes. **Read before building anything new** |
| `reference/MOTION.md` | Every animation with numbers |
| `reference/SCREENS.md` | Each screen's anatomy and the name contract its client relies on |
| `reference/ICONS.md` | Asset id table, drawing new icons, uploading |
| `reference/GOTCHAS.md` | Mistakes already made here and their fixes |
| `reference/ICON_SHEETS.md` | The AI icon-sheet pipeline: the exact prompts used, cutting, names per sheet |
| `reference/SERVER.md` | Saving, daily streak, purchases: how they work and how to add products |
| `reference/PHONE.md` | Phone check results, what passes, and the recipe for phone layouts |

## Making a new screen in this style

1. Copy `window(key, title, w, h)` from `MenusBuild` (floating title, tilted back frame, red X, navy panel). Give it a
   skin row in `MenusSkins.SKINS` (back gradient, panel gradient, ink, pattern).
2. Fill the panel with kit pieces: rows = `card` (one hue, 3-stop vertical gradient) with an `iconBox` on the left;
   actions = `button` (LIME go, GREY locked/go-to, red danger); tags = `tag` (violet pill on a dark lip).
3. Add a HUD square with `hud(key, label, icon, hexes, dy, glowHex, x)`; columns x 66 / 162, rows 96 apart.
4. In the client add the key to `KEYS`, an `intro[key]` cascade if the rows aren't a list, and server calls through
   the `Menus` RemoteFunction (server validates everything).
5. Screenshot in Edit (make `Window_<Key>` and `Dim` visible, hide `Open_*` + the HUD, capture, restore) and compare
   to the closest file in `screenshots/`.

## Before calling a screen done

Run `tools/phone_check.luau` (setup in its header). Desktop sizes must pass. Phones: the HUD passes; windows need a
phone layout (`reference/PHONE.md`) - say so if you haven't built one.

## Non-negotiables (the look breaks without these)

- Every filled shape: `UIStroke` 3 (cards/buttons) or 4 (windows, HUD squares, cash pill) in ink `1B1430`, and a 3-stop
  vertical `UIGradient` light -> mid -> dark of ONE hue. Never flat fills, never two hues in one gradient.
- Every button: Lip (bottom 55 % dark fade), Gloss band (top ~48 %, white, fading out), Rim (white 1.5 px inner stroke at 0.55).
  Big cards get no gloss band (reads as a stray rectangle).
- Every word: Fredoka One, white, `UIStroke` thickness `max(1.6, size * 0.075)` in ink or a darker shade of its plate;
  titles also get an ink copy offset down by `size * 0.07` behind them.
- Icons tilt -8 to -10 deg, sit partly outside their frame where there's room, and stand on rays or a glow, never bare.
- Prices: lime button, Robux glyph `utf8.char(0xE002)` or a currency icon left of the number.
- Motion is Back-eased and quick (0.12 - 0.45 s). Every screen opens from its centre (Body anchored 0.5, 0.5).
  Reduced motion skips the extras.
- One `UIScale` per object, each named (Fit, Pop, Press, Intro, Hover). Screen fit and open pop never share one.
