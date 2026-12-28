# Icons and art

## Asset ids in use

Uploaded by the skill's author. If an id shows blank in another place (moderation, permissions), re-upload the PNG from
`art/` (icons there are 256 px previews; re-make at 512 for a new upload) and swap the id (search the builders for the old number).

| Key | Id | Source |
|---|---|---|
| coin (cash) | 123354190295979 | `icons/coin_icon.py` -> `art/icons/coin_icon.png` |
| codes ticket | 76247440278137 | `icons/code_icon.py` -> `art/icons/code_icon.png` |
| gem | 95185173526155 | FOLK Icon Pack / `art/icons/Gem.png` |
| egg | 98548893591379 | FOLK Icon Pack |
| rainbowEgg / goldenEgg / chronosEgg | 98341485895652 / 78153728889137 / 83689676450452 | `art/icons` |
| tickTockCat / clockworkPup / goldenHourCat / sandsOfTime / chronos / secretHunter | 99061721081017 / 99737500924837 / 140527746406694 / 136874995868712 / 96541662152459 / 84432086527388 | `art/icons` |
| cat / dog / goldCat / goldDog / bunny | 100967702352276 / 110693058775686 / 93947615291207 / 113568169574044 / 99379900882593 | `art/icons` |
| crown (Passes, Rebirth) | 79245885922094 | |
| tokens | 113352050956740 | |
| gear / music / speaker / monitor / paw / bell | 109656514584266 / 122141371467441 / 138444543286480 / 138229895346875 / 78450155291337 / 86901252512853 | FOLK Icon Pack |
| scroll / megaphone / trophy / check / chest / bolt | 108484711010463 / 73656265930818 / 128272439902583 / 138849230883364 / 132576694731742 / 107324795076832 | `art/icons` (Check, Chest, Bolt, Megaphone PNGs) |
| rays / glow / shadow / star texture | 101267161684975 / 80473494275811 / 114783625033022 / 130336321255592 | `art/fx` |

## Icon look

Chunky cartoon object, 3/4 view, thick dark outline (~4 % of the icon), saturated gradient fill lit from top-left,
one white specular dot + a soft shine arc, an emboss or bevel for depth, 1-2 four-point sparkles in a corner.
Transparent background, square 512 px, object filling ~85 %. One object; stacks of two read as clutter at 50 px
(the user rejected a two-coin stack: "that's worse").

## Drawing a new icon (PIL, offline)

Copy `icons/coin_icon.py`. The pattern:
1. Work at 1024, save at 512 (`LANCZOS`) for clean edges.
2. Shape masks (`ImageDraw` ellipse/polygon on an "L" image).
3. Ink outline = union of masks dilated with `ImageFilter.MaxFilter(51)` pasted in ink first.
4. Depth: the same shape shifted down in a darker shade (coin edge), then the face on top.
5. Fill with a vertical gradient (`vgrad`) through the mask; inner bevel = a smaller mask with the gradient reversed and a
   darker groove (`MaxFilter(17)`) between.
6. Text/glyphs: Arial Black (`C:/Windows/Fonts/ariblk.ttf`), dark copy offset down-right first, then the light glyph with
   `stroke_width` in ink.
7. Stars: draw an ink polygon first, then the fill polygon on top (PIL's polygon outline thins the points).
8. Shine: blurred white ellipse multiplied by the shape mask; a white dot top-left.
Check it at 64 px before uploading.

## Uploading

Studio MCP `upload_image` needs an http URL. Serve the folder (`py -m http.server <port> --bind 127.0.0.1`),
upload `http://localhost:<port>/<file>.png`, then stop that server by its PID. (Studio's `HttpService` cannot reach
localhost from `execute_luau`; `upload_image` can.) Put the returned `rbxassetid://` in the builder AND the live screen.

## Effect images (`icons/gen_fx.py`)

`py icons/gen_fx.py <dir>` (plain `py`, needs numpy + PIL) rebuilds every white/black-on-transparent effect image;
tint them in Roblox with `ImageColor3`. shadow 256 (rounded rect blur 18: Slice, SliceCenter 100,100,156,156,
SliceScale 0.4), glow 256 (radial (1-r)^2.2), sparkle 128 (4-point star + core), startex 256 (tiling stars + dots for
window backs, Tile 200), rays 512 (16-ray sunburst). Upload once and put the ids in the kit's `ICON` table.

## AI icon sheets

Most character/object icons came from ChatGPT sheets: prompts, cutter and names in `reference/ICON_SHEETS.md`.
