# Parabolan Dust — Master Agent Spec & Demo Implementation Tracker

> **Purpose:** Single source of truth for all AI agents and the project owner to complete all **Demo Specifications** and implement the **Parabolan Dust 20-Day Demo** without duplicating or overwriting finished work.
> **Visual Context Graphs:** [parabolan-dust-demo-context.md](../graphs/parabolan-dust-demo-context.md)
> **Last Updated:** 2026-11-29

---

## 1. MANDATORY AGENT PROTOCOL (READ BEFORE DOING ANY WORK)

1. **CHECK STATUS FIRST — DO NOT RE-IMPLEMENT CLOSED WORK:**
   - Before grilling, editing a spec, or writing code, read **Section 2 (Spec Closure Matrix)** and **Section 5 (Implementation Roadmap)**.
   - **NEVER** re-grill a `SPEC: CLOSED` document or re-implement a `CODE: DONE` task unless the owner explicitly asks to reopen or modify it.
2. **CLAIM BEFORE STARTING:**
   - Mark the target row in Section 2 or Section 5 as `IN_PROGRESS (<date>)` before making changes.
3. **MANDATORY STATUS SAVE ON COMPLETION:**
   - Whenever you finish closing a spec `.md` or completing an implementation task, you **MUST** save the updated status in **THREE places** before finishing your turn:
     1. **Target Spec Header:** Update `> **Status:**` at the top of that `.md` file to `CLOSED — Ready for Implementation` (when all open questions are answered) or `CLOSED — Implemented` (when code is complete).
     2. **This Tracker (`AGENT_DEMO_MASTER_TRACKER.md`):** Update the row in **Section 2 (Spec Closure Matrix)** and **Section 5 (Implementation Roadmap)**.
     3. **Change Log (Section 6):** Append a concise dated bullet listing what was closed/implemented and exact file paths touched.
4. **AUTHORITY & CONFLICT RESOLUTION:**
   - Newer locked specs (`docs/ParabolanDust_Visual_Categories_Spec.md`, `docs/ParabolanDust_Rooms_Grill_Me.md`, and `CLOSED` files in `docs/specs/*.md`) **supersede** older drafts in `docs/ParabolanDust_Main_Document.md` and `docs/sources/`.
   - **Never invent locked gameplay numbers** (HP, ATK, prices, item codes, dialogue) without owner approval; mark unapproved values as `OPEN` and grill the owner.

---

## 2. Spec Closure Matrix (All Demo Specifications)

> **Legend:** `OPEN` = needs owner grill-me | `PARTIAL` = some rules locked, open questions remain | `CLOSED` = 100% locked, do not re-grill | `DONE` = implemented in Godot.

