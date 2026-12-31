// Imagety in the chat app: Codex draws how something should look, before anyone builds it.
// 1. "ideas": two quick pictures. 2. "sheet": the one the user picked, as two pictures: every side, then the details. 3. "build": Claude makes it from both.
const fs = require("fs");
const path = require("path");
const VAULT = path.join(__dirname, "vault", "Studded");
const MODELS = path.join(VAULT, "Models/stud-voxel/examples/previews");
const SCREENS = path.join(VAULT, "UI/toybox-ui/screenshots");

// Two pictures from the user's own style packs that fit the idea best
const SHOW = [
  [/\b(ui|gui|hud|menu|window|button|screen|index|quest|reward|setting)s?\b/i, SCREENS, ["shop.jpg", "quests.jpg"]],
  [/\b(map|lobby|spawn|world|area|zone|island|cliff|waterfall|wall|mountain|terrain|lane)s?\b/i, MODELS, ["Terrain_sheet.png", "Props_sheet.png"]],
  [/\b(gate|castle|tower|portal|arch|bridge)s?\b/i, MODELS, ["CastleGate_sheet.png", "Watchtower_sheet.png"]],
  [/\b(pet|cute|animal|cat|dog|bunny|fox|duck|penguin|bear)s?\b/i, MODELS, ["Duck_sheet.png", "Penguin_sheet.png"]],
  [/\b(boss|dragon|monster|guardian|enemy|mob|golem|robot|mech)(e?s)?\b/i, MODELS, ["WarRhino_sheet.png", "ArcaneTrain_sheet.png"]],
  [/\b(sword|gun|blade|bow|weapon|staff)s?\b/i, MODELS, ["Blades_sheet.png", "Ranged_sheet.png"]],
];
function style(text) {
  const [, folder, names] = SHOW.find(([words]) => words.test(text)) || [0, MODELS, ["Shop_sheet.png", "Props_sheet.png"]];
  return names.flatMap((name) => {
    try { return [{ type: name.endsWith("png") ? "image/png" : "image/jpeg", data: fs.readFileSync(path.join(folder, name)).toString("base64") }]; } catch { return []; }
  });
}

