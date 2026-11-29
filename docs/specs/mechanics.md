# Core Mechanics & Technical Spec (`mechanics.md`)

> **Status:** Active spec. Master invariants live in [ParabolanDust_Council_Analysis_and_Checks.md](../ParabolanDust_Council_Analysis_and_Checks.md).

## Locked Build Order (20-Day Sprint)
1. **World & Pre-Generated Floor/Room Orchestrator** (`Room` holds `Terminal`, `Event`, `Current status`; whole floor pre-rolls at spawn).
2. **Core Terminal, Item/Pickup & `st` Systems** (`;` end-turn, 30-char cap, `clickbait`, item code tiers).
3. **4 Basic Enemies & Combat Loop** (tactical counters, post-enemy room completion).
4. **Characters & 10+5 Story Scene Arrays** (5 attitude states, scene skipping, talk tradeoffs).
5. **Secrets & Final Polish** (**Win95 BSOD Secret Battle deferred to last**).

## Locked Architecture & Aesthetic
- **Production-Grade Skills:** Always consult the installed `game-design-*` skills in `C:/Users/Roman/.agents/skills/` (e.g., `game-design-core-loop-extractor`, `game-design-failure-loop-audit`, `game-design-fairness-frustration-audit`, `game-design-flow-audit`, `game-design-ftue-hero-journey-audit`) during future design/grill-me sessions.
- **Engine:** Godot 4.7 (`Forward Plus`, 3D environment + 2D pixelated billboard characters).
- **Pure Console + Win95 Aesthetic:** **All gameplay happens inside the console/tablet** (no multi-window OS/Notepad UI); **Win95 (`kits/`) is purely the visual aesthetic**.
- **Room Orchestrator:** `Room` holds `Terminal` (persists across rooms), `Event`, and `Current status`.
- **Save-Scum Trap:** Interrupting an irreversible choice triggers the **Win95 BSOD Secret Battle**.
- **Localization:** English & Ukrainian UI/logs; terminal commands/codes remain ASCII (`CHK-DOC-02`).
- **Demo Cuts:** Combo/Rank system removed for demo; Lab5 `.NET/PostgreSQL` backend cut (`GLOS-136` → local JSON in `user://`).

## Open Questions
- 3D camera setup (first-person static room view vs. free look / mouse-clickable Win95 terminal).
- Godot export target for 20-day demo (Windows `.exe` only vs. + Linux).
