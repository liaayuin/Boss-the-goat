# Plan - Boss the Goat

Order of work: Step 0 (done) -> Phase 1 art -> Phase 2 Addis hub -> Phase 3 game feel -> Phase 4 audio -> Phase 5 localization +
accessibility -> Phase 6 performance/release -> Phase 7 regional cities -> Phase 8 store readiness.
One commit per phase (or per city). Every phase keeps all tests passing and adds new ones.

| Phase | Deliverable | Acceptance criteria | Main risks |
|---|---|---|---|
| 1 Art direction | `docs/art_bible.md`; toon/painterly shader; per-region grade + particles; CC0/original hero props; MultiMesh + visibility ranges; skeleton + AnimationTree for people and Boss | Screenshot of every chapter looks like one game; no gameplay-critical prop is a plain box; asset register complete | Skeletal animation needs authored rigs (Blender); CC0 licenses must be verified per file; GL Compatibility limits (no SSAO) |
| 2 Addis hub | Hub layout (loop/branches), travel map unlocking chapters, minimap/compass; 6 districts with distinct verbs; moving minibuses + light rail + MultiMesh crowds + vendors; Boss chaos; menu reduced to Continue / New journey | `addis_quest_test.gd` passes; each district has a unique playable activity; map unlocks chapters; returning updates dialogue and Passport | Moving vehicles and crowds on mobile; scope creep; religious/festival sensitivities (Meskel Square is non-ritual only) |
| 3 Game feel | Progression + autosave + quest resume; juice (coyote time, buffering, camera easing, transitions, haptics, stamp effects); photo mode with scoring + Passport stickers; one shared Theme; skippable 2-minute tutorial; replay challenges | Save/load + resume tests; tutorial completes in under 2 min; Theme replaces overrides | Save-format changes; touch/haptics need device testing |
| 4 Audio | Adaptive music layers, ambient beds, ducking, mode/instrument hooks, `docs/audio_brief.md`; mark all audio PLACEHOLDER | Layers switch by region/state; brief ready to send to musicians/voice actors; eSpeak only as labeled dev fallback | Real recordings depend on people, not code |
| 5 Localization + accessibility | Add 48 keys (draft); coverage test; pseudo-loc; Fidel line-breaking; on-screen joystick/buttons, one-handed mode, remapping UI, subtitles for all audio, colorblind + reduced-motion, text size; persist ALL settings | Coverage test fails on any missing key in any shipped language; settings survive restart | Draft translations still need fluent review; touch UI vs photo/objective HUD overlap |
| 6 Performance + release | Quality presets and budget, `docs/performance.md`, export presets (Android/Windows/macOS/Linux/Web), GitHub Actions CI, crash log, expanded tests | 60 fps mid-range Android, 30 fps floor, measured and recorded; CI runs tests + headless export; fully offline | Need real devices; procedural load times; APK size |
| 7 Regional cities | `data/cities.json` + `city_kit.gd`; 9 cities one per commit (Harar, Bahir Dar, Gondar, Jimma, Axum, Mekelle, Hawassa, Dire Dawa, Arba Minch) | Each city has its own verb, palette, sound, Boss mishap, modern layer, greeting (draft); data/unlock/localization tests pass; per-city performance recorded | Cultural sensitivities (see master prompt); reviewers per city; content volume |
| 8 Store readiness | Credits, privacy policy, content review, store assets, feedback loop, `docs/release_checklist.md` | Checklist complete; every placeholder and every unreviewed item listed | Needs real reviewers, musicians, actors, legal review |

## Immediate next steps (recommended order)
1. You review `docs/audit.md`, `docs/decisions_for_you.md`, and answer the open questions.
2. Baseline commit of the current working tree (after your OK).
3. Phase 1 (art) in two cuts: shared shader + grade first (cheap, big visual change), then authored props.
4. Phase 5's localization coverage test early (it is small and prevents regressions) while Phase 1 runs.

## Standing rules (from the master prompt)
No stereotypes; modern and traditional Ethiopia; fictional named characters only; sacred rites never a mechanic; every asset in
`docs/asset_license_register.md`; every cultural claim gets a `review_status`.