| # | Spec / Doc File | Spec Status | Code Status | Locked Summary | Remaining Open Items |
|---|---|---|---|---|---|
| 1 | [ParabolanDust_Visual_Categories_Spec.md](ParabolanDust_Visual_Categories_Spec.md) | **CLOSED** | **DONE (Proto)** | Everyday+rust+nature biome; 2D pre-rendered pan-able rooms; 2D cutouts; **3D held tablet only** (`consolab.ttf`, pixelated grey border, no support text); `4:3`/`16:9` aspect switching via terminal. | Render remaining 4 room backdrops (`Spawn`, `Shop`, `Boss`, `BSOD/Secret`) when ready. |
| 2 | [ParabolanDust_Rooms_Grill_Me.md](ParabolanDust_Rooms_Grill_Me.md) & [specs/rooms.md](specs/rooms.md) | **CLOSED** | **PARTIAL** | 2 floors × 6 rooms (`Spawn→A1→A2→Shop→A3→Boss`); 1–2 open exits; 50/50 locked room (`60%` Chest/Item, `40%` Secret/Dialog, `0%` ambush); `10%` Luck-Circle (unlooted pickups only); Shop `5` slots (`2` items `15–35`, `2` pickups `5–15`, `1` tip `10–20`); `5` backdrop templates. | Sync `specs/rooms.md` open questions to `CLOSED`; implement room transitions, shop, & locked doors in Godot. |
| 3 | [specs/mechanics.md](specs/mechanics.md) | **PARTIAL** | **PARTIAL** | Godot `4.7.2` (`GL Compatibility`/`opengl3`); **100% terminal-only interaction** (gameplay, settings, `quit`/`exit`, no `Esc` menu); `Room` orchestrates `RunState` + `Event`; Combo/Rank cut for demo; local JSON saves in `user://`. | Sync renderer (`opengl3`) & 2D-room/3D-tablet architecture into `specs/mechanics.md`; confirm Windows `.exe` vs. + Linux export target. |
| 4 | [specs/actions.md](specs/actions.md) & [ParabolanDust_Terminal_Syntax_Grill_Me.md](ParabolanDust_Terminal_Syntax_Grill_Me.md) | **CLOSED** | **PARTIAL** | 30 non-space char cap; `;` end-turn (`@end <kw>`); mode-gated sigils (`$` combat, `#` dialog, `*` world/loot, `@` system free); `Up`/`Down` arrow NPC drop-list (no attacking NPCs in demo); `@flip` tablet-back carved help; long+short aliases; max `3` pipes (`DMG+DMG` sums, `Buff+DMG` multiplies); ASCII-only. | Implement sigil/mode validation, `Up`/`Down` drop-list, `@flip`, `@end`, `@quit`, and pipe evaluator in `CommandParser.gd` / `TerminalUI.gd` / `Tablet3D.gd`. |
| 5 | [specs/items.md](specs/items.md) | **CLOSED** | **DONE** | 25 demo items locked (`10` Stat-Up Passives, `5` Active `-i <code>` `1/room` items, `10` Mechanics Passives incl. `clickbait`); code length = quality (`3–4` regular, `5–6` powerful). | Wire remaining active/passive combat hooks in M5. |
| 6 | [specs/pickups.md](specs/pickups.md) | **CLOSED** | **DONE** | Single-use, no slot cap: `med` (+25 HP), `key` (100% unlock), `pick` (70% unlock), `bmb` (break wall/door or 30 DMG), `ptr` (+7 char limit), `coins` (`5–10`/enemy, `25–40`/boss). | Wire combat damage & door-unlock triggers in M3/M5. |
| 7 | [specs/enemies.md](specs/enemies.md) | **CLOSED** | **PARTIAL** | 4 Regular Enemies (`30–45 HP`) + `Rust Warden` (`90 HP`) + `Null Auditor` (`120 HP`) + `Motherly Figure` (`160 HP`) + `Win95 BSOD` (`100 HP`); pacing `2–3` / `4–6` / `6–8` turns; 4 terminal minigame twists. | Implement turn combat loop & boss minigame rules in combat controller. |
| 8 | [specs/characters.md](specs/characters.md) | **OPEN** | **NOT_STARTED** | 2 Demo Characters (Lost Pair + Motherly Figure); 5-state attitude (`-2`..`+2`); 10 individual + 5 collaborative scenes; attitude scene skipping; item vs. info vs. story talk tradeoffs; memorized NPC battle codes. | Grill: 5-state attitude labels, 10+5 scene outline, skip thresholds, exact secret battle codes. |
| 9 | [specs/story.md](specs/story.md) | **OPEN** | **NOT_STARTED** | Nowhereland Ouroboros loop; log-based narrative; Lost Pair + Motherly Figure arc; loop endings with Hero + Purveyor commentary. | Grill: opening intro script, 3 story milestones, demo cliffhanger ending text. |

### Reference & Archive Docs (Read-Only Context)
- [ParabolanDust_Main_Document.md](ParabolanDust_Main_Document.md) — Historical master GDD (check Section 1 Rule 4 before trusting older sections).
- [ParabolanDust_Council_Analysis_and_Checks.md](ParabolanDust_Council_Analysis_and_Checks.md) — Core invariants (`CHK-DOC-02` ASCII terminal, `CHK-DOC-03` item code pricing, `CHK-DOC-04` non-numerical enemy counters).
- [ParabolanDust_Grill_Me_Session.md](ParabolanDust_Grill_Me_Session.md) & [ParabolanDust_Game_Design_Grill_Me.md](ParabolanDust_Game_Design_Grill_Me.md) — Prior grill transcripts.
- [ParabolanDust_GameDev_Scenarios.md](ParabolanDust_GameDev_Scenarios.md) — Scope & vertical slice scenarios.
- `docs/sources/` & `agents/` — Raw Jira backlog, local notes, conflict log, glossary.

---

## 3. Locked Technical & Visual Invariants (Do Not Break)

1. **Engine & Renderer:** Godot `4.7.2` (`D:\PARABOLANDUST\godot\Godot_v4.7.2-stable_win64_console.exe`), `GL Compatibility` + `opengl3` (`d3d12` crashes on Intel UHD Graphics 770).
2. **2D Pre-Rendered Room + 3D Held Tablet Only:**
   - Rooms are wide pre-rendered 2D backdrops (Blender low-poly `DECIMATE` + `Closest` texture sampling) that pan left/right on screen-edge hover (or `Alt+Left/Right`) to reveal clickable edge pickups.
   - Only the bottom-center tablet is 3D (`Tablet3D.tscn`), using pixelated grey bezel (`maintablet_pixel.png`) and a **plain Unix-like terminal** (`consolab.ttf` + color-coded crucial info, zero UI shenanigans). Every command/alias/secret code met in a run is **carved onto the back of the 3D tablet in Win95 font with a scratched effect** (`@flip`).
  - Secret `debug` flags (e.g., `debug -a` for Attack mode) and secret enemy-counter codes are supported.
