---
name: folk-toybox-ui
description: Folk Toybox, a LihFolk Roblox UI style - bright toy-like simulator screens with studded gradient windows (dark navy body, coloured studded header with sliding glass bands, black 4 px divider), chunky gradient buttons with a gloss top and dark base band, black outlines on a top Edge layer, tilted icons with 8-copy black ink outlines, still ray bursts behind rewards, soft blurred shadows, Montserrat Heavy white text with a capped black stroke, a right-side 2x4 HUD rail of studded squares, a drop-and-pop open with depth-of-field blur, and REAL 3D windows that turn toward the cursor. Ships ToyboxBase, ScreenKit, ScreenMotion and ViewportCamera modules plus 7 ready screens (Shop, Index, Free Rewards, Daily Rewards, Quests, Backpack, Settings) and a quick start for any game. Use when the user says folk toybox, toybox ui, "the gym shop style", "same style as the quests/daily screen", or wants another screen in this look.
---

# Folk Toybox UI

Studded, glossy, toy-like simulator UI. Every screen in `src/screens/` is built from the shared modules in `src/`; start with the Quick start below.

## Look first

`screenshots/` holds in-game captures of every finished screen (real 3D tilt on): `shop.jpg`, `index.jpg`, `daily_rewards.jpg`, `quests.jpg`, `backpack_pets.jpg`, `settings.jpg`, `free_rewards.jpg`, `hud_rail.jpg`. Open the ones closest to the screen you're making before writing code, match their proportions, header, button sizes and spacing, then capture your result and compare side by side.

## Quick start (any game)

1. Make 4 ModuleScripts in ReplicatedStorage from `src/`: `ToyboxBase`, `ScreenKit`, `ScreenMotion`, `ViewportCamera`. Put `ViewportCameras.client.luau` in StarterPlayerScripts as a LocalScript.
2. Pick a screen in `src/screens/` (Shop, Index, FreeRewards, DailyRewards, Quests, Backpack, Settings, or the blank `Template`). Add `<Name>UI.luau` as a ModuleScript in ReplicatedStorage.
3. In the Studio command bar (Edit mode), build it into StarterGui:
   `local f = Instance.new("Folder"); for _, m in game.ReplicatedStorage:GetChildren() do if m:IsA("ModuleScript") then m:Clone().Parent = f end end; require(f.ShopUI).build(); f:Destroy()`
   (clone first: `require` caches, so a rebuild after an edit needs a fresh copy). `IndexUI.build(lineup)` takes your item list.
4. Put `<Name>Client.client.luau` as a LocalScript inside the new `StarterGui.<Name>` ScreenGui. Rebuilds keep it.
5. HUD rail: add `src/HudRail.luau` as a ModuleScript, build it the same way (`require(f.HudRail).build()` makes `StarterGui.HUD`; edit `R.ITEMS` for your squares), and put `HudRailClient.client.luau` inside `StarterGui.HUD`. Screen clients find their square by name (`OpenShop`, `OpenIndex`, `OpenRewards`, `OpenDaily`, `OpenQuests`, `OpenBackpack`, `OpenSettings`, `OpenTemplate`). Without a rail, open a screen by setting its gui attribute `Open = true`.
6. Swap the sample data (prices, rewards, quests, pets) and the icon ids for your own. Rewards, claims and quest progress in the clients are client-only mocks (`ponytail:` notes): do them on the server before shipping.

## Files

| File | Where | What |
|---|---|---|
| `src/ToyboxBase.luau` | RS `ToyboxBase` | primitives: `new`, `stroke`, `text`, `studs`, `bands`, `icon`, `iconOutline`, `view`, `outline`, `center`, `checkCenter`, `hudStuds` |
| `src/ScreenKit.luau` | RS `ScreenKit` | `K.shell`, `K.finish`, `K.panel`, `K.button`, `K.icon`, `K.rays`, `K.soft`, `K.tight`, `K.cs`, `K.grad`, `K.C`, `K.RARITY`, `K.ORDER` |
| `src/ScreenMotion.luau` | RS `ScreenMotion` | `S.window` (fit + open/close from gui attr `Open`), `S.openFx`, `S.card3d`/`S.winOf`, `S.blur`, `S.headerFx`, `S.hoverTilt`, `S.press`, `S.sweep`, `S.cascade`, `S.burst`, `S.hud` |
| `src/HudRail.luau` + `HudRailClient.client.luau` | RS + inside `StarterGui.HUD` | the 2-column rail of studded squares (`R.ITEMS` = key, label, icon, colour); client does hover, phone scaling and hides the rail while a window is open |
| `src/ViewportCamera.luau` + `ViewportCameras.client.luau` | RS + StarterPlayerScripts | rebuild ViewportFrame cameras (they are not copied from StarterGui to PlayerGui) |
| `src/screens/<Name>UI.luau` + `<Name>Client.client.luau` | RS builder + LocalScript inside the ScreenGui | Shop (tabs + featured offer + cards), Index (rarity chips + tiles), FreeRewards (timed gifts), DailyRewards (6 days + big day 7), Quests (scrolling rows), Backpack (pet grid + selected card), Settings (toggle rows), Template (blank: shell + one card + one button, the starting point for new screens) |

