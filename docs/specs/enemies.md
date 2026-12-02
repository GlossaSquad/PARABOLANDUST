# Enemies & Bosses Specification (`enemies.md`)

> **Status:** CLOSED — Ready for Implementation (locked 2026-11-29). Demo target: **4 Regular Enemies + 2 Floor Bosses + Motherly Figure (Final Boss) + Win95 BSOD (Secret Boss)**.

## 1. Locked Rules & Combat Pacing
- **Non-Numerical Tactical Difficulty (`GLOS-106`, `CHK-DOC-04`):** Enemies counter specific player techniques via terminal/syntax rules rather than pure HP bloat.
- **Combo System Removed for Demo:** No Rank/Combo scaling; encounters are balanced directly around player stats, items, and tactical counters.
- **Target Turns-to-Kill:**
  - Regular Enemies: **2–3 turns**
  - Floor Bosses: **4–6 turns**
  - Final Boss (`Motherly Figure`): **6–8 turns**
- **Secret Save-Scum Boss:** Interrupting a choice save triggers a **secret battle against a Windows 95 Blue Screen (`Win95 BSOD`)**.

---

## 2. Regular Demo Enemy Pool (4 Enemies)

| # | Name | HP | ATK | Coin Drop | Terminal Counter / Mechanic |
|---|---|---|---|---|---|
| 1 | `Fluffy Rabbit` | `35` | `8` | `6` | **Bait-and-Punish:** Counters single unpiped `$atk` (`0` DMG or riposte). |
| 2 | `Static Hound` | `45` | `10` | `8` | **Pipe Armor:** Takes `0` DMG from 1-stage commands; vulnerable to `2+` piped stages (`|`). |
| 3 | `Syntax Leech` | `30` | `7` | `7` | **Buffer Shrink:** Cuts 30-char limit to `18` until `$def` or `*use -i` clears it. |
| 4 | `Flag Jammer` | `40` | `9` | `10` | **Verb Lock:** Blocks repeating last turn's verb (must alternate `$atk`, `$foc`, `$def`, or `-i`). |

---

## 3. Bosses & Terminal Minigame Mechanics

| Boss | Role | HP | ATK | Coin Drop | Terminal Minigame Twist |
|---|---|---|---|---|---|
| `Rust Warden` | Floor 1 Boss | `90` | `14` | `30` | **Wire-Cut Lock:** Prints a 3-token order (e.g. `c1 - a2 - b3`); pipe matching targets in 1 turn (`$atk c1 | $atk a2 | $atk b3`) to crack its armor, or take a counter-hit. |
| `Null Auditor` | Floor 2 Boss | `120` | `18` | `40` | **Forbidden Key:** Bans 1 char or sigil per turn (`BANNED: 'a'` or `BANNED: '|'`); using it deals `0` and heals the boss, forcing alias swaps (`$atk` ↔ `$hit`, `med` ↔ `hp`). |
| `Motherly Figure` | Final Boss | `160` | `20` | `—` | **Memory Quiz:** Mixes combat with 3 mid-fight `#reply <ans>` prompts about Lost Pair's run; high attitude (`+1..+2`) reveals the exact answer / secret code to skip a phase. |
| `Win95 BSOD` | Secret Boss | `100` | `16` | `—` | **Crash Recovery:** Prints `FATAL EXCEPTION 0E` with a 3-turn countdown to `Memory Dump: 100%`; type the recovery sequence (`fsck` / `debug -r` / 3-stage pipe) to force a reboot and win. |

## Saved Boss Concepts (Idea Backlog)
- **Boss Door (Exit Mimic Boss):** After defeating the room's enemy and attempting to open/walk through the exit door to the next room, **the door itself is the boss** — locking the transition and initiating a surprise boss fight right at the doorway.
