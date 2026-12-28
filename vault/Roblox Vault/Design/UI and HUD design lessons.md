# UI and HUD design lessons

The user selected all eight examples as good and the four earlier examples as bad. The principles below are design interpretations. Treat them as comparison points for future builds.

## What changes the outcome?

- **Decorate the group, preserve the decision.** Compare [[References/Good UI 008 - Exclusive Box shop]] with [[References/Bad UI 002 - Festive shop]]. Both have thick contours and bright prices. The stronger shop ties art, outcome and action to one offer. Check whether a player can point to exactly what each price buys.
- **Keep a stable frame.** Compare [[References/Good UI 004 - Galaxy egg storefront]] at 00:16 and [[References/Good UI 005 - Royal egg shop and item feedback]] at 00:08 with [[References/Bad UI 001 - Farming shop]]. Hold the title and exit still while sections move. Make every action reachable at the end of the scroll.
- **Match footprint to the task.** Compare [[References/Good UI 003 - Hex upgrade tree]] at 00:04 and [[References/Good HUD and UI 007 - Multi-menu HUD and skill map]] at 00:13 with [[References/Bad UI 003 - Pets inventory]]. A connected map needs room. A code entry or sparse inventory can stay compact.
- **Protect gameplay focus.** Compare [[References/Good HUD and UI 006 - Simulator HUD, trade and rewards]] at 01:23 and [[References/Good HUD and UI 007 - Multi-menu HUD and skill map]] at 00:39 with [[References/Bad HUD 001 - Portal objective]]. Group shortcuts, let confirmations clear and retain the updated value. Test several rewards arriving together.

## Motion and sound by interaction

| Moment | Visual cue | Sound cue | Replay |
| --- | --- | --- | --- |
| Browse | Keep adjacent targets still | Short quiet tick, limit repeats | Video 5 at 00:03 |
| Enter a menu | Establish frame, then stagger contents | Short pop or sweep | Video 6 at 00:34 |
| Change a selection | Echo the same icon in the destination | Crisp clink | Video 6 at 01:03 |
| Build anticipation | Move a bright edge across a silhouette | Pitch rises with progress | Video 1 at 00:06 |
| Resolve a batch | One burst, then stable slots and names | One flourish per batch | Video 2 at 00:09 and video 6 at 00:43 |
| Finish | Hold the result, restore the prior view | Short exit sweep | Video 1 at 00:11 |

For a first prototype, try 0.1 s for local press feedback, 0.2–0.3 s for a panel settling and 0.04–0.08 s between card starts. These are suggested tuning values. The recordings show visible order and approximate timing only. Test rapid reopen, interrupted tweens, muted audio, reduced motion and a small touchscreen. Do not require hover to reveal essential information.

## Evidence and limits

Times are approximate from the beginning of each embedded clip. Visual review used one-second samples across all seven clips and 0.2-second samples in selected transition windows. Audio review covered the full tracks. Background music was excluded from design conclusions. Video 4 has an effectively silent track. Pointer sounds may combine hover and activation. Exact easing functions, input bindings and transaction success cannot be inferred from a recording alone.

- [[References/Good UI 001 - Surf shop and board unlocks]] — Staged item reveals and themed transitions
- [[References/Good UI 002 - Halloween shop and multi-hatch]] — Seasonal identity, staggered arrivals and batch rewards
- [[References/Good UI 003 - Hex upgrade tree]] — Linked selection, cost and progression feedback
- [[References/Good UI 004 - Galaxy egg storefront]] — Silent reference for scrolling and panel assembly
- [[References/Good UI 005 - Royal egg shop and item feedback]] — Compact catalogue with local confirmation
- [[References/Good HUD and UI 006 - Simulator HUD, trade and rewards]] — Interaction sounds, state changes and reversible decisions
- [[References/Good HUD and UI 007 - Multi-menu HUD and skill map]] — Consistent navigation, feedback and transitions between modes
- [[References/Good UI 008 - Exclusive Box shop]] — Featured offer and supporting pass layout
