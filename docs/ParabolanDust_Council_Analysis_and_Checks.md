# Parabolan Dust — Council Feature Analysis, Missing Info Register & Consistency Check Suite

> **Date:** 2026-11-28
> **Purpose:** Consolidated audit of all existing documentation ([ParabolanDust_Main_Document.md](ParabolanDust_Main_Document.md), [ParabolanDust_Grill_Me_Session.md](ParabolanDust_Grill_Me_Session.md), [ParabolanDust_Game_Overview.md](../agents/ParabolanDust_Game_Overview.md), [ParabolanDust_Glossary_Working_Notes.md](../agents/ParabolanDust_Glossary_Working_Notes.md), [2026-11-22-Jira-Gameplay-Backlog.md](sources/2026-11-22-Jira-Gameplay-Backlog.md), and [jira/confluence/](../jira/confluence/)), synthesized with the **5-Advisor LLM Council Verdict** into a permanent invariant and consistency check suite for future development.

---

## 1. Existing Feature Inventory & Readiness Matrix

Across the 46 Jira gameplay stories (`GLOS-91`–`GLOS-136`), 12 NFR stories (`GLOS-137`–`GLOS-148`), and owner interviews (`S1`–`S10`), zero lines of gameplay GDScript exist yet (`parabolan-dust/node_2d.tscn` is an empty 2D scene).

| Feature Domain | Jira IDs | Settled Rules (S1–S10) | Missing / Nonexistent Information | Status |
| --- | --- | --- | --- | --- |
| **1. Terminal Parser & Command Budget** | GLOS-91, 97, 98 | 1 composed action/turn using `\|`; `Enter` executes immediately; initial cap **30 non-space chars**; over-limit turns red & blocks `Enter`; invalid input costs action & reduces combo; `catalog`, `end turn`, `Esc` are free. | Exact EBNF grammar; whether `\|` passes data (`stdout`→`stdin`) or just chains actions; whether duplicate verbs (`attack j \| attack j`) are allowed; multi-word quoting vs fixed-length item slugs; whether missing item/target costs the turn like a syntax error. | **BLOCKED ON GRAMMAR** |
| **2. Turn Lifecycle & Combat Math** | GLOS-99, 106 | Turn-based; enemies wait for explicit `end turn`; enemy intent appears in logs before player acts; Rank persists across entire run; `Room.current_status` holds `best`/`worst` damage benchmarks. | Starting player stats (`HP`, `Attack`, `Endurance`, `Versatility`, `Terminal Power`); formula for `best`/`worst` benchmarks with dynamic items; full Rank ladder order & multipliers; enemy scaling formula; non-numerical tactical enemy modifiers (GLOS-106). | **BLOCKED ON MATH** |
| **3. Room Orchestrator & Map Loop** | GLOS-96, 103, 104, 135 | `Room` holds `Terminal` (persists across rooms), `Event`, and `Current status`; forward-only ("no way back"); 7 event types (`item`, `basic event`, `battle`, `character`, `shop`, `secret`, `boss`); locked doors solvable via Key, Lockpick, or Bomb. | Total room count per run; fixed vs branching vs procedural map; exact transition command (`enter <door>`); Key vs Lockpick vs Bomb tradeoffs; Purveyor shop currency & pricing; Secret Room & "secret entrance" loop-end discovery rules. | **PARTIAL** |
| **4. Items, Pickups & Synergies** | GLOS-105, 133, 134 | 40-item target (20 stat-up, 10 passive, 5 active, 5 story); pickups include heals, money, keys, lockpicks, bombs; passive items can shorten required command letters (2–4 chars); items can increase 30-char limit. | Names, IDs, and character costs of all 40 items; consumable vs reusable/cooldown distinction for Active Items/Weapons (`knife`, `chain`); capacity-upgrade amounts; concrete synergy recipes and trigger syntax. | **NONEXISTENT CATALOG** |
| **5. Characters, Story & Karma** | GLOS-100, 101, 102, 109–115, 125 | 6 demo characters (Player, Purveyor, Lost Pair A & B, Mean, Overbearing); 3 bosses (2 level bosses + Motherly Figure final boss resolving Lost Pair story via milestones across runs); NPCs remember karma across runs. | Final character names; whether Overbearing Character = Motherly Figure; exact Lost Pair milestones; boss gimmicks; dialogue branch selection syntax; per-NPC vs global karma scale and forgiveness rules; intro & cliffhanger scripts. | **CONCEPT ONLY** |
| **6. Loop Persistence & Save System** | GLOS-110, 131, 141 | Loops end via death, boss kill, or secret entrance with Hero + Purveyor commentary; irreversible choices committed to disk; force-quitting on a choice triggers a save-scum secret event & achievement. | Exact Run-Reset vs Profile-Persist field matrix; between-loop meta-upgrade acquisition rules; SQLite vs JSON storage format; exact transaction flag timing for save-scum detection (especially between `Enter` and `end turn`). | **CONFLICTING** |
| **7. Presentation, Audio & Localization** | GLOS-92, 95, 116–119, 142 | 8 OST tracks in `gamemusic/`; Retro Desktop CRT UI kit in `kits/`; 3D Blender props in `3d-models/`; tutorial explains incomplete command penalties; EN + UA text mentioned in PO interview. | 2D CRT Desktop vs 3D First-Person Room viewport decision; track-to-scene audio mapping; tutorial penalty exemption rule; EN/UA localization isolation from ASCII command character counting. | **CONFLICTING** |
| **8. Tech Stack, Tools & Scope** | GLOS-93, 94, 107, 108, 127–136 | Godot 4.7 project created (`parabolan-dust/project.godot`). | GDScript vs C# lock; formal rejection/deferral of Lab5 .NET/Blazor/PostgreSQL backend (GLOS-136); JSON/`.tres` schema for narrative/secret tools; triage of stretch stories (timers, challenge runs, donations, classes, minigames). | **UNDECIDED** |

