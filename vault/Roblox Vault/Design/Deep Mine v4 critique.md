# Deep Mine v4 — why it feels flat

The user described this build as “flat, boring, and lifeless” and below the reference standard. Treat version 4 as a negative comparison for future UI. The diagnoses below are design judgments.

## Compare the same moments

- **Shop at rest.** [[References/Good UI 008 - Exclusive Box shop]] uses a lit scene, foreground overlap and different environments behind the passes. V4 repeats a gradient, white bars and a highlight. The Inferno tool has no effect on the light around it. Compose the banner around a forge, glowing cracks and sparks. Keep the price area quiet.
- **Choosing a tool.** Four equally sized cards help comparison but give every tier identical visual weight. The current HUD even shows Glacier in the shortcut while Iron is equipped. Keep the comparison grid, tie the shortcut to the actual tool and preview the gain relative to it.
- **First unlock.** In [[References/Good UI 001 - Surf shop and board unlocks]] at 00:07–00:10 the silhouette fills, the ring hits and the name and boost remain. V4 pops a duplicate icon over the unchanged menu for 0.52 seconds. Buying and re-equipping share that cue. Stage a first unlock and use a small check for a repeat equip.
- **Routine purchase.** [[References/Good UI 005 - Royal egg shop and item feedback]] at 00:13–00:15 dims competing choices. Keep the player oriented by returning the highlighted item to its slot and updating just its price, status and balance.
- **Rebirth.** [[References/Good HUD and UI 006 - Simulator HUD, trade and rewards]] at 00:22–00:24 uses a rising pickup, brass hit, multiplier callout and side confetti. V4 redraws both cards and restarts the bar even on the confirmation step. Preserve the bar until success. Move the next multiplier into the current slot and land the sound on that change.
- **Sound.** V4 reuses the close sound for insufficient funds and the open sound for reset confirmation. Separate those meanings. Reserve the strongest accent for a lasting upgrade. Compare muted and with sound.
- **Motion.** The cards are visible before their delayed 28 px slides. Pickaxes rotate together. The panel moves down 6% of the viewport on close and then vanishes. Stage the contents after the frame enters and complete the exit. Avoid adding constant movement to every control.

Judge the next build at rest, while choosing, at the moment of commitment and after the effect clears. Verify the player can see what changed with audio muted. Functional checks alone do not establish a style match.
