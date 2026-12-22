# Audit (Step 0) - Boss the Goat

Engine: Godot 4.7, GL Compatibility. Audited with Godot 4.7-stable headless. Date of audit: this session.

## 1. Architecture (what exists)
- **Autoloads:** `game.gd` (state, strings, input, fonts, passport), `sfx.gd` (music/ambience/voice/blips).
- **Worlds:** `world.gd` (Amhara, deep chapter) and `region_world.gd` (Afar, Harari, Tigray, Oromia, Addis Ababa) driven by
  `region_data.gd`. Terrain: `terrain.gd` (Amhara) and `terrain2.gd` (others, hazards carved into the height field).
- **Content builders:** `props.gd`, `character.gd` + `body_mesh.gd` (sculpted head, lofted body, procedural), `animal.gd`, `monkey.gd`,
  `raid.gd`, `fx.gd`, `env_util.gd` (sky/water/grade shaders, decks/bridges), HUD in `hud.gd`.
- **Mini-games:** Gebeta, rhythm (eskista/kebero), Buna, errands, photo safari, monkey defense.
- **Data:** `data/strings_{en,am,om}.json`, `data/regions.json`. Tests: 12 headless scripts in `tests/`.

## 2. Verification of the "known weaknesses" in the master prompt
| # | Claim | Result |
|---|---|---|
| 1 | Props are plain boxes/cylinders, textures procedural, animation by sin() | **Confirmed** for props, materials and animation. (Character *meshes* are sculpted, not boxes, but motion is still `sin()` waves; no AnimationTree/AnimationPlayer anywhere.) `assets/textures` has only a README. |
| 2 | Addis has no moving traffic/pedestrians/vendors, districts are mostly pickups, straight corridor, chapter select in menu | **Confirmed.** Addis path is an 11-point polyline from z=+42 to z=-188 (about 220 units), 6 districts each with a stamp/postcard; no minibuses, trains, pedestrians or vendors; chapter picker is in `main_menu.gd`. |
| 3 | No touch movement | **Confirmed.** No `InputEventScreen*` in any script; mouse is captured. |
| 4 | Audio synthesized, one music loop, 582 voice files robotic | **Confirmed.** 291 voice `.ogg` (97 per language; 582 counts the `.import` files too), all eSpeak NG. Region music loops exist per region but are synthesized; Addis shares one loop. |
| 5 | Localization: en 339 keys, am/om 291 (48 missing incl. all 28 Addis keys) | **Confirmed exactly** (en 339, am 291, om 291, Addis keys 28 in en, 0 in am/om). No pseudo-localization test. |
| 6 | Settings not saved, no resume, no export presets, no CI, no crash log, no shared Theme | **Confirmed.** Only the Passport persists (user:// config). No `export_presets.cfg`, no `.github`, no crash log, UI uses per-widget style overrides. |
| 7 | Naming inconsistent; zip contains .git/.godot/backup | **Confirmed**, now fixed (see decisions). Repo state: many uncommitted changes (43 untracked, 23 modified, 51 deleted tracked files) and a tracked `backup_phase4_before_phase5/` (51 files). |

## 3. Tests (Godot 4.7 headless, this session)
All pass: smoke, route_walk, goat, monkey, guard (win), gebeta, addis_catalog, and region tests for afar, harari, tigray, oromia,
addis_ababa (`region_test.gd -- addis_ababa`; the id is `addis_ababa`, not `addis`).
Not covered: save/load, localization coverage, Passport, touch, settings, every Addis district quest, performance.

## 4. Tech debt
- `world.gd` (Amhara) and `region_world.gd` duplicate dialogue, hazard, photo, HUD wiring. A shared base class is needed before adding more cities.
- `region_data.gd` is a GDScript dictionary: not data-driven for non-programmers (planned: `data/cities.json`).
- Per-widget `StyleBoxFlat` overrides everywhere; no Theme resource.
- Game state is a loose set of autoload vars: no save schema/version.
- Large procedural builders run at scene load (terrain mesh, hair spheres, character meshes), no caching/instancing: long load times on phones.
- `backup_*` folders tracked in git; no `.gitattributes`; Windows line endings (CRLF) mixed with LF in JSON/GDScript.

## 5. Performance risks (mid-range Android, 60 fps target)
- Characters: one MeshInstance per hair clump (up to ~170) and per face feature; ~300+ nodes per character. Needs merging/MultiMesh or baked meshes.
- Trees as many leaf-card quads with alpha-scissor and wind shader; shadows on everything; terrain 40-60k vertices rebuilt per load.
- GPU particles + full-screen grade shader (canvas screen texture) + glow: costly on tile-based GPUs.
- No LOD, no occlusion, `visibility_range` only on grass.
- Nothing measured yet on a device (see Phase 6).

## 6. Art gaps
- Props are primitives; no authored/CC0 meshes; no texture assets (procedural noise only).
- One generic character base: no skeleton, so no real animation blending, no clothing variation by mesh.
- No consistent art direction doc, no toon/painterly shading; per-region palettes exist only as sky/terrain constants.
- Addis has no vehicles, crowds, signage lettering or architecture variety.

## 7. Audio gaps
- All music/ambience/SFX synthesized (placeholders). No adaptive layers, ducking is a single toggle.
- Voices are eSpeak and not acceptable as final, especially Amharic and Afaan Oromoo. No commissioning brief.

## 8. Localization gaps
- 48 keys missing in am and om (all Addis). No coverage test; no pseudo-loc; Afaan Oromoo and Amharic text are AI drafts.
- Tigrinya/Afar/Sidama/Gamo/Harari not prepared. No Ethiopian calendar/Ge'ez numeral option.

## 9. Accessibility gaps
- No on-screen controls, no remapping UI, no one-handed mode, no colorblind palettes, no reduced-motion option, no subtitle toggle for ambient audio (dialogue subtitles exist), text size only normal/large.

## 10. Release gaps
- No export presets, CI, crash/error logs, settings persistence, quest resume, credits screen, privacy policy, size budget, store assets.
- Cultural review: every chapter is unreviewed; `region_data` carries no `review_status` fields yet.