---

## 2. LLM Council Verdict: Pressure-Testing the Game Idea & Docs

Five independent AI advisors (**The Contrarian**, **The First Principles Thinker**, **The Expansionist**, **The Outsider**, and **The Executor**) evaluated the project documents and peer-reviewed each other's findings anonymously.

### 2.1 Where the Council Agrees (High-Confidence Signals)

1. **The Flagship Command Violates the 30-Character Rule (The "Typing Golf" Trap):**
   - The owner's flagship example `attack j -i flying feather | heal -i rot apple | upsec -c emily` is **50 non-space characters**—exceeding the confirmed 30-character budget by 66%.
   - Even a single item segment (`attack j -i flying feather`) takes **22 non-space characters**, leaving only 8 characters for piping.
   - If players must type full multi-word item lore names (`flying feather` = 13 chars vs `rot apple` = 8 chars), **lexicographical length dictates item power**, and long item names become unplayable dead weight.
2. **The "Predefined Benchmark" Paradox:**
   - Having `Room.current_status` hold a static "predefined `best` and `worst` damage" breaks in a roguelike with 40 items, stat upgrades, and pipe combos.
   - A static number is impossible with starter gear and trivial with late-run gear; a true combinatorial solver across 40 items and pipes is overengineered and turns combat into an opaque arithmetic test where the player is punished for not guessing the engine's secret target number.
3. **The `Enter` → `end turn` Dead Phase & Save-Scum Exploit:**
   - Because the player only gets **1 composed action per turn** and `Enter` executes it immediately, forcing the player to manually type `end turn` (7 non-space chars + Enter) every single round when no combat state can change in between is pure repetitive friction—**unless** that post-action window has a specific gameplay purpose or auto-ends by default.
   - Furthermore, pausing between `Enter` (when the player sees their command misfired) and `end turn` (when the enemy attacks) creates an obvious window where players can force-quit to avoid enemy retaliation.
4. **Scope & Asset Pipeline Paralysis:**
   - Having zero lines of GDScript while maintaining a 3D Blender/Jolt setup, a 2D Windows-95 CRT kit, 40 items, 6 characters, 3 bosses, terminal minigames (Minesweeper/Tic-Tac-Toe), and a Lab5 .NET/Blazor/PostgreSQL specification is the #1 threat to finishing the build.

### 2.2 Where the Council Clashes (Core Design Tradeoffs to Lock)

