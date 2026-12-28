# Gotchas (each one cost a round with the user)

1. **Windows popping from the corner.** UIScale scales about the object's AnchorPoint. A Body anchored (0,0) grows from
   its top-left. Anchor the popped frame (0.5, 0.5) at (0.5, 0.5).
2. **One UIScale per object.** A second UIScale on the same object is ignored. Name them (Fit, Pop, Press, Intro, Hover)
   and put extra ones on a child (`Face`, `Body`).
3. **Fit and pop on one UIScale** leaves the window invisible: the camera viewport is ~0 at Play start, the pop tweens back
   to a fit computed then. Keep them separate.
4. **GuiObjects rotate about their centre, not their anchor.** Drawn lines (ticks, arrows) = AnchorPoint 0.5 at the segment
   midpoint, length `sqrt(dx^2+dy^2)` (+ stroke overlap), Rotation `math.deg(math.atan2(dy, dx))`.
5. **ClipsDescendants ignores UICorner.** Use a CanvasGroup with a UICorner to clip rays, shine bands, patterns, stripes.
6. **ZIndexBehavior Sibling**: raising a button's ZIndex lifts its whole subtree over a sibling veil. Use it for "veil the
   card, keep the button bright".
7. **Gloss on big cards** reads as a stray light rectangle. Only buttons/chips <= 80 px tall get the band.
8. **A table field that doesn't exist is nil, silently.** `K.ICON.coin` was nil and left every coin blank. Check ids are set.
9. **A rotated window stops clipping its ScrollingFrame** during the close tween: drop straight down, no tilt.
10. **List layouts own positions**: don't tween Position/Intro on rows inside a UIListLayout; animate a child instead.
11. **Edit-only work.** `execute_luau` edits fail with "Edit datamodel is not available in Play mode"; ask the user to stop
    Play. Never press Play yourself unless asked; never use Studio undo (shared with the user).
12. **Edit screenshots** overlay every visible ScreenGui (rail over the shop). For a clean shot hide `Open_*`, the shop's
    OpenButton and the HUD, show `Window_<Key>` + `Dim`, capture, then restore every flag.
13. **Patch live, mirror to disk.** When the user has a live screen, patch the instance in place (find text plainly,
    replace, `assert(loadstring(src))`, set Source) and put the same change in the builder, or the next rebuild undoes it.
14. **Claim feedback**: a tilted stamp over the card was rejected ("ass"). The button itself must change state
    (flip to dark "Claimed" + tick).
15. **Level bar**: removed from the kit at the user's request (Dec 2026). If a game wants one, copy the shop tab rail
    (navy pill + inner white rim + inset glossy lime fill); rounded/striped/ticked versions were rejected as "rough".
16. **Icons**: thin stars, two-object stacks and small `$` read badly at HUD size. One big bold object with a fat outline.
17. **Rail spacing**: scaling each HUD square about its own centre with fixed offsets made them collide at 1.2x and
    drift apart at 0.6x. Scale the position offsets by the same Fit (`BasePos` attribute).
18. **Phone windows**: fit-by-scale draws 740 x 640 windows at ~0.56 on a 390 px phone; text drops to 7-12 px. Run
    `tools/phone_check.luau`; phones need their own layout (`reference/PHONE.md`).
19. **Checker side effects**: test harnesses must create temporary UIScales with a name and destroy them, and never
    reparent GUI pieces they can't put back on error (a pcall + restore list).
