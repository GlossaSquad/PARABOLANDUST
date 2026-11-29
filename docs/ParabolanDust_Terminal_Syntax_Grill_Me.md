# Parabolan Dust — Terminal Syntax & `commands.md` Grill-Me (Draft)

> **Status:** Created as a dedicated syntax workspace. **Not yet grilled** — fill in when ready to lock exact EBNF grammar, pipe math, and command flags.

## 1. Already Locked by Owner
- **End-Turn Keyword:** `;` by default (player-configurable). Player may send multiple free/dialogue/inspection commands before `;` triggers the enemy phase.
- **Bad Command Rule:** Invalid/incomplete command wastes the turn's action (unless nullified by **`clickbait`** passive item, 1/room).
- **Item Code Pricing:** Inventory (`inventar`) shows short ASCII item codes; quality scales character cost (**Regular = 3–4 chars**, **Powerful = 5–6 chars**). Terminal inspect reveals full name/description.
- **Pipe (`|`) Synergy:** Piped commands combine via explicit **multiply / sum rules** (exact table to be locked below).
- **Status Command (`st`):**
  - `st`: Logs damage dealt to enemy and damage taken by player after each attack.
  - `st -e`: Displays remaining enemy stats.
  - `st -i`: Displays player's current stats.
- **NPC-Taught Battle Codes:** NPCs can speak secret commands/codes in dialogue that players memorize and use in later battles.

## 2. Open Syntax Questions (To Grill Later)
1. **Free vs. Turn-Consuming Commands:** Is `st` / `st -e` / `st -i` completely free (0 action cost, exempt from 30-char limit), or does `st` auto-print after every attack?
2. **Exact EBNF Grammar:** `<verb> [target] [-flag arg]` — how are target IDs (`r`, `j`) and item codes (`-i <code >`) ordered and parsed?
3. **Pipe Multiply / Sum Matrix:** Which command/item pairs **sum** (`A + B`) vs. **multiply** (`A * B`), and what is the max pipe length?
4. **Configurable End-Turn Keyword:** Which command changes `;` (e.g., `set end <kw>`) and what characters are reserved/forbidden?
5. **Inventar & Inspect Syntax:** Exact command to list item codes (`inv` / `inventar`) and inspect full descriptions (`cat <code>` / `inspect <code>`).
