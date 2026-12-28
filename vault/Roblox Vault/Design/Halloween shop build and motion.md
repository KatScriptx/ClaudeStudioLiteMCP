# Halloween shop — build and motion study

[[Home]] · [[References/Good UI 002 - Halloween shop and multi-hatch|Source footage and listening notes]] · [[Design/Preferences]]

**Creator feedback, 12 December 2026.** The creator called this the strongest UI so far and asked for a larger shop. That endorses the overall result. The explanations below are design judgments, not additional user requirements.

![[MiningUI/HalloweenLarge.jpg|860]]

## From footage to Studio

1. I inspected the 32-second clip at low frequency to locate the events, then sampled short windows more densely. At 3.4 s I measured the settled hierarchy. At 18.6 s I checked which parts scroll. At 11.6 s I compared reward labels, silhouettes and spacing. I excluded the Studio chrome when estimating the viewport.
2. I mapped the screen to the existing 960 × 540 canvas. The header stays outside the scrolling frame. The chest, each pet, old price, strike, quantities, currency glyphs and buttons are independent objects. The panel fill, inset stroke and diagonal lattice separate the card art from the world.
3. I generated [16 isolated sprites](../MiningUI/MoonlitIcons.png) and [three illustrated strips](../MiningUI/MoonlitScenes.png), uploaded them and checked the resulting texture sizes. ImageRectOffset and ImageRectSize select each illustration. The original 1254 px sheet became 1024 px, so the builder multiplies source coordinates by 1024/1254. No video frame serves as a UI panel.
4. I extracted the supplied clip's audio as a mono 44.1 kHz [WAV](../MiningUI/MoonlitCues.wav). Eight Sound objects reuse the uploaded audio through PlaybackRegion. The artwork differs from the source illustrations. The sounds are excerpts of the supplied recording. Check usage rights before a public release.
5. I tested in test place 3, including reopening, navigating with the plus button, adding 500 candy, opening one and three crates, collecting and showing 50 results. The first saved edition was version 17. After feedback I enlarged the whole panel and scenery together and retested the triple hatch and return.

## Where to edit

In StarterGui → StudioStudies → Canvas → HalloweenShop, edit ShopScale → Window → Header or Catalogue. Scenery holds the branch, spider, lantern, moon and lightning. Intro and Hatch remain siblings of ShopScale so their screen positions stay independent. The live controller is MoonlitMotion.

- [Studio builder](../MiningUI/HalloweenShop.build.luau) constructs the edit-time hierarchy inside the existing StudioStudies project. Running it replaces this shop and its launcher, so preserve manual edits first.
- [Controller](../MiningUI/MoonlitMotion.client.luau) contains the animation and preview state. It is also embedded in the builder.
- Uploaded image IDs are 118864737511413 and 137593271959075. Sound ID is 103664758738129.

## Actual timing and Luau

These times are controller seconds after opening, separate from the timestamps in the source clip. The shared tween helper defaults to Quart Out. The entrance helper restores saved poses with Back Out. The pumpkin drop uses Quad In so the impact gains speed.

```luau
local function tween(o,d,t,e)
 local a=TS:Create(o,TweenInfo.new(d,e or Enum.EasingStyle.Quart,Enum.EasingDirection.Out),t)
 a:Play()
 return a
end

local function enter(o,t,d,x,y,r,k)
 o.Visible=false
 delay(t,function()
 o.Visible=true o.Position=positions[o]+D(x,y) o.Rotation=rotations[o]+r scale(o).Scale=k
 tween(o,d,{Position=positions[o],Rotation=rotations[o]},Enum.EasingStyle.Back)
 tween(scale(o),d,{Scale=1},Enum.EasingStyle.Back)
 end)
end
```

The arguments after the object are delay, duration, starting X and Y offsets, rotation offset and starting scale. The delay helper captures the current state number and discards stale callbacks after a transition.

| Time | What runs | What it does for the player |
| --- | --- | --- |
| 0–0.43 | Pumpkin falls to (480,254), then a ring and 20 dust particles appear | Establishes the shop symbol before the menu arrives |
| 0.43–1.11 | Night tint fades in over 0.46 s. Pumpkin rebounds and glows | Moves attention away from the world |
| 1.11–1.57 | Flash and two pumpkin copies split. Window starts at 18% scale and 58 units above home. Header follows 40 ms later | Gives a large object weight without delaying every child equally |
| 1.32–1.98 | Scenery expands from 45%. Block starts at 56%. Chest rotates from −41° relative to rest | Separates the frame from the featured item |
| 1.575–2.153 | Five tiles arrive 55 ms apart. Four prices follow 43 ms apart | Establishes the reading order and keeps prices aligned |
| 1.98–2.42 | Two pass cards start 90 ms apart, each taking 0.35 s. Shop state starts at 2.36 s | Secondary choices finish after the block |
| Close | Passes shrink in 0.23 s, scenery in 0.33 s. Window collapses, pumpkin returns and lifts off. Reset at 1.48 s | Reuses the opening symbol to return to the selector |