| Tradeoff | Side A: Pragmatic / Fair Strategy (Contrarian, Outsider, Executor) | Side B: Diegetic Code-Golf Magic (Expansionist, First Principles) | Council Synthesis / Resolution |
| --- | --- | --- | --- |
| **1. Variable Item Lengths vs. Fixed Short Slugs** | Give every item a uniform short CLI slug (e.g., 3–4 chars like `fthr`, `rapl` or `-i1`) decoupled from its lore display name so item naming never breaks the 30-char budget. | Make string compression the core progression hook: items start with full names (`feather`) and passive upgrades/aliases (`alias a=attack`, `ff`) compress commands so players fit 3-stage pipes into 30 chars. | **Hybrid Rule:** Use single-token ASCII slugs (`feather`, `apple` — max 5–7 chars, never multi-word unquoted strings) AND let the 10 Passive Items grant 1–2 letter shell aliases (`a`, `h`, `ff`) as the high-skill combo engine. |
| **2. Pipe (`\|`) Semantics: Action Chain vs. Data Stream** | Treat `\|` as a simple sequential action chain (max 3 segments, no duplicate offensive verbs like `attack j \| attack j`). | Make `\|` a true Unix stream where segment 1's output (e.g., `BLEED`, `CRIT`) feeds into segment 2, making pipe order deeply tactical. | **Staged Rollout:** Build the AST parser so each command returns a `CommandResult` dictionary (`damage`, `tags`, `status_applied`) passed to the next piped command. Simple commands ignore stdin; synergy items read stdin tags! |
| **3. Typo Punishment on `Enter`** | Reject syntax errors and typos at the prompt *before* consuming the turn (just like >30 chars is blocked). Only penalize *tactical* errors (e.g., triggering an enemy counter-rule). | Keep S10's harsh rule (bad syntax costs the turn action and drops combo), because terminal accuracy under pressure is the fantasy. | **Respect Owner S10 with a Guardrail:** Tutorial is 100% exempt from combo loss; outside tutorial, live UI syntax highlighting colors recognized verbs/items green and unknown tokens yellow/red *before* `Enter` is pressed, so a submitted typo is a conscious risk, never a blind UI trap. |
| **4. 2D CRT Desktop vs. 3D Room** | Cut 3D completely for the vertical slice; build a pure 2D Retro Desktop/CRT UI in Godot `Control` nodes. | Put the 2D CRT monitor inside a 3D first-person room (`SubViewport`) for *Inscryption*-style atmosphere. | **2D First, 3D Wrapper Optional:** Build the entire game inside a standalone 2D `TerminalDesktop.tscn` (`Control` root). Later, that 2D scene can either run fullscreen OR be mounted as a `SubViewportTexture` on `3d-models/mainmenu.blend` with zero code changes. |

### 2.3 Critical Blind Spots Caught in Peer Review

1. **The Ukrainian (UA) Localization Trap:**
   - `Interview with PO.docx` requires integrated English and Ukrainian text.
   - If terminal commands or item names are localized into Cyrillic (`attack` = 6 chars vs `атакувати` = 9 chars; `rot apple` = 8 chars vs `гниле яблуко` = 11 chars), **playing in Ukrainian would strictly nerf the player's 30-character budget by 30–50%!**
   - **Mandatory Rule:** All terminal input commands, flags, target IDs, and item slugs must remain **language-independent ASCII tokens** in both EN and UA builds; only output logs, dialogue, and UI descriptions are localized.
2. **The Namespace Discoverability Gap:**
   - In a pure text game without tab-autocomplete, if the player has to type `catalog`, close it, and memorize exact spellings of 40 items and enemy IDs while typos cost their entire turn, playtesters will rage-quit.
   - **Mandatory Rule:** The HUD must keep **active Room Target IDs** (e.g., `[r] Rabbit`, `[d1] Locked Door`), **Current Character Budget (`14/30`)**, **Visible Benchmark Targets (`Best: >=18 DMG | Worst: <=6 DMG`)**, and a **Pinned Quick-Syntax Drawer** visible on screen at all times while typing.
3. **The Post-Action `end turn` Window Must Justify Its Existence:**
   - If the player cannot do anything useful between pressing `Enter` (executing their 1 action) and typing `end turn`, typing `end turn` is 8 keystrokes of dead weight.
   - **Mandatory Rule:** Either allow a single keybind/short alias (`et` / `Shift+Enter`) to end the turn after reading the log result, AND/OR allow free non-combat inspection commands (`catalog`, `hp`, `look`) during that post-action window. Commit the turn state to disk **immediately on `Enter`** so force-quitting before `end turn` cannot undo a bad action.
