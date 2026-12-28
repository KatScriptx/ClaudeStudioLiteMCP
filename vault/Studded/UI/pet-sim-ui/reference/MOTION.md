# Motion reference

All tweens use TweenService. "Back" = `Enum.EasingStyle.Back` Out unless noted. Every loop and extra checks
`GuiService.ReducedMotionEnabled` and skips (windows then just appear / disappear).

## Fit (every screen)

`Fit.Scale = min(vp.X / W, vp.Y / H) * 0.94` on `ViewportSize` change (shop W,H = 1090, 650). HUD:
`clamp(min(vp.X/1280, vp.Y/720), 0.6, 1.2)`. Fit lives on the window holder; the open pop lives on `Body.Pop`.
Two UIScales so a pop never restores a stale fit (camera is ~0 size at Play start).

## Open / close a window

- Open: Visible, position (0.5, 0.5); Dim 1 -> 0.25 over 0.25 s; BlurEffect (Lighting) 0 -> 24 over 0.3 s;
  `Body.Pop` 0.6 -> 1 over 0.45 s Back. **Body must be centre-anchored** or the pop grows from the top-left corner.
- Close: window Position -> (0.5, 1.6) over 0.42 s Back **In** (drops off the bottom), then hide and reset; dim/blur fade 0.3 s.
  Straight drop, no rotation: a rotated window stops clipping its ScrollingFrame.
- Only one window at a time; opening another closes the current. Esc / ButtonB closes.
- Cascade on open: each row/card `Intro` UIScale 0 -> 1 Back 0.42 s, delay 0.12 + i * 0.07 (shop: by column pair, 0.05 apart).
  List-layout rows are skipped (the layout owns their positions).

## Buttons ("Juicy" attribute)

- Hover: Press UIScale -> 1.06 in 0.12 s. Leave -> 1.
- Press: Size squashes to (1.06 w, 0.9 h) in 0.08 s + scale 0.95; release: Size back with **Elastic**, scale back with Back 0.25 s.
- Buttons are re-anchored to (0.5, 0.5) (position shifted by half size) so they squash about their middle.
- HUD squares already carry Fit, so their press scale goes on `Face`.
- Red X: hover straightens its 8 deg tilt (Back 0.3), press tilts to -10 (Quad 0.08), release Elastic 0.4; idle wiggle every few s.

## HUD rail

- Magnify: per frame, each square's Fit eases (rate dt*14) toward `1 + 0.22 * max(0, 1 - dist / (size*1.3))`
  where dist = 2D distance cursor -> square centre, only while the cursor is inside the rail's box + 12 px.
- Badge `!` pulses `1 + max(0, sin(t*4)) * 0.12`; Shop button wiggles every few seconds while closed.

## Shop

- Tab pill slides to the tab centre (Back 0.38) while stretching to 170 x 34 (0.14) then settling 140 x 40 (Back 0.3).
- Featured carousel: art slides in from the side (Back 0.35), page dots stretch; auto-advance every ~5 s while open.
- Card hover: 3D tilt toward the cursor + a white shine band sweeping (Sine InOut 0.75) across a CanvasGroup clip.
- Idle: art bobs (sin), rays turn, sparkles twinkle (pop 0 -> 1 Back 0.35, out Quad In 0.4).

## Menus extras

- Background pattern drift: `Pattern.Drift.Position = (t*10) % Step` (Step attribute = the pattern's repeat), rays pattern spins.
- Daily cards spin in from -6/-10 deg with their pop.
- Rebirth: success = white flash, After card pops to Intro 1.25 then Back, sparkle burst; cost bar tweens; Go turns lime when affordable.
- Codes: invalid = shake (+-8 px x 4, 0.04 s each) + red feedback; valid = green feedback + burst.

## Quest claim (the version the user approved)

1. Button Size Y squashes to 0 (Quad In 0.1), face swaps to dark `1A2430 -> 0E141C`, Lip/Gloss/Rim hidden, Label "Claimed"
   lime `C8FF5A` 20 px left-aligned at x 36, then Size back (Back 0.3).
2. Tick drawn as 2 segments (3,13)->(9,19) and (9,19)->(21,5) in a 24 px box: lime frames, ink stroke 2, each grows from 0 length
   (0.12 s, second delayed 0.12). Segment = AnchorPoint 0.5 at the midpoint, length `sqrt(dx^2+dy^2)+6`, Rotation `atan2`.
3. Card veil black 0.5 over the row (ZIndex 5; button ZIndex 6 stays above).
4. A shine band sweeps the button once; the reward pops to 1.35 and a copy floats up 46 px and fades.
5. Card Intro pulses 1.03.

## Cash (ClickHUDClient)

- Cash gain: a coin flies from the cursor up 50 px (0.15) then to the pill's coin (Quad In 0.4, rotating 180), pill Pop 1.15 -> 1 Back 0.25.
