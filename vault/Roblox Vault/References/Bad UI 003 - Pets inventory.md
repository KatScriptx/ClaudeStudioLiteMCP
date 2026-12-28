# Bad UI 003 - Pets inventory

#ui #avoid #inventory

User screenshot 1, 12 December 2026. Classified as bad UI to avoid.

![[Attachments/bad-ui-003-pets.png]]

## Design critique

- **The window dwarfs the collection.** One chicken sits near the top of a nearly full-screen panel. The large empty lower area makes the card feel stranded. Use a compact first row that grows into a grid as the collection expands. Check the layout with one pet and a full inventory.
- **The header lacks a shared alignment.** PETS straddles the top border, the counter and Equip Best sit inside it, and the red X overlaps a fragment of text. Give the header a consistent inset and reserve space for Close before sizing the other controls.
- **State and action look equally clickable.** Equipped 1/3 resembles a button beside Equip Best. Style the count as supporting text and mark the equipped pet directly with a check and label.
- **The frame overpowers the pet.** Neon green studs, a bright border and a red Unequip bar surround a small chicken. Give the model more room and make routine unequipping visually quieter. Keep the rarity readable without relying on green against green.

Compare [[References/Bad UI 001 - Farming shop]] for another oversized header. Here the main issue is how the layout handles a sparse inventory.

[[Design/Preferences]] · [[References/Reference Index]]

## Positive comparisons

- [[References/Good UI 003 - Hex upgrade tree]]

[[Design/UI and HUD design lessons]]