4. **Missing Godot 4.7 Scene & Resource Architecture:**
   - Docs define conceptual responsibilities (`Room` = `Terminal` + `Event` + `Current status`), but no file/class mapping exists for Godot 4.7.

---

## 3. Recommended Defaults for Nonexistent Info (Ready for Owner Lock)

To unblock Godot 4.7 implementation immediately while respecting all confirmed `S1`–`S10` owner decisions, the Council recommends locking these concrete defaults for the unresolved gaps in [ParabolanDust_Grill_Me_Session.md](ParabolanDust_Grill_Me_Session.md):

1. **Canonical CLI Grammar & Token Lengths (Q1.1–Q1.7):**
   - **Syntax:** `<verb> [target_id] [-i item_slug] [-c char_id] [-w word_slug]` chained via `|` (max 3 piped stages per action).
   - **ASCII Slugs Only:** Every target ID is `1–3` chars (`r`, `j`, `d1`); every command verb is `2–6` chars (`attack`, `defend`, `heal`, `talk`, `use`, `buy`, `enter`); every item slug is a **single hyphenated or compact ASCII token of `3–8` chars** (`feather`, `rot-apple`, `bomb`, `key`, `pick`) so a 2-stage or 3-stage pipe actually fits inside 30 non-space characters!
   - **Example Valid 30-Char Pipe:** `attack j -i feather | heal -i apple` = `6+1+2+7+1+4+2+5` = **28 non-space characters** (fits the 30-char limit!).
   - **Duplicate Verbs:** Disallow duplicate offensive verbs (`attack j | attack j`) in the base rules unless a specific weapon/passive item explicitly unlocks multi-strike piping.
   - **Atomic Left-to-Right Pipe Resolution:** On `Enter`, parse all segments first. If any segment has invalid syntax, unknown target, or missing item, **abort the entire pipe before mutating state**, consume the turn's 1 action, reduce Combo by `-1`, and print the exact offending token.
2. **Dynamic Benchmark Formula & Rank Ladder (Q2.1–Q2.3):**
   - **Starter Player Stats (`Terminal`):** `max_hp = 100`, `hp = 100`, `base_atk = 10`, `defense = 0`, `special = 10`, `char_limit = 30`.
   - **7-Tier Rank Ladder (persists across run, starts at `Regular` = index 0):**
     - `-3`: `Ultrastink` (Player DMG `-30%`, Enemy DMG `-15%`)
     - `-2`: `Complete waste` (Player DMG `-20%`, Enemy DMG `-10%`)
     - `-1`: `Utter disappointment` (Player DMG `-10%`, Enemy DMG `-5%`)
     - `-1 (entry)`: `Bad` (Player DMG `-5%`, Enemy DMG `0%`)
     - `0`: `Regular` (Player DMG `+0%`, Enemy DMG `+0%`)
     - `+1`: `Better` (3 combo pts; Player DMG `+15%`, Enemy Tactical Rule Tier 1)
     - `+2`: `Powerful` (6 combo pts; Player DMG `+30%`, DMG Taken `-10%`, Enemy Tactical Rule Tier 2)
     - `+3`: `Superstrong` (10 combo pts; Player DMG `+50%`, DMG Taken `-15%`, Enemy Tactical Rule Tier 3)
   - **Capability-Aware Turn Benchmark (`Room.current_status`):** Calculated at the start of each turn and **shown in the status bar**:
     - `worst_threshold = player_effective_single_hit_dmg` (e.g., an unbuffed single `attack` without using available synergy/items).
     - `best_threshold = floor(player_effective_single_hit_dmg * room_combo_multiplier)` (e.g., `1.5x`, achievable by piping an active item, hitting an enemy intent weakness, or triggering a synergy).
3. **Tactical Non-Numerical Enemy Rules (GLOS-106, Q2.6):**
   - Instead of inflating enemy HP, each enemy/boss applies a **Terminal Constraint** shown in the logs:
     - *Rule Type A (Syntax Ban):* "Counter-attacks if command uses `-i` flag."
     - *Rule Type B (Buffer Jam):* "Corrupts terminal: reduces effective char limit by `-6` this turn unless `defend` is piped first."
     - *Rule Type C (Pipe Requirement):* "Armored: ignores single commands; takes damage only from `2+` piped actions."

