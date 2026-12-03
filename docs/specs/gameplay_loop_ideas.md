# Gameplay Loop, Filesystem World & Boss Ideas Backlog (`gameplay_loop_ideas.md`)

> **Status:** LOCKED — All 5 Grill-Me topics finalized (2026-12-03). Ready for phased implementation.

---

## 1. Free-Time Zones & NPC Behavior (LOCKED)
- **Action budget:** Turn-free exploration — unlimited `*` / `#` actions until `*enter next`.
- **NPC persistence:** Persistent state across floors — NPCs remember choices and appear in new rooms/meetups.
- **Room inspection:** Terminal-only inspection (`*look` / `*inspect`) — the 3D room is visual backdrop only.
- **Activities:** Talking, shopping, and terminal inspection (no extra hub mini-activities required).

---

## 2. World-as-a-Filesystem Mechanic (LOCKED)
- **Core Concept:** The game world is modeled like a Unix/DOS filesystem (e.g., `/room/enemy.stat`, `/inv/item.cfg`).
- **Read vs. write scope:** Current room + inventory readable (`/room/*`, `/inv/*`); only unlocked/non-root files are writable using filesystem-modifying items like `worm`.
- **Cost / limit:** Item-gated + 1 edit per room (e.g. `worm` has charges/cooldown).
- **Guardrails:** Step-bounded shifts only — `worm` nudges a value by ±1..3 or swaps two lines, never arbitrary overwrite.

---

## 3. Three Signature Boss Fights (LOCKED)

1. **The Door Boss (Room-to-Room Survival Chase)**
   - **Win condition:** Survive N rooms (e.g., 4 rooms) while picking safe exits / sealing locks — reaching the final exit room breaks the chase.

2. **The Win95 BSOD Boss (Desktop & Retro Minigames)**
   - **Win condition:** Multi-app gauntlet on the Windows 95 desktop — complete **Minesweeper** + **Solitaire/Paint** mini-objectives to stabilize/reboot the system and defeat the boss.
   - **Assets:** Win95 icons in `kits/Icon/Big` & `kits/Icon/Small`, Win95 font logo at `2.png`, plus upcoming Win95 UI kit.

3. **The No-Tablet / Pencil-on-Paper Boss**
   - **Mechanic:** You lose your 3D tablet mid-fight; your mouse cursor becomes a **pencil** writing regular code/commands by hand on paper.
   - **Architecture:** One dedicated handwriting recognition module (`HandwritingCommandParser.gd`) translates drawn strokes into plain command text and transfers it directly into the regular `CommandParser.parse_command(...)` pipeline.

---

## 4. Post-Loop 3D Free-Roam Small Flat (LOCKED)
- **Controls:** First-person WASD + mouse look + `E`/click to interact with objects and the front door.
- **Tasks & buffs:** Optional small everyday tasks (water plant, check messages, charge tablet) that grant small buffs/items for the next loop; the front door always lets you leave to start the next loop.
- **Messages:** Reactive persistent messages on phone/PC/door notes reacting to how your last Ouroboros loop ended (Lost Pair / Motherly Figure).

---

## 5. Door Minigames (LOCKED — VN Enemy Removed)
- **Battle roster:** Door Boss, Win95 BSOD Boss, FNF Rhythm Battle, Standard Pipe Combat, and Final Boss.
- **Door Minigames (1–2 locked/special doors per floor):**
  1. **Simon Says Door:** Door emits a sequence of tokens/colors; repeat the exact sequence to unlock. Fail costs small HP (`-5 HP`) and allows clean retry.
  2. **Depressed Door:** Talk the door out of depression using hopeful/encouraging words to reach `30/30` Hope within 4 turns (`+5 coins` bonus); if you fail (Hope hits `0` or turns run out), **the door deletes itself** (`rm -f /room/exit_door`), leaving an empty doorway. Plays `does doors dream of no kicks.ogg`.


