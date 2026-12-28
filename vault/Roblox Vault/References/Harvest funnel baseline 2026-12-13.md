# Harvest the Crops — funnel baseline, 13 December 2026

[[Home]] · [[References/Harvest and Halloween shop comparison]]

The creator supplied five dashboard screenshots as current stats. The date is when they were shared. The reporting window, filters and deployed build are unknown. This snapshot cannot establish the impact of the Studio shop or Tool Shed revisions.

## Progression

| Milestone | Users | Reached from prior step | Difference in users | Share of joins |
|---|---:|---:|---:|---:|
| Joined | 16710 | 100.00% | — | 100.00% |
| Entered pad | 15993 | 95.71% | 717 | 95.71% |
| In crew | 15708 | 98.22% | 285 | 94.00% |
| Set off | 15278 | 97.26% | 430 | 91.43% |
| Arrived at farm | 15091 | 98.78% | 187 | 90.31% |
| Cut wheat | 14328 | 94.94% | 763 | 85.75% |
| Filled sack | 13290 | 92.76% | 1038 | 79.53% |
| Sold at barn | 12091 | 90.98% | 1199 | 72.36% |
| Bought tool | 8689 | 71.86% | 3402 | 52.00% |
| Bought upgrade | 7416 | 85.35% | 1273 | 44.38% |
| Finished plot | 4309 | 58.10% | 3107 | 25.79% |
| Finished section | 3376 | 78.35% | 933 | 20.20% |
| Bought machine | 894 | 26.48% | 2482 | 5.35% |
| Finished field | 16 | 1.79% | 878 | 0.10% |

## Separate funnels

- Lobby shows 15,389 pad entrants, 15,166 in crews and 14,843 departures (96.45%). Use its own denominator.
- Robux shows 4,401 users at prompt and 6 at completion (0.14%). The payer benchmark uses a different denominator.
- Harvest milestones of 1%, 10%, 25%, 50%, 75% and 100% show 2,116, 198, 56, 28, 19 and 17 users respectively. Only 9.36% continue from 1% to 10%. The late sample is small.

## Daily simulation benchmarks

| Metric | Harvest | Median | 90th percentile | Harvest percentile |
|---|---:|---:|---:|---:|
| Average playtime | 8.8 min | 12.3 min | 30.4 min | 29 |
| Day 1 retention | 4.73% | 8.61% | 15.99% | 22 |
| Payer conversion | 0.03% | 0.47% | 2.04% | 1 |
| Revenue per paying user | 14 Robux | 70 Robux | 314 Robux | 14 |
| Play through rate | 1.16% | 2.03% | 4.67% | 28 |

The obscured retention metric is omitted.

## Tracking checks in the Studio copy

- TelemetryCore.releaseSteps waits for the next required event. Later achievements can be held until earlier ones are recorded. TelemetryService credits plot and section completion to the finisher. A crew member could participate without receiving that milestone.
- TelemetryService.sendFieldProgress logs for the farm owner by slot. Comparing 17 field completions there with 16 in ordered progression does not establish an error.
- MonetisationService fires PurchasePrompted after a successful call to the prompting method. Actual prompt visibility is unverified. TelemetryService.shopStep keeps a session ID per player and item in memory. Repeat prompts replace it and a completion on another server can receive a different ID. Compare with matching-period sales and grants before drawing pricing conclusions.

## Recommended first experiments

1. Measure sale → shed opened → next tool viewed → purchase independently by device. Split out affordability. Test a direct post-sale destination cue for eligible players. Primary measure is tool buyers per first seller, baseline 71.86% in ordered progression.
2. Measure first plot time, personal contribution and crew completion separately. Test a visible, small first-plot target with a clear reward. Check Day 1 retention and time to first plot.
3. Check machine affordability and time from section to machine before changing costs. Reconcile Robux sales by item and prompt source in parallel.

## Original screenshots
### Progression
![[Attachments/Harvest 2026-12-13 Progression.png|920]]
Original file `C:/Users/itzro/AppData/Local/Temp/codex-clipboard-41fc38dc-ead4-433f-9de7-2a95575347f8.png`

### Lobby
![[Attachments/Harvest 2026-12-13 Lobby.png|920]]
Original file `C:/Users/itzro/AppData/Local/Temp/codex-clipboard-082693c9-80dd-4879-ac93-3a0d5883d10c.png`

### Purchase
![[Attachments/Harvest 2026-12-13 Purchase.png|920]]
Original file `C:/Users/itzro/AppData/Local/Temp/codex-clipboard-af4fee33-5f32-4404-8ab8-ea83437172f9.png`

### Field
![[Attachments/Harvest 2026-12-13 Field.png|920]]
Original file `C:/Users/itzro/AppData/Local/Temp/codex-clipboard-4cbc604d-6bec-4216-9672-308abd01b897.png`

### Benchmarks
![[Attachments/Harvest 2026-12-13 Benchmarks.png|920]]
Original file `C:/Users/itzro/AppData/Local/Temp/codex-clipboard-e8e082ff-f774-47ca-9675-0c543b24acf9.png`

Follow-up · [[Harvest first five minutes]]
