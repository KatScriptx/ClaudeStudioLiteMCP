# Phone and screen-size check

`tools/ui_layout_check.luau` (folk-ui's layout gate, tuned: lip shadows named `*Shadow` and drop-shadow text copies
are skipped, every UIScale on a parent counts) + `tools/phone_check.luau` (runs it over every screen at
844x390, 667x375, 1280x720, 1920x1080 with each client's own fit formula, one window at a time, Edit mode,
restores everything it touches). How to run is at the top of `phone_check.luau`.

Fails: OFFSCREEN, TEXT_OVERFLOW, TEXT_TINY (< 14 px drawn), TAP_SMALL (< 44 px), OUT_OF_WINDOW, CLOSE_SPOT,
PIECE_OVERLAP, TOUCH_ZONE (bottom-right jump button on phones), ICON_ON_TEXT, TEXT_ON_TEXT.

## Results (Place1, Dec 2026)

| Screen | 1920x1080 | 1280x720 | phones |
|---|---|---|---|
| ClickHUD | pass | pass | pass |
| HUD rail (Menus Open_*, Shop button) | pass | pass | pass |
| Settings, Quests, Updates, Inventory, Daily, Rebirth, Codes | pass | pass | fail: text 9-12 px, buttons 25-35 px |
| Egg shop | pass (EggA icon overhang is deliberate) | small taps (pager 31, buy 37 px), tiny chips (12-14 px) | fail: text 7-12 px, buttons 16-30 px, buy column under the jump button |

Fixed by this check: rail buttons collided at 1.2x and spread apart at 0.6x (their spacing now scales with their Fit:
`BasePos` attribute x scale), rail floor 0.6 -> 0.72 (labels >= 14 px), label boxes 108 -> 96 wide, rail 10 px lower
(clears Roblox's top-bar buttons on phones with `IgnoreGuiInset`), shop "10 Eggs" text overlapped the struck price.

## Why windows fail on phones and what to do

Windows are designed at 740 x 640 (menus) and 1090 x 650 (shop) and fit by `min(vp / design) * 0.94`. A phone is
~390 px tall, so they draw at 0.55-0.57: an 18 px label becomes 10 px. Scaling can't fix that; a phone needs its own
arrangement. Recipe (not built yet in this kit):

- Detect phone: `UserInputService.TouchEnabled and viewport.Y < 500`.
- Same window, different layout: drop the floating title into the header, cut decorative art (rays, big icons),
  one column of rows, fit by height only so the window fills ~96 % of the screen height (scale ~0.75-0.85).
- Rows 64 px tall, text >= 18 design px, buttons >= 60 design px tall, nothing in the bottom-right 25 % x 35 %.
- Keep names identical so the client and server don't change; put the phone positions in a `PHONE` table the
  client applies on refit (and the desktop ones back when the screen grows).
- Re-run `phone_check` until phones pass.
