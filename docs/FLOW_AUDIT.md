# Parabolan Dust (`v0.1.5-demo`) — Game Design Flow Audit

> **Method:** Game Design Flow Audit (temporal challenge-vs-skill curve, breakpoints, segment sensitivity, and minimal fix).  
> **Date:** 2026-12-09

---

## Audit Target
- **Audit target:** End-to-end demo loop (Boot → Disclaimer → Intro → Meowbert Tutorial → Floor 1–2 Rooms → Meta-Bosses → `FlatHub3D` → Loop #2 re-entry).
- **Player segment:** Primary = retro-PC / dev / *Inscryption*-style roguelike players; Secondary = cold TikTok/Reels/itch.io visitors (mixed technical literacy).
- **Relevant timeline:** First 30 seconds through Loop #2 re-entry (~20–35 minutes total).

---

## Flow Curve Summary
- **Overall shape:** **Flat-zero waiting room → strong guided climb → jagged skill-cliff spikes → flat mid-room repetition → high-friction genre-swap cliffs → soothing decompression hub.**
- The core terminal combat loop (30-char budget + `|` piping + `command_memory`) has an unusually healthy flow curve once entered. The biggest flow breaks happen **before gameplay starts** (boredom/drop-off during the 84s passive intro) and **when meta-bosses abruptly replace keyboard logic with unrelated input skills** (anxiety/frustration spikes on OCR & rhythm).

---

## Phase Breakdown

| Phase | Key challenge | Expected player skill | Likely state |
|---|---|---|---|
| **First 30 seconds** (Boot → Disclaimer → Intro) | Waiting passively through CRT disclaimer + 84s timed text scroll (no visible skip hint) | Zero agency required | **Boredom / Drop-off** |
| **First 5 minutes** (Meowbert Wake-Up Tutorial) | Learning `look`, `inspect`, `talk`, `inv`, `st -i`, `foc \| atk -i oil`, `;`, and `Alt` tablet flip | Guided step-by-step via live Meowbert prompts | **Flow** |
| **Early Floor 1** (Rooms 1–3, first fights & shop) | Recalling syntax without Meowbert's step prompts; managing 30-char limit + 3-enemy targeting codes + Hunger/Thirst/Coffee | Low-to-moderate system comprehension; still forming syntax muscle memory | **Mild Anxiety** (non-coders) / **Flow** (devs) |
| **Mid-run** (Floor 1 late → Floor 2 rooms) | Repeating standard `foc \| atk` loops while juggling `command_memory` penalties, `ls`/`cat`/`worm`, and `badhabit.ogg` deprivation | Comfortable with 30-char compression and item piping | **Flow → Mild Boredom** (if `FREE_COMMANDS` / `sudo` trivialize fights) |
| **Meta-Bosses** (Win95 BSOD, Pencil OCR, FNF Rhythm, Door Chase) | Sudden genre swap: Minesweeper/Paint/Solitaire, mouse handwriting OCR, 4-lane arrow timing, directional chase | High in terminal syntax; **untested** in trackpad OCR / rhythm timing | **Anxiety / Whiplash** (OCR & FNF) / **Delighted Flow** (BSOD & Door) |
| **Loop End & FlatHub3D** (`FlatHub3D` → Loop #2) | First-person walking, brewing coffee, checking laptop/props, stepping back through Front Door with 20%-ghosted tablet back | Low mechanical stress; high curiosity & reflection | **Recovery / Flow** |
| **Return-Player Re-entry** (OS Select → DVD Screensaver → Continue) | Navigating OS boot → Intro → DVD screensaver → Menu → Continue | Familiar with game; wants immediate run start | **Mild Boredom** (too many boot gates on repeat launches) |

---

## Critical Breakpoints

1. **Breakpoint 1 — The 84-Second Passive Intro Wall (`TerminalUI.gd` / `IntroSequenceData.gd`):**
   - **Why flow breaks:** Skill and challenge are both zero for 84 seconds, with no visible skip prompt on screen. Cold traffic mistakes it for a non-interactive cutscene or hang and closes the app.
2. **Breakpoint 2 — Tutorial-to-Room-1 Hand-off (`MeowbertTutorialOverlay.gd` → `RoomStage3D`):**
   - **Why flow breaks:** Meowbert coaches every single command during the tutorial, then vanishes when Floor 1 starts—while 3-enemy rooms, mode sigils (`*`/`$`/`#`), `command_memory`, and Hunger/Thirst/Coffee all activate simultaneously.
3. **Breakpoint 3 — Silent Combat & Crash Punctuation (`AudioManager.gd`):**
   - **Why flow breaks:** Flow depends on immediate, legible action-feedback loops. Missing SFX on `defend_block`, `enemy_death`, `player_death`, and `bsod_crash` breaks the rhythmic feedback of typing → impact.
4. **Breakpoint 4 — Unannounced Input-Mode Cliffs (`PencilPaperBoss.gd` & `FnfRhythmBattle.gd`):**
   - **Why flow breaks:** Asking a keyboard-terminal player to suddenly draw recognizable letters with a laptop trackpad or hit 4-lane rhythm timings introduces mechanical execution anxiety completely disconnected from the skills the game taught.
5. **Breakpoint 5 — Returning-Player Boot Friction (`StartupPhase.OS_SELECT` → `INTRO_PLAYING` → `DVD_SCREENSAVER` → `STARTUP_MENU`):**
   - **Why flow breaks:** Players who already finished the tutorial still have to click through OS Select, skip the intro, press a key on the DVD screensaver, and pick Continue—delaying re-entry momentum.

---

## Skill vs Challenge Analysis

- **Primary skill axes tested:**
  1. **System comprehension & compression (Core):** Fitting optimal verb chains (`foc | atk -i oil`) into 30 non-space chars while avoiding `command_memory` repeats.
  2. **Tactical adaptation:** Reading enemy rules (`verb_lock`, `wire_cut_lock`, `forbidden_key`) and exploiting `/room/*` files with `worm`/`sudo`.
  3. **Resource pacing:** Balancing Hunger, Thirst, Coffee (≤ 30 cuts char budget by 4), HP (< 35% triggers verge audio), and coins.
  4. **Unrelated execution spikes (Misaligned):** Mouse/trackpad handwriting OCR (`PencilPaperBoss`) and 4-lane timing (`FnfRhythmBattle`).
- **Diagnosis:** Challenge and skill scale cleanly across the terminal roguelike core, but **two front-end bottlenecks** (passive intro + sudden syntax recall) and **two abrupt execution cliffs** (OCR + rhythm) push players out of the flow channel before mastery settles.

---

## Segment Sensitivity

- **Dev / Linux / Retro-PC Players:** Enter flow fastest (syntax feels playful, `|`/`sudo`/`py` sparks immediate curiosity), risk mid-run boredom only if `FREE_COMMANDS` (`use`/`sudo`/`worm`) let them bypass 30-char pressure.
- **Non-Coder / TikTok Indie Players:** Highest anxiety spike in Rooms 1–2 (sigils + 30-char limit + 3 enemies) and highest drop-off during the 84-second intro.
- **Low-End Laptop / Trackpad Players:** Most vulnerable to frustration in `PencilPaperBoss` (trackpad OCR) and `FnfRhythmBattle` (frame-time/input latency).

---

## Five Comments & Recommendations

1. **Eliminate the 0-to-30s boredom cliff:** Add an immediate, visible `[SPACE / ENTER: Skip]` prompt to the 84s intro and let returning players boot straight to `STARTUP_MENU` (with OS Select / Intro accessible from BIOS or a menu item).
2. **Bridge the Tutorial → Floor 1 syntax drop-off:** Keep a compact 1-line starter cheat bar (`look | atk | def | use | help`) visible on the bottom of the terminal for the first 2 rooms of Floor 1, fading out once the player clears Room 2.
3. **Restore combat & meta-boss feedback cadence:** Wire the 7 empty SFX hooks (`bsod_crash`, `enemy_death`, `player_death`, `defend_block`, `shop_buy`, `door_locked`, `tablet_zoom`) so every command has instant tactile audio confirmation.
4. **Smooth the Pencil & Rhythm boss skill cliffs:** Add a forgiving keyboard fallback (or wider stroke/timing tolerance + clear telegraphing) in `PencilPaperBoss` and `FnfRhythmBattle` so trackpad/low-end players stay challenged without rage-quitting.
5. **Protect mid-run tension in `CommandParser.gd`:** Keep `FREE_COMMANDS` (`use`, `sudo`, `worm`) strictly capped per room/inventory so veteran players still have to solve the 30-char compression puzzle instead of coasting on autopilot.

---

## Minimal Fix
- **Add a visible `[SPACE / ENTER to skip]` hint on the intro + a 1-line starter command footer (`look | atk | def | use | help`) during Floor 1 Rooms 1–2.** One tiny UI change removes both the #1 boredom drop-off (intro wall) and the #1 early anxiety spike (post-tutorial syntax blanking).
