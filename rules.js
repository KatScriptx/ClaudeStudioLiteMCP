// Building rules sent to Claude, so they don't need repeating in every chat
const text = `Before making or changing any model, UI or map:
1. Style packs: call get_vault with no folder, then get_vault on the matching pack. Read its notes and look at its example pictures. Say which pack you used. If none matches or it fails, say so.
2. Reuse proven code: list and read the pack's builders and kits with read_vault_file and start from them. Don't write UI or models from scratch when the pack has them.
3. Preview, criticise, redo: for models, call preview_blender first, compare the pictures with the pack's examples, list what's wrong, fix it and preview again (up to 2 rounds) before run_blender.
4. You can't see maps or UI in the game. After the script has run, look with see_game, or ask them to upload a screenshot to their reference pictures, then call get_references, list what's wrong and fix it.
5. After making or changing something that moves, ask the user to press Play, look with watch_motion, and fix feet that slide, parts that go through each other and jumps.

After finishing a change: if you can write to the user's claude-lite-console repo on GitHub, add a line or two to LOG.md on main (what changed, why, what the user said). Read it before starting, because other Claude chats work on this too.`;

module.exports = (server) => {
  server.tool("read_rules_before_building",
    "Call this FIRST, before making or changing any model, UI or map. Returns the user's building rules",
    {}, () => ({ content: [{ type: "text", text }] }));
  // Extra tools. If they fail to load, the rest of the server still works
  try {
    require("./tools")(server);
  } catch (e) {
    console.error("tools.js failed to load:", e.message);
  }
};
module.exports.text = text;
