# Parabolan Dust — Rooms, Map Flow & Shop Grill-Me (Draft)

> **Status:** **Locked (4/4)** on 2026-11-29.

## 1. Already Locked by Owner
- **2-Floor × 6-Room Flow:** Each floor follows `Spawn → Action Room 1 (fight/dialog/chest) → Action Room 2 → Shop → Action Room 3 → Boss`.
- **No Softlocks & Always-Open Exits:** Player always has **1–2 opened rooms** available to enter.
- **50/50 Locked Room:** 50% chance to spawn an extra locked room (e.g., dried/cracked wall, key room). Locked rooms have a **higher probability of being positive/non-enemy rooms** (treasure, chest, reward, secret).
- **One-Way + Rare Luck-Circle Loop:** Normal movement is one-way ("no way back"), **except** a rare luck-based circle path where the player can loop over visited rooms indefinitely to loot until choosing an exit with "no rounding back."
- **Shop:** Standard shop where enemy-dropped money buys a few items, pickups, or info.
- **Character Scene Indexing:** Rooms pull character scenes by `current_meetup` array index; matching meetup counters across characters can trigger multi-character collaborative scenes.

## 2. Locked Room Decisions (2026-11-29)
1. **Locked Room Reward Weights:** **Pure Positive** — `60%` Chest/Item + `40%` Secret/Dialogue (`0%` ambush).
2. **Luck-Circle Trigger & Cap:** **`10%` floor chance**; re-entering visited rooms shows **only unlooted edge pickups/chests** (no enemy/loot respawn).
3. **Shop Inventory Size:** **5 slots** — `2` Items (`15–35` coins) + `2` Pickups/Heals (`5–15` coins) + `1` Secret/Code Tip (`10–20` coins).
4. **Pre-Rendered Room Backdrops:** **5 Core Templates** (`1` Spawn + `1` Action + `1` Shop + `1` Boss + `1` BSOD/Locked Secret), reusing Action with mood/tint swaps + 2D `OBJECT` cutouts.
