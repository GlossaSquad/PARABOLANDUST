# Parabolan Dust — Complete Grill-Me Design, Council & Market-Fitness Session (v2)

> **Purpose:** Lock every open design, mathematical, narrative, technical, and market-fitness decision before writing the Godot 4.7 codebase.
> **What's New in v2:** Enriched with the **5-Advisor LLM Council Audit**, the **12 Invariant Checks (`CHK-DOC-01..06`, `CHK-CODE-01..06`)**, and the **2026 Market Fitness Scorecard (5.8/10 → 8.5/10 potential)**.
> **How to use:** Write your answer after each **`Answer:`** prompt (or just type the option letter `A`, `B`, or `C`, or `"All recommended"` per section). Every question includes a **`[Council & Market Note]`** showing why the decision matters for player retention, balance, and shipping speed.

---

## 0. Baseline Already Settled (S1–S10) + Market Scorecard Summary

### Settled Owner Rules (Do Not Re-Answer Unless Overriding)
- **Turn structure (D01, S8–S10):** 1 composed action per turn. Pressing `Enter` executes it immediately and prints log results. Enemies wait until you explicitly finish the turn (`end turn`).
- **Command budget (D02, S9–S10):** Initial limit is **30 non-space characters** across the entire expression (commands, flags, target/item names; spaces excluded). Live counter shows non-space character count. Over-limit input stays editable, turns the counter red, shows excess character count, and blocks `Enter`.
- **Invalid/incomplete input (D01, S10):** Submitting a malformed or incomplete command consumes the turn's 1 action, reduces combo/rank, and prints an immediate error explanation. Enemies still wait for `end turn`.
- **Free commands (D03, S6, S9):** `catalog`, `end turn`, `Esc`, and options/menus are free (do not cost the turn action and are exempt from the character budget).
- **Combo / Rank duration & scoring (D04, S6–S8):** Rank persists across the entire run (does not reset per room). Predefined per-turn damage benchmark in `Room.current_status`: best possible damage increases combo, worst reduces combo, intermediate preserves combo. Deliberate healing, defense, and dialogue preserve combo unless an encounter explicitly scores them.
- **Enemy intent (D11, S10):** Logs reveal enemy intent before you choose an action.
- **Core architecture (D10, S7–S8):** `Room` is a simple orchestrator holding 3 parts: `Terminal` (persists across rooms; owns player stats, inventory, and run state), `Event` (item/treasure, basic event, battle/enemy, character interaction, shop, secret, or boss), and `Current status` (allowed actions and damage thresholds).
- **Demo story & bosses (D09, S7–S8):** Demo closes a small storyline about the **Lost Pair**, unlocked across repeated runs via **story milestones**. Includes **3 bosses**: 2 level bosses + the **Motherly Figure** final boss.

### Market Fitness Scorecard Snapshot ([Full Scorecard in Council Analysis](ParabolanDust_Council_Analysis_and_Checks.md#L153))
- **Current Spec Rating:** **5.8 / 10** (Held back by 30-char overflow on multi-word items, 8-keystroke `end turn` friction, typo turn-loss rage-quits, Ukrainian character-count nerf, and 2D/3D/Backend scope paralysis).
- **Post-Council Potential:** **8.5 / 10** (Blue-ocean "Unix Shell *Devil May Cry* meets *Inscryption* / *Undertale*" hook with high streamer clip potential).

### Locked Group 1 Decisions (Owner 2026-11-28)
- **Item Codes & Quality Cost:** Inventory shows each item's short ASCII code; terminal inspect/catalog shows full name & description. Item quality scales code length ("price"): Regular = **3–4 chars**, Powerful = **5–6 chars**.
- **Pipe (`|`) Multiplication/Summation Rules:** Piped commands synergize via explicit multiply/sum rules (to be detailed in dedicated `commands.md` and an Items Grill-Me).
- **Turn-End Keyword (`;` default):** A bad command wastes the turn's action, while the player can still send non-combat/inspection messages until they submit the end-turn keyword (**`;` by default, or player-configurable**), which triggers the enemy phase.
- **First Locked Passive Item — `clickbait`:** Nullifies the player's **first mistake in a room** (resets each room, 1/room).
- **Memorization & NPC Code Clues:** Players are expected to memorize commands/secrets—including **code commands spoken by NPCs** that unlock advantages or synergies in future battles/encounters.

### Locked Group 2 Decisions (Owner 2026-11-28)
- **Combo / Rank System Removed from Demo:** Deferred post-demo to keep the 20-day vertical slice focused on rooms, items, and tactical encounters.
- **4 Demo Enemies with Non-Numerical Counters:** Uses the 4 terminal counter-rules (*Flag Jammer*, *Buffer Shrink*, *Pipe Armor*, *Verb Lock*) with interesting stat/rule values.
- **`st` Status Command Locked:** `st` logs damage dealt to enemy / taken by player after each attack; `st -e` shows remaining enemy stats; `st -i` shows player's current stats.
- **Dedicated Terminal Syntax Doc Created:** [ParabolanDust_Terminal_Syntax_Grill_Me.md](ParabolanDust_Terminal_Syntax_Grill_Me.md) (awaiting dedicated syntax session).

