# Performance plan

## City prototype budget

The target is 60 fps with a 30 fps floor on a mid-range Android device. These are goals, not measured results. No Android device benchmark has been recorded yet.

| Metric | Target | Measured |
|---|---:|---|
| Frame rate | 60 fps target, 30 fps floor | Not measured |
| City mesh/material counts | Record per route | Not measured |
| Memory and package size | Establish on export | Not measured |
| Startup and scene transition | Establish on device | Not measured |

## Current implementation notes

- `scripts/city_kit.gd` builds small modular facades with a limited material palette and provides a MultiMesh helper for repeated actors.
- Keep each route to three districts initially. Reuse geometry and materials; avoid spawning crowds until device profiling exists.
- LOD, occlusion, and quality presets must follow measurements on target hardware. They are not claimed as implemented.

## Benchmark procedure

Record device model, OS, Godot version, renderer, quality setting, route, warm-up time, average and 1% low frame rate, peak memory, and exported package size. Repeat with the city at its busiest view and save the results here.