---

## 4. Master Consistency Check Suite (Run on Every Spec or Code Change)

Use these **12 Invariant Checks** whenever adding or modifying documentation, items, rooms, dialogues, or GDScript code. None of these rules may ever be violated.

### A. Documentation & Content Design Checks (`CHK-DOC-01` to `CHK-DOC-06`)

- [ ] **`CHK-DOC-01` — The 30-Character Fit Proof:**
  Every documented or tutorial command example (and every intended 2-stage item synergy) MUST have `len(command.replace(" ", "")) <= 30` (or explicitly state the required capacity-upgrade item). *No 50-character unachievable example commands.*
- [ ] **`CHK-DOC-02` — Localization ASCII Input Invariant:**
  All terminal commands, flags (`-i`, `-c`, `-w`), target IDs, and item slugs MUST be strictly ASCII tokens identical across English and Ukrainian builds. Ukrainian translation applies ONLY to output logs, UI labels, and catalog descriptions—never to character-counted terminal input.
- [ ] **`CHK-DOC-03` — Item Slug Length Cap:**
  Every item and pickup in the 40-item catalog MUST define a `cli_slug` of **3 to 8 non-space ASCII characters** (no spaces inside slugs; use `feather` or `rot-apple`), plus a localized `display_name`.
- [ ] **`CHK-DOC-04` — Non-Numerical Tactical Difficulty (GLOS-106):**
  Every enemy and boss specification MUST include at least one non-numerical terminal/tactical rule (syntax restriction, pipe condition, intent reaction, or buffer modifier). No enemy may differ from an earlier enemy solely by HP/ATK numbers.
- [ ] **`CHK-DOC-05` — Visible Benchmark & Intent Invariant:**
  Every combat room specification MUST expose both the **Enemy Intent** and the turn's **`Best` / `Worst` Benchmark Condition** in the player-visible `Room.current_status` / logs *before* the player submits `Enter`.
- [ ] **`CHK-DOC-06` — State Scope & Persistence Tagging:**
  Every game variable added to the spec or code MUST be explicitly tagged as either:
  - `SCOPE_TURN` (resets on `end turn`: `action_used`, `defend_shield`, `turn_pipe_buffer`)
  - `SCOPE_ROOM` (resets on room transition: `Event`, `Room.current_status`, enemy instances)
  - `SCOPE_RUN` (persists across rooms on `Terminal`, resets on loop end: `hp`, `combo_rank`, `run_inventory`, `current_room_index`)
  - `SCOPE_PROFILE` (persists to disk across loops: `npc_karma`, `pair_story_milestones`, `unlocked_catalog`, `meta_upgrades`, `pending_choice_tx`)

### B. Automated Engine & GDScript Invariant Checks (`CHK-CODE-01` to `CHK-CODE-06`)

When coding starts in `parabolan-dust/`, enforce these 6 checks in a headless test runner (`godot --headless -s res://tests/test_consistency.gd`):

- [ ] **`CHK-CODE-01` — Non-Space Character Counter & Over-Limit Block:**
  - `count_chars(input_str)` MUST equal `input_str.replace(" ", "").length()`.
  - When `count_chars(input_str) > terminal.char_limit`, pressing `Enter` MUST be blocked, `counter_label` MUST turn red and show `excess = count - limit`, `turn_action_used` MUST remain `false`, and `combo_rank` MUST NOT change.
- [ ] **`CHK-CODE-02` — Free Command Exemption:**
  - Submitting `catalog`, `end turn`, or opening `Esc`/Options MUST work regardless of whether `turn_action_used` is `true` or `false`, and MUST NOT increment `turn_action_used` or alter `combo_rank`.
- [ ] **`CHK-CODE-03` — Atomic Pipe Validation & Invalid Input Penalty:**
  - Submitting an invalid/incomplete command (or a multi-stage pipe `cmd1 | cmd2` where `cmd2` has a syntax error) MUST abort atomically before mutating enemy HP or inventory, MUST set `turn_action_used = true`, MUST reduce combo/rank by the configured penalty, MUST trigger red notification + vibration feedback, and MUST NOT trigger the enemy attack phase until `end turn`.
