# Rooms Specification (`rooms.md`)

> **Status:** Active spec & grill-me. See also [ParabolanDust_Rooms_Grill_Me.md](../ParabolanDust_Rooms_Grill_Me.md).

## Locked Rules
- **Pre-Spawned Floor Generation:** When a floor spawns, **all 6 rooms** (`Spawn → Action 1 → Action 2 → Shop → Action 3 → Boss`), doors, enemies, and rewards are **predefined upfront** (not rolled dynamically on room entry).
- **Post-Combat Action Trigger:** In enemy rooms, room completion rewards/follow-up actions spawn when the player **finalizes (defeats) the enemy**.
- **Floor Structure:** 2 Floors, **6-room flow per floor**:
  `Spawn → Action Room 1 (fight/dialog/chest) → Action Room 2 → Shop → Action Room 3 → Boss`
- **Exits & Soft-Lock Safety:** Player always has **1–2 opened rooms** available.
- **Locked Rooms (50/50):** 50% chance to spawn an extra locked room (dried/cracked wall, key room). Locked rooms skew toward **positive/non-enemy rewards**.
- **One-Way + Rare Luck-Circle:** Progression is one-way, except a rare **luck-circle path** letting the player loop over visited rooms indefinitely to loot until taking a "no rounding back" exit.
- **Shop:** Plain shop — spend enemy-dropped money on items, pickups, or info.
- **Boss Door (Saved Idea):** After clearing an enemy in a room and trying to exit through the door to the next room, the **door itself wakes up as a Boss** (see `specs/enemies.md`).

## Open Questions (Single-Theme Grill-Me: Rooms & Map Flow)
1. **Locked Room Reward Weights:** Exact % split for 50/50 locked rooms (e.g., 50% Chest/Item, 30% Character/Secret, 20% Elite).
2. **Luck-Circle Rules:** Exact spawn % for the luck-circle path, max loop cap (0–1 vs. indefinite), and whether visited rooms respawn loot/enemies.
3. **Shop Table:** Exact slot count per shop visit (items, pickups, info tips) and price ranges.
4. **3D Room Templates:** How many shared 3D room templates (`Spawn`, `Action`, `Shop`, `Boss`) are needed for the 20-day demo?
