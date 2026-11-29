<<<<<<< HEAD
# Parabolan Dust

A dark, humorous **first-person retro PS1 / Win95 terminal roguelike** set in **Nowhereland**—a surreal everyday-life-meets-rust-and-nature world trapped in an Ouroboros loop.

All gameplay, exploration, combat, settings, and even closing the game happen through a **3D held console tablet** layered over **pre-rendered pan-able 2D rooms** with 2D `OBJECT` cutouts and hidden edge pickups.

---

## Core Loop (20-Day Demo Scope)

1. **Explore & Search:** Pan left/right inside each pre-rendered first-person room to spot hidden pickups and `OBJECT`s (enemies, characters, chests, shops).
2. **Compose Terminal Commands:** Type Linux-style piped commands (`cmd1 | cmd2`) within a **30 non-space character limit**, then end your turn with `;`.
3. **Outthink Tactical Counters:** Defeat enemies via syntax/item counters rather than raw stat grind, trade off story vs. loot with the **Lost Pair** and **Motherly Figure**, and survive 2 floors (`Spawn → Action 1 → Action 2 → Shop → Action 3 → Boss`).

---

## How to Run (Windows — Godot 4.7.2)

> **Important:** Use the bundled **Godot 4.7.2** binary (`GL Compatibility` / `opengl3`), not older Steam Godot installs.

### 1. Play the Prototype
Open PowerShell in `D:\PARABOLANDUST` and run:
```powershell
& "D:\PARABOLANDUST\godot\Godot_v4.7.2-stable_win64_console.exe" --path "D:\PARABOLANDUST\parabolan-dust"
```

### 2. Open in Godot Editor (to Edit Distinct Scenes)
```powershell
& "D:\PARABOLANDUST\godot\Godot_v4.7.2-stable_win64.exe" --editor --path "D:\PARABOLANDUST\parabolan-dust"
```

---

## Current Controls & Terminal Commands

- **Look Left / Right:** Move mouse to the left/right screen edges (or hold `Alt + Left/Right`) to pan the room and click hidden edge pickups.
- **Terminal Commands (type at `$#>`):**
  - `s` — show tablet command help
  - `st -i` — show player HP, ATK, and character limit
  - `inv` — list held item codes
  - `aspect 4:3` / `aspect 16:9` (aliases `3:4` / `9:16`) — switch rendering aspect ratio
  - `;` — end turn

---

## Project Structure & Docs

| Path | Description |
|---|---|
| [docs/AGENT_DEMO_MASTER_TRACKER.md](docs/AGENT_DEMO_MASTER_TRACKER.md) | Master spec closure matrix, implementation status, and agent handoff protocol |
| [graphs/parabolan-dust-demo-context.md](graphs/parabolan-dust-demo-context.md) | Visual Mermaid graphs of milestones, Godot scenes, room flow, and data model |
| [docs/ParabolanDust_Visual_Categories_Spec.md](docs/ParabolanDust_Visual_Categories_Spec.md) | Locked visual style, camera, lighting, and tablet rules |
| [docs/specs/](docs/specs/) | Modular specs (`actions`, `rooms`, `items`, `pickups`, `enemies`, `characters`, `story`, `mechanics`) |
| [parabolan-dust/scenes/](parabolan-dust/scenes/) | Distinct editable Godot scenes (`Main`, `RoomStage2D`, `Tablet3D`, `TerminalUI`, `CenterObject2D`, `Pickup2D`) |
=======
*PARABOLANDUST*
>>>>>>> 2ec5d7ebc2b6e381d8deecbe22cb83515198bcc4
