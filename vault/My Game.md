# My Game: Trap A Pet

Prompty reads this page every time. It lists what is already in the game and what must not change.
This repo is public, so never put keys or secrets here.

## What it is
- A Roblox pet game: players place traps, catch pets, collect them and grow. Made in RuStudio on an iPad.
- Look: stud voxel models and map, Toybox UI. Bright, chunky, square studs, black outlines.

## What already exists
- `StarterPlayer/StarterPlayerScripts/TrapHud` is the LocalScript that draws the main UI: the Toybox shop, the Index window and the Rebirth window. New windows should match it.
- `PetMenuClient` is the My Pets menu.
- `ServerScriptService/TrapServer` runs the zones, traps and pet odds. There are 7 zones. The last one is the Volcano.
- Guardians: `ReplicatedStorage/Modules/GuardianRigs` (the models), `ServerScriptService/GuardianSkins` (puts them in the game) and `StarterPlayerScripts/GuardianAnimator` (moves them). They are Bramble Bear, Sun Lion, Frost Mammoth and Ember Dragon.
- `AmbienceConfig` holds each zone's light and mood.
- Old versions are in `ServerStorage`, with names that start with `Backup_`.

## Don't change
- The shop. It is good. Only touch it when the idea is about the shop, and then change it inside `TrapHud`. Never make a second shop.
- The Ember Dragon model.
- The original Fluffy pet. Make a new copy instead.
- Anything in `ServerStorage` that starts with `Backup_`.
- Anything the idea doesn't mention. Change only what was asked, so working code doesn't break.

## Rules for every change
- Read the script you will edit first, and keep the names it already uses.
- Prices, coins, rewards, odds and pet ownership are checked on the server. The client only asks.
- Everything must work with touch, on a phone and an iPad. No keyboard-only controls.
- Save a `Backup_` copy in `ServerStorage` before a big change.
