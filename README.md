<p align="center">
  <img src="./assets/brand/boss-goat-banner.svg" alt="Boss the Goat overlooking the Ethiopian highlands" width="100%">
</p>

<h1 align="center">Abay: The Living Journey</h1>

<p align="center"><strong>A stylized Ethiopian-inspired adventure about memorable places, small discoveries, and one goat with very large opinions.</strong></p>

<p align="center"><strong>🚧 Ongoing project · In active development · Not finished</strong></p>

Explore fictional chapters inspired by Ethiopian landscapes and city life. One minute you’re following a scenic trail; the next you’re trying to herd a goat whose navigation system is apparently powered by snacks.

> Messi is the GOAT on the pitch. Boss is the GOAT when the objective says “stay on the path.” Neither is easy to handle.

## Your next ten minutes

Meet the locals, pick up the trail, and see where the day takes you. Help with a village errand, attempt to negotiate with Boss, kick a football, try a quick rhythm or Gebeta challenge, then snap a postcard for your Journey Passport. Ask Abay Buddy for a hint when you’re stuck; ask twice if you want to hear the goat’s version of events.

**Explore · interact · play · take a photo · collect a memory · repeat**

The goal is a warm, funny adventure with satisfying little activities and places worth stopping to look at. It’s a prototype today, and still growing into that bigger journey.

## Playable chapters

- **Addis Ababa** —> six postcard stops and an original rhythm challenge in a fictional city route.
- **Amhara Highlands** —> Wanza Hill, Boss the goat, the Abay gorge, football, Gebeta, and rhythm activities.
- **Afar** —> a fictional salt-land route and photo expedition.
- **Harari** —> a walled-city-inspired route, market errands, and Gebeta.
- **Tigray** —> a fictional highland route and rhythm activity.
- **Oromia** —> a Bale-inspired route, wildlife spotting, and a short Buna interaction.

## Regional cities roadmap

The city catalog and shared procedural city kit are early development foundations. Harar, Bahir Dar, Gondar, Jimma, Axum, Mekelle, Hawassa, Dire Dawa, and Arba Minch are planned as compact routes with distinct activities. They are **not playable chapters yet**: their entries currently describe the design and review needs, but they are not connected to the chapter selector or travel map, and their signature gameplay, city-specific environments, and progression rewards still need implementation. Each also needs local review and performance testing.

This is an ongoing project. Features, chapters, art, audio, localization, and documentation are actively being built and may change. The current playable chapters are prototypes; this repository is not a finished game or release build.

## Getting started

### Requirements

- [Godot Engine](https://godotengine.org/download/) 4.7 or newer
- Windows, macOS, or Linux capable of running Godot

### Run from the editor

1. Clone or download this repository.
2. Open Godot Project Manager and select **Import**.
3. Choose this folder's `project.godot` file.
4. Wait for the project scan to finish, then press **F5**.
5. Choose a language and chapter, then select **Begin the journey**.

## Controls

| Action | Keyboard and mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Run | Shift | X |
| Interact / continue | E / click dialogue | A |
| Scare monkeys | Space | Right stick click |
| Kick football | V / left click | Left stick click |
| Take a photo | F | Right shoulder |
| Open Journey Passport | J | — |
| Ask Abay Buddy for a hint | H | Left shoulder |
| Wave / dance | Q / R | Y / B |
| Pause and settings | Esc | Start |
| Rhythm challenge | Arrow keys or A/W/D; on-screen buttons | D-pad |
| Gebeta | Click or tap a pit | — |

## Built with

- **Engine:** Godot 4.7+
- **Gameplay:** GDScript, procedural terrain and character geometry
- **Save data:** local Journey Passport and chapter completion
- **Audio:** in-project sound and placeholder voice assets

## Project structure

```text
assets/       Fonts, branding, and game assets
audio/        Sound effects, music, and voice assets
data/         Chapter, city, and localization data
docs/         Design, cultural review, licensing, and roadmap
scenes/       Godot scenes
scripts/      Gameplay systems and procedural generators
shaders/      Visual shaders
tests/        Gameplay and catalog checks
```

## Cultural approach

Settings and characters are fictional and inspired by real regions; they are not documentary representations. Gebeta is a simplified Kalah-style practice variant, and rules vary between communities and families. The Buna activity is a short coffee-preparation-inspired interaction, not a simulation of the full ceremony. Addis uses fictional layouts and unbranded props.

New cultural claims remain drafts until sourced and reviewed by fluent speakers and relevant local collaborators. Sacred sites and rites are not gameplay. See [`docs/regions.md`](docs/regions.md), [`docs/localization.md`](docs/localization.md), and [`docs/asset_license_register.md`](docs/asset_license_register.md).

## Current status

This is a single-player prototype, not a finished commercial release. It is stylized rather than photorealistic. Some scenery, translations, music, and voice assets are placeholders. Mobile controls, platform exports, performance targets, and release testing remain in development.

## Contributing

Bug reports, gameplay feedback, and respectful cultural corrections are welcome. Include your Godot version, operating system, steps to reproduce, and relevant screenshots or logs. For cultural feedback, include the region or community context where possible.

## Boss's production notes

Boss has requested a bigger portrait, three extra hills, and unrestricted snack access. The request is under review by a committee consisting of one fence.

Enjoy the journey. Keep an eye on your grass.
