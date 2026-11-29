# Characters Specification (`characters.md`)

> **Status:** Active spec.

## Locked Cast (Demo — 2 Characters, 25 Scenes Total)
1. **The Lost Pair** (10 individual scenes; search/reunion arc)
2. **The Motherly Figure** (10 individual scenes + Final Boss; collaborates with Lost Pair in **5 shared scenes**)
*(Purveyor/Shop and Mean Character deferred or kept as minimal shop/vendor placeholder without full scene arrays.)*

## Locked Mechanics
- **5-State Attitude Stat:** Each character has a numeric status/attitude across **5 overall states** (e.g., `-2` = Bad/Hostile, `-1`, `0`, `1` = Neutral, `2` = Allied/Good).
- **Scene Count & 10+5 Story Array:** Each character tracks a `scene_count` stat and has a **10-scene individual array**, plus **5 collaborative scenes** where multiple characters meet together.
- **Attitude-Driven Scene Skipping:** Certain attitudes cause characters to **skip scenes** in their array because they act differently.
- **Predefined Talk Tradeoffs (Item vs. Info vs. Story):** Talking to a character presents a **drop-list below `$#>` navigable with `Up`/`Down` arrows** (or typed directly); choosing a **story line** can lock out **pickups/items** from that encounter (and vice versa). **Attacking NPCs is disabled for the demo.**
- **NPC-Taught Battle Codes:** Characters speak secret code commands in dialogue that players must **memorize** for advantages in future battles.
- **Persistent Karma:** Characters remember how the player treated them across loops.
- **Visual Style:** 2D pixelated billboard/cutout sprites (*Danganronpa* style + *DOOM* pixelation) inside 3D rooms.

## Open Questions (Single-Theme Grill-Me: Characters & Relations)
1. **5-State Attitude Scale:** Confirm exact labels and numbers for all 5 states (with `1` = Neutral, `-2` = Bad).
2. **10+5 Scene Array Structure:** Outline the 10 scenes for Lost Pair, 10 scenes for Motherly Figure, and 5 collaborative scenes.
3. **Attitude Scene Skipping:** Which attitude thresholds cause a character to skip which scenes?
4. **Talk Tradeoffs & Memorized Codes:** Which dialogue choices trade off `item vs. info vs. story`, and what are the exact secret battle codes spoken by NPCs?