### Locked Group 3 Decisions (Owner 2026-11-28)
- **Demo Item Roster (25 Items):** **10 Stat-Up Items** (HP/stats) + **15 Gameplay-Changing Items** (**5 Active** + **10 Passive**, passives also help in battle).
- **One-Time Pickups:** Pickups drop from items/rooms for single-use actions (heal, open door/chest, etc.).
- **2-Floor × 6-Room Flow:** Each floor follows `Spawn → Action Room 1 (fight/dialog/chest) → Action Room 2 → Shop → Action Room 3 → Boss`.
- **Door & Locked Room Spawning:** Player always has **1–2 opened rooms** available (soft-lock safe), plus a **50/50% chance** to spawn an extra **locked room** (e.g., dried/cracked wall, key room).

### Locked Group 4 Decisions (Owner 2026-11-28)
- **Rooms & Luck-Circle Loop:** Locked rooms skew toward **positive/non-enemy rewards**. Progression is one-way with no softlocks, plus a rare **luck-based circle path** allowing indefinite re-loot/wandering until taking a "no rounding back" exit. Shop sells items, pickups, and info for enemy-dropped money. Dedicated doc: [ParabolanDust_Rooms_Grill_Me.md](ParabolanDust_Rooms_Grill_Me.md).
- **Character Meetup Array & Co-Op Scenes:** Lost Pair and Motherly Figure are full characters with per-character scene arrays (`id = current_meetup` completion counter). When multiple characters share the same meetup parameter, they can **co-appear in a combined room scene**.
- **Save-Scum BSOD Secret Battle:** Triggering save-scum detection launches a **secret battle against a Windows 95 Blue Screen (BSOD)**, matching the **Win95 Retro Desktop UI aesthetic** (`kits/`).
- **Visual Direction (3D + DOOM/Danganronpa 2D Sprites):** **3D environment** for all rooms/world, with **2D pixelated billboard/cutout characters** (*Danganronpa* style + *DOOM* pixelation). Owner will provide visual reference examples.

---

## Section 1. Terminal Grammar, the 30-Character Math Proof & Piping (D01, D03, D12; GLOS-91, 97, 98)

### Q1.1 — Canonical Command Syntax Style
Legacy docs show natural-language phrases (`Use #Item 1#`, `Examine room`, `Talk to Purveyor`), while newer notes use Linux CLI syntax (`attack j -i flying feather | heal -i rot apple | upsec -c emily`).
- **[Council & Market Note]:** Supporting two different grammars doubles parser bugs and confuses the 30-character counter.
- **Options:**
  - **A (Recommended):** **Strict lowercase CLI syntax only** (`<verb> [target] [-flag value]`, chained with `|`). Drop legacy `Use #Item#` / `Talk to ...`.
  - **B:** Support both CLI syntax and legacy natural-language aliases.
- **Answer:** 

### Q1.2 — Solving the 50-Character Overflow Trap (`CHK-DOC-01`, `CHK-DOC-03`)
**[Council Proof]:** Your example `attack j -i flying feather | heal -i rot apple | upsec -c emily` is **50 non-space characters**—illegal under your 30-character cap! Even `attack j -i flying feather` alone is **22 non-space characters**, making 2-stage or 3-stage pipes impossible if items use multi-word names. Worse, if `flying feather` (13 chars) costs more characters than `rot apple` (8 chars), item name length accidentally breaks combat balance.
- **Options:**
  - **A (Recommended Hybrid — Short Single-Token Slugs + Alias Upgrades):** Every item has a rich lore display name ("Flying Feather") AND a compact single-token ASCII `cli_slug` of **3–7 chars** (`feather`, `apple`, `bomb`, `key`). Then `attack j -i feather | heal -i apple` is **28 non-space chars** (fits in 30!), and Passive Items unlock 1–2 letter shell aliases (`a`, `h`, `ff`) so players can fit 3-stage pipes!
  - **B (Fixed 3-Char Item Codes):** Every item is typed via a uniform 3-char code (`-i f01`, `-i a02`) so all items have identical character cost.
  - **C (Full Multi-Word Names):** Keep unquoted multi-word names (`-i flying feather`) and raise the base character limit from 30 to 50+.
- **Answer:** 

