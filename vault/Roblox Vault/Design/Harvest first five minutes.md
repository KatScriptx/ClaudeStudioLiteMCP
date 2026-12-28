# Harvest the Crops · Purchase audit and first five minutes

13 December 2026 · Studio Team Create save 25 · Unpublished

See [[Harvest funnel baseline 2026-12-13]] for the original screenshots. The aim is to help a player finish a meaningful plot and see the next machine within reach. The prices and rewards below are tuning choices. Their impact on retention is unmeasured.

## Audit findings

The ordered funnel recorded 12,091 first sales, 8,689 first tools, 7,416 upgrades, 4,309 plots, 3,376 sections and 894 machines. Players can skip earlier steps through perks or crew progress. Field progress is tracked for the slot owner. Treat missing steps as missing observations until independent events confirm where people stop.

The screenshot counted six completing users among 4,401 users with prompt events. A successful prompt request cannot establish that a player saw checkout. The [product dashboard](https://create.roblox.com/dashboard/creations/experiences/10781785195/monetization/developer-products?breakdown=None&tab=Analytics) showed eight sales over its last 28 days, five Mini Tractors, two Reapers and one Combine. The [overview](https://create.roblox.com/dashboard/creations/experiences/10781785195/monetization/overview?breakdown=Platform) showed 95 net Robux from products. Screenshot dates are unknown. Users, sales and net earnings have different denominators and reporting delays. All five passes and ten products returned on-sale metadata in Studio.

## Purchase changes

- RobuxOffer gives an explicit choice after a cash shortfall. Keep farming dismisses it. The paid button uses the product price fetched for the player. No Robux prices changed.
- MonetisationService checks the loaded account history, farm and wallet before product checkout. Completion follows successful persistence. A failed save in the same session retains the grant for retry. Separate account and farm writes still leave a crash window. Session attribution can be lost on reconnect or overwritten by another prompt for the same item.
- Auto Sell uses the gameplay income category. Its first actual credit drives the tutorial, and equivalent sale earnings advance the sale goal. Infinite Sack players receive a barn cue at the starter capacity.

## Opening sequence

1. Cut wheat, sell at the barn, follow the $1 Hand Sickle cue and collect the free 10 kg sack at the workbench.
2. OnboardingController chooses an open, unfinished plot near the east gate. Four local gold edges outline it. A HUD label projects its position each frame and refreshes progress from the replicated grid about every 0.22 seconds. The server still decides completion. The goal pays $12 for the Scythe, up from $2. Daily goals open after four ladder steps instead of eight.
3. The first section goal pays $60, up from $25. NewField and FiveUpgrades also pay $60 to preserve nondecreasing rewards. The Reaper costs $150 in farm cash, down from $700. Existing shed contributions are capped at the current price. The bay displays price less crew payments and wallet balance. Monitor the jump to the $12,000 tractor.

![[Attachments/HarvestPlotGuideDec13.jpg|780]]
![[Attachments/HarvestReaperDec13.jpg|780]]

## Verification and follow-up

481 checks across 19 suites passed using isolated module copies, including a failed save, retry and duplicate receipt. Studio play mode used simulated goal views and client balances on a development farm. Verified 21% plot progress, $112 remaining at $38, Ready at $150, marker removal and the optional offer. A projected label replaced a billboard that failed to render. No live checkout or timed fresh-account run was performed.

After release, compare matched cohorts by device. HarvestMilestone records elapsed seconds on the first occurrence per farm session, with milestone, device and First5 or Later. Use event counts for reach. Compare sale to ShedOpened, SickleViewed, FirstPurchase, FirstUpgrade, PlotTarget, PersonalPlot, CrewSection and FirstShed. Client observations are diagnostic. MachineReady means the guide displayed affordability. Check day-one retention against 4.73% and playtime against 8.8 minutes using matching windows.

HarvestCheckout records status, item and source. Compare Requested, Closed, Accepted for products, SavePending, Granted and UnmatchedGrant with sales over the same dates. UnmatchedGrant is an additional diagnostic for a grant without a matching session. Never add it to Granted. Studio uses debug attributes in place of live custom events.