3. **Aspect Ratio:** Landscape **4:3** (`1.3333`, default) and **16:9** (`1.7778`), with `3:4` and `9:16` aliases, framed over black pillarboxes via `AspectRatioContainer`.
4. **100% Terminal Interaction:** No `Esc` pause/settings menus. All gameplay, settings (`aspect`, `set`), and closing the game (`quit`/`exit`) run through the terminal.
5. **Modular Editable Scenes:** Keep every visual element as a distinct `.tscn` prefab so the owner can modify each independently in Godot.
6. **Official Game Dev CI/CD & Git Branching Setup (Mandatory for All Agents):** Treat `.github/workflows/ci-godot.yml`, `.github/pull_request_template.md`, and `parabolan-dust/tests/test_consistency.gd` as the **active game development CI/CD & verification setup**. Every mechanic, spec closure, or asset batch **must** be developed on its own dedicated Git branch (e.g. `feature/<mechanic>`, `art/<asset-pack>`, `docs/<spec>`), committed with clear messages, and merged via PR into `master`. Every gameplay/parser/scene change must pass `D:\PARABOLANDUST\godot\Godot_v4.7.2-stable_win64_console.exe --headless -s res://tests/test_consistency.gd` (run from `D:\PARABOLANDUST\parabolan-dust`) before commit or PR, and new mechanics must add headless assertions to `tests/test_consistency.gd`.

---

## 4. Current Godot Project Map (`D:\PARABOLANDUST\parabolan-dust\`)

| Layer | Existing Files | Current Role |
|---|---|---|
| **Autoloads** | `autoload/GameDB.gd`, `autoload/RunState.gd`, `autoload/Settings.gd` | Static DB stub, cross-room run state & 6-room floor generator, persistent `4:3`/`16:9` aspect setting (`user://settings.cfg`). |
| **Scenes** | `scenes/Main.tscn`, `scenes/rooms/RoomStage2D.tscn`, `scenes/ui/Tablet3D.tscn`, `scenes/ui/TerminalUI.tscn`, `scenes/objects/CenterObject2D.tscn`, `scenes/objects/Pickup2D.tscn` | Composed main scene (`AspectRatioContainer` + `RoomStage2D` + 3D held `Tablet3D` + bold `Consolas` `TerminalUI`). *(Note: `scenes/ui/SettingsPanel.tscn` is unused/detached after terminal-only decision.)* |
| **Data Scripts** | `scripts/data/{RoomData,ItemData,PickupData,EnemyData,CharacterData}.gd` | Typed `RefCounted` schemas for rooms, items, pickups, enemies, characters. |
| **UI & Parser** | `scripts/terminal/CommandParser.gd`, `scripts/ui/{RoomStage2D,Tablet3D,TerminalUI,ViewportFrame}.gd` | 30-char non-space parser, free commands (`s`, `st`, `inv`, `cat`, `set`, `aspect`), edge-panning room stage, 3D tablet tilt + input forwarding. |
| **Assets** | `assets/rooms/room_rust_office_backdrop.png`, `assets/objects/{prop_barrel,pickup_can_rusted}.png`, `assets/ui/maintablet_pixel.png`, `assets/fonts/consolab.ttf` | First Blender-rendered PS1 room, cutouts, pixelated tablet bezel, bold Consolas font. |
| **Tests** | `tests/test_consistency.gd` | Consistency checks. |

---

## 5. Ordered Demo Roadmap (Spec Closure → Implementation)

- [x] **M1 — Visual Pipeline & 3D-Tablet Prototype:** `DONE` (5 visual categories locked; Blender low-poly/pixel render pipeline; distinct Godot scenes; `4:3`/`16:9` terminal aspect switching; `opengl3` fix).
- [ ] **M2 — Close & Implement Terminal Syntax (`actions.md`):** `SPEC CLOSED — READY FOR CODE`
  1. Implement mode-gated sigils (`$`/`#`/`*`/`@`), long+short aliases, `@end <kw>`, `@quit`/`@exit`, and max-3 pipe sum/multiply evaluator in `CommandParser.gd` & `TerminalUI.gd`.
