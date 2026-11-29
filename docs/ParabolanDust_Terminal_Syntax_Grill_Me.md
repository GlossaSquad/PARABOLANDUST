# Parabolan Dust — Terminal Syntax & `commands.md` Grill-Me

> **Status:** **CLOSED — Ready for Implementation** on 2026-11-29.

## 1. Locked Rules & Sigil System
- **End-Turn Keyword:** `;` by default, configurable via `@end <kw>` (`1–4` ASCII chars; forbids sigils `| # $ @ * -`, spaces, and existing verbs).
- **Bad Command Rule:** Invalid/incomplete command wastes the turn's action (unless nullified by **`clickbait`** passive item, 1/room).
- **Free vs. Turn-Consuming:**
  - **Free (`0` action cost, exempt from 30-char limit):** `s`, `st` / `st -i` / `st -e`, `inv` / `inventar`, `cat` / `inspect <code>`, plus `@` system commands (`@aspect`, `@end`, `@quit` / `@exit`).
  - **Turn-Consuming (counts toward 30-char limit):** Gameplay actions (`$`, `#`, `*`).
- **Grammar & Long/Short Aliases:**
  - `[<sigil>]<verb> [target] [-i <code>] [| ...]` (target optional; defaults to active enemy/NPC).
  - Both **full words** (`$attack`, `healing`) and **short aliases/codes** (`$atk`, `3–6` char codes) are valid; NPCs teach shorter aliases so players fit more into 30 chars.
- **Mode-Gated Sigil Roster:**
  1. **`$` (Combat Mode Only):** `$attack` / `$atk`, `$defend` / `$def`, `$focus` / `$foc`.
  2. **`#` (Dialog / Event Mode Only):** `#talk`, `#help`, `#harass`, `#reply`.
  3. **`*` (World / Shop / Loot / Exit Mode):** `*use`, `*loot` / `*rob`, `*buy`, `*enter` / `*open`.
  4. **`@` (System — Anytime, Free):** `@aspect 4:3|16:9`, `@end <kw>`, `@flip` (turn 3D tablet over), `@quit` / `@exit`.
  5. **Plain Info (Anytime, Free):** `s`, `st` (`-i`/`-e`), `inv`, `cat <code>`.
- **NPC / Event Drop-List:** Dialog/event choices appear below `$#>` and are **navigable with `Up`/`Down` arrows** (or typed directly). **No attacking NPCs in the demo.**
- **Tablet-Back Command Carving:** Each command/alias/secret code met in a run is **carved onto the back of the 3D tablet** (Win95 font with scratched effect) and flipped via `@flip`.
- **Secret `debug` & Enemy Codes:** Secret `debug` flags switch modes (e.g., `debug -a` for Attack mode); secret enemy codes counter specific enemies.
- **Plain Unix Terminal + Color Highlighting:** Pure Unix-like terminal without UI clutter; crucial info (codes, counters, sigils, errors) uses a clean color scheme.
- **Pipe (`|`) Rules:** Max `3` stages per turn. `DMG + DMG` sums (`A + B`); `Buff/Prep + DMG` multiplies (`DMG * mult`).
