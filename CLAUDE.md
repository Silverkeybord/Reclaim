# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Reclaim is a 3D extraction tower defense game made in Godot 4.7 with GDScript. You live on a ship, drop into a sector, build turrets around a shield, fight waves of spheres, and fly home with whatever loot fits in the pod. Loot buys upgrades, and upgrades let you survive longer next time.

It began as a school project and is now a personal one. **The goal is to finish and polish it into a complete game.** The owner built it mostly by hand, so explain changes in simple words, and keep to their existing structure instead of rewriting it.

- `Reclaim/` is the Godot project, and `res://` means this folder. The git repo root is one level above it.
- `Reclaim_Game_Design_Document.md` is the full design. It describes plans as well as finished work (market, modules, most turrets and sectors), so check the code before assuming something exists.
- `README.md` lists the controls and what each screen does.

## Current objective: the tutorial

**As of 30 Dec 2026 the owner has only approved fixing bugs that block the tutorial.** Building the tutorial flow itself needs their go-ahead first. Delete this paragraph once they give it.

Target flow, about 15 minutes in total:

1. Enter the ship for the first time
2. Get directed to the authorisation table
3. Find a piece of dirt in the corner of the ship
4. Unlock the first ship tier (it costs 1 dirt)
5. Get taken to the sector
6. Learn how to craft
7. Place bases and turrets
8. Get overrun, but take some resources back
9. Repeat the loop: bring resources back to the sector to get further
10. Beat the first sector (Remote Island)
11. Upgrade ship tier to level 2
12. Unlock all the basic crafting. Tutorial done.

### What exists so far

- `scripts/other/tutorial_handeler.gd` has a `Stage` enum and exports but no logic. Its scene isn't placed in `ship.tscn`.
- `ship.tscn` already contains the glowing dirt and a `TutorialArrow` above it. Both appear on every ship visit, not only the first.
- `Global` saves and loads `tutorial_stage`, `cleared_tutorial` and `first_play`.
- `deploy_pod.gd` skips the loadout screen when `first_play` is true. It doesn't check that ship tier 1 was unlocked.

### Problems that will get in the tutorial's way

Found by reading the code, not by running the game. Confirm each one before fixing it, and remove it from this list once fixed.

- **The dirt never advances the tutorial.** `drop.gd` waits for `tutorial_stage == 0`, but `Global.tutorial_stage` starts at 1.
- **Beating a sector doesn't unlock anything.** It is saved in `Global.cleared_sectors`, but nothing reads that yet. Ship tier 2 is meant to need Remote Island cleared.
- **The free dirt comes back.** The tutorial dirt is there on every ship visit, so it gives 1 free dirt each time.
- **Remote Island is long.** Its five waves take about 7 minutes before counting time spent clearing leftover enemies, and the player is meant to visit more than once inside 15 minutes.

## Running it

There are no automated tests or linter. Check changes by playing the game: open `Reclaim/project.godot` in Godot 4.7 and press F5. If `godot` is on the PATH, from the repo root:

```
godot --path Reclaim                         # play from the loading screen
godot --path Reclaim --editor                # open the editor
godot --headless --path Reclaim --import     # reimport assets and surface script errors
godot --headless --path Reclaim --export-release "Windows Desktop" <absolute output path>
```

**Always start from the main scene (F5), not a single scene (F6).** Only `loading_screen.gd` fills `DataRegistry` and the authorisation levels, so `ship.tscn` or a map run on its own has empty data and will error.

The save is `user://reclaim.save`. To test as a new player, use Delete Save in the pause menu (four presses, and it closes the game). This wipes real progress, so ask first.

## How it fits together

### Scene flow

`loading_screen.tscn` → `ship.tscn` → (deploy pod) → `maps/remote_island.tscn` → (extraction pod, or the shield breaking) → `ship.tscn`

Scenes are swapped completely, so anything that must survive the trip lives in the `Global` autoload. `Global.at_ship` says which side you are on, and lots of code branches on it.

Each map instances `sector_elements.tscn`, the shared kit: player, extraction pod, crafting table, storage, turret grid, shield, and landing and takeoff animations. A map adds its terrain, spawn markers and an `enemy_spawner`. `sector_elements.gd` starts the waves once the landing animation ends or is skipped.

### The two autoloads

- **`Global`** holds live state: storages, authorisation levels, which UI is open, player mode, save and load.
- **`DataRegistry`** loads every `.tres` in `data/` into dictionaries at startup, **indexed by each resource's `key` field, not its filename**. Code refers to things by these strings (`"dirt"`, `"single"`). A duplicate key within a category silently replaces the first.