- [ ] **M3 — Implement Rooms, Exits, Locked Doors & Shop (`rooms.md`):** `SPEC CLOSED — READY FOR CODE`
  1. Sync `specs/rooms.md` status header to `CLOSED`.
  2. Implement `open_exits` / `locked_exit` (`60/40` weights), `10%` Luck-Circle revisit logic, `5`-slot Shop, room-to-room backdrop/cutout swapping, and render the other 4 room backdrops (`Spawn`, `Shop`, `Boss`, `BSOD/Secret`).
- [x] **M4 — Close & Implement Items & Pickups (`items.md`, `pickups.md`):** `DONE` (Populated `GameDB.gd` with all 25 items + 6 pickups + 8 enemies/bosses; wired `RunState.add_item`/`use_pickup`, `cat <code>`, `inv`, `*use`, and `debug --give`).
- [ ] **M5 — Close & Implement Combat & Enemies (`enemies.md`):** `SPEC CLOSED — READY FOR CODE`
  1. Populate `GameDB.gd` with 4 regular enemies + 4 bosses (`Rust Warden`, `Null Auditor`, `Motherly Figure`, `Win95 BSOD`).
  2. Implement turn loop, enemy intents, tactical syntax counters, boss minigame twists, and post-combat rewards.
- [ ] **M6 — Close & Implement Characters, Story & BSOD Secret (`characters.md`, `story.md`):** `OPEN`
  1. Grill & lock 5-state attitude, 10+5 scenes, talk tradeoffs, secret battle codes, intro/ending.
  2. Implement character scene indexing, persistent karma, and Win95 BSOD save-scum secret battle (last).

---

## 6. Agent Change Log

- **2026-12-01:** Completed M4 (`GameDB.gd` populated with 25 items, 6 pickups, 8 enemies/bosses; `RunState.gd` stat deltas + pickup usage; `TerminalUI.gd` `cat <code>`, `inv`, `*use`, `bios` in-terminal setup, `q:`/`exit` confirmation); built 6-stage slot-based room population system (`scripts/rooms/slot_system/*`, `data/rooms/{slots,items}.json`) and `chafa` wall-decal pipeline (`tools/chafafy_folder.*`, `assets/pngs_chafa/`).
- **2026-11-29:**
  - **CLOSED** [ParabolanDust_Visual_Categories_Spec.md](ParabolanDust_Visual_Categories_Spec.md) (5/5 visual categories locked from `references/` + `Frame 4`/`Frame 5`).
  - **CLOSED** [ParabolanDust_Rooms_Grill_Me.md](ParabolanDust_Rooms_Grill_Me.md) (4/4 room decisions locked: `60/40` locked room, `10%` leftovers-only Luck-Circle, `5`-slot Shop, `5` pre-rendered backdrops).
  - **IMPLEMENTED (M1):** Switched Godot renderer to `gl_compatibility`/`opengl3`; rendered `room_rust_office_backdrop.png`, `prop_barrel.png`, `pickup_can_rusted.png`, and `maintablet_pixel.png` via Blender; extracted distinct Godot scenes (`Main`, `RoomStage2D`, `Tablet3D`, `TerminalUI`, `CenterObject2D`, `Pickup2D`); added bold `consolab.ttf` with zero support text; added terminal-only `4:3`/`16:9` aspect switching (`Settings.gd`, `ViewportFrame.gd`, `CommandParser.gd`, `TerminalUI.gd`).
  - **CLOSED** [specs/pickups.md](specs/pickups.md) & [specs/items.md](specs/items.md) (6 pickups incl. `ptr` +7 chars & `5–10` coins/enemy; all 25 items locked: 10 Stat-Up Passives, 5 Active `1/room` items, 10 Mechanics Passives).
  - **CLOSED** [ParabolanDust_Terminal_Syntax_Grill_Me.md](ParabolanDust_Terminal_Syntax_Grill_Me.md) & [specs/actions.md](specs/actions.md) (5/5 syntax rules locked: mode-gated `$`/`#`/`*`/`@` sigils, long+short aliases, `@end <kw>`, `@quit`/`@exit`, max-3 pipe sum/multiply).
  - **CLOSED** [specs/enemies.md](specs/enemies.md) (4 regular enemies, 2 floor bosses, `Motherly Figure`, `Win95 BSOD` stats, turns-to-kill pacing, and 4 terminal minigame mechanics locked).
  - **INFRA & ASSETS:** Added Godot `4.7.2` CI/CD (`.github/workflows/ci-godot.yml`, `.github/pull_request_template.md`, `.github/dependabot.yml`) as mandatory game dev setup (Invariant #6); rendered 4 remaining room backdrops (`spawn`, `shop`, `boss`, `bsod`) + `.blend` files via Blender 5.3.
  - **CREATED** this master tracker (`docs/AGENT_DEMO_MASTER_TRACKER.md`).
