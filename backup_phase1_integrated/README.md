# Abay: The Living Journey - Phase 0 + Phase 1

A 5-10 minute single-player prototype: meet Hana, gather fresh grass for her family's
guests, then walk the path north to a viewpoint above the Abay gorge.

**Everything (houses, trees, people) is placeholder geometry made in code. Wanza Hill and Hana are fictional.**

## Run it
1. Install **Godot 4.3 or newer** (standard build, not .NET): https://godotengine.org/download
2. Godot Project Manager -> **Import** -> select `project.godot` -> Open.
3. Press **F5** (Play). The main scene is `scenes/main_menu.tscn`.

## Controls
| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move | WASD / arrows | Left stick |
| Look | Mouse | Right stick |
| Run | Shift | X |
| Interact / continue dialogue | E (or click in dialogue) | A |
| Pause (+ text size) | Esc | Start |

## Files
```
project.godot           renderer = GL Compatibility (runs on low-end PCs, Android-ready later)
scenes/main_menu.tscn   -> scripts/main_menu.gd   menu, language list (English only for now)
scenes/world.tscn       -> scripts/world.gd       builds world, NPC, HUD, dialogue, pause, ending
scripts/game.gd         AUTOLOAD "Game": quest stage, string lookup, input map, UI helpers
scripts/player.gd       walk/run, third-person camera with collision, interaction prompt
scripts/interactable.gd anything you can press [E] on
data/strings_en.json    ALL player-facing text, by stable key (add strings_am.json / strings_om.json later)
tests/smoke_test.gd     headless quest walk-through
docs/                   Phase 0 deliverables (concept brief, research log, asset register, decisions)
```
Scene tree at runtime: `World (Node3D)` -> WorldEnvironment, Sun, Ground, Houses, Trees, Hana
(Interactable), 3x Grass (Interactable), Look-out (Interactable), Player (CharacterBody3D ->
CollisionShape, placeholder body, SpringArm3D -> Camera3D), UI (CanvasLayer).

## Test checklist
1. Launch -> menu appears, **Begin the journey** works.
2. Toast "Wanza Hill (fictional)"; objective top-left says *Talk to Hana*; arrow + distance point to her.
3. Walk/run around; you cannot walk through houses, trees or Hana; camera does not clip into the ground.
4. Near Hana a `[E] Talk to Hana` prompt appears. Talk through 4 lines -> objective becomes *Gather fresh grass (0/3)*.
5. Three golden glows mark the grass. Pick all three (counter updates, toast shows) -> *Bring the grass back*.
6. Talk to Hana again (3 lines) -> *Follow the path north*. Follow stone cairns along the path.
7. At the cliff edge press E at the look-out, read 3 lines -> *Journey complete* screen.
8. Esc pauses; **Text size: Large** enlarges all UI text. Play again / Main menu / Quit all work.
9. Walls stop you leaving the area; you cannot fall into the gorge.

## Verification status (honest)
- Parsed and loaded in **Godot 4.3 headless**; `tests/smoke_test.gd` walks the full quest logic and passes.
- **Not yet checked by a human on a real screen:** visuals, camera feel, UI layout at different
  resolutions, gamepad behavior. Please play it and tell me what feels off.
- Ethiopic (Amharic) text is **not** rendered yet: Godot's default font lacks those glyphs.
  Phase 5 will bundle an OFL-licensed font (e.g. Noto Sans Ethiopic) and be tested.

## Added beyond the brief (small, cheap, useful)
Direction arrow + distance to the current goal; glowing pickups; stone cairns as path cues; text-size
option; gamepad support; headless smoke test; Hana turns to face you.

## Next (Phase 2, after you review)
Longer route with landmarks, more navigation cues and environmental storytelling, still on foot.
