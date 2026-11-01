# Abay: The Living Journey — Prototype 0.4

Welcome to Abay, where a calm walk turns into an urgent grass-delivery mission, Boss the goat has his own agenda, and the football occasionally believes it is the main character.

Made with big dreams, placeholder geometry, and the kind of project folder called “abay game test” because apparently “future international sensation” was too long.

## What is this?

A single-player adventure through Wanza Hill, a fictional highland village inspired by the Amhara region. Meet Hana, help prepare for guests, follow a scenic route, herd a runaway goat, kick a football, dance, take photos, and try not to let Boss become the project manager.

The Journey Passport tracks discoveries and optional challenges. Stamps save locally between sessions. Photos save as PNGs with small JSON postcard records. No account, cloud upload, or goat email address is required.

The game is a stylized prototype using placeholder geometry. Wanza Hill and its characters are fictional; this is not a documentary or a stand-in for all of Ethiopia. Cultural details need review by Ethiopian players and regional collaborators. The jokes are about the fictional characters and game chaos, not about real people or traditions.

## How to launch your adventure

1. Install Godot 4.3 or newer. Godot 4.7.2, shown in the editor screenshot, is new enough.
2. Open Godot Project Manager and choose Import.
3. Select this folder’s project.godot file.
4. Wait while Godot imports the audio. The computer is not frozen; it is just meeting every sound effect at once.
5. Press F5 or click Run Project.
6. Choose your character look, leave the region set to Amhara, and click Begin the journey. Other regions are marked planned because they need their own research before they become playable.

If the game opens but nothing happens, check whether Boss has stolen the keyboard. (He has not. Check the Output panel.)

## Controls

| Action | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look | WASD / mouse | Left / right stick |
| Run | Shift | X |
| Interact / continue | E or click dialogue | A |
| Shout to scare monkeys | Space | Right stick click |
| Kick the football | V or left click | Left stick click |
| Take a photo | F | Right shoulder |
| Open the Journey Passport | J | — |
| Ask Abay Buddy for a hint or joke | H | Left shoulder |
| Wave / dance | Q / R | Y / B |
| Pause, volume, text size | Esc | Start |

## Suggested first expedition

1. Find Hana. She has a plan, a deadline, and a suspicious amount of confidence in your grass-carrying ability.
2. Gather three bundles of grass and bring them back. The goats are not certified couriers.
3. Follow the path and enjoy the scenery. Hana may comment on your walking speed.
4. Help Biniam herd Boss into the pen. Approach from the wrong side and Boss will demonstrate his advanced “away from the goal” technique.
5. Reach the gorge viewpoint and press F for a photo. Press J any time to inspect your Passport.
6. If you still have energy, try Evening Defense. The monkeys have formed a committee.

## The Journey Passport

Press J in the game to open your Passport. Earn optional stamps for meeting Hana, finding landmarks, helping Boss, scoring a goal, dancing, and saving a photo.

The Passport pauses the game while you read it. Progress is stored on this device in Godot’s user data. Each photo also gets a companion JSON postcard record with the region, current moment, capture time, and stamps collected.

## Abay Buddy

Abay Buddy is the game’s original scripted helper. Press H for hints or jokes. It works offline; there is no actual AI hiding in your phone. It is text in a box with excellent confidence and questionable goat advice.

## What is in the prototype?

- A longer fictional route with a stream crossing, scenic stops, and village spaces.
- A customizable placeholder player character.
- Golden-hour lighting, wind, foliage, ambience, and sound effects.
- A grass quest, runaway goat quest, football, emotes, photos, and gentle monkey slapstick.
- An optional five-wave Evening Defense arcade mode.
- A locally saved Passport and photo postcards.

## Repo-name comedy department

The folder is currently named abay game test. The goat reviewed these alternatives and rejected all of them:

- **Abay Game Test:** The goat passed QA. The rest of us are still in beta.
- **Abay Game Test:** One hill, three grass bundles, and 47 ways to lose track of Boss.
- **abay-game-test:** Because “we are definitely shipping this” would not fit in a folder name.
- **Abay: The Goat Has the Roadmap:** The game is technically about the journey. Boss disagrees.
- **Abay 4.7: It Works on My Machine:** The official anthem of every prototype.

## Known limits (the serious bit)

This is a single-player prototype; multiplayer is not implemented. Amharic and Afaan Oromo are not available yet. The music and voice sounds are placeholders. Clothing, architecture, customs, and dialogue still need cultural review. The world needs more original art, animation, performance work, localization, and player feedback before it is ready for a broad release.

Automated test scripts are in the tests folder. The Phase 4 source README reports passing tests on its source machine; this integrated build has not been run through those tests here.

## Backups

- backup_phase2_integrated contains the earlier Phase 2 build.
- backup_phase1_integrated and backup_initial_prototype contain earlier snapshots.

Now go meet Hana. Please do not promise Boss that you can keep him out of trouble.
