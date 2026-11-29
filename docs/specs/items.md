# Items Specification (`items.md`)

> **Status:** Active spec. Demo target: **25 Items**.

## Locked Breakdown (25 Demo Items)
- **10 Stat-Up Items:** Increase HP / player stats.
- **5 Active Items:** Triggered via terminal commands/flags (`-i <code>`); help in combat & obstacles.
- **10 Passive Items:** Always active; improve/change gameplay and help in battle too.
  - **Item #1 (Locked): `clickbait`** (Passive) — Nullifies the player's **first mistake in a room** (refreshes every room, max 1/room).

## Locked Code & Pricing Rules (`CHK-DOC-03`)
- **Inventory (`inventar`) Display:** Shows only the short ASCII **item code**; full name and description are checked in the terminal.
- **Quality Scales Code Length ("Price"):**
  - **Regular items:** **3–4** ASCII characters.
  - **Powerful items:** **5–6** ASCII characters.

## Open Questions (Single-Theme Grill-Me: Items & Synergies)
1. **10 Stat-Up Items:** What are the exact 10 stat-up items, their `3–4` / `5–6` char codes, and stat deltas (including any tradeoffs like `+ATK / -HP`)?
2. **5 Active Items:** What are the 5 active items (`-i <code>`), their char prices, and cooldowns (1/room vs. N turns)?
3. **9 Remaining Passive Items:** Besides `clickbait`, what are the other 9 passives (including battle passives and command shorteners)?
4. **Item-to-Item & Pipe Synergies:** Which specific item pairs multiply vs. sum when piped (`|`), and which items drop which one-time pickups?
