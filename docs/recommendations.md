# Accepted recommendations and implementation status

This adapts the user-provided store-readiness prompt to the existing Boss the Goat prototype. It is a staged engineering plan, not a claim that the game is already store-ready.

## Implemented in this update

- Architecture, strengths, technical debt, performance and accessibility gaps documented in `docs/audit.md`.
- A sixth, fictional Addis Ababa chapter is registered through the shared regional system.
- Six district stops award persistent Journey Passport memories. An original, nontraditional rhythm challenge closes the chapter.
- Chapter completion is saved beside Passport stamps; completed chapters are marked in the menu, and Addis has a replay greeting.
- Generic unbranded city props include a plaza, market stalls, fictional gallery facade, café kiosk, minibus and light-rail silhouette.
- Cultural boundaries and review questions are in `docs/regions.md`. No sacred rite, branded asset, real person or unverified museum fact is playable.
- A data-level check is in `tests/addis_catalog_test.gd`.

## Recommended next work

1. Add in-world hub travel, settings persistence, and reviewed return dialogue for the remaining chapters while keeping existing chapters accessible.
2. Build distinctive optional quests for each Addis district and reviewed, sourced gallery cards.
3. Add a shared UI theme, touch movement, one-handed mode, remapping, captions, reduced motion and color-vision options.
4. Replace placeholder music/voice only through licensed, collaborator-reviewed production; document each license.
5. Profile desktop and Android targets before choosing LOD, culling, crowd density, compression or package-size targets.
6. Add quest resume/unlock progression, localization coverage, pseudo-localization, save-load regression and CI checks; add crash logging and platform export presets.

English is canonical for new Addis text. Other locales fall back to English and remain drafts until fluent speakers review them. Addis characters, street layout, shops, transit placement and props are fictional approximations awaiting local review.
