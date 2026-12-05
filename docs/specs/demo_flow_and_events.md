# Demo Flow, Room Generation & Events Spec (`demo_flow_and_events.md`)

> **Date:** 2026-12-05
> **Status:** LOCKED via Grill-Me (Ready for implementation).

---

## 1. Save & Whole-Run Pre-Generation
- **Entry:** 1 profile save (`user://save_profile.json`) offering **Continue** (if save exists) or **New Game** (creates/resets run while keeping or clearing profile as chosen).
- **Pre-Generation:** On run start, pre-generate **ALL 13 rooms** (6 rooms for Floor 1 + 7 rooms for Floor 2) into memory up front so room transitions have zero generation stall.
- **Persistent Meta State:** Flat Hub flags, phone answers, NPC meetup clues, and loop count persist on disk across loops.

---

## 2. Exact Floor Structure (6 Rooms F1, 7 Rooms F2)
- **Floor 1 (6 rooms):**
  1. `SPAWN` — Startup room (free exploration, orientation).
  2. `ACTION_FIGHT` — Random fight #1.
  3. `NON_FIGHT` or `ACTION_FIGHT` — One of rooms 3–4 is Random fight #2; the other is a Non-Fight Event room.
  4. `NON_FIGHT` or `ACTION_FIGHT` — (paired with room 3).
  5. `SHOP` — Purveyor (`meowbert`) shop.
  6. `BOSS` — Floor 1 Boss (`rust_warden` / Door Boss).
- **Floor 2 (7 rooms):**
  1. `SPAWN` — Floor 2 entry room.
  2. `ACTION_FIGHT` — Random fight #1.
  3. `NON_FIGHT` or `ACTION_FIGHT` — Fight #2 + 2 Non-Fight Event rooms distributed across rooms 3–5.
  4. `NON_FIGHT` or `ACTION_FIGHT`
  5. `NON_FIGHT`
  6. `SHOP` — Floor 2 Shop.
  7. `BOSS` — Floor 2 Boss (`null_auditor` / Win95 BSOD Boss).
- **Post-Floor-2 Answer Room:**
  - After killing Floor 2 Boss, player enters the **Answer Room** (phone / terminal questions).
  - Persistent flags/clues gathered from NPC meetups & phone answers determine the outcome:
    - **Right answers / clues unlocked:** Fight the **Final Final Boss**.
    - **Not ready / leave:** Return to Flat Hub (`FlatHub3D`) and carry power/knowledge into the next loop.

---

## 3. Tablet Room-Transfer Transition
- Every room transfer plays a crisp, responsive transition:
  1. **Tablet raises up** (covering/framing transition while the pre-generated next room swaps in).
  2. **Room loads / swaps** instantaneously from pre-generated room array.
  3. **Tablet lowers down** to reveal the new room.
- **Turbo toggle / Hold `Space`:** Speeds up transition duration (`0.15s` vs `0.5s`) for repeat loops.

---

## 4. Non-Fight Event Pool (LOCKED)
1. **Chest (`ACTION_CHEST`):** Pick 1 of 3 drafted items (classic roguelike choice) OR `*loot` for quick take.
2. **NPC Meetup (`ACTION_DIALOG`):** Persistent NPC interaction granting dialogue flags/clues that unlock right answers in the Answer Room.
3. **Risk/Reward Terminal Glitch (`EVENT_GLITCH`):** Trade HP or coins for `+char_limit` or a passive command alias.
4. **Mystery Object (`EVENT_MYSTERY`):** Inspect / touch / ignore for a random buff, lore clue, or surprise ambush.
5. **Optional Bonus Door Minigames:** Simon Says / Depressed Door appear as optional side doors inside non-fight rooms for extra loot — never blocking the main exit.

---

## 5. Enemy Mixups & 10+ Loop Replay QoL (Starter Set)
- **Multi-Enemy Fights (optional mixup encounters):** Start with **Bodyguard + Hacker** and **Rule Stack** (expandable in `RunState.gd`).
- **Anti-Burnout Repeat Loop QoL:** Turbo tablet speed, Loop-1+ memory shortcuts (`*sudo skip` / NPC codes), and grayed-out already-read dialogue lines.
