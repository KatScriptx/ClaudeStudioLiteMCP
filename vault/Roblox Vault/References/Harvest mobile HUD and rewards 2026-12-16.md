# Harvest mobile HUD and rewards

![[Attachments/Harvest mobile Dec16.png|860]]

Original screenshot at `C:/Users/itzro/AppData/Local/Temp/codex-clipboard-97634df4-112b-471e-95e6-90b66ee97038.png`. The original objective sat below the wallet on the right. The shop was the first yellow button at top right.

The creator requested a mobile goal under chat, a bouncing shop alert, a free $10 at the end of the shop, Auto Sell on the third full bag, a five-minute community incentive and the Flamethrower pass 2126958562 with a powerful hotbar tool.

## Implementation choices in Team Create 29

- GoalsController uses the left side on touch. HarvestExtras bounces GiftAlert every 0.49 seconds in each direction. ShopScreen puts WelcomeGift after the scroll sections. The two gift flags share an account bitmask in SaveSchema. Cash is farm-specific. Farm and account writes remain separate, so failures between writes still pose a risk.
- HudController counts full transitions. OfferCard opens the shop once per session for eligible players. The right-hand card disappears when full to keep the barn pointer clear.
- After 300 seconds on the farm the dismissible club menu offers $25 once per account. The server checks membership in the owning group 438325348. Likes and favourites are optional. Reward amount and eligibility are implementation choices.
- The paid pass uses live pricing and the existing pass ownership checks. Owners get a second hotbar slot. ShopService sets width to 15 cells when equipped. The ordinary tool and its upgrades remain intact. ToolModels contains the editable model used in the preview and first-person view. The effect only harvests crops.
- 731 checks passed. iPhone 13 landscape simulation covered layout, third fill, the shop footer and an accelerated club timer. Desktop verified dismissal and switching from 15 cells back to 2. Gift credit used isolated test wallets. No live purchase or group join. The mobile simulator did not confirm the close tap. Saved without publishing.

Related work in [[Design/Harvest first five minutes]] and [[References/Harvest funnel baseline 2026-12-13]].

## Team Create 32

The creator requested removal of the gold plot guide, white rotating rays behind the Flamethrower, a louder continuous roar, a clickable reward pedestal and smooth central paths. The $12 farm goal remains. The special outline, floating progress and route override were removed. The new FlameRush sound uses 260131485 at 0.92 speed and 0.32 volume in the Tools mix.

Clicking the pedestal or using its interaction prompt opens the same community menu available after five minutes. Nearby players can claim early. The menu waits for both actions, with favourite confirmation on the client and group verification on the server. Live reward redemption remains unverified. A studio walk test crossed the former signpost and three missing lamp positions. Raised spawn and decorative paving no longer obstruct the path.

![[Attachments/HarvestGroupRewards.jpg|860]]
