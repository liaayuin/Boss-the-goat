# Regional cities: prototype catalog

`data/cities.json` is the source for nine planned, fictional city concepts. Each entry defines a palette, architecture and sound direction, a unique signature verb, three short district stops, Passport-memory ids, a draft Learn card, local greeting, harmless Boss event, sensitivities, and questions for reviewers.

`scripts/city_kit.gd` supplies reusable facade, sign, street, and MultiMesh helpers. The generator is a foundation, not a finished city builder: city-specific layouts, distinct activities, authored audio, transport links from an Addis hub, and integration with chapter progression are not complete.

All Learn cards have a review status and source field. `pending` means the claim must not be presented as fact. Local greetings are marked draft. The catalog test validates uniqueness, district counts, required fields, and status vocabulary.

## Review priorities

- Harar: review lane motifs and avoid hyena-feeding as a gimmick.
- Bahir Dar: review bird depictions and safe, nonintrusive lake routes.
- Gondar: no sacred interiors, icons, or ceremonies; source any history cards.
- Jimma: do not present the coffee activity as the full ceremony.
- Axum: no contested Ark story as fact; have specialists review any Ge'ez activity and decide whether the lever puzzle should be redesigned.
- Mekelle: no conflict references in gameplay; work with Tigrayan reviewers.
- Hawassa: review species and keep wildlife photography distant.
- Dire Dawa: review bargaining dialogue for stereotypes and source railway claims.
- Arba Minch: do not depict communities as spectacle; collaborate before adding any community-specific content.

Do not label a city or activity authentic until its relevant reviewers approve the content and sources.
