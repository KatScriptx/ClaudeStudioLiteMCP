# AI icon sheets (how every pet, egg, pass and menu icon was made)

Most icons in this kit came from 5 ChatGPT image sheets (`art/sheets/sheet1-5.jpg`, 1024 px: use them as the style reference when asking an image model for new icons) plus one single gem, cut into
512 px squares. Hand-drawn PIL icons (coin, code ticket) are in ICONS.md. Use whichever fits: AI sheets for
characters/objects with lots of detail, PIL for simple symbols you must tweak exactly.

## Pipeline

1. **Prompt** (below) in ChatGPT image generation, attaching the style reference screenshot to the FIRST sheet only;
   later sheets say "same style as the sheets you just made" in the same chat, so the look stays consistent.
2. **Download**: start `py icons/recv_png.py <dir>` and POST the image from the page (snippet in that file), or download it
   through the page. Check it really has transparency (canvas alpha sample) - if the background is solid, ask again
   for "transparent background" or key it out.
3. **Cut**: `py icons/cut_sheet.py sheet.png 3x3 out_dir Name1 Name2 ...` (cols x rows, names row by row).
   Look at `out_dir/contact.png`: every icon whole, centred, no neighbour's sparkle in its corner.
4. **Upload**: serve `out_dir` over http and call Studio MCP `upload_image` (ICONS.md), put ids in the builder's icon table.
5. **Place**: tilt -8 deg, stand it on rays or a glow, let it overlap its frame.

Rights: prompts ask for ORIGINAL designs in the style, never copies of a game's characters. Keep it that way.

## Prompt rules that worked

- Name the style concretely: "chunky glossy cartoon render, bold dark outlines, saturated colours, soft highlights, cute and premium".
- "Transparent background, a C x R grid, each icon centred in its own cell with generous empty space between cells,
  nothing touching or overlapping, no text, no labels, no grid lines." (Touching icons can't be cut.)
- Number every cell and describe one object per cell, with colour words and one personality detail.
- 3 x 3 or 3 x 2 grids cut cleanest; 4 x 3 works when the objects are compact.
- Follow-up sheets: "exactly the same style as the first sheet (same chunky glossy render, outlines, lighting, cute faces like X)".

## The prompts used (copy and edit)

**Sheet 1 (3 x 3, eggs + Chronos pets; attach the reference screenshot):**
Make a game icon sprite sheet in the SAME ART STYLE as the attached Roblox shop screenshot (chunky glossy cartoon render,
bold dark outlines, saturated colours, soft highlights, cute and premium). Do NOT copy any character or icon from the
screenshot: these are my own ORIGINAL designs. Transparent background, a 3 x 3 grid, each icon centred in its own cell
with generous empty space between cells, nothing touching or overlapping, no text, no labels, no grid lines.
Row 1: (1) a rainbow-swirl magic egg with sparkles, (2) a golden egg with a cracked glow and sparkles, (3) the 'Chronos Egg':
a golden egg with a clock face and small feathered wings. Row 2: (4) 'Tick Tock Cat': a cute round cat whose belly is a
clock face, (5) 'Clockwork Pup': a bronze puppy with gears and a wind-up key, (6) 'Golden Hour Cat': a white-gold cat with
a sun halo and tiny wings. Row 3: (7) 'Sands of Time': a cute owl holding an hourglass, bronze and cream wings spread,
(8) 'Chronos': a legendary winged clock guardian with a glowing gear crown, big golden wings, (9) 'Secret Hunter':
a magnifying glass over a dark mystery egg with a question mark.

**Sheet 2 (4 x 3, passes + gem packs):**
Great. Now a second sprite sheet in exactly the same style as the icons you just made (same chunky glossy render,
outlines, lighting). Transparent background, a 4 x 3 grid, each icon centred in its own cell with generous empty space,
nothing touching, no text, no numbers, no labels. Row 1 (game passes): (1) VIP: a golden crown badge with a purple gem,
(2) Lucky: a glowing green four-leaf clover badge with sparkles, (3) Triple Eggs: three small eggs (blue, pink, gold)
bundled together, (4) Auto Hatch: an egg with two circular arrows around it. Row 2: (5) Fast Hatch: an egg with a
lightning bolt and speed lines, (6) Pet Storage: a backpack with a paw print, (7) a small handful of 3 blue gems,
(8) a small cloth pouch full of blue gems. Row 3: (9) a big sack overflowing with blue gems, (10) an open treasure chest
full of blue gems, (11) a big round vault door with blue gems spilling out, (12) a giant mountain pile of blue gems with a crown on top.

**Sheet 3 (3 x 2, starter pets):**
One more sheet in exactly the same style as the first sheet (same chunky glossy render, outlines, lighting, cute faces
like Tick Tock Cat). Transparent background, a 3 x 2 grid, each icon centred in its own cell with generous empty space,
nothing touching, no text, no labels. Row 1: (1) a simple starter egg: cream white with soft blue spots and a little
shine, (2) a cute round grey-blue kitten sitting, (3) a cute round orange puppy sitting with floppy ears.
Row 2: (4) a golden kitten (shiny gold fur, sparkles), (5) a golden puppy (shiny gold fur, sparkles), (6) a cute white bunny sitting.

**Single gem:**
One single icon, same style as the sheets: a premium game currency gem. Big chunky cut diamond, vivid cyan to deep blue
facets, bright white top highlights, thick dark navy outline, a couple of small sparkles, glossy, seen slightly from
above and tilted a bit. Transparent background, centred, nothing else, no text.

**Sheet 4 (3 x 2, settings):**
Another sheet, exactly the same style as the sheets (chunky glossy render, thick dark outlines, bright colours).
Transparent background, 3 x 2 grid, each icon centred in its own cell with lots of empty space, nothing touching, no text.
Row 1: (1) a chunky silver-and-blue settings gear cog, (2) a pink music note pair, (3) a blue speaker with sound waves.
Row 2: (4) a sparkling purple monitor screen (graphics quality), (5) an orange pet paw print, (6) a golden notification bell.

**Sheet 5 (3 x 2, quests / updates / daily):**
One more sheet, exactly the same style (chunky glossy render, thick dark outlines, bright colours). Transparent background,
3 x 2 grid, each icon centred in its own cell with lots of empty space, nothing touching, no text. Row 1: (1) a rolled
parchment quest scroll with a red wax seal, (2) a red and white megaphone with sound lines (news / updates), (3) a golden
trophy cup. Row 2: (4) a green checkmark badge, (5) a purple treasure chest with gold trim, (6) a blue lightning bolt.

## Name -> sheet cell

| Sheet | Grid | Names (row by row) |
|---|---|---|
| sheet1 | 3x3 | RainbowEgg GoldenEgg ChronosEgg TickTockCat ClockworkPup GoldenHourCat SandsOfTime Chronos SecretHunter |
| sheet2 | 4x3 | PassVIP PassLuck PassTriple PassAuto PassFast PassStorage Gems1 Gems2 Gems3 Gems4 Gems5 Gems6 |
| sheet3 | 3x2 | BasicEgg Kitten Puppy GoldKitten GoldPuppy Bunny |
| sheet4 | 3x2 | Gear Music Speaker Monitor Paw Bell |
| sheet5 | 3x2 | Scroll Megaphone Trophy Check Chest Bolt |