Make a new screen by copying `TemplateUI` / `TemplateClient` (or the closest finished screen) and renaming: `K.shell` gives the window, header, title icon and X; fill `Pop` with `K.panel` / `K.button` / `K.icon`; end with `K.finish`. Build must print no `[UI] not centred` warnings. Hand-fixed a built screen? Patch the builder too.

## Anatomy (design px, window fitted by UIScale)

- **Window** Frame 900-1000 x 550-640, navy body ramp `2A3F62 → 1F3050 → 16233D` (keep it subtle; a stronger ramp was rejected), black 5 px Edge stroke, soft shadow, faint studs below the header.
- **Header** 84-102 tall, 3-stop ramp per screen (Shop cyan, Index green, Gifts pink, Daily orange, Quests teal, Pets purple, Settings silver), studs, three diagonal glass bands, white top line; black 4 px **Divider** under it.
- **Title icon** 88 px tilted -6 with ink outline; **Title** Montserrat Heavy 56; **X** = red button ~80 px top-right, no studs, no shadow.
- **Panels / cards**: `K.panel` (gradient + stroke 4 + studs, clips). 16-24 px gutters; equal padding top and bottom of a window.
- **Buttons**: `K.button` (gradient, studs, white gloss top 45%, black base band). Green = buy/claim, blue = go, gold = done/selected, slate = waiting, red = off.
- **Text**: white Montserrat Heavy, black stroke capped at 8.5% of size (thicker closes o / a / e). Chips: >= 12 px padding each side; long rail labels drop to ~0.78x.
- **Icons**: tilted ±6-8 deg, 8 black copies 2.5-3 px out (`K.icon`). Rewards sit on still `K.rays` (sunburst 101267161684975) clipped inside their card.
- **Outlines**: `K.finish` moves Border strokes into an `Edge` frame on top (Inner on clipping objects, Center x1.5 elsewhere). A button that clips (shine sweeps) needs Inner or the stroke shows half-thick.
- **Shadows**: blurred slice 128798997810646, `K.soft` (pad 64) windows/cards, `K.tight` (pad 32) free buttons. Never on X buttons or buttons inside a coloured card. Hidden objects hide their shadow.
- **Tags across a gap** (BEST VALUE): leave a gap at least the tag's height between the rows so it sits clear of both.
- **Scrolling lists**: ScrollingFrame in Pop, rows at fixed offsets with 8-10 px padding, explicit CanvasSize, 8 px scrollbar in the header colour.
- **HUD rail**: right side, studded 104 px squares (`M.hudStuds`), 2 columns x 4 rows (Shop, Pets, Index, Gifts, Daily, Quests, Settings, Free), position `(1, -68 - (1-col)*120, 0.5, (row-1.5)*120)` x rail fit, icon 94 px with the label over its lower part, red badge for ready counts. Hides while any menu is open.

## Colour grade (the darker, more vibrant look)

The grade is BAKED into the UI: `S.grade(sg)` (run by card3d / flat3d, and on anything added later) puts `S.GRADE` (Contrast 0.15, Brightness -0.04, Saturation 0.1) into every BackgroundColor3, text, stroke and UIGradient colour, once per object. Lighting ColorCorrection only renders on some graphics levels and devices, and never on AlwaysOnTop planes (tested: grayscale CC left both untouched), so never rely on it for UI. Colours a script sets every frame (rainbow tiers) stay raw. For the world you can still add a ColorCorrectionEffect in Lighting with the same values (and Lighting.Brightness ~2.4, ExposureCompensation -0.15). Post effects only touch 3D, which is why everything is drawn on camera planes: windows through `S.card3d`, the HUD through `S.flat3d` (HudRailClient calls it). A plain 2D ScreenGui looks paler next to them. The planes use LightInfluence 0, so sun, time of day and ambient never touch them; `S.uiBright` cancels the map's ExposureCompensation every frame (set `S.UI_EXPOSURE` to the exposure the look was tuned at). Other post effects in the map (extra ColorCorrection, Bloom) still apply: keep UI-tuned values in one ColorCorrection. Look up HUD buttons with `S.hudBtn(playerGui, "HUD", "OpenShop")`: after `flat3d` they are no longer under the ScreenGui.

## Motion

