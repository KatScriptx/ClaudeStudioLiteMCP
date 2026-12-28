# Harvest and Halloween shop comparison

The creator asked “which ui is better?” and then “fix harvest”. See [[Design/Halloween shop build and motion]] for the earlier endorsement.

## Supplied images
![[Attachments/HarvestComparisonHalloween.png|650]]
![[Attachments/HarvestComparisonBefore.png|650]]

## Observations and design judgment
Halloween uses illustrated scenes behind the products, gold headings and props beyond the frame. Harvest v18 repeats wheat silhouettes on gradients. My interpretation was that the flat backgrounds and uniform white text weakened the hierarchy. The creator did not separately endorse every change below.

## Harvest v19
![[MiningUI/HarvestSunrisePasses.jpg|800]]
![[MiningUI/HarvestSunrisePacks.jpg|800]]

ShopScreen selects four bands from [[MiningUI/HarvestSunrise.png]] using ImageRectOffset and ImageRectSize. Texture 139807574571351 loads at 1024 square. Paired cards use different horizontal crops. A shade behind the copy protects legibility. Native sails rotate at 26 degrees per second and glints pulse independently. The edge props disappear in narrow views. Checked both tabs in Studio and simulated the narrow layout. No purchase logic changes.

## Harvest v20 — Golden Harvest Festival

The creator found v19 less appealing than Halloween and approved a rebuild. That feedback supersedes the landscape approach. The following changes are design decisions awaiting feedback.

![[MiningUI/HarvestFestivalPasses.jpg|800]]
![[MiningUI/HarvestFestivalCash.jpg|800]]

The ShopScreen module uses [[MiningUI/HarvestFest.png]] (texture 110335201490774). The warm banner separates the featured item from the forest-green cards. Light sits behind the icon and the descriptions sit in shadow. The two side tabs move under the header on narrow screens. Check the composition with motion disabled before tuning the entrance. Cards start 64 ms apart, followed by titles at 68 ms, art at 92 ms and price faces at 160 ms relative to each card. A swinging star and drifting flecks sit outside the frame. Verified both sections and reopening in Studio, plus a simulated 390 × 660 layout. The purchase service was unchanged.
