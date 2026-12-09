# Parabolan Dust (`v0.1.5-demo`) — Koster Craft Critique

> **Method:** Craft Critique (Koster Method — 8 separated layers, alignment check before fun).  
> **Grounded in:** `CommandParser.gd`, `GameplayLoop.gd`, `RunState.gd`, `TerminalUI.gd`, `Tablet3D.gd`, `RoomStage3D.gd`, `FlatHub3D.gd`, `IntroSequenceData.gd`, `AudioManager.gd`.  
> **Date:** 2026-12-09

---

## 1. The Skeleton (Fiction Stripped)

**Confident read:** Moment-to-moment, the player types short ASCII strings into a 2D text buffer rendered onto a 3D quad, constrained to **≤ 30 non-space characters per turn**, optionally chained with `|` (max 3 segments), and terminated with `;`. Between rooms, a turn-free state lets the player type inspection/inventory/dialog/shop strings and pick an exit (`enter <dir>`), decrementing three hidden/visible meters (Hunger, Thirst, Coffee). Pressing `Alt` rotates the quad 180° to a mouse-drawn scratchpad whose strokes persist across resets at 20% opacity. On boss rooms, the text buffer is temporarily replaced by a distinct minigame input surface: a 2D desktop click-puzzle (Minesweeper/Paint/Solitaire), mouse-stroke character recognition, a 4-lane timed arrow rhythm chart, or a 4-room directional text chase. After a loop ends, the player walks a small 3D room in first-person (`WASD` + mouse look + `E`) to reset timers/coffee and trigger the next loop.

---

## 2. Reading the Systems