- [ ] **`CHK-CODE-04` — Explicit `end turn` Gate:**
  - Submitting a valid action via `Enter` resolves the player's action and logs the result immediately, sets `turn_action_used = true`, and blocks further turn-consuming actions—but enemies MUST NOT execute their intent until `end turn` is submitted.
- [ ] **`CHK-CODE-05` — Run-Long Combo Preservation on Non-Offensive Turns:**
  - Transitioning between rooms MUST preserve `terminal.combo_rank`.
  - Executing `heal`, `defend`, or `talk` (without an offensive `attack` stage in an unscored room) MUST leave `terminal.combo_rank` unchanged (`delta == 0`).
---

## 5. Current Market Fitness Scorecard (2026 Indie PC / Steam / itch.io Landscape)

Based on the Council's pressure-test and the project's business docs (`SWOTJTBD.xlsx`, `SMART.docx`, `Product Vision GlossaSquad.docx`, `Vision_and_Scope.docx`), here is how **Parabolan Dust** rates in the current indie market across **6 core commercial & design dimensions**:

### Overall Market Fitness Rating: **5.8 / 10 (As Currently Specified)** → **8.5 / 10 (With Council Fixes Applied)**

| Market Dimension | As-Specified Score | Post-Council Potential | Why It Scores Here & Comparable Titles |
| --- | --- | --- | --- |
| **1. Hook & Differentiation ("Code-Golf Turn-Based Roguelike")** | **8.5 / 10** | **9.5 / 10** | **High blue-ocean upside.** Sits at the intersection of *Inscryption* / *Buckshot Roulette* (lo-fi tactile horror/humor), *Undertale* (persistent NPC karma & pacifist/taming secrets), and *Hacknet* / *Duskers* / *Baba Is You* (diegetic syntax manipulation). "Fit a multi-stage Linux pipe inside 30 characters to outsmart a killer rabbit" is an instant 1-sentence pitch. |
| **2. Streamer, TikTok & Clip Virality (`GLOS-126`)** | **6.5 / 10** | **9.0 / 10** | **Strong fourth-wall bait, held back by text-wall risk.** The save-scum fourth-wall glitch event, absurd rank names (`Ultrastink`), and pulling off a 29-character 3-pipe combo are top-tier clip fuel. However, viewers on TikTok/Shorts scroll past static walls of unformatted text unless commands trigger punchy visual/CRT juice, screen shake, audio stingers, and visible damage pops. |
| **3. Onboarding, Friction & Day-7 Retention (`SMART.docx` 20% D7 goal)** | **3.5 / 10** | **8.0 / 10** | **Critical market killer if unfixed.** Typing games fail on Steam when players feel punished by the UI instead of the enemy. In the current spec: (a) a typo costs your entire turn and lowers Rank, (b) every single turn forces you to manually type `end turn` after already acting, and (c) there is no always-visible syntax/target HUD. Fixing those three friction traps jumps retention from 3.5 to 8.0. |
| **4. Tactical Depth & Replayability** | **5.5 / 10** | **8.5 / 10** | **High ceiling, currently undermined by the Benchmark Paradox.** If "best damage" is a single static puzzle calculation and higher Rank simply buffs enemy stats, players will either solve the arithmetic or intentionally tank Rank before bosses. Moving to **non-numerical lexical enemy rules (`GLOS-106`)** and **data-passing pipes (`stdout` → `stdin`)** gives it *Slay the Spire*-level build variety. |
| **5. Steam Deck, Controller & Localization Reach** | **4.0 / 10** | **7.0 / 10** | **Structural platform constraint + UA length trap.** Physical-keyboard CLI games are nearly unplayable on Steam Deck / gamepads unless an optional "token-pill builder" or quick-macro wheel exists. Worse, if Ukrainian localization translates input verbs/items into Cyrillic (`атакувати` = 9 chars vs `attack` = 6 chars), Ukrainian players suffer a 30–50% character-budget nerf. Input tokens MUST stay ASCII. |
| **6. Scope-to-Delivery Feasibility (vs. `SMART.docx` 10k Wishlists / $10k Revenue)** | **3.0 / 10** | **8.0 / 10** | **Severe execution bottleneck.** Zero lines of GDScript exist today, yet docs promise 40 items, 6 characters, 3 bosses, Minesweeper/Tic-Tac-Toe sub-games, classes, 3D Blender models, 2D CRT UI, and a .NET/PostgreSQL backend. Cutting the backend, locking a 2D-first CRT viewport, and building a 12-item / 1-act vertical slice first makes the demo shippable on schedule. |

