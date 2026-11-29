# Parabolan Dust — Deep Game Design Grill-Me Session

> **Purpose:** Lock the *feel, balance, psychology, pacing, and buildcraft* of **Parabolan Dust** so it plays like a tight 8.8/10 roguelike rather than a punishing typing test.
> **Baseline Design Rating:** **5.4 / 10 (As-Is)** → **8.8 / 10 (Target)** ([Scorecard](ParabolanDust_Council_Analysis_and_Checks.md#L166)).
> **How to use:** Reply with option letters (`A`, `B`, `C`) or `"All recommended"` per section. Each question targets a specific design flaw or opportunity found in the Council audit.

---

## Section 1. The Moment-to-Moment Loop & Player Agency (Design Score: 5.0 → 9.0)

### GD-1.1 — What Is the Real Player Skill? (Calculation vs. Expression)
Right now, `Room.current_status` grades you against a `best` damage benchmark. If there is only 1 mathematically optimal command each turn, combat becomes a repetitive calculator test rather than a strategic roguelike.
- **Options:**
  - **A (Recommended — Multiple Paths to `Best`):** `Best` Rank triggers not just from max raw damage, but from **Tactical Mastery**: (1) exceeding the turn's `best` damage threshold, **OR** (2) exploiting the enemy's intent weakness/tactical rule, **OR** (3) landing a 2+ stage item synergy. That rewards creative builds, not just brute-force math.
  - **B (Pure Damage Benchmark):** Only raw damage compared to `best_dmg` advances Rank; utility/synergy turns only preserve Rank.
- **Answer:** 

### GD-1.2 — Turning the 30-Character Cap into Fun Strategy (Not Word-Length Punishment)
If `feather` (7 chars) and `rot-apple` (9 chars) have different lengths, players might feel punished for picking cool items with longer names.
- **Options:**
  - **A (Recommended — Compression as Progression):** Keep all base item slugs short (`3–7` ASCII chars), **AND** design Passive Items + Rank rewards around *syntax compression* (`Shortener Chip` lets verbs be 2 letters; `Alias Slot` binds any item to `$1`; `Echo` repeats a stage for 2 chars `|!`). Building a 5-effect combo that fits in 28 characters becomes the core dopamine hit.
  - **B (Uniform 3-Char Codes):** Every item has an equal 3-char ID (`-i01`, `-i02`) so string length never varies between items.
- **Answer:** 

### GD-1.3 — The `Enter` → `end turn` Psychology
Why does the player have to end their turn manually after spending their 1 action? If nothing meaningful can happen in that gap, it feels like busywork.
- **Options:**
  - **A (Recommended — Tactical Read & Free Utility Window + `et` Shortcut):** Keep the pause after `Enter` so players can watch the result log and **see if they broke the enemy's intent** (and run free `look` / `catalog` / `hp` checks), while binding `et` or `Shift+Enter` (or double-`Enter` on empty input) to finish the turn in 1 instant beat.
  - **B (Auto-Yield in Combat):** In combat, `Enter` executes your action, plays a 1.0s telegraph animation, and enemies act automatically. Manual `end turn` is removed.
- **Answer:** 

### GD-1.4 — Stalling & Healing Loops
In turn-based roguelikes where `heal` and `defend` preserve Combo/Rank, players often stall weak enemies for 20 turns to heal back to 100 HP before the boss.
- **Options:**
  - **A (Recommended — Enemy Escalation / Enrage Clock):** Every enemy has a soft **Impatience** counter (e.g., after Turn 4, enemy intent gains `+25%` damage per turn, or Purveyor/Nowhereland's corruption shrinks your char limit by `-2` per extra turn). You can't infinitely farm or stall.
  - **B (Consumable-Only Healing):** `heal` always requires a finite consumable (`apple`, `medkit`) or a once-per-room Active Item cooldown, making infinite stalling impossible.
  - **C (Both A and B — Recommended for Tightest Balance):** Finite healing + soft turn-4 enemy escalation.
- **Answer:** 

---

## Section 2. Roguelike Buildcraft & The 40-Item Archetype Design (Design Score: 4.5 → 8.5)

### GD-2.1 — Replacing Boring "+5 ATK" Stat-Sticks in the 20 Stat-Up Items
Pure stat-ups (`+5 Attack`, `+10 HP`) don't change how you type or play.
- **Options:**
  - **A (Recommended — Tradeoff & Conditional Stat Items):** At least half of the 20 Stat-Up items include **build-defining tradeoffs or triggers** (e.g., *"Glass Terminal: +8 Attack, -20 Max HP"*, *"Verbose Core: +12 Special, -4 Char Limit"*, *"Combo Capacitor: +3 Attack per Rank tier above Regular"*).
  - **B (Simple Flat Stat-Ups):** Keep the 20 Stat-Up items as straightforward `+HP`, `+ATK`, `+Endurance`, `+Char Limit` upgrades to keep math simple.
- **Answer:** 

### GD-2.2 — Defining 3 Core Build Archetypes for the Demo
Great roguelikes let players discover distinct archetypes across runs. Should we balance our 15–40 items around **3 clear archetypes**?
- **Proposed Demo Archetypes:**
  1. **The Code-Golfer (Pipe Combo):** Stacks Passive Alias/Shortener items + multi-stage `|` synergies (`knife | salt | echo`). Low base stats, massive 3-stage burst.
  2. **The Heavy Parser (One-Shot Tank):** Trades Char Limit for high `Attack` / `Endurance` / `Special`, using single heavy commands (`attack j -i hammer`) that ignore enemy multi-pipe traps.
  3. **The Social Engineer (Pacifist / Karma):** Builds `Versatility` and NPC Karma to tame enemies (`talk r -w bell -i apple`), bribe/bypass threats, and unlock Secret Entrances.
- **Question:** Confirm these 3 build archetypes as the design compass for all items and encounters.
- **Answer:** 

### GD-2.3 — Loot Pacing & Dead-Draw Prevention
In a 13-room run, if RNG gives you zero Active Items or zero Keys, you can hit a mathematical brick wall.
- **Options:**
  - **A (Recommended — Guaranteed Archetype Draft + Shop Safety Net):** After every Combat Room, offer a **choose 1 of 3** reward (or 1 Item + Pickups), and guarantee Purveyor's Shop always stocks at least 1 `key`/`pick` and 1 healing pickup.
  - **B (Pure Random Drops):** Fixed room loot tables with no player choice.
- **Answer:** 

---

## Section 3. Enemy Design, Tactical Difficulty & Rank Psychology (Design Score: 4.5 → 8.5)

### GD-3.1 — Fixing the "Tank Rank to `Ultrastink`" Exploit
If high Rank makes enemies stronger, players are incentivized to purposefully fail commands before a boss to lower Rank.
- **Options:**
  - **A (Recommended — Player Power > Enemy Scaling + Rank-Gated Rewards):** Enemy HP/DMG **never** scales down at negative Ranks. Instead, high Rank (`Better` → `Superstrong`) gives **huge player offense/defense bonuses + bonus Dust/rare loot**, while only adding *optional* tactical spice (or extra score) rather than punishing HP bloat.
  - **B (Rank Resets at Boss Doors):** Rank resets to `Regular` before each Level Boss, removing pre-boss tanking entirely (overrides run-long Rank slightly for bosses only).
- **Answer:** 

### GD-3.2 — Enemy Variety: Designing 5 Distinct Demo Enemies Around Terminal Mechanics
Instead of "Goblin with 20 HP" vs "Orc with 40 HP", each demo enemy should teach or test one terminal concept (`GLOS-106`):
- **Proposed 5-Enemy Roster:**
  1. **Fluffy Rabbit (`[r]`):** *Bait & Punish.* Looks harmless (`0 DMG` turn 1), then charges `18 DMG` unless interrupted by `defend` or a 2-stage pipe. Can be tamed via Lost Pair A's secret word!
  2. **Static Hound (`[h]`):** *Pipe Armor.* Ignores single-command hits; takes double damage from `2+` piped commands.
  3. **Syntax Leech (`[l]`):** *Buffer Jam.* Shrinks your character limit (`30 → 20`) until you use `-i` or kill it; punishes players who rely on long commands.
  4. **Echo Mimic (`[m]`):** *Verb Lock.* Copies and reflects whatever offensive verb you used last turn unless you switch tactics (`attack` → `use -i bomb` or `talk`).
  5. **The Warden / Mean Veteran (`[w]`):** *Flag Counter.* Punishes `-i` item usage on armored turns (telegraphed in logs: *"Warden raises Anti-Item Ward"*), forcing pure base-verb + `defend` turns.
- **Question:** Approve this 5-enemy tactical roster for the demo.
- **Answer:** 

---

## Section 4. Pacing, Tension Curve & Ouroboros Meta-Loop (Design Score: 7.0 → 9.0)

### GD-4.1 — Target Run Time & Death Pacing
Your Vision targets a **40–60 minute demo** with "a few retries" to unlock the Motherly Figure final boss.
- **Options:**
  - **A (Recommended — 15–20 Min Loop, 3 Loops to True Ending):**
    - *Loop 1 (~12–15 min):* Tutorial + Act 1 + Level Boss 1 (player likely dies in Act 2 or to Boss 2, meets Lost Pair A, earns first Meta-Upgrade & Purveyor commentary).
    - *Loop 2 (~15–20 min):* Stronger Terminal + Karma memory unlocks shortcuts/Lost Pair B → beats Boss 2, unlocks Final Boss milestone.
    - *Loop 3 (~20 min):* Full run confronting **The Motherly Figure** + Demo Cliffhanger.
  - **B (Single 45-Minute Marathon Run):** Designed to be beaten in 1 long attempt.
- **Answer:** 

### GD-4.2 — Irreversible Choices: Hardship vs. Soft-Lock Protection
"No way back" + irreversible choices feel tense—unless a player accidentally soft-locks a run (e.g., spends their last Bomb and has no Key at a mandatory locked door).
- **Options:**
  - **A (Recommended — Never Hard-Lock Main Path):** Locked doors on the **main critical path** always have either a fallback brute-force option (`attack door` costing HP/Rank) or a guaranteed Key/Pick earlier in the Act. Keys/Bombs/Lockpicks are strictly for **bonus treasure/secret/shortcut doors** or avoiding HP/Rank costs!
  - **B (True Dead-End Failure):** Running out of Keys/Bombs at a locked door forces an early loop death/retreat.
- **Answer:** 

### GD-4.3 — The Save-Scum Secret Event: Rewarding Curiosity Without Encouraging Exploits
If force-quitting on an irreversible choice triggers a secret Purveyor Fourth-Wall Event + Achievement, players will do it intentionally at least once.
- **Options:**
  - **A (Recommended — One-Time Secret + Diminishing Glitch Tax):** The **first** time you interrupt a choice save, Purveyor triggers the funny Fourth-Wall Glitch Event + Achievement + unique Glitch Item. Repeat save-scums in the same profile apply a stacking `Corrupted` debuff (`-2 Char Limit` for the run) so it's a fun Easter egg, not an infinite reroll exploit.
  - **B (Always Triggers Purely as Joke/Warning):** No mechanical debuff; Purveyor just scolds you and resumes the exact state before the quit.
- **Answer:** 

---

## Section 5. Game Feel ("Juice"), Onboarding & Clarity (Design Score: 5.0 → 8.5)

### GD-5.1 — The 60-Second Onboarding Hook (Tutorial Room)
Players decide whether to refund or keep an indie game in the first 3 minutes.
- **Proposed 3-Beat Opening Sequence:**
  1. **Beat 1 (Hook):** Wake up in Nowhereland at a flickering CRT terminal. A cute, fluffy rabbit hops into the room. Log: `[r] Fluffy Rabbit stares innocently.`
  2. **Beat 2 (Guided Action):** Prompt teaches `look` (free) → `attack r` → `et` (`end turn`). The rabbit's eyes turn red and it *almost* rips you apart (`1 HP` scripted survive or Purveyor blocks it), instantly establishing the dark-humor tone!
  3. **Beat 3 (Rule Lesson):** Purveyor introduces the 30-char counter, shows how a live red typo warning works, and explicitly warns that incomplete commands will cost your turn and Rank from Room 2 onward.
- **Question:** Approve this 3-beat "Killer Rabbit" opening tutorial hook.
- **Answer:** 

### GD-5.2 — Making Text Combat Feel Kinetic ("Audio-Visual Juice")
What happens on screen during the 0.5 seconds after you press `Enter`?
- **Proposed Juice Checklist (Must-Have for Demo):**
  1. **Sequential Pipe Beat:** Each stage of a 3-part pipe (`cmd1 | cmd2 | cmd3`) fires with a `0.18s` rhythm stagger + rising pitch audio blip (like *Balatro* score mults!).
  2. **Rank Aura Shift:** Terminal phosphor hue + subtle CRT hum/music intensity shifts at `Better` (amber/gold), `Powerful` (cyan/electric), `Superstrong` (neon/glitch), and `Ultrastink` (sickly green/flicker).
  3. **Damage Pop & Portrait Flinch:** Enemy ASCII/2D sprite flashes white, shakes, and pops a floating `-18` number above its frame.
- **Question:** Confirm these 3 kinetic feedback pillars for the Godot CRT interface.
- **Answer:** 
