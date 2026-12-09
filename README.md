```text
    ____                   __          __            ____             __
   / __ \____ __________ _/ /_  ____  / /___ _____  / __ \__  _______/ /_
  / /_/ / __ `/ ___/ __ `/ __ \/ __ \/ / __ `/ __ \/ / / / / / / ___/ __/
 / ____/ /_/ / /  / /_/ / /_/ / /_/ / / /_/ / / / / /_/ / /_/ (__  ) /_
/_/    \__,_/_/   \__,_/_.___/\____/_/\__,_/_/ /_/_____/\__,_/____/\__/
```

**ParabolanDust** (`v0.1.6-demo`) is a 3D terminal-driven psychological roguelike built in **Godot 4.7** by **GlossaSquad**. Navigate shifting rooms through a handheld 3D tablet, type plain-word or shell-style commands, survive meta-bosses (Win95 BSOD desktop, Door chase, Pencil-on-Paper handwriting, FNF rhythm encounter), and loop back through the Small Flat.

> **ALL FILES ARE SAFE.** Pre-built Windows and Linux binaries are available in **GitHub Releases**, or pull the repository and run the demo directly.

---

## Key Features

- **3D Tablet & Terminal Gameplay:** Interact with rooms via classic terminal syntax (`look`, `open`, `sudo`, etc.) and plain-word commands (`CommandParser.gd`, `TerminalUI.gd`).
- **Ouroboros Loop Structure:** Play across procedural room floors, face signature bosses, return to `FlatHub3D`, and enter Loop #2 seamlessly.
- **Meta-Boss Encounters:** Win95 BSOD desktop (`Win95BsodDesktop.gd`), Door chase & minigame (`DoorBossChase.gd`, `DoorMinigame.gd`), Pencil-on-Paper handwriting (`PencilPaperBoss.gd`), and rhythm battle (`FnfRhythmBattle.gd`).
- **Automated CI/CD & Cross-Platform Builds:** Headless Godot consistency tests (`parabolan-dust/tests/test_consistency.gd`) and automated Windows/Linux release packaging via GitHub Actions.

---

## Quick Start

### Option 1 — Download Release Binary (Fastest)
1. Open [GitHub Releases](https://github.com/GlossaSquad/PARABOLANDUST/releases).
2. Download `ParabolanDust.exe` (Windows) or `ParabolanDust-Linux.tar.gz` (Linux) and run.

### Option 2 — Run From Source
- **Windows:**
  ```bat
  play_demo.bat
  ```
- **Linux:**
  ```bash
  ./play_linux.sh
  ```
- **Godot Editor:** Open `parabolan-dust/project.godot` in **Godot 4.7** (`GL Compatibility` / `Jolt Physics`) and press `F5`.

### Build & Test Locally
- **Build Windows `.exe`:** `build_exe.bat` (or `.\build_exe.ps1`)
- **Build Linux package:** `./build_linux.sh` (or `package_linux.bat`)
- **Run headless tests (Linux/CI):** `./test_linux.sh`

---

## Repository Structure

| Path | Description |
| --- | --- |
| `parabolan-dust/` | Main Godot 4.7 project (`scenes/`, `scripts/`, `autoload/`, `tests/`) |
| `.github/workflows/` | CI (`ci-godot.yml`) and Windows/Linux release automation (`release-builds.yml`) |
| `docs/` | Game design specs (`docs/specs/`), QA checklists, and architecture notes |
| `graphs/` | System architecture diagrams (audio pipeline, room connectivity, demo context) |
| `jira/` | Project management artifacts (Labs 14–18, Jira/Confluence exports, Kanban metrics) |
| `tools/` | Sprite, ASCII/Chafa, boss art, and export template helper scripts |

---

## Project Management & CI Links

- **Repository:** https://github.com/GlossaSquad/PARABOLANDUST
- **CI/CD Actions:** https://github.com/GlossaSquad/PARABOLANDUST/actions
- **Jira Kanban Board (`GLOS`):** https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/68
- **Confluence Space (`DoW` & Changelogs):** https://glossasquad.atlassian.net/wiki/spaces/SD/pages/3866626/ParabolanDust+Definition+of+Workflow+Lab+17

---

## Production & Collaboration

Currently in active development (`v0.1.6-demo`). Core gameplay loop, intro, room generation, 3D doors, flat hub, and boss encounters are playable; visual polish and expanded content are ongoing.

If you like the idea and hate slop, you are welcome to reach out to collaborate (no AI art is used; AI assists with coding). Anyone is welcome — please keep it constructive.

## Team (`GlossaSquad`)

Роман Братчиков (PM / Tech Lead), Василь Сабадиш (Dev / CI), Ліна Басіста (Dev), Олег Крошкін (3D / Art), Софія Загурська (QA / Design), Роман Велімовський (UX / UI), Артем Кармазін (BA / Narrative).

## Acknowledgements

- Discord: [OwO](https://discord.gg/DSCk7Wz4P)
- License: [LICENSE](LICENSE)