### Top 5 Market Corrections Required to Hit 8.5/10
1. **Separate Typo Prevention from Tactical Punishment:** Color-code valid/invalid tokens live while typing (or block unknown verbs at the prompt) so players only lose turns/Rank from *tactical mistakes* (e.g., triggering an enemy flag-counter), never from fat-fingering a key.
2. **Eliminate the 8-Keystroke `end turn` Tax:** Either make `Enter` auto-advance after a short delay, bind `Shift+Enter` / `et` as an instant turn-end, or make the post-action phase a meaningful free window for `grep`/`look`/`catalog` hacking.
3. **Make the 30-Character Limit a Dopamine Engine:** Keep base item slugs compact (`3–8` ASCII chars) and let Passive Items unlock 1–2 letter shell aliases (`a`, `h`, `*`, `$LAST`) so players feel like genius hackers compressing 50-character combos into 28 characters.
4. **Prioritize "3-Second Readability" for TikTok/Streamers:** Every command execution must visually animate on the CRT (color-coded syntax, damage popups, enemy portrait/ASCII reactions, CRT scanline glitch on errors, and custom OST stingers).
5. **Ship a Web/HTML5 + Windows Demo on itch.io First (`SWOT A5/A12`):** `SWOTJTBD.xlsx` explicitly highlights a **Web format** as a major strength for zero-friction streamer/playtester onboarding. Using Godot 4.7's `Compatibility` renderer (or keeping 2D CRT standalone) lets the demo run directly in browser on itch.io before the Steam launch.

---

## 6. Pure Game Design Fitness Scorecard (Core Loop, Balance, Pacing & Player Psychology)

Evaluating **Parabolan Dust** purely as a *game design* (independent of market/tech stack):

### Overall Game Design Rating: **5.4 / 10 (As Currently Specified)** → **8.8 / 10 (With Design Fixes Applied)**

| Game Design Pillar | As-Is | Post-Fix | Design Diagnosis |
| --- | --- | --- | --- |
| **1. Core Loop & Decision Density** | **5.0 / 10** | **9.0 / 10** | **High potential, currently clogged by UI ritual.** Reading enemy intent → composing a 30-char pipe → seeing log consequences is a crisp turn loop, but forcing `end turn` after 1 action + punishing typos like tactical errors breaks flow. |
| **2. Risk-Reward & Meaningful Choice** | **6.0 / 10** | **9.0 / 10** | **Irreversible choices + Karma + Bomb/Key/Lockpick tradeoffs** are strong. Weakened by the "Benchmark Paradox" (if there is one hidden "best" damage answer, players optimize arithmetic instead of making risk-reward tradeoffs). |
| **3. Roguelike Buildcraft & Synergy** | **4.5 / 10** | **8.5 / 10** | **"20 stat-up items" risks boring passive bloat** (+5 ATK, +10 HP). True roguelike magic happens when items alter **syntax rules, pipe data-flow (`stdout`→`stdin`), and character-budget compression** rather than flat numbers. |
| **4. Difficulty Curve & Enemy Design (`GLOS-106`)** | **4.5 / 10** | **8.5 / 10** | **Non-numerical terminal constraints are brilliant on paper, unauthored in practice.** Plus, symmetric Rank scaling (higher Rank = stronger enemies) creates a perverse incentive to tank Rank to `Ultrastink` before bosses. |
| **5. Pacing, Tension & Ouroboros Meta-Loop** | **7.0 / 10** | **9.0 / 10** | **Strongest native pillar.** Story-milestone progression for the Lost Pair + cross-run NPC Karma + save-scum fourth-wall callout give failure genuine narrative momentum. |
| **6. Game Feel ("Juice") & Feedback Clarity** | **5.0 / 10** | **8.5 / 10** | **Text-only logs risk feeling flat.** Needs diegetic CRT feedback (phosphor color shifts per Rank, hit-stop, screen shake, red-border typo buzzers, and instant post-`Enter` enemy intent disruption logs). |

---

## 7. Round-2 LLM Council Verdict (Full Updated Spec vs. 20-Day Deadline)