`HelperFunctions` is a static class, not an autoload. Use it for storage changes, sounds, number formatting, and `add_to_root_node()`, which needs the scene root to be in the `root_nodes` group.

### Storage

Storages are nested by tier: `storage[tier][item_key] = amount`. There are four:

| Storage | Meaning |
|---|---|
| `ship_storage` | Permanent, and the only one saved |
| `deploy_storage` | Being packed to take down. During a run it is a record of what left the ship, so quitting mid-run gives it back |
| `sector_storage` | What you have during a run |
| `extraction_storage` | Being packed to take home; `ship.gd` merges it into the ship |

Helpers called without a storage use the ship's or sector's, based on `at_ship`. They do the same if passed a completely empty `{}`, so create new ones with `get_clean_storage()`.

Closing the deploy or extraction menu puts the selected items back but remembers the selection, so the same items are then in two storages. Never add the two together unless the menu is open or the player has left.

Crafting takes the ingredients when it is queued. `CraftQueueItem.refund_and_remove()` gives them back when deploying or getting overrun, and `save_game()` adds them to the save.

When the shield breaks, a countdown runs and then `sector_shield.gd` packs the best-value items that fit and extracts automatically. Being overrun already sends some loot home.

### Authorisation (upgrades)

`Global.council_authorisations[key]` is a level that starts at **0**. The `levels` array is read in two ways, which is easy to get wrong:

- **Cost of the next upgrade:** `levels[current_level]`
- **Stat you have now:** `levels[current_level - 1]`, so level 0 needs its own case, as in `move_ui.gd`

Ship tier controls which other upgrades and which recipes (`CraftData.required_ship_tier`) are visible. Sector unlocks listed in `ship_tier.tres` are only shown as text for now: `Global.SECTORS` contains only Remote Island and there is no sector picker.

### Waves

`WaveData` holds a list of `SpawnSection`s. `enemy_spawner.gd` runs each as BREATHING → SPAWNING → CLEARING, then stays in SECTOR_CLEARED with a light trickle of enemies. Enemies walk to the extraction pod and attack the shield. Drops can only be picked up outside the shield.

### Building

`turret_slot` → base → turret. A turret needs a base under it, and the slot must be unlocked by the `turret_slots` authorisation. `player.gd` handles aiming and placing, `turret_slot.gd` spawns things, and picking up returns the item to storage (`Builds.pick_up()`).

### Menus

Full menus extend `UserInterfaceMenu`, which handles sliding and slows time to 0.3x in a sector. Each menu sets `Global.ui_open` plus its own flag, and frees the mouse.

## Adding content

Most content is a `.tres` file, but some also needs a line of code:

- **Item:** `data/items/<type>/tierN/`, plus a recipe in `data/crafting/` if it can be crafted.
- **Turret or base:** item, recipe, `data/turrets/` or `data/bases/`, a scene, and an entry in `turret_scenes` or `base_scenes` in `turret_slot.gd`. The key must match everywhere.
- **Enemy:** `data/enemies/`, a scene in `scenes/enemies/enemy_scenes/`, and its name in the `EnemyWeight` enum. The scene's **filename** must match that name.
- **Sector:** `data/wave/`, a map scene, and an entry in `Global.SECTORS`.
- **Saving:** `save_game()` writes `reclaim.save.tmp` and then swaps it in, so a crash can't wipe the save.
- **Saved value:** update both `save_game()` and `load_game()`, and load it with a `.get()` default so old saves still work.

## Things to watch for

- **Misspelled names are real names.** `tutorial_handeler`, `authorisatoin_selection`, `build_holagram`, `requirments`, `cirt_rate` and others are used by scenes and resources. Match them exactly, and don't fix one without updating every reference.
- `SpawnSection` spells a size `gianormous` while `EnemyData.SPAWN_SIZES` spells it `ginormous`. Giving that size a weight will cause an error.
- Scenes connect nodes through `@export` references and `uid://` links. Move or rename files inside the Godot editor, and keep each `.gd.uid` file with its script.
- `*.tscn*.tmp` files are leftovers from interrupted editor saves, not real scenes. Git ignores them.
- Scene folders match script folders (`scenes/user_interface/storage/` and `scripts/user_interface/storage/`). Keep new files that way. Reference pictures go in `reference_images/` at the repo root, outside the game.
- Installation mode (key 3) is switched off on purpose, marked `FUTURE DEV`.
- Code style: tabs, typed variables, named constants instead of loose strings and numbers, `@export` references over node paths, and `##` comments on shared functions.
