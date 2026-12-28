# Royal 50 Eggs comparison and motion corrections

## Submitted comparison
Earlier implementation from codex-clipboard-44f0393e-a81a-4506-bf39-2fc62c284d4e.png

![[Attachments/royal-50-eggs-before.png]]

Target from codex-clipboard-d50d846d-cc10-456b-8d51-2415ec47c8d0.png

![[Attachments/royal-50-eggs-target.png]]

## Observed differences
The earlier currency mark has angular broken segments. The target has a continuous dark outline enclosing a white Robux symbol with a square opening. The yellow top highlight, faint studs, saturated amber bottom, dark lower lip, centered digits and overlapping quantity label all contribute to depth. Compare at equal heights since the two attachments have different resolutions.

## Explicit user direction
Build each menu separately from editable Studio objects. Avoid video panels with hitboxes. Match individual animations and verify artwork at actual display size. The previous version felt flat and rushed. Revisit details until they hold up side by side.

## Footage observations and timing estimates
- [[References/Good UI 001 - Surf shop and board unlocks]] around 0.98–1.71 s. Shell and header first. The title, props and spinning close control settle separately. Narrow white cards turn face-on about 80 ms apart. Art and names emerge before the boost counts up and the price springs in. Keep prop rotation, board hover and moving glints alive after settling.
- [[References/Good UI 005 - Royal egg shop and item feedback]] around 0.52–1.95 s. The featured block leads the following rows. Keep the end of the slide smooth. Egg, mascot and rewards bob at different phases. Use the target above for pricing.
- [[References/Good HUD and UI 006 - Simulator HUD, trade and rewards]] around 16.5–17.6 and 21.85–23.55 s. The panel grows from the left, header swings in, badges and arrow arrive separately, instructions type on and actions rise in sequence. Transfer the next multiplier across before showing the following one. Brass, rings, confetti and confirmation belong to successful progression.

## Implementation guidance inferred from the comparison
Check first frame, mid-reveal, idle and repeated activation. Keep prices stable during idle movement. Test failure separately from reward feedback. The generated illustrations are approximations.