- **Open** (`S.openFx`): pop UIScale 0.3 → 1 Back 0.6 s, drops in from +90 px, title icon spins in; DepthOfField `ScreenDoF` far blur 0 → 0.8 and camera FOV -6 (counted, screens stack). **Close**: Back In 0.24 s to 0.45, drop 40. Gate hover on gui attr `Settled` (true when the open tween ends).
- **REAL 3D windows** (`S.card3d`, made on first use via `S.winOf`): Window, shadow and any Dim move into a SurfaceGui (AlwaysOnTop) on an invisible plane under the camera, 6 studs out, sized to fill the screen (canvas = viewport, so layout and fit don't change). It turns up to 10 deg yaw / 7 deg pitch toward the mouse (x0.35 when the cursor is off the window; flat on touch). ScreenGuis draw over 3D, so it sets PlayerGui attr `MenuOpen` (rail hides, touch controls off). Blur must be DepthOfField: a BlurEffect blurs the window too. Studio `screen_capture` skips AlwaysOnTop surfaces: test with it off.
- **Header**: `S.headerFx` adds a top gloss and slides the glass bands across (0.22 scale/s) while shown.
- **Fit and pop** are two UIScales (pop detached, multiplied into `Fit`). One UIScale per GuiObject.
- **Content**: `S.cascade(list, 0.04-0.06)` on open; hover 1.06 / press 0.9 springs (shadow follows); ready buttons `S.sweep` every ~2.5 s; claims `S.burst` confetti; title icon floats toward the cursor.
- Idle (only while open, skip on Reduced Motion): title icon wiggle ±7, icons bob/sway.
- **Never**: rotate anything that clips (Roblox turns ClipsDescendants off on rotated frames), spin rays, ray bursts on open, white flashes, glare or wash layers over a window (washes the colours out), content sliding in from outside the window edge (pokes out unwashed), move outlined 3D per frame (bob the 2D holder instead). Tween a window's Fit / any UIScale over the whole window (relayouts thousands of instances per frame = open stutter): the open pop goes in `S.pops[gui]`, which scales the 3D plane.

## Gotchas

- ViewportFrame cameras don't copy into PlayerGui: save `CamCF`/`CamFov` attrs and run `ViewportCamera`.
- ViewportFrame copies keep CollectionService tags: VFX scripts on tagged models must skip `not inst:IsDescendantOf(workspace)` (or every GUI copy spawns effects at the origin, and players grab invisible copies).
- `M.center` everything; scale animations assume centred anchors. Exception: progress-bar fills named `Fill` keep a left anchor (M.center skips them) and are hidden at 0; centred, a fill grows from its middle and shows half at 100%.

## Pet grids (no boxes)

Pets sit free on the window: a rarity-tinted radial glow (white glow 140407248526351, tinted; the black shadow image can't be tinted) no bigger than the cell, a soft floor shadow, no rays, grid padding >= 10, the icon bobbing, the boost in rarity colour under it. The whole cell is a transparent TextButton. No divider lines between cells. Selected = cell 1.06x, glow 128 -> 140 px.

- **Detail card**: hidden until a pet is tapped ("Tap a pet" hint sits in its slot); tap pops it in (its own UIScale 0.6 -> 1, Back 0.38 s), another pet swaps it, the same pet closes it (0.16 s Back In), each window open starts with no card. Read child labels with `FindFirstChild("Name")`: `card.Name` is the frame's own Name string.
- **Rarity effects** (`rarityFx` in `BackpackClient`, same on tiles and at 1.9x on the card; each tier adds a layer): Rare breathing halo in the rarity colour, Epic a second slower halo, Legendary bigger/brighter halos + 3 twinkling sparkles (two faded bars, no image, no rotation), Mythic 5 sparkles + halos shifting between its 2 colours, Secret rainbow halos. Looping Sine tweens, not per-frame code; Reduced Motion keeps the halos still and drops sparkles.

## Icons and asset ids

- Bundled icons: `assets/icons/` (41 PNGs: currency, rewards, settings, rarity stars, sample dragons, glow, soft shadow) with ids in `assets/icons/ICONS.md`. Use them freely or replace with your own.
- Icons are chunky cartoon PNGs that already have a thick black outline (`K.icon` adds the 8-copy ink on top). Use your own icon pack, or generate a 2x2 sheet in an image model ("4 separate game icons in a 2x2 grid on plain white, chunky cartoon 3D cel style, bright candy colours, ONE thick black outline, no text, no ground shadow"), cut per quadrant, flood-fill the border white to transparent, then peel light edge pixels (3-6 passes, min channel > 110-120) so no white halo remains; remove enclosed background gaps only by size (> 2000 px) or eye whites go too. Upload with Studio `upload_image` or the Asset Manager.
- The ids in the builders and below were uploaded by the skill author. They load in most places, but any of them can be moderated or limited later: for a shipped game, upload your own copies (re-upload the PNG, swap the id).
- Effects (keep or replace): rays 101267161684975, soft shadow 128798997810646, white glow 140407248526351, rail studs 110613161164843.
- Sample icons: dragons leaf 87372913966344, fire 134959789913546, ice 73722901556698, shadow 122723258773716; paw heart 78304869865198; gear 124331924736766, music 124496008605478, sfx 94659535052457, effects 135141386631584, pets 106374404816658, graphics 131389088670356; bag 100502433134221, cash 77689842675584, treadmill 88613768130850, strength 121134385003943, speed 124057758130514, lock 81851082928770, coins 78190095108772, bolt 82448039577598, moneybag 135411772831771, book 88251876852077, clock 109263089239848, gifts 132412812403924, trophy 94922324878489, gemchest 79466628555036, calendar 76107714179216, scroll 132069584048529, gem 136245131144281, free gift 103876842715011.