const LOOK = `If the user asks for another style, or sends a picture of a style they want, that style wins over the look below and over the vault pictures: its shapes, colors, mood and glowing parts. Keep it something that can really be built from simple 3D pieces, and make your own design, not a copy of the picture.
If it has feathers, fur or scales: they are one family, so the tail, wings and body use the same kind of piece, only longer or shorter. Many thin pieces that overlap and flow the same way, a little curved. Never like weapons: no arrowheads, barbs, hooks, notches or handles, also when the words above sound like it.
The usual look: a Roblox stud voxel build that can really be made. Big simple blocks in clear layers, slightly rounded edges, flat square studs on the surfaces, 6 to 8 colors. No realism, no tiny random detail, no text on the design itself except a short sign if it needs one.
The camera and light: plain light gray background, soft even light. It should look like a picture of a real 3D model in a game: flat colored faces with hard edges, light and dark only from the angle of each face. Not a cartoon, not a painting: no smooth color fades, no airbrush, no drawn outlines. No blur, no fog, no dramatic light. If the user wants glow, never color a whole part in one flat neon color. Build it up in 3 clear steps along each piece: dark at the base, a rich middle color, and the brightest color only on the thin tips and edges. Every step is its own flat color with a sharp, angled border. Most of the design stays dark, so the tips stand out. No haze around it.`;
const START = "[Imagety] You are the designer. You only draw pictures now: use your built-in image generation tool, one call for each picture. Don't use the game tools, don't write code, don't look for files and don't save or copy the pictures, the app picks them up by itself.";
const quote = (text) => `"""\n${text}\n"""`;
// The big view: living things look straight at you, buildings are easier to read from a corner
const BIG = "A pet, creature or character faces straight to the front: chest, head and eyes point at the viewer, both sides look the same width, never turned to the left or right. A building, prop or vehicle is shown from a front corner, a little from above.";
const LAYOUT = `Before you draw, decide every part, how many there are of each, and the 5 to 8 colors with their hex codes. Then make exactly two pictures, one after the other, both wide (landscape) and on the same plain light gray background. They show the same design: same parts, same number of each, same style, same colors.

Picture 1, every side. No frames, no labels, no words, clear empty space between the views:
- left half: the big view, as big as fits, with nothing cut off. ${BIG} A plain gray blocky Roblox-size character stands next to it, to show the size.
- right half: the exact side and the exact back, flat and straight, as big as fits and at the same scale, and a smaller view from a front corner.

Picture 2, the details. Make it from picture 1: give picture 1 to the image tool as the reference. A tidy grid of big boxes with thin lines between them, each with a short, clear label:
- 4 close-ups of the hardest parts to build. For a creature: HEAD FRONT, HEAD SIDE, one single wing, tail, feather or fin, and one paw or foot, each alone and complete. For something else: its 4 most detailed parts.
- PARTS: the whole thing pulled apart, every piece that can move or is separate drawn once, with space between them. Under each kind its name and how many there are, like "TAIL x9". The numbers match picture 1.
- COLORS: a flat square of each color with its name and hex code next to it, like "RED #CB2244". The square has exactly that color.
Nothing else: no title, no story, no decoration.

For a map or area instead: picture 1 is the wide view big with a simple map from above next to it, picture 2 is close-ups of the 4 to 6 main things to build, and the colors. For a menu or window instead: picture 1 is the whole screen from the front, picture 2 is a button, a card, an icon and the top bar up close, and the colors.`;
const about = (own, vault, change) => [
  change && `${change > 1 ? "The first two attached pictures are one design, every side and the details. That is the one to change." : "The first attached picture is the one to change."} Change that one, never another picture from this chat.`,
  own > change && `${change ? "The next" : "The first"} ${own - change} attached picture(s) are from the user, to show the style or things they mean.`,
  vault && `The last ${vault} attached show the user's own style: match their blocks, studs and colors, but don't copy the things in them.`,
].filter(Boolean).join(" ");
const prompts = {
  // Two pictures: every side, then the details. This is the normal way.
  // change: how many of the first pictures are the design to change, 0 for a new one
  draw: (text, own, vault, change) => `${START}
The user wants to ${change ? "change a design" : "see a design"} for their Roblox game:
${quote(text)}
${about(own, vault, change)}
${change ? "Draw it again with only that change and keep everything else they didn't mention. Make both pictures again, so they still match." : "If this only changes a picture you made earlier in this chat, draw that design again with only that change."}
${LAYOUT}
${LOOK}
Make it your own design, not a copy of a known game or character.
End with one short, simple sentence.`,
  // Two quick ideas, for when the user doesn't know yet what they want
  ideas: (text, own, vault) => `${START}
The user wants to see quick ideas for their Roblox game:
${quote(text)}
${about(own, vault)}
Make 2 different ideas: two separate pictures, not one split in two. Each shows the whole thing once, big. ${BIG} For a map or area: one wide view with one main thing, paths to it and some empty space. For a menu or window: the screen from the front, in the style of the attached screens.
${LOOK}
Make it your own design, not a copy of a known game or character.
End with one short, simple sentence about how the pictures differ.`,
  sheet: (text) => `${START}
The attached picture is the design the user picked${text ? `. They said:\n${quote(text)}` : "."}
Draw the full sheet of exactly this design.
${LAYOUT}
${LOOK}
End with one short sentence.`,
};
const BUILD = "[Imagety: this is a design the user picked. Usually it is two pictures: the first has every side, the second has close-ups, the separate parts and the colors with hex codes. Call get_references to see them if you can't. First list what is in it: parts, how many of each, sizes next to the character, colors. Count the parts yourself in the first picture, and look at the color squares too: written numbers and codes in a drawing can be wrong. Keep the parts that can move as separate objects. Read the building rules and reuse the matching style pack. For a 3D model or map piece use Blender: soft uneven edges, one object per color, named like rim_woodstud_134_82_48 or base_stud_112_119_136 so it keeps its studs, UVs with 1 unit = 1 stud. If the design has no studs, like sharp low-poly feathers, leave the word stud out of the names and build those sharp shapes instead. Glow is never one flat neon part: make the dark, middle and bright steps separate objects, use Neon only for the thin bright tips, and add at most one soft light and a few small slow particles in the same color. Use preview_blender, compare it with the picture from the front, the side and the corner, and fix the differences, up to 3 rounds. If the views don't agree, the big one is right. A map area is built from pieces like that. For a menu or window use the Toybox kit. Then show the user what you have and ask before anything goes into the game or replaces something. Say what is still different from the picture.]";

module.exports = { START, prompts, style, BUILD };