### Where the Council Agrees
1. **The True Core Loop (Post-Combo Removal):** Without Combo/Rank, *Parabolan Dust* is a **30-character budget optimization puzzle**—packing maximum `|` pipe multiply/sum value into 30 non-space characters while paying a character-tax (`3–4` vs `5–6` chars) for stronger items and dodging enemy terminal counters.
2. **20-Day Scope Bomb (`65 Scenes` + `25 Items` + `Luck-Circle` + `3D`):** With 0 lines of GDScript written, building **65 scenes** (`10×6 + 5 co-op`), **25 items**, an **infinite luck-circle**, and **bespoke 3D PolyHaven rooms** in 20 days guarantees an unplayable build around Day 10.
3. **Greybox-First & 1 Shared 3D Room Template:** Build and verify the entire 12-room terminal/combat loop in plain 2D/greybox first; use **1 shared 3D room template** (swapping lighting and *Danganronpa/DOOM* `Sprite3D` billboards per room) rather than 6+ bespoke 3D maps.
4. **Luck-Circle Economy Exploit:** Allowing indefinite room re-looting breaks shop pricing and Floor 1 balance—must be capped (0–1 repeat max) or removed for the demo.

### Where the Council Clashes
- **Esoteric OS Friction vs. Immediate Readability:** *Outsider* warns that `;` as End Turn, `inventar`, bare `st` = damage log (instead of player stats), and code-only bags will make 95% of fresh players quit in 3 minutes. *Expansionist* counters that weird OS syntax *is* the *Tunic*/*Hypnospace Outlaw* hacker fantasy.
  - **Chairman Resolution:** Keep the diegetic syntax (`;`, `st`, item codes), **but** accept `inv`/`inventory` as free aliases alongside `inventar`, show a **persistent `; = END TURN` indicator + command cheat-sheet** on the Win95 HUD, and add a **persistent Win95 `Notepad.exe` window** so players can jot down NPC-spoken battle codes inside the OS without leaving the game!

### Blind Spots Caught in Peer Review
1. **Free vs. Turn-Wasting Boundary:** If `st`/`inventar` are free before `;`, does mistyping `inv` waste your combat turn? *(Must be explicitly defined in `actions.md`: unknown non-combat inspection typos should warn without wasting combat turns, or accept common aliases).*
2. **Unwinnable Counter Softlock (`CHK-CODE-07`):** Combining `Verb Lock` + `Buffer Shrink` + `Pipe Armor` can mathematically leave a player with 0 valid 30-char commands. Automated tests must verify every enemy counter combination has at least 1 valid base-verb escape.
3. **Godot 4.7 `Control` Focus & Early Export:** Mixing a 3D `Forward Plus` viewport with Win95 multi-window `Control`s (`kits/Retro Dekstop`) risks keyboard focus-stealing bugs; test `LineEdit` focus + export an `.exe` by Day 10.
4. **Knowledge-Vania Carryover:** Memorized NPC battle codes turn deaths into *Outer Wilds*-style meta-progression if players can use Run 1's codes in Run 2.

### Chairman Recommendation & 20-Day Cut List
1. **Freeze Demo Content Scope Today:**
   - **65 scenes → 12–15 scenes** (2 per character + 1–2 co-op scenes; keep `-2..+2` attitude).
   - **25 items → 8–10 items** for Week 1–2 (`clickbait` + 4 stat-ups + 3–5 actives/passives), expanding only if bug-free on Day 17.
   - **Luck-circle → Capped at 1 repeat max** (or deferred post-demo).
   - **3D Rooms → 1 modular 3D room template** + `Sprite3D` billboards + `tr("KEY")` EN CSV first (UA CSV on Day 18).
2. **Enforce `CHK-CODE-07` (No Counter Softlock):** Headless test must prove every enemy rule allows a valid ≤30-char base command.
3. **Add Win95 `Notepad.exe` Panel:** Let players store memorized NPC battle codes inside the Win95 desktop UI.

### The One Thing to Do First
Create the **Day 1 Godot 4.7 Scaffold** (`GameState.gd`, `CommandParser.gd`, `CombatManager.gd`, `ItemDB.gd`, `EnemyDB.gd`, `Main.tscn`) with `tr("KEY")` strings and run a 20-case headless parser test before importing any 3D PolyHaven props.



