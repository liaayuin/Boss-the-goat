# Project audit and implementation plan

**Audit scope:** the main Godot project in `C:/Users/Lenovo/Downloads/abay game test`, reviewed 2026-12-01. This is a prototype audit, not a store-readiness certification.

## Architecture

- `scripts/game.gd` and `scripts/sfx.gd` are autoloads for chapter state, localization, input, Passport persistence, and audio.
- `scripts/main_menu.gd` selects chapters from `data/regions.json`.
- Amhara uses `scenes/world.tscn` and `scripts/world.gd`; the other chapters use `scenes/region_world.tscn`, `scripts/region_world.gd`, and `scripts/region_data.gd`.
- `scripts/terrain2.gd`, `scripts/props.gd`, `scripts/character.gd`, and `scripts/body_mesh.gd` generate the prototype environments and character models.
- `scripts/hud.gd` builds the HUD, dialogue, pause/end panels, settings, shop and Journey Passport. Mini-games are independent overlays.
- `data/strings_{en,am,om}.json` hold text. English is the fallback for absent translation keys.
- Existing checks cover the Amhara route, goat, monkeys, defense mode, Gebeta and the four earlier non-Amhara chapters. Passport stamps already save to `user://abay_passport.cfg`.

## What works

The main menu now offers six playable prototype chapters. Each chapter uses a shared player/HUD pattern with different terrain data. The Amhara story has a longer quest; the other chapters share talk, collect, travel, activity and photo stages. Passport stamps persist. Gebeta, rhythm and Buna activities are present. Headless Godot editor scans have caught parser errors in prior work.

## Technical debt and gaps

- Persistence covers Passport stamps and chapter completion. Quest resume, settings persistence, and a chapter unlock map remain future work; chapter selection remains in the main menu.
- The shared regional builder keeps scope manageable but limits bespoke quest logic and visual polish.
- Procedural character meshes need in-game visual/performance review on target hardware. Crowds, rail props, lighting and draw calls need profiling before scaling up.
- Touch support is partial; rhythm and Gebeta have on-screen controls, while core movement and several mini-game actions still assume keyboard/gamepad.
- Amharic and Afaan Oromoo are draft translations. New Addis English strings intentionally use English fallback until fluent-speaker review.
- No measured Android target, export matrix, offline-size budget, crash log, CI workflow, pseudo-localization check, or save/load regression check exists yet.
- Regional clothing, architecture, music, language and activities remain placeholders. The Addis prototype avoids sacred rituals and factual artifact cards until sources and local review are available.

## Performance risks

Terrain and materials are procedural; character meshes are generated for each character; visual density varies with quality settings. Addis adds static city geometry and an elevated rail silhouette, but no simulated crowds. Profile startup time, frame time, memory and Android export size before adding pedestrians or larger asset sets. Consider MultiMesh for repeated scenery and simple LOD/culling after measuring bottlenecks.

## Accessibility gaps

Large text scaling and rhythm touch buttons exist, but there is no global touch joystick, one-handed mode, key-remapping UI, captions policy, color-vision setting, reduced-motion option, or pseudo-localization workflow. Verify mobile controls do not cover objectives or photo actions before claiming mobile readiness.

## Staged plan

1. **Foundation (implemented now):** document architecture/gaps; add an Addis chapter to the shared catalog, six district postcard memories, an original rhythm chart, documentation, and a catalog check.
2. **Progression (partly implemented):** persist chapter completion beside Passport stamps, show completion state in chapter selection, and use a replay greeting in Addis. Next add settings persistence, quest checkpoint resume, and an in-world travel hub while keeping current chapters accessible.
3. **Addis expansion:** make the city a true in-world travel hub; add distinct optional district quests, return dialogue, pedestrian ambience, day/evening states, and cited fact cards only after source and local review.
4. **Core feel/UI:** tune acceleration, camera and transitions through playtests; establish a shared theme and motion/input options; use decorative cultural motifs only with design review and strong contrast.
5. **Culture/audio/localization:** commission reviewed voice/music, document licenses, work with local collaborators, maintain translation-key coverage, and prepare Tigrinya/Afar locale structure without machine-translated claims.
6. **Platform/release quality:** implement touch movement, reduced motion, color-vision options, device profiling, quality/LOD decisions, export presets, offline package budget, save/load/localization tests, CI and local crash logs.

**Risks:** broad changes can destabilize shared chapter code, so keep them additive and check all existing routes. Addis names/landmarks are real references, but the scene and people are fictional. The plaza has no Meskel/Demera ritual gameplay. No brands, real people, copied music or unreviewed museum facts are included.
