# Decisions that need your input (I assumed defaults so you can play now)

1. **Region** - I assumed Amhara highlands / Lake Tana & Abay gorge. Confirm or choose another.
2. **Quest** - I assumed "fresh grass for guests". Is the setting appropriate, or would you prefer a delivery/travel-problem quest?
3. **Guide character** - Hana (young woman, host). Want a different age/gender/personality?
4. **Reviewers & playtesters** - Who can you reach (friends, community, university)? I can draft outreach messages and a feedback form.
5. **Team** - Solo or with an artist/translator? Changes how fast we replace placeholders.
6. **Hardware target** - What PC will you test on? (CPU/GPU/RAM) and a candidate Android phone for later.
7. **Language order** - Amharic first or Afaan Oromo first in Phase 5?
8. **Tone** - Warm and gently funny (current) or more contemplative?


## Answered so far
1. Region: keep Amhara for the first build; other regions listed in docs/regions.md. DONE
3. Guide: changed to a playful, teasing personality. DONE
(Reviewers/playtesters: see docs/outreach_and_feedback.md for what they are and how to find them.)

## New questions
- Should Hana stay playful, or tone it down? (Her lines are all in data/strings_en.json.)
- Which region should come next after Amhara? My suggestion: Oromia (Bale Mountains).
- Do you have access to a relative or friend from a specific part of Amhara who could be the first reviewer?

## Phase 3 questions
1. Do the characters (Hana, Ayat Almaz, Biniam) feel right? Any name or personality you want changed?
2. Is "Abay Buddy as an in-game phone assistant" what you meant by "put you in the game"? (If you meant you, the player, as a character, the appearance picker does that.)
3. Can you get one Ethiopian reviewer to read data/strings_en.json and play once? That single step improves accuracy more than anything I can do.
4. For real realism: can you take or license photos/textures of the Lake Tana / Blue Nile Gorge area (or pick CC0 ones that match)?
5. Do you have a PC spec and a target phone so I can profile performance?


## Step 0 decisions (this session)
1. **Project name: "Boss the Goat".** Applied to `project.godot` (window title), `data/strings_*.json` (`menu.title`, same Latin name in all three languages) and README.
   "Abay: The Living Journey" is retired as the title; "Abay" remains the name of the river and the Amhara-chapter story. Easy to reverse: one string + `project.godot`.
2. `.gitignore` now ignores `.godot/`, export builds, `backup_*/`, `*.zip`, `*.log`. The tracked `backup_phase4_before_phase5/` folder was NOT deleted.
3. Audit and plan written (`docs/audit.md`, `docs/plan.md`). No feature code changed.

## Open questions for you (answers unblock Phase 1+)
- Commit the current working tree as a baseline (43 untracked, 23 modified, 51 deleted tracked files)? And run `git rm -r --cached backup_phase4_before_phase5` to stop tracking it?
- Art: stylized painterly/toon is the plan. Do you want Blender-authored assets (needs a Blender-capable artist) or CC0 packs (Kenney, Quaternius, Poly Haven)?
- Target phone for performance tests (model/RAM)? Without one, Phase 6 numbers are estimates.
- Who are your first Ethiopian reviewers per language/region? The 48 missing am/om keys will be added as drafts, never shipped as final.
