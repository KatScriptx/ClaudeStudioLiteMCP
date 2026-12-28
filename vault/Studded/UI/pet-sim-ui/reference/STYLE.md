# Style reference

All numbers are design pixels at the builders' canvas sizes (shop 1090 x 610, menus per window, HUD root 440 x 110);
`UIScale` Fit scales everything to the screen.

## Tokens

| Token | Value | Use |
|---|---|---|
| INK | `1B1430` | Every outline and text stroke unless a plate has its own darker shade |
| WHITE | `FFFFFF` | Text, gloss, rims |
| FONT | Fredoka One (`Font.fromEnum(Enum.Font.FredokaOne)`) | Every word. No second font |
| LIME | `E4FF5C` / `A8EE24` / `6EC20E` | Buy, claim, go, active tab, toggles on |
| NAVY | `24566E` / `173A4D` / `102A39` | Tab rail, gem pill, window panels |
| GREY | `8A93A8` / `5E6680` / `434A60` | Locked, "Go", disabled |
| RED (X) | `FF7A86` / `F23A4E` / `B5102A`, stroke `5A0614`, label stroke `6A0818` | Close button, danger, SALE tags |
| VIOLET | `C9A2FF` / `9356FF` / `6A2BE0`, ink `2A0F5A` | Tags, rarity Secret |
| GOLD | `FFF08A` / `FFC23A` / `E8900E`, text stroke `6A3A00` | Cash pill, Best Value, day 7 |
| DIM | `05081A` at 0.25 | Backdrop behind an open window, + BlurEffect 24 |
| Drop shadow | image `114783625033022`, colour `0A0620`, T 0.3, Slice 100,100,156,156 scale 0.4, 26 px out / 16 px down | Under every card, button, window |
| Glow | image `80473494275811` | Soft blob behind icons (tinted per square) and under carousel art |
| Rays | image `101267161684975` | Sunburst behind reward icons, HUD squares (T 0.6), Rebirth "after" card |
| Star texture | image `130336321255592`, Tile 200 x 200, T 0.55 (back) / 0.75 (panel) | Window back frame + panel |
| Sparkle | `rbxasset://textures/particles/sparkles_main.dds` | Twinkles, reward bursts |

Per-screen palettes (window back / panel / ink / pattern) are in `builders/MenusSkins.luau`:
Settings blue stars, Quests green stripes, Updates pink dots, Inventory orange checker, Daily violet diamonds,
Rebirth gold rays (red-brown panel), Codes teal zigzag. Pick a hue nobody else uses for a new screen.

Rarity: Common white/grey, Uncommon green, Rare blue, Epic violet, Legendary gold, Mythic pink-violet, Secret violet `9356FF`.

## Primitives (kit/ShopUIKit.luau)

- **frame(p, name, x, y, w, h, color, props)** offset-sized Frame, no border.
- **corner(p, r)** r px, or `"full"` = pill (`UDim.new(0.5, 0)`).
- **stroke(p, t, c, tr)** Border stroke, round joins. Default ink.
- **grad(p, hexes, rot)** evenly spaced keypoints, rotation 90 = top to bottom.
- **text(p, name, str, x, y, w, h, size, props, opts)** Fredoka white, stroke `max(1.6, size*0.075)`;
  `opts.shadow` adds `<name>Shadow` ink copy `max(2, floor(size*0.07))` lower and one ZIndex below; `opts.stroke=false` none.
- **image(...)** Fit ImageLabel, ZIndex 2.
- **gloss(p, r, alpha, frac)** only on things <= 80 tall (buttons, chips, pills) or named `Inner`: white band
  `(1,-6) x frac` at (3,3), transparency 0.45, UIGradient T 0.1 -> 0.7 (at 0.6) -> 1; plus `Rim` (inset 2, 1.5 px white at 0.55).
- **shadow(p, name, x, y, w, h, r, rot)** sliced shadow image behind a sibling, ZIndex 0.
- **card(p, name, x, y, w, h, r, hexes, rot, asButton)** shadow + stroke 3 + gradient; `asButton` makes a TextButton with attr `Juicy`.
- **button(p, name, str, x, y, w, h, hexes, size, props, labelColor)** corner `min(14, h/2)`, stroke 3, gradient,
  `Lip` (black, bottom 55 %, transparency 1 -> 0.82), gloss 0.5, centred Label. Attr `Juicy`.
- **chip(...)** small pill/tag, corner 8, stroke 2.5, gloss, label.
- **ring(p, name, x, y, d, icon, iconRot)** round icon medallion; **strike(p, str, x, y, w, size)** struck-out old price.
- `K.round(o)` turns a button into a pill (drops the lip).

## Anatomy you'll reuse

**Window** (`MenusBuild.window`): `Window_<Key>` (centre anchored, Fit UIScale) > `Body` (centre anchored, Pop UIScale) >
`Back` (w+12 x h+8, rotation -1.5, corner 30, stroke 4, skin gradient, star texture) + `Title` (52 px, shadow, top-left 14,6)
+ `Close` (80 x 80 ImageButton, rotation 8, CanvasGroup `Art` = shadow + red face + gloss + "X") + `Panel` (card at 14,78,
w-28 x h-92, corner 22, skin panel gradient, star texture 0.75). Content lives in Panel.

**HUD square** (`hud`): 84 x 84 ImageButton > Face (corner 22, stroke 4, 4-stop gradient) > RayClip CanvasGroup (rays 176 px,
T 0.6) + Glow (tinted) + Icon 50 px at (17,5) rotation -8 + Label under it (20 px if > 6 letters else 23, stroke 3).
Columns x 66 and 162, rows at screen-centre -144 / -48 / 48 / 144.

**Tab rail** (shop): navy pill 590 x 52, stroke 3, inner white rim (inset 2, 1.5 px, T 0.8), tabs 140 x 40 at 6 + i*145;
the active tab = lime pill (stroke 2.5, gloss) that SLIDES between tabs; icon 30 px tilted -8 + label 18 px, centred as a group.

**Cash pill**: 220 x 50 gold pill, stroke 4, soft gloss; Amount text-scaled, stroke 3 `6A3A00`; coin icon 72 px hanging off the left end, rotation -8.

**Row card** (Settings / Quests): full-width card, hue per row, `iconBox` 74 px (dark square, rays, icon), title 24 + desc 15,
control on the right (slider = navy track + lime fill + white knob; toggle = pill lime ON / dark OFF with white knob; button 120 x 54).

**Day card** (Daily): 6 small cards (each its own hue) + a wide gold day 7; Claim / Locked / Claimed state, veil + tick when done.

**Claimed state**: button flips to dark `1A2430 -> 0E141C`, lip/gloss/rim hidden, lime "Claimed" + drawn tick. Never a stamp.

## Text sizes

Title 52 | card title 24-36 | body 15-18 | tag 12-15 | price 20-26 | HUD label 20-23 | number hero 70+ (rebirth x2).
Minimum 12 px drawn at 1280 x 720.

## Do / don't

- Do keep one hue per element; neighbours differ in hue, not brightness.
- Do let icons overlap frames and tilt; do put rays or glow behind anything "rewarding".
- Don't use corner radius > 30 on windows or less than 8 on anything.
- Don't add a gloss band to cards taller than 80 px.
- Don't put text on a busy background without its stroke; don't make strokes thinner than 1.6.
- Don't use a second font or a pure black outline (ink is a dark violet-navy).