```luau
 enter(win,1.14,.43,0,-58,0,.18)
 enter(h,1.18,.29,0,-11,0,.82)
 enter(block,1.32,.31,0,-32,0,.56)
 enter(block.Chest,1.53,.36,-22,0,-41,.02)
 for i=1,5 do enter(block["Tile"..i],1.52+i*.055,.27,0,26,13,.03) end
 for i=1,4 do enter(block["Bundle"..i],1.77+i*.043,.21,0,12,0,.03) end
 for i=1,2 do enter(rail["Pass"..i],1.89+i*.09,.35,-66,-19,-3,.04) end
```

Hover grows to 1.052 over 0.14 s. Press shrinks to 0.91 over 0.07 s. Release uses Back Out for 0.21 s. A 90 ms throttle keeps the tick from stacking. RenderStepped uses elapsed time and each object's saved position. This avoids cumulative drift and lets the bat, web and lantern move at different rates.

```luau
 for i,v in floats do
 local a=i*2.76+t*3
 v.Position=positions[v]+D(0,sin(a)*(v.Name=="Pet" and 1.65 or 3))
 v.Rotation=rotations[v]+sin(a*.83)*3.3
 end
 for j,v in shimmer do v.Position=positions[v]+D(5*sin(t+j),-((t*19+j*33)%66)) v.BackgroundTransparency=.57+.37*sin(j+3*t) end
 props.Bat.Position=positions[props.Bat]+D(sin(t*2)*11,sin(t*4)*16)
 props.Bat.Rotation=20+14*sin(t*3)
 props.Bat.Size=D(69,25+12*sin(t*12))
 props.Lantern.Rotation=sin(t*2.6)*12
 local y=sin(t*2.1)*16
 props.Spider.Position=positions[props.Spider]+D(0,y)
 props.Web.Size=D(1,86+y) props.Web.Position=positions[props.Web]+D(0,y/2)

```

## Reward choreography

![[MiningUI/MoonlitHatch.jpg|720]]

The state sequence is idle → opening → shop → roll → collect → return → shop. While rolling, repeated activation cannot start a second sequence. The veil intercepts input. One crate uses lane 2. Three use centres 278, 480 and 682. Each outer lane keeps its own result position even during fast cycling.

- At 0.12 s the moon travels to the stage. Crates start dropping at 0.71 s, 105 ms apart. They hit at 1.05 s plus the lane offset.
- At 2.04 s each crate starts its curved 0.84 s climb. Squared progress accelerates the climb. A sine term bends the path. The prize rotates up to 338° and scales toward zero. A particle is emitted about every 33 ms.
- The moon turns purple at 2.68 s and bursts at 3.24 s. Candidates begin at 4.05 s for one or 4.13 s for three and change about 7.7 times a second. The aura colour changes with the candidate.
- The roll resolves at 5.46 s or 6.21 s plus the lane offset. The icon springs from 0.42 to 1.07. Name and rarity begin 40 and 130 ms later. Collection becomes available 0.64 s after the base resolution. The moon returns over 0.39 s and the shop unlocks after 0.93 s.
- The recorded result is scripted. Pumpkin Crawler flanks Candy Grump. The 50-item grid is an extrapolation because the video never shows that result. Prices, pass descriptions and the duplicate three-egg quantities follow the clip. There is no purchase, random economy or saved balance.

| Cue | Region in seconds | Event |
| --- | --- | --- |
| 1 | 0.49–2.97 | Launch and assembly |
| 2 / 3 | 4.53–14.39 / 22.54–30.08 | Triple / single hatch including the cackle |
| 4 / 5 | 15.95–17.45 / 14.45–15.55 | Reward run / candy shortcut |
| 6 / 7 / 8 | 30.52–32.03 / 0.19–0.39 / 13.25–14.40 | Close / hover / collect |

## What needed correction

![[MiningUI/MoonlitCandy.jpg|640]]

- The header initially stretched the entire landscape. A narrower vertical crop and separate bat silhouettes recovered the horizontal texture. The crossed-out price moved up three units so the purchase row no longer covered it.
- At the bottom of the rail the Gamepasses divider disappeared. Reducing canvas height from 436 to 408 and tightening the lower rows keeps both headings in view. The plus button scrolls to AbsoluteCanvasSize.Y minus AbsoluteWindowSize.Y. Candy particles fly from the selected icon to the live counter. The display interpolates over 1.29 s with Sine Out.
- Earlier animation studies looked flat when a window arrived as one block. Here a first read is possible before the lower row finishes. Movement continues on the illustration layer while the controls stay still. Compare [[References/Bad UI 002 - Festive shop]] and [[References/Royal 50 Eggs comparison and motion corrections]].
- The original 415 × 316 panel felt small. ShopScale now has a 1.24 UIScale, making the effective panel about 515 × 392 canvas units. Its centre is shifted down to keep the moon on screen. The code reads the moon’s actual screen centre and converts it back into canvas coordinates. Reusing its old local position would make the hatch return miss the target.

**Review for future builds.** Check the opening at normal speed, the settled view at actual size, both scroll limits, rapid input, insufficient funds, close and reopen. Give each moving element a purpose. Reserve the largest motion and loudest sound for the action the player just took.