### Q1.3 — Pipe (`|`) Semantics: Action Chain vs. Unix Data Stream (D01)
**[Council Clash]:** Does `cmd1 | cmd2` just execute two independent actions sequentially (like `;` in bash), OR does the output of `cmd1` feed into `cmd2` (true Unix pipe)?
- **Options:**
  - **A (Recommended — Lightweight Result Piping):** Only `|` is supported (max 3 stages per turn). Left-to-right execution passes a `CommandResult` (`damage_dealt`, `tags`, `status_applied`) to the next stage. Basic verbs (`attack j | defend`) simply run in sequence, while synergy items/commands can read the previous stage's output (e.g., `attack j -i bleed-knife | heal -drain` heals you for the bleed damage dealt in stage 1!).
  - **B (Pure Sequential Action Chain):** `|` only runs independent commands in sequence with no data passed between stages.
  - **C (Full Shell Operators):** Support `|`, `&&` (run #2 only if #1 hit/crit), and `;`.
- **Answer:** 

### Q1.4 — Duplicate Verbs in One Pipe (`attack j | attack j`)
If a player types `attack j | attack j` (14 non-space chars), they fit two attacks inside 30 characters.
- **[Council & Market Note]:** If duplicate `attack` verbs are allowed by default, optimal play on every turn is spamming `attack j | attack j | attack j` (22 chars) and ignoring all other verbs/items.
- **Options:**
  - **A (Recommended):** **Max 1 primary offensive verb (`attack`) per pipe by default.** Multi-attack piping is only possible if a specific Weapon/Passive Item or flag explicitly grants it.
  - **B:** Allow duplicate verbs freely as long as they fit the 30-character limit (diminishing damage on repeat hits in the same pipe).
  - **C:** Allow duplicate verbs freely at full damage.
- **Answer:** 

### Q1.5 — Atomic Pipe Validation vs. Mid-Pipe Failure (`CHK-CODE-03`)
What happens if stage 1 of a pipe is valid (`attack j`) but stage 2 has a typo (`| heall`)?
- **Options:**
  - **A (Recommended — Atomic Parse-Before-Commit):** The parser validates the **entire pipe expression** (syntax, targets, inventory items) before executing stage 1. If any stage is invalid, **nothing executes**, the turn's 1 action is consumed, Combo drops by 1 tier, and the error points to the exact bad token (`heall`).
  - **B (Partial Left-to-Right Execution):** Stage 1 (`attack j`) executes and deals damage, then execution halts at stage 2 (`heall`) and applies the combo penalty.
- **Answer:** 

### Q1.6 — Preventing "Typo Rage-Quits" While Keeping S10's Penalty (Market Onboarding 3.5/10 → 8.0/10)
**[Council & Market Warning]:** In S10 you confirmed that submitting an invalid command consumes the turn's 1 action and reduces Combo. The Council warned that in a turn-based typing game, losing a boss fight because of a blind keyboard typo (`feathr`) is the #1 reason players leave negative Steam reviews—unless the UI warns them *before* they press `Enter`.
- **Options:**
  - **A (Recommended — Live Syntax Color-Coding + S10 Penalty):** Keep your S10 rule (pressing `Enter` on an invalid command costs the action and drops Combo), **AND** add live token highlighting in the input box while typing (`Green` = valid verb/target/owned item, `Red underline` = unknown token/missing item). That way the player gets immediate visual feedback before hitting `Enter`, and submitting a red command is their own fault!
  - **B (Softer Rule — Pre-Prompt Block for Typos):** Block unknown verbs/typos on `Enter` without costing the turn (just like >30 chars is blocked), and reserve action-loss + Combo drop strictly for *tactical failures* (e.g., violating an enemy's syntax rule or using an item on an immune target).
  - **C (Hardcore Blind CLI):** No live syntax highlighting; any typo on `Enter` immediately costs the turn action and drops Combo.
- **Answer:** 

### Q1.7 — Resolving the `Enter` → `end turn` Friction & Post-Action Window
**[Council Consensus]:** Because the player gets only **1 composed action per turn** and `Enter` executes it immediately, forcing the player to manually type `end turn` (8 keystrokes) every single round was flagged by 4 of 5 advisors as dead friction—unless we make it effortless or give that window a real purpose.
- **Options:**
  - **A (Recommended — Short Alias `et` / `Shift+Enter` + Free Post-Action Inspection):** Keep explicit turn ending so players can read action logs and run free inspection commands (`catalog`, `hp`, `look`) after their action resolves, **AND** allow typing `et` (or pressing `Enter` a second time on an empty prompt) to execute `end turn` in 1–2 keystrokes.
  - **B (Post-Action Utility Phase):** Keep full `end turn` typing, and allow specific 0-cost terminal utility commands (e.g., `talk`, `look`, `clear` buffer glitches) after the main combat action before typing `end turn`.
  - **C (Auto-End Turn):** Override S8/S9 in combat: pressing `Enter` executes your composed action, pauses 1.2s to show player logs, and automatically triggers the enemy response without typing `end turn`.
- **Answer:** 

### Q1.8 — Complete Base Command & Flag Roster + HUD Discoverability
**[Council Blind Spot]:** Without Tab-autocomplete (since passive items unlock 2–4 letter abbreviations), players cannot guess what commands, flags, or target IDs exist unless they are visible on screen.
- **Proposed Starter Roster:**
  - **Turn-Consuming Actions:** `attack <id> [-i <item>]`, `defend [-i <item>]`, `heal [-i <item> | -best]`, `use <id> [-i <item>]` (for doors/objects), `talk <id> [-t <topic> | -w <word>]`, `give <id> -i <item>`, `buy <item>`, `enter <door_id>`
  - **Free Commands (0 action cost, exempt from 30-char cap):** `catalog` (or `help`), `hp` (or `status`), `look` (or `inspect`), `end turn` (or `et`)
  - **Always-Visible HUD Bar:** Displays active room target IDs (`[r] Rabbit`, `[d1] Door`), `Chars: 14/30`, and free command hints.
- **Question:** Confirm this starter command/flag roster and the always-visible target ID bar, or list any changes (e.g., what did `upsec -c emily` mean in your notes — "upgrade security / buff character Emily"?).
- **Answer:** 

---

## Section 2. Combat Math, the Benchmark Paradox & Non-Numerical Difficulty (D04, D11, D16; GLOS-99, 106)

### Q2.1 — Solving the "Predefined Benchmark" Paradox (`CHK-DOC-05`)
**[Council Proof]:** `Room.current_status` evaluates whether your turn's damage was `best` (+Combo), `worst` (-Combo), or `intermediate` (0 Combo). You cannot hardcode a static number per room (e.g., `best = 25`) because 40 roguelike items change player damage every run, and you don't want an opaque combinatorial solver that hides the target number from the player.
- **Options:**
  - **A (Recommended — Dynamic Capability Multiplier + Visible HUD Target):** At the start of each turn, `Room.current_status` calculates:
    - `worst_dmg = player_single_unbuffed_attack` (hitting with a lazy 1-command unbuffed attack or 0 damage on an attack turn).
    - `best_dmg = floor(player_single_unbuffed_attack * room_skill_mult)` (default `1.5x`, achievable by piping an active item, hitting an enemy intent weakness, or triggering a synergy).
    - **Crucial UX Rule:** Both numbers (`[RANK TARGET: Best >= 15 DMG | Worst <= 8 DMG]`) are displayed in `Room.current_status` before you type!
  - **B (Action-Efficiency Scoring Instead of Raw Damage):** Grade turns on *syntax efficiency* (`Best` = 2+ valid piped commands or exploiting enemy intent weakness; `Worst` = invalid command, hitting enemy shield/counter, or single unpiped attack when items are available).
  - **C (Pre-authored Static Table Per Room):** Each room defines static `best`/`worst` damage numbers scaled only by Act number.
- **Answer:** 

### Q2.2 — Fixing the "Perverse Rank Tanking" Exploit (Rank Ladder & Scaling)
**[Council Warning]:** Earlier notes say higher Rank boosts player damage/defense *while also making enemies stronger*. The Contrarian and Outsider pointed out that if high Rank buffs enemy HP/damage too much, smart players will intentionally spam bad commands before a boss to drop to `Ultrastink` so the boss is weak!
- **Options:**
  - **A (Recommended — Asymmetric Reward + Loot/Score Incentive):** Player stat bonuses at high Rank (`Better` +15% DMG, `Powerful` +30% DMG / -10% taken, `Superstrong` +50% DMG / -15% taken) **always outpace** enemy scaling, AND higher Rank increases **Money/Item Drop quality** and unlocks **Aurafarm visual/music layers (`GLOS-99`)**. Negative ranks (`Bad` → `Utter disappointment` → `Complete waste` → `Ultrastink`) debuff player damage (`-5%` to `-30%`) without making bosses easier.
  - **B (Enemy Tactical Rule Escalation):** Enemy HP/damage never changes with Rank; instead, reaching `Powerful`/`Superstrong` activates an extra enemy tactical constraint in exchange for massive player damage and double rewards.
- **Question:** Choose **A** or **B**, and confirm the 8-tier ladder (`Ultrastink` [-3] → `Complete waste` [-2] → `Utter disappointment` [-1] → `Bad` [-0.5] → `Regular` [0, start] → `Better` [+1] → `Powerful` [+2] → `Superstrong` [+3]) with **3 combo points per tier**.
- **Answer:** 

### Q2.3 — Player Stat Roster & Starting Numbers
Sources mention: `HP`, `Attack/Damage`, `Endurance`, `Special Damage`, `Versatility`, `Terminal Power`.
- **Proposed Mathematical Definitions:**
  1. `Max HP / Current HP` = **100**
  2. `Attack` = **10** (base damage of `attack`)
  3. `Endurance` = **0** (flat damage reduction on incoming hits; doubles to `2x + 5` when `defend` is used)
  4. `Special` = **10** (base power added when using `-i <active_item>` or elemental/status effects)
  5. `Versatility` = **0%** (bonus multiplier to pipe combo synergy effects and non-combat skill checks)
  6. `Terminal Power (Char Limit)` = **30** non-space characters
- **Question:** Confirm these 6 stats and their exact formulas, or cut `Versatility` to keep the demo on 5 stats.
- **Answer:** 

### Q2.4 — Non-Numerical Tactical Enemy Rules (`GLOS-106`, `CHK-DOC-04`)
`GLOS-106` mandates that difficulty comes from **non-number parameters** rather than raising enemy HP.
- **Proposed Demo Lexical/Tactical Rules (Pick at least 4 for the demo enemy/boss pool):**
  1. **Flag Jammer:** *"Counter-attacks immediately if your command contains `-i`."*
  2. **Buffer Shrink:** *"Corrupts terminal: reduces your character limit by `-8` this turn (to 22) unless you pipe `defend` first."*
  3. **Pipe Armor:** *"Ignores single-stage commands; only takes damage from pipes with `2+` stages (`cmd1 | cmd2`)."*
  4. **Forbidden Letter / Verb Lock:** *"Forbids the letter `e` (or forbids repeating any verb used on the previous turn)."*
  5. **Stance Parity:** *"Reflects frontal `attack` unless stunned by a specific item or preceded by `talk`/`defend` in the same pipe."*
- **Question:** Confirm that all 5 non-numerical rule types should be built into the `EnemyData` rule engine for the demo.
- **Answer:** 

### Q2.5 — Enemy Intent Telegraph Detail & Mid-Turn Updates (D11)
- **Proposal:** Logs show **exact action + numerical damage + active tactical rule** at turn start (e.g., `[LOG] Rabbit (HP 35/35) prepares Lunging Bite [14 DMG]. Rule: Counter-attacks unpiped single commands!`). When you press `Enter`, if your action stuns, kills, or breaks the enemy's stance, a log immediately prints `[LOG] Rabbit's intent disrupted!` before you type `end turn`.
- **Question:** Confirm exact numerical + rule telegraphs and immediate post-`Enter` intent update logs.
- **Answer:** 

---

## Section 3. Rooms, Map Progression & Economy (D10; GLOS-96, 103, 104, 135)

### Q3.1 — Demo Run Length, Act Structure & Branching
We have 7 room event types (`item`, `basic event`, `battle`, `character`, `shop`, `secret`, `boss`) and 3 bosses (2 level bosses + Motherly Figure final boss).
- **Proposed Demo Map (12–14 Rooms per Run, ~20–25 mins per run, 2–3 runs for full 40–60 min demo):**
  - **Act 1 (Rooms 1–6):** Room 1 Tutorial/Intro → 4 branching encounters (Battle, Character [Lost Pair A], Item/Event, Purveyor Shop) → **Room 6: Level Boss 1**.
  - **Act 2 (Rooms 7–12):** 5 branching encounters (Harder Battles, Character [Lost Pair B / Mean], Secret Room opportunity, Purveyor Shop) → **Room 12: Level Boss 2**.
  - **Finale (Room 13):** If Lost Pair story milestones are completed, unlocks **Final Boss: The Motherly Figure** (otherwise loops back with Purveyor commentary and milestone hint).
- **Question:** Approve this 2-Act / 13-Room branching map structure, or specify a different room count.
- **Answer:** 

### Q3.2 — Door Obstacles: Key vs. Lockpick vs. Bomb Tradeoffs (`GLOS-96`)
- **Proposed Strategic Tradeoffs:**
  - `use door -i key`: **100% safe**, consumes 1 `key`, preserves stealth/combo.
  - `use door -i pick`: **Risky utility**, consumes 1 `pick`; if room lock tier > player Versatility, costs `-5 HP` (trap/splinter) or `-1 Combo` noise penalty, but opens the door.
  - `use door -i bomb`: **Destructive multi-tool**, consumes 1 `bomb`, blasts open any locked door OR cracked secret wall (and deals 25 AoE damage if used in combat), but alerts enemies in the next room (`+20%` enemy first-turn intent damage).
- **Question:** Confirm these exact Key / Lockpick / Bomb tradeoffs.
- **Answer:** 

### Q3.3 — Secret Rooms, the "Secret Entrance" Loop Ending & "Eaten / Two Exits" (`GLOS-121`, `GLOS-135`)
- **Proposal:**
  1. **Regular Secret Room:** In 1 room per Act, the log description contains a subtle glitch clue (e.g., *"The north wall hums with a hollow `crack`"*). Typing `use crack -i bomb` or a character-taught password opens a Secret Room with a high-tier Passive/Story item.
  2. **Secret Entrance Loop Ending (D06):** Finding a hidden terminal backdoor command (taught via high Karma or a Story Item) lets you type `enter ouroboros` in a specific room to prematurely exit the loop with a unique ending, achievement, and permanent world shift.
  3. **GLOS-135 ("Even when you are eaten you have two exits"):** Implement as one signature Basic Event / Boss mechanic where a giant creature swallows the player, placing you in a "Belly Room" with two literal CLI exits (`enter mouth` by fighting out, or `enter gut` using acid/bomb items).
- **Question:** Confirm all 3 secret/escape mechanics for the demo.
- **Answer:** 

### Q3.4 — Purveyor's Shop Economy (`GLOS-104`)
- **Proposal:** Currency is **Dust** (or **Shards/Coins**), dropped by enemies (`10–25` per fight) and events. Purveyor's shop offers **3 slots per visit**: 1 Run Item (`30–50` currency), 1 Pickup pack (`heal` / `key` / `bomb` for `15` currency), and 1 Special service (e.g., `+5 Char Limit` or Story hint). Bought via `buy <slug>`. If Karma with Purveyor is `< 0`, prices double or shop is locked; if `> 0`, 20% discount + bonus lore.
- **Question:** Confirm currency name (`Dust` vs `Coins`) and this 3-slot shop structure.
- **Answer:** 

---

## Section 4. The 40-Item Architecture, Synergies & Scope Slice (D02, D07; GLOS-105, 133, 134)

### Q4.1 — Vertical Slice vs. Full 40-Item Rollout (`SWOT C2` + Council Executor)
**[Council & SWOT Alignment]:** Your own `SWOTJTBD.xlsx` (Cell `C2`) states: *"Trim the MVP to 2–3 characters and 10–15 items, using playtester feedback to focus effort."* Meanwhile, Vision docs state 40 items (20 stat-up, 10 passive, 5 active, 5 story).
- **Options:**
  - **A (Recommended — Data-Driven 40-Item Schema, Ship 15 Core Items First):** Build the JSON/`.tres` item engine to support all 40 items, author **15 high-impact handcrafted items first** (6 Stat-up, 4 Passive alias/compression items, 3 Active weapons/tools including `knife` and `chain`, 2 Story items) for the vertical slice, and populate the remaining 25 data entries once the core combat loop is playtested.
  - **B:** Author and implement all 40 items before testing the first playable build.
- **Answer:** 

### Q4.2 — Active Items & Weapons (`knife`, `chain` in `GLOS-133`): Consumable vs. Cooldown
How do the **5 Active Items** (used via `-i <slug>`) work compared to consumable Pickups (`rot-apple`, `bomb`)?
- **Proposal:**
  - **Pickups (`apple`, `bomb`, `key`, `pick`):** Single-use consumables removed from inventory on use.
  - **Active Items / Weapons (`knife`, `chain`, `feather`, `shield`, `mirror`):** **Permanent for the run** with a **1-use-per-room** or **2-turn cooldown** (e.g., `attack j -i knife` adds +8 bleed damage and 2-turn cooldown; `attack j -i chain` stuns enemy intent for 1 turn).
- **Question:** Confirm that Active Items/Weapons are reusable on a cooldown/per-room charge while Pickups are consumed.
- **Answer:** 

### Q4.3 — Passive Items as the "Code-Golf Compression Engine" (Council Expansionist Hook)
Your notes already gave a brilliant example of a Passive Item: *"a command can be accepted when only 2 or 4 letters are entered."*
- **Proposal:** Make the **10 Passive Items** directly supercharge the terminal & 30-char limit:
  1. `Shortener Chip`: All base verbs can be typed with their first 2 letters (`at`, `de`, `he`, `ta`).
  2. `Buffer Expansion`: `+10` non-space character limit (30 → 40).
  3. `Wildcard Module`: Target `*` hits all enemies in the room (`attack *`).
  4. `Echo Pipe`: Appending `| !` repeats the first stage at 50% power for only 2 characters.
  5. `Glass Overclock`: `+15` character limit, `-25 Max HP`.
- **Question:** Approve turning Passive Items into terminal syntax/compression upgrades like these 5 examples.
- **Answer:** 

### Q4.4 — Concrete Synergy Recipes (`GLOS-105`)
We need 3 concrete synergy examples coded into the demo:
1. **Item + Item Pipe Synergy:** `attack j -i knife | attack j -i salt` (or `| use salt`) → triggers **Septic Shock** (2.5x damage +Combo).
2. **Defense + Counter Pipe Synergy:** `defend -i mirror | attack j` → reflects 50% of enemy's intended damage back into your attack stage.
3. **NPC Knowledge + Word/Item Taming Synergy:** Lost Pair A tells you the killer Rabbit fears the word `bell` when fed `apple`. In the Rabbit fight, typing `talk r -w bell -i apple` instantly tames the Rabbit into an ally instead of fighting it!
- **Question:** Approve these 3 demo synergies, or replace any with your preferred recipe.
- **Answer:** 

### Q4.5 — Classes & Combat Minigames (`Minesweeper`, `Tic-Tac-Toe`) Scope
- **Proposal:**
  - **Classes:** Start the demo with **1 default class (`Stranger`)** + **1 unlockable class after Loop 1 (`Hacker`: starts with 38 char limit but 75 HP)** to prove the class system without multiplying balance work by 6.
  - **Minigames:** Instead of building full standalone GUI Minesweeper/Tic-Tac-Toe, make **ASCII Terminal Tic-Tac-Toe / Minesweeper** a signature 3-turn puzzle phase used by **1 specific Boss or NPC encounter** directly inside the console grid (`use b2`).
- **Question:** Confirm 2 classes (`Stranger` + unlockable `Hacker`) and 1 diegetic ASCII terminal minigame encounter for the demo.
- **Answer:** 

---

## Section 5. Characters, Story Milestones, Bosses & Karma (D09, D13; GLOS-100–102, 109–115, 125)

### Q5.1 — Final Names & Roles of the 6 Demo Characters
Current placeholders:
1. **Protagonist:** `The Stranger` (Player)
2. **Merchant:** `The Purveyor`
3. **Lost Character A:** (e.g., `Emily` — referenced in your earlier `upsec -c emily` note!)
4. **Lost Character B:** (Partner/sibling of Emily — name?)
5. **Mean Character:** (Hostile/cynical veteran of Nowhereland — name?)
6. **Overbearing Character:** Is this **The Motherly Figure** (Final Boss), or a separate NPC?
- **Question:** Confirm whether `Emily` is one of the Lost Pair, give your preferred names for the remaining characters, and confirm if `Overbearing Character == Motherly Figure`.
- **Answer:** 

### Q5.2 — The 3 Bosses & Their Gimmicks (D09)
- **Proposed Demo Boss Roster:**
  1. **Level Boss 1 (End of Act 1): The Fluffy Rabbit (`[r]`)** — Looks harmless in logs until it attacks for massive damage. *Tactical Gimmick:* Counter-attacks single unpiped commands; can be defeated via 2-stage pipes OR pacified via the secret word/item synergy.
  2. **Level Boss 2 (End of Act 2): The Mean / Warden Boss** — *Tactical Gimmick:* Jammed Terminal (shrinks your character budget by `-8` or bans `-i` items on alternating turns).
  3. **Final Boss (Unlocked via Milestones): The Motherly Figure** — *Tactical Gimmick:* Weaponizes "care" and guilt; manipulates your log feed / forces protective commands or references your past Karma choices with the Lost Pair.
- **Question:** Approve this 3-boss lineup and their tactical gimmicks, or specify changes.
- **Answer:** 

### Q5.3 — Lost Pair Story Milestones Across Loops (D09)
How do repeated runs advance the Lost Pair's story to unlock the Motherly Figure?
- **Proposal (3 Milestones across 2–3 Loops):**
  - **Milestone 1 (Loop 1, Act 1):** Meet Lost Character A (`Emily`), talk/help her (`give emily -i ...` or accept her **Story Item 1: `Broken Locket`**).
  - **Milestone 2 (Loop 1 or 2, Act 2):** Find Lost Character B with the Locket, learn the truth about their separation and receive **Story Item 2 / Password (`mother-key`)**.
  - **Milestone 3 (Act 2 End):** Having reunited their testimonies across loops (even if a run ended in death), the sealed door after Level Boss 2 opens to **The Motherly Figure**, where you resolve their fate (save them or side with the loop).
- **Question:** Confirm this 3-milestone unlock chain.
- **Answer:** 

### Q5.4 — Karma Scale, Persistence & Forgiveness (`GLOS-101`, `GLOS-102`)
- **Proposal:** Integer `karma` per NPC (`-3` to `+3`, persisted in Profile Save across loops).
  - `+1 to +3`: NPC remembers your kindness across loops, teaches secret command flags, gives shop discounts, or intervenes in boss fights (`upsec -c emily`).
  - `-1`: NPC refuses dialogue/shop for the rest of the current run and scolds you in the next loop.
  - `-2 to -3`: NPC becomes permanently hostile across loops (ambushes you or buffs bosses) unless appeased with a specific rare Story/Peace Item.
- **Question:** Confirm per-NPC persistent karma (`-3` to `+3`) with rare-item forgiveness.
- **Answer:** 

---

## Section 6. Loop Endings, Meta-Progression & Save-Scum Secret (D05, D06, D08; GLOS-110, 131, 141)

### Q6.1 — Run-Reset vs. Profile-Persist Matrix (`CHK-DOC-06`)
- **Proposed Split:**
  - **Resets on Loop End (`SCOPE_RUN`):** `Current HP`, `Current Combo/Rank` (back to `Regular`), standard Run Inventory & Pickups, room position.
  - **Persists Across Loops (`SCOPE_PROFILE`):** NPC Karma & memory flags, Lost Pair Story Milestones & Story Items, unlocked `catalog` commands/lore, unlocked Classes, permanent Terminal Meta-Upgrades, total Loop Counter.
- **Question:** Confirm this exact state persistence boundary.
- **Answer:** 

### Q6.2 — Between-Loop Meta-Progression Screen (D08)
When a loop ends (Death, Boss Victory, or Secret Entrance), you get Hero + Purveyor commentary.
- **Proposal:** After the Purveyor's loop-end commentary, the player chooses **1 Permanent Terminal Modification** from 3 random or milestone-earned options (including corrupt/tradeoff upgrades):
  - e.g., `[1] +15 Max HP`, `[2] +6 Character Limit, -15 Max HP`, `[3] Unlock starter Passive Alias ("at" = attack)`.
- **Question:** Confirm that each completed/failed loop grants a choice of 1 permanent Terminal upgrade/tradeoff during the Purveyor interlude.
- **Answer:** 

### Q6.3 — Save-Scum Detection & Storage Format (`CHK-CODE-06`)
- **[Council Security Note]:** Because enemies wait for `end turn`, a player who submits a bad command on `Enter` could Alt+F4 *before* typing `end turn` to dodge the mistake.
- **Proposal:** Use atomic JSON files in Godot's `user://profile_save.json` + `user://tx_journal.json` (zero external SQLite C++ plugin binary dependencies, works on Windows, Linux, and Web!). The moment the player presses `Enter` on an irreversible choice or combat action, `tx_journal.json` writes `pending_tx = true` before showing the outcome. If the game boots with `pending_tx == true`, the Purveyor intercepts the player in a **Fourth-Wall Glitch Room**, comments on their attempt to rewrite the logs, grants a secret achievement, and applies a quirky glitch modifier.
- **Question:** Confirm JSON transactional journaling in `user://` triggered immediately on `Enter`.
- **Answer:** 

---

## Section 7. Presentation, Audio, Localization & Streamer Juice (D14; GLOS-92, 95, 116–119, 126)

### Q7.1 — Resolving the 2D CRT vs. 3D Room Architecture Clash
**[Council Synthesis]:** Your repo has `kits/` (2D Retro Desktop/CRT UI kit, Windows 95 windows, pixel fonts) AND `3d-models/` (`mainmenu.blend`, PolyHaven 3D props).
- **Options:**
  - **A (Recommended — 2D CRT Desktop Core First, Optional 3D Monitor Wrapper Later):** Build 100% of gameplay inside a standalone 2D scene (`TerminalDesktop.tscn` using the Retro Desktop CRT kit: Window 1 = Room Visual/ASCII & Enemy Intent, Window 2 = Scrolling Log Feed, Window 3 = Status/Rank/Targets, Bottom Bar = Command Line + 30-Char Counter). This ships 5x faster, runs at 60 FPS on any potato PC or Web browser, and can later be projected onto the 3D monitor in `mainmenu.blend` via a `SubViewport` if desired!
  - **B (Full 3D First-Person Dungeon Crawler + 2D HUD):** Every room is a 3D environment built from PolyHaven `.blend` models with a 2D laptop overlay at the bottom.
- **Answer:** 

### Q7.2 — Streamer / TikTok Visual Juice (`GLOS-119`, `GLOS-126` — Market Virality 6.5 → 9.0)
To make terminal gameplay exciting to watch on streams and short-form video:
- **Proposal:** Pair every command execution with tactile CRT feedback:
  1. **Rank-Reactive CRT Theme & Music Layering:** Higher rank (`Powerful`, `Superstrong`) shifts terminal phosphor glow, adds combo hit-stop/screen shake, and swells the OST track.
  2. **Diegetic Glitch & Red Flash:** Bad commands vibrate the terminal window, flash the border red, and play a harsh buzzer SFX.
  3. **One-Click Log/Clip Card Export (`GLOS-126`):** At the end of a boss kill or death, generate a stylized retro "Terminal Crash Report / Winning One-Liner Card" image (`user://screenshots/`) that players can paste directly to Discord/Reddit/X.
- **Question:** Approve these 3 visual/viral juice features.
- **Answer:** 

### Q7.3 — Localization Invariant: English & Ukrainian (`CHK-DOC-02`)
**[Council Critical Catch]:** If Ukrainian players had to type Cyrillic commands (`атакувати` = 9 chars vs `attack` = 6 chars), Ukrainian mode would lose 30–50% of its 30-character budget!
- **Proposal:**
  - **Rule 1 (`CHK-DOC-02`):** Terminal input commands, flags (`-i`), target IDs (`j`), and item slugs (`feather`) are **always English ASCII** in both languages (just like real programming/Linux).
  - **Rule 2:** All output logs, character dialogue, UI window titles, tutorial explanations, and `catalog` descriptions support **English (`en`) and Ukrainian (`uk`)** via a translation table.
- **Question:** Confirm that terminal input stays universal ASCII while logs/dialogue/UI localize to EN and UA.
- **Answer:** 

### Q7.4 — Soundtrack Mapping (`gamemusic/`)
Map your 8 existing audio tracks in `gamemusic/` to game states:
- **Proposed Default Mapping:**
  1. `mainmenu` → Main Menu
  2. `beforeintro` → First Boot / Save-Scum Glitch Room / Tutorial Intro
  3. `intro` → Act 1 Exploration / Non-combat Event Rooms
  4. `FirstEncounter` → Standard Enemy Combat
  5. `duo of literacy` / `duo of loneliness` → Lost Pair A & B / Purveyor Shop & Interlude
  6. `juice` → Level Boss 1 & 2 Fights (or high-Rank `Powerful`/`Superstrong` combat state!)
  7. `nyanbert` → Secret Boss / Easter Egg Room
  8. `is that you` → Final Boss (The Motherly Figure) & Cliffhanger Ending
- **Question:** Confirm this OST track mapping or swap any track assignments.
- **Answer:** 

---

## Section 8. Tech Stack, Distribution & Immediate Coding Roadmap (D15, D17; GLOS-93, 107, 127–136)

### Q8.1 — Locking GDScript + Cutting the Lab5 .NET/PostgreSQL Backend (`GLOS-136`)
- **Proposal:**
  1. **100% Typed GDScript** in Godot 4.7 (no C# `.csproj` overhead).
  2. **100% Offline Standalone Game Build (`GLOS-136` resolution):** Exclude the Lab5 ASP.NET Core / Blazor / PostgreSQL web server from the game repository. Save profiles and playtest analytics (`GLOS-107`) as local JSON files in `user://`.
  3. **In-Game `F3` Debug Inspector (`GLOS-93`, `94`, `108`):** Dev-only overlay to edit stats, grant items, inspect karma, and jump to any room/event JSON fixture.
- **Question:** Confirm **100% Typed GDScript**, **Offline Standalone Only** (no .NET/PostgreSQL server), and **`F3` Debug Overlay**.
- **Answer:** 

### Q8.2 — Distribution Strategy: Web (itch.io HTML5) + Windows/Linux Desktop (`SWOT A5`, `SMART.docx`)
**[Market Fitness Boost]:** `SWOTJTBD.xlsx` highlights Web format as a key advantage for zero-barrier streamer/player testing, while `Lab5` and `SMART.docx` target Windows/Linux on Steam and itch.io.
- **Proposal:** Switch `project.godot` renderer from `d3d12` / `Forward Plus` (which only needed 3D Jolt) to **`gl_compatibility`** (or keep standard 2D `Control` nodes) so the exact same Godot 4.7 project exports to **Windows `.exe`**, **Linux**, AND **itch.io Web (HTML5)** in one click!
- **Question:** Should we configure the project so it can export to **itch.io Web (HTML5)** in addition to **Windows & Linux Desktop**?
- **Answer:** 

### Q8.3 — Stretch Backlog Triage (`GLOS-107`, `129–135`)
Confirm the Council's recommended triage (`IN DEMO` vs `POST-DEMO`):
1. **GLOS-107 Local Playtest Telemetry (`user://run_logs.json`):** `IN DEMO` (auto-logs commands, typos, rank changes, and death rooms locally for balancing).
2. **GLOS-129 & 130 Wishlist / Donation Buttons on Main Menu & End Screen:** `IN DEMO` (`OS.shell_open()` links).
3. **GLOS-133 Weapons (`knife`, `chain`):** `IN DEMO` (as reusable Active Items `-i knife`, `-i chain`).
4. **GLOS-135 Escape Routes ("eaten / two exits"):** `IN DEMO` (as 1 signature event room).
5. **GLOS-132 Real-Time Timed Challenge Mode:** `POST-DEMO` (conflicts with turn-based strategic reading; optional modifier later).
6. **GLOS-134 Seeded "Weakest Items" Challenge Mode:** `POST-DEMO` (after core run balance is proven).
- **Question:** Confirm this 4 `IN DEMO` / 2 `POST-DEMO` triage.
- **Answer:** 
