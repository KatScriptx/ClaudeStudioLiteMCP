# Folk Pet Sim UI

A Claude skill by LihFolk for Roblox simulator UI in the glossy Pet Sim look. It includes a cash pill HUD,
an egg shop (Featured, Eggs, Passes, Tokens) and 7 menus (Settings, Quests, Updates, Inventory, Daily Rewards,
Rebirth, Codes), each with bouncy animations, plus the scripts that run them.

## 1. Install the skill

**Claude app or claude.ai**
1. Open Settings > Capabilities > Skills.
2. Upload `folk-pet-sim-ui.zip` as it is. Don't unzip it.

**Claude Code**
Unzip the archive so the folder ends up at `~/.claude/skills/folk-pet-sim-ui/`. On Windows that's
`C:\Users\<you>\.claude\skills\folk-pet-sim-ui\`. Restart Claude Code.

## 2. Put the UI in your game

**Easiest: let Claude do it**
1. Connect Roblox Studio to Claude with the Roblox Studio MCP and open your place in Studio.
2. Tell Claude: "install the folk pet sim ui".
   Claude pastes the installers for you, in Edit mode.

**By hand**
1. Open your place in Studio. Stay in Edit mode, not Play.
2. Open View > Command Bar.
3. Paste each file from `out/` in this order and press Enter after each one:
   1. `install_hud.luau`
   2. `install_shop.luau`
   3. `install_menus.luau`
   (`install_all.luau` does all three in one go, if your command bar takes a paste that big.)
4. Save the place.

Running an installer again replaces only what it made, so it's safe to re-run.

## 3. Before you publish

- **Saving:** cash, gems, daily rewards, rebirths and codes save through a DataStore. To test saving in Studio,
  turn on Game Settings > Security > Enable Studio Access to API Services.
- **Robux items:** every shop button shows "Soon!" until you set a real id. Put your Developer Product and
  Game Pass ids in `ReplicatedStorage.ShopCatalog`.
- **Sample data:** quests, inventory pets and settings are sample data that runs on the player's device only.
  Connect them to your own server code before you launch.
- **Icons:** every image is already uploaded to Roblox, so nothing needs re-uploading. The ids are listed in
  `reference/ICONS.md`.

## 4. Make more in this style

Ask Claude for a new screen in the folk pet sim style, for example "add a trading menu in the folk pet sim
style". The skill holds the shared helpers, the finished screenshots in `screenshots/`, the icon sheets in
`art/sheets/` (show them to an image model as a style reference), and the lessons learned in `reference/`.