**Confident read:**
- **Possibility space:** Unusually wide for a turn-based roguelike. Players can solve combat via standard verb piping (`foc | atk -i oil`), run-unique verbs (`pulse`, `siphon`, `surge`, `mirror`, `vortex`, `static`, `void`, `echo`), filesystem mutation (`ls`, `cat`, `worm` ±1..3 edits, `sudo` root overrides), or inline `py`/`cpp` scripts.
- **Consequential vs. cosmetic choices:** Character-budget math, verb repetition (`command_memory` penalty), enemy tactical constraints (`verb_lock`, `wire_cut_lock`, `forbidden_key`), and NPC attitude (`-2..2` persisting across floors) carry real mechanical weight. Conversely, the OS boot choice (`NOWHERE-DOS` vs. `PARABOLAN-UNIX`) is cosmetic flavor.
- **Exploitability / tension leaks:** `FREE_COMMANDS` in `CommandParser.gd` exempts `use`, `sudo`, `worm`, `py`, `cpp`, `inspect`, and `cat` from the 30-char limit and turn consumption. Without tight gating on item ownership and 1/room limits, free commands can deflate the core character-budget tension; conversely, `command_memory` and `forbidden_key` force genuine adaptation.
- **Skill rewarded:** Concise expression (code-golfing within 30 chars), pattern recognition of enemy rules, resource timing (coffee/hunger/thirst + consumables), and rapid context-switching during meta-bosses.
- **Mental model progression:** Strong in the core terminal (Meowbert's tutorial explicitly builds `look` → `inspect` → `talk` → `inv`/`st -i` → `foc | atk -i oil` → `;` → `Alt` back-of-tablet notes), then sharply resets whenever a meta-boss swaps genres (Minesweeper/OCR/FNF).

---

## 3. What the Systems Are *For* (Guess About Intent)

**Guess about intent:** Rather than chasing pure power fantasy or retention-grind loops, the systems appear designed to **reward cleverness, rule-bending, and suspicion of the interface itself**.
- **Signals:** The 30-char ceiling + `|` piping rewards compression over brute stats; `worm` and `sudo` literally let players edit `/room/enemy.stat` or override rules; `command_memory` punishes autopilot spam; and the 20%-faded tablet back assumes the player is an investigator carrying institutional knowledge across loops. The genre-breaking bosses (Win95 BSOD, Pencil-on-Paper) signal an intent to **make the player distrust the stability of the game container**—turning the UI itself into the adversary.

---

## 4. Game Feel (Separate from Fiction)

**Confident read:**
- **Strengths:** Tactile hardware framing (`Tablet3D` zoom with `Ctrl +/-`, instant `Alt` 180° flip, freehand mouse scratching on the back, VHS pause freeze with CRT static and shutdown hum) gives mundane text entry physical weight. The Meowbert wake-up tutorial (eyelid blink + floor-to-standing camera rise + step-by-step live coaching) teaches the terminal cleanly once reached.
- **Shortfalls against Step 3's intent:**
  1. **Pre-gameplay friction:** Booting forces CRT disclaimer → OS select → 84-second timed intro → DVD screensaver / tutorial before free play, starving immediate agency.
  2. **Silent feedback gaps:** 7 core SFX hooks in `AudioManager.gd` (`defend_block`, `enemy_death`, `player_death`, `bsod_crash`, `shop_buy`, `door_locked`, `tablet_zoom`) are empty placeholders—dulling combat punctuation and the shock of the BSOD hijack.
  3. **Input-mode cliffs:** Jumping from crisp keyboard typing into mouse-drawn OCR (`PencilPaperBoss.gd`) or 4-lane rhythm (`FnfRhythmBattle.gd`) introduces fragile, hardware-sensitive feel (especially on laptop trackpads) that doesn't inherit the terminal's precision.
  4. **Syntax intimidation:** Mode sigils (`*`, `$`, `#`), `-i` flags, and `|` piping feel sharp once learned, but plain-word affordances aren't always visible on-screen during live turns.

---

## 5. The Experience Layer

**Confident read:**
- **Art & atmosphere:** The 360×270 pixelated 3D rooms (`memory_pixelate.gdshader`), DOOM-style 2D enemy/NPC cutouts, glossy floor puddles, CRT curvature, and low-HP red vignette create a genuinely cohesive late-90s liminal-horror / fever-dream aesthetic.
- **Audio:** Strong musical identity—BPM-reactive ASCII borders (`BeatAsciiBorder.gd`), dynamic deprivation/low-HP tracks (`badhabit.ogg` when starving, `onvergeofdeath.ogg` below 35% HP), and diegetic PC boot/shutdown hums.
- **Writing:** Uneven by literary/prose standards. Character beats (Meowbert's playful urgency, the Depressed Door threatening `rm -f /room/door`, the meta-joke rare intro about Steam sales) have sharp comedic personality. However, the normal intro (`IntroSequenceData.gd`) contains noticeable ESL/typo rough edges (`"long gone contry"`, `"for a thousands of years"`, `"of what he done"`, `"from no one could return"`), which undercuts the solemn tone it aims for.
- **Pacing:** Front-loaded with an 84-second passive text scroll before the player gets to touch anything.

---

## 6. What the Experience Is *For* (Guess About Intent)

**Guess about intent:** The experience layer reaches for a **hybrid of impositional uncanny-comedy** (deliberately springing shock/laugh set-pieces like the fake Win95 BSOD, the depressed door, and the Steam-sale rare intro) **and expressive personal-artifact play** (letting players scribble their own clues on the tablet back that ghost across future loops, and return to a quiet, tired late-night apartment between runs). The emotional target is **legible**: *late-night, slightly cursed, self-aware retro-PC dread mixed with absurdist humor* (in the lineage of *Inscryption* / *Pony Island* / *Hypnospace Outlaw*).

---

## 7. Layer Alignment Check (The Core Insight)

| Layer | Intent (Guess) | Reality (Observed) |
|---|---|---|
| **Systems** | Reward cleverness, compression, rule-bending, and UI distrust | Core terminal + filesystem + 20% ghosted tablet back deliver this brilliantly; genre-swap minigames break the learned mental model |
| **Experience** | Late-night cursed-PC dread + self-aware absurdist meta-comedy | Visual/audio identity & meta-bosses land hard; 84s passive intro, typos in normal intro, and 7 missing SFX weaken the punch |

- **Where layers harmonize (True Craft Wins):**
  1. **The 20%-faded Tablet Back (`Tablet3D.gd` + `RunState.gd`):** A mechanical memory aid *is* the Ouroboros theme—your own past handwriting haunting future loops.
  2. **World-as-Filesystem (`WorldFilesystem.gd`):** Using `ls`/`cat`/`worm`/`sudo` turns "the world is a broken computer" from flavor text into an actual verb.
  3. **Hunger/Thirst/Coffee + Low-HP Audio (`AudioManager.gd`):** Deprivation degrades both your character budget (coffee ≤ 30 cuts 4 chars) and the soundtrack (`badhabit.ogg`), making exhaustion tangible.
  4. **Win95 BSOD Boss (`Win95BsodDesktop.gd`):** The UI container itself crashing into Minesweeper/Paint/Solitaire perfectly fuses "distrust the rules" with cursed-PC humor.
- **Where layers clash (Mismatches to Fix):**
  1. **Solemn, typo-heavy 84s Normal Intro vs. Snappy Cursed-PC Comedy:** The game's real voice is sharp, weird, and interactive; forcing 84 seconds of passive, unedited fantasy prose (`"warrior in a long gone contry"`) before gameplay misrepresents the game's best identity.
  2. **Genre-Swap Bosses (`PencilPaperBoss`, `FnfRhythmBattle`) vs. Terminal Mastery:** After teaching players to love 30-char compression and piping, suddenly demanding mouse handwriting OCR or 4-lane arrow timing feels disconnected from the skill tree—and punishes trackpad/low-end users.
  3. **Silent Impact Moments vs. Tactile Hardware Fantasy:** Having a physical 3D tablet and fake OS crash with zero audio on `bsod_crash`, `enemy_death`, `player_death`, and `defend_block` breaks the tactile illusion right at the climax.

---

## 8. Fun & Audience Fit

**Prediction:** For **dev/Linux/retro-PC players, *Inscryption*/*Pony Island* fans, and streamers**, *Parabolan Dust* has rare breakout potential—its best hooks (piping combat in 30 chars, `sudo`/`worm` filesystem hacks, the fake Win95 BSOD, and ghosted tablet-back notes) are genuinely original and deeply clippable. For **general indie players**, fun currently hinges on whether they survive the first 3 minutes without bouncing off the 84-second intro, unedited prose, or terminal syntax intimidation.

---

## Synthesis

*Parabolan Dust*'s strongest craft lives in the rare alignment between its **physical 3D tablet / filesystem mechanics** and its **cursed-PC Ouroboros theme**—the game is at its best when the computer itself is the puzzle. Its weaknesses aren't a lack of ideas; they are **friction at the front door** (84s intro + typos), **missing tactile audio** (7 silent SFX hooks), and **skill-tree whiplash** in non-terminal minigames (handwriting OCR / rhythm).

---

## Saved Action Lists

### What Is Likeable (Keep & Amplify)
1. **30-char `|` piped terminal combat + `command_memory`:** Tight, clever, code-golf-like turn puzzle with real tactical depth.
2. **Physical 3D tablet + 20%-ghosted back scratchpad:** Tactile, memorable, and thematically fused with the loop structure.
3. **World-as-Filesystem (`ls`/`cat`/`worm`/`sudo`) + `py`/`cpp`:** Genuine rule-bending novelty almost no other roguelike has.
4. **Win95 BSOD Boss & Depressed Door (`rm -f /room/door`):** Peak cursed-PC meta-comedy and natural viral moments.
5. **Pixelated 360×270 3D rooms + FlatHub3D + reactive audio (`badhabit.ogg`, `onvergeofdeath.ogg`, BPM ASCII borders):** Cohesive, unmistakable mood.

### What Could Be Changed (Highest-Impact Fixes)
1. **Tighten & proofread the Normal Intro (`IntroSequenceData.gd`):** Fix grammar/typos (`contry` → `country`, `for a thousands of years` → `for a thousand years`, `of what he done` → `for what he'd done`, `from no one could return` → `from which no one could return`) and show a visible `[SPACE / ENTER to skip]` hint immediately.
2. **Wire all 7 empty SFX placeholders (`AudioManager.gd`):** Prioritize `bsod_crash`, `enemy_death`, `player_death`, and `defend_block`, then `shop_buy`, `door_locked`, and `tablet_zoom`.
3. **Lower non-coder turn-one friction (`TerminalUI.gd`):** Show 3 plain-word starter commands visibly on-screen in early rooms so non-programmers aren't intimidated by `*`/`$`/`#` and `|`.
4. **Add keyboard fallback / forgiveness to `PencilPaperBoss` & `FnfRhythmBattle`:** Prevent trackpad OCR frustration or weak-PC timing desyncs from softlocking players who came for the terminal roguelike.
5. **Re-check `FREE_COMMANDS` balance (`CommandParser.gd`):** Ensure `use`, `sudo`, and `worm` stay tightly bounded by inventory/1-per-room caps so they enhance rather than bypass the 30-char tension.
