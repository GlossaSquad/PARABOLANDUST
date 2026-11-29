# Enemies & Bosses Specification (`enemies.md`)

> **Status:** Active spec. Demo target: **4 Regular Enemies + 2 Floor Bosses + Final Boss + Secret BSOD Boss**.

## Locked Rules
- **Non-Numerical Tactical Difficulty (`GLOS-106`, `CHK-DOC-04`):** Enemies counter specific player techniques via terminal/syntax rules rather than pure HP bloat.
- **Combo System Removed for Demo:** No Rank/Combo scaling; encounters are balanced directly around player stats, items, and tactical counters.
- **Secret Save-Scum Boss:** Interrupting a choice save triggers a **secret battle against a Windows 95 Blue Screen (BSOD)**.

## Proposed Demo Enemy Pool (4 Regular + Bosses)
1. **Enemy 1 (`Fluffy Rabbit`):** Bait-and-punish; counters single unpiped attacks.
2. **Enemy 2 (`Static Hound`):** Pipe Armor; takes reduced/zero damage from 1-stage commands, vulnerable to `2+` piped stages.
3. **Enemy 3 (`Syntax Leech`):** Buffer Shrink; reduces 30-char limit until `defend` or item clears it.
4. **Enemy 4 (`Verb Mimic / Flag Jammer`):** Blocks repeating last turn's verb or counters `-i` item flags on warded turns.
5. **Floor 1 Boss, Floor 2 Boss, Motherly Figure (Final Boss), & Win95 BSOD (Secret Boss).**

## Open Questions (Single-Theme Grill-Me: Enemies & Bosses)
1. **4 Regular Enemies:** Final names, HP, ATK, money drops, and exact non-numerical terminal counter rules for each of the 4 demo enemies.
2. **2 Floor Bosses:** Names, stats, and unique terminal mechanics for Floor 1 Boss and Floor 2 Boss.
3. **Motherly Figure (Final Boss):** HP, ATK, and how Lost Pair dialogue/attitude affects her fight.
4. **Combat Pacing:** Target turns-to-kill for regular enemies (e.g., 2–3 turns) vs. bosses (4–6 turns).
