# Summer Island

[[Home]] · [[Design/Halloween shop build and motion]] · [[References/Good UI 003 - Hex upgrade tree]] · [[References/Good HUD and UI 006 - Simulator HUD, trade and rewards]]

Test place 3, Studio save 21. Press Play for the local preview. Studies opens the earlier menus, including the enlarged Halloween shop. Summer Island returns to the beach.

![[MiningUI/SummerHUD.jpg|780]]

## Try the loop

- Follow the pink shell in the heading strip. The needle follows camera yaw and the water fills as distance closes. Walk into the glowing spot to collect the shell. Five finds unlock a chest in the Surf Shack. Press E or tap Beachcomb for an immediate dig.
- The shop sells three buddies for shells. Buying equips the buddy. Inventory lets you switch or unequip. The dig reward includes its bonus.
- Upgrade dig yield, speed or magnet range through five levels. The skill tree adds permanent bonuses within this session. A gold rim marks the selected node and lit paths show progress.
- Rebirth requires 1,000 shells initially and a second confirmation. It clears shells and the three upgrade levels, retains skills and buddies, gives one sun and increases the yield multiplier. Suns track rebirth count.
- Audio toggles the music and waves independently. Use Q to dismiss an open panel.

## Screens

![[MiningUI/SummerShop.jpg|640]]
![[MiningUI/SummerUpgrades.jpg|640]]
![[MiningUI/SummerSkills.jpg|640]]
![[MiningUI/SummerInventory.jpg|640]]
![[MiningUI/SummerRebirth.jpg|640]]
![[MiningUI/SummerReward.jpg|640]]

## Build notes

The HUD and five panels live under StarterGui → Tidepool → Canvas. The local Island script creates the beach for preview and removes it when switching to Studies. It projects the collectible onto the HUD using camera coordinates and the ScreenGui inset. This fixed an invisible billboard and a vertical offset in Studio. A single refresh function updates the counters, node requirements, previewed perks and wallet labels from shared state.

The Halloween entrance pattern is reused at a smaller scale. Header, emblem, close button and content arrive separately. The reef nodes spread from a common centre. The rebirth sequence moves the next multiplier into the current slot before the sun reward. A session token prevents delayed animation callbacks from running after navigation.

[Studio builder](../MiningUI/Tidepool.build.luau) · [Client controller](../MiningUI/Tidepool.client.luau) · [Icons](../MiningUI/TidepoolIcons.png) · [Scenes](../MiningUI/TidepoolScenes.png) · [Audio](../MiningUI/Tidepool.wav) · [Audio generator](../MiningUI/Tidepool.py)

The builder targets the existing StudioStudies project. Running it replaces the Tidepool hierarchy. Music occupies seconds 0–40, waves 41–59 and eight effect regions 60–68. The theme is an original synthesized island-style instrumental. The Python generator uses NumPy.

## Verification and limits

The Studio client tested at 1259 × 764. An equipped crab, the first dig upgrade and Beachcomber raised yield to 55. Moving the test avatar through five pickups enabled a 300-shell chest. After rebirth, Claw and Beachcomber stayed active, the upgrade reset and the dig paid 90. The two audio loops advanced independently. The game economy, beach and rewards are local previews. There is no cross-session persistence, server validation or real-money purchase flow.
