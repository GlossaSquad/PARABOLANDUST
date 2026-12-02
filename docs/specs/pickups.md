# Pickups Specification (`pickups.md`)

> **Status:** **CLOSED — Ready for Implementation** on 2026-11-29.

## Locked Rules
- **One-Time Use:** Pickups drop from items, chests, and rooms for **single-use** actions (consumed immediately when used).
- **No Slot Cap:** Pickups stack with no inventory slot limit.

## Locked Pickup Table (`3–4` Char ASCII Codes)
| Code | Type | Effect / Rule |
|---|---|---|
| `med` | Healing | Restores `+25 HP` (single-use). |
| `key` | Key | Opens `1` locked room/chest (`100%` success). |
| `pick` | Lockpick | Opens `1` locked room/chest (`70%` success; breaks on fail). |
| `bmb` | Bomb | Breaks dried/cracked walls or locked doors, OR deals `30 DMG` in combat. |
| `ptr` | Pointer | Adds `+7` characters to the terminal limit (single-use). |
| `coins` | Money | Drops `5–10` per regular enemy, `25–40` per boss; spent in Shop (`5` slots). |
