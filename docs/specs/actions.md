# Actions & Terminal Syntax Specification (`actions.md`)

> **Status:** **CLOSED — Ready for Implementation** on 2026-11-29. Linked to [ParabolanDust_Terminal_Syntax_Grill_Me.md](../ParabolanDust_Terminal_Syntax_Grill_Me.md).

## Locked Rules
- **Turn Structure:** 1 composed action per turn within **30 non-space characters** (spaces excluded; counter turns red & blocks `Enter` if exceeded).
- **End-Turn Keyword:** `;` by default; configurable via `@end <kw>` (`1–4` ASCII chars; forbids `| # $ @ * -`, spaces, and existing verbs). Enemies act only after `;`.
- **Bad Command Penalty:** Invalid/incomplete command or wrong-mode sigil wastes the turn's action (unless nullified by **`clickbait`**, 1/room).
- **Grammar & Aliases:** `[<sigil>]<verb> [target] [-i <code>] [| ...]`. Both **full words** and **short aliases** (`atk`, `3–6` char item codes) are accepted; NPCs teach shorter aliases in dialogue.
- **Mode-Gated Sigils:**
  - **`$` (Combat Mode Only):** `$attack` / `$atk`, `$defend` / `$def`, `$focus` / `$foc`.
  - **`#` (Dialog / Event Mode Only):** `#talk`, `#help`, `#harass`, `#reply`.
  - **`*` (World / Shop / Loot / Exit):** `*use`, `*loot` / `*rob`, `*buy`, `*enter` / `*open`.
  - **`@` (System — Anytime, Free):** `@aspect 4:3|16:9`, `@end <kw>`, `@quit` / `@exit`.
- **Pipe (`|`) Synergy:** Max `3` stages per turn. `DMG + DMG` **sums**; `Buff/Prep + DMG` **multiplies**.
- **Free Info Commands (`0` cost, exempt from 30-char cap):** `s` (help), `st` / `st -e` / `st -i`, `inv` / `inventar`, `cat` / `inspect <code>`, `@flip` (flips the 3D tablet to read discovered commands).
- **NPC / Event Choice Drop-List:** In dialog/event rooms, the tablet displays choices below `$#>`, **navigable with `Up`/`Down` arrows** (or typed directly). **No attacking NPCs in the demo** (`$` combat options never appear in NPC dialog).
- **Tablet-Back Command Carving:** Every command/alias/secret code encountered during a run is **carved onto the back of the 3D tablet** (Win95 font with scratched/carved effect); `@flip` turns it over for help.
- **Secret `debug` Test Harness (`debug -X` / `debug --XXX`):** Forces modes (`debug -a` Attack/`$`, `debug -d` Dialog/`#`, `debug -w` World/`*`, `debug -s` System/`@`), jumps rooms (`debug --room <0-5>`), grants items (`debug --give <code>`), lists all flags (`debug --all`), and executes any command bypassing mode locks (`debug --exec <cmd>`). Secret enemy-specific codes counter particular enemies.
- **Plain Unix Terminal Look & Color Scheme:** Strictly plain Unix-style terminal (no UI shenanigans); crucial info (sigils, secret codes, enemy counters, errors) is highlighted via a minimal terminal color scheme.
- **Localization Invariant (`CHK-DOC-02`):** Terminal input verbs, flags, target IDs, and item codes stay **strictly English ASCII** in both EN and UA builds.
