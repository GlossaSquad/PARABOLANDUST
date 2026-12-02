# Items Specification (`items.md`)

> **Status:** **CLOSED — Ready for Implementation** on 2026-11-29. Demo target: **25 Items**.
> **Visual Drawing Sheet:** [items_visual_sheet.md](items_visual_sheet.md)

## Locked Code & Pricing Rules (`CHK-DOC-03`)
- **Inventory (`inv` / `inventar`) Display:** Shows only the short ASCII **item code**; full name and description are checked via `cat <code>`.
- **Quality Scales Code Length ("Price"):** Regular = `3–4` ASCII chars; Powerful = `5–6` ASCII chars.

## 1. Stat-Up Passives (10 Items — Always Active)
| Code | Tier | Effect |
|---|---|---|
| `pill` | Regular | `+15 Max HP` |
| `nail` | Regular | `+3 ATK` |
| `wire` | Regular | `+4 Char Limit` |
| `rust` | Regular | `+2 ATK, +10 Max HP` |
| `tape` | Regular | `+20 Max HP` |
| `overcl` | Powerful | `+8 ATK, -15 Max HP` |
| `ramext` | Powerful | `+10 Char Limit` |
| `jacket` | Powerful | `+35 Max HP, -2 ATK` |
| `copper` | Powerful | `+6 ATK, +4 Char Limit` |
| `heartx` | Powerful | `+40 Max HP` |

## 2. Active Items (5 Items — `-i <code>`, `1/room` Cooldown)
| Code | Tier | Effect |
|---|---|---|
| `oil` | Regular | Coats target; next piped/follow-up hit deals `1.5×` DMG (multiplies). |
| `shld` | Regular | Reduces incoming enemy damage by `60%` this turn. |
| `zap` | Regular | Deals `12` DMG and clears enemy syntax debuffs (e.g., Buffer Shrink). |
| `crowbr` | Powerful | Deals `18` DMG in combat OR pries open `1` locked door/chest. |
| `reboot` | Powerful | Restores `+20 HP` and grants `1` extra action this turn (`1/room`). |

## 3. Mechanics Passives (10 Items — Always Active)
| Code | Effect |
|---|---|
| `clickbait` | Nullifies the player's **first mistake in a room** (`1/room`). |
| `alias` | Unlocks 1-char combat shortcuts (`$a`, `$d`, `$f`). |
| `magnet` | Enemies drop `+3` bonus coins on defeat. |
| `looter` | `35%` chance to spawn a bonus pickup (`med`/`pick`/`ptr`) on room entry. |
| `bypass` | Lockpicks (`pick`) have `100%` success and don't break on fail. |
| `pipe2x` | 3-stage pipe combos deal `+25%` bonus DMG. |
| `cache` | `$focus` multiplier increases from `1.5×` to `2.0×`. |
| `thorns` | Reflects `5` DMG back to attackers. |
| `vamp` | Defeating an enemy heals `+8 HP`. |
| `patch` | Flat `-2` incoming damage from all hits. |
