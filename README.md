# Abay: The Living Journey

**A stylized Ethiopian-inspired adventure about memorable places, small discoveries, and one goat with very large opinions.**

Explore six playable chapters, meet fictional characters, take photos, try short cultural-game-inspired activities, and collect memories for your Journey Passport. Somewhere along the route, Boss the goat is probably ignoring a clearly marked boundary.

> The scenery is yours to explore. The goat considers the whole map his.

## About the game

*Abay: The Living Journey* is a single-player 3D prototype built with Godot. Its fictional chapters draw inspiration from Ethiopian landscapes and city life. The project is being developed as a respectful, playful adventure, with regional details treated as work in progress and cultural review welcomed.

### What you can play

- **Addis Ababa** — a fictional city route with six postcard stops and an original rhythm challenge.
- **Amhara** — a highland journey with Boss the goat, a gorge viewpoint, football, Gebeta, and rhythm activities.
- **Afar** — a fictional salt-land route and photo expedition.
- **Harari** — a fictional walled-city-inspired route, market errands, and Gebeta.
- **Tigray** — a fictional highland route and rhythm activity.
- **Oromia** — a Bale-inspired route with wildlife spotting and a short Buna interaction.

The Journey Passport keeps collected stamps and completed chapters on the local device. Abay Buddy offers offline hints, occasionally with the confidence of someone who has never read a map.

## Getting started

### Requirements

- [Godot Engine](https://godotengine.org/download/) 4.7 or newer
- Windows, macOS, or Linux capable of running Godot

### Run from the editor

1. Clone or download this repository.
2. Open **Godot Project Manager** and select **Import**.
3. Choose the repository’s `project.godot` file.
4. Wait for the project scan to finish, then press **F6** to run the main menu or **F5** to run the project.
5. Choose a language and chapter, then select **Begin the journey**.

## Controls

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Run | Shift | X |
| Interact / continue dialogue | E / click dialogue | A |
| Scare monkeys | Space | Right stick click |
| Kick the football | V / left click | Left stick click |
| Take a photo | F | Right shoulder |
| Open Journey Passport | J | — |
| Ask Abay Buddy for a hint | H | Left shoulder |
| Wave / dance | Q / R | Y / B |
| Pause and settings | Esc | Start |
| Rhythm challenge | Arrow keys or A/W/D; on-screen buttons | D-pad |
| Gebeta | Click or tap a pit | — |

## Project structure

```text
assets/       Fonts and other game assets
audio/        Sound effects, music, and voice assets
data/         Chapter and localization data
docs/         Design notes, cultural review, licensing, and roadmap
scenes/       Godot scenes
scripts/      Gameplay systems and procedural character models
shaders/      Visual shaders
tests/        Gameplay and catalog checks
```

## Cultural and creative notes

The chapters are fictional settings inspired by real regions; characters and specific routes are not documentary representations. Gebeta is presented as a simplified Kalah-style practice variant, since rules vary between communities and families. The Buna activity is a short coffee-preparation-inspired interaction, not a simulation of the full ceremony. Addis landmarks and transit are represented with fictional layouts and unbranded props.

Amharic and Afaan Oromoo translations are drafts. Music, voice, activities, clothing, architecture, and regional details need continued review with fluent speakers and Ethiopian collaborators. See [`docs/regions.md`](docs/regions.md), [`docs/localization.md`](docs/localization.md), and [`docs/asset_license_register.md`](docs/asset_license_register.md) for current notes.

## Current status

This is a prototype, not a finished commercial release. It is stylized rather than photorealistic. Some scenery uses procedural shapes, some audio and translations are placeholders, and there is no in-world travel hub yet. Mobile controls, platform exports, performance targets, and release testing remain in development.

## Contributing

Bug reports, gameplay feedback, and respectful cultural corrections are welcome. Please include your Godot version, operating system, steps to reproduce a bug, and any relevant screenshots or logs. For cultural feedback, note the region or community context where possible.

## The goat's official statement

Boss has reviewed this README and requests a larger portrait, three more hills, and unrestricted access to the snack inventory. The development team has referred the request to a committee consisting of one fence.

Enjoy the journey. Keep an eye on your grass.
