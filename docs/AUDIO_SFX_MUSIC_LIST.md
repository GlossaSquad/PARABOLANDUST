# Parabolan Dust — Needed SFX & Music List

Straightforward checklist of all audio assets needed for the 20-day demo, cross-referenced against [AudioManager.gd](../parabolan-dust/autoload/AudioManager.gd) and `docs/specs/`.

---

## 1. Music Tracks

### Needed / Missing Music
| Track ID / Context | Status | Notes |
|---|---|---|
| `gameover` / `loop_reset` | **Missing** | Ouroboros loop reset / player death screen |
| `victory` / `ending` | **Missing** | Run clear / post-Motherly Figure ending |
| `combat_bsod` | **Missing** (optional) | Secret `Win95 BSOD` boss (currently falls back to `combat_heavy`) |
| `amb_spawn` / `amb_cave` / `amb_diner` | **Optional** | Room-specific ambient beds if not reusing `explore` / `explore_alt` |

### Existing Wired Music (`res://assets/audio/music/`)
- `main_menu` (`mainmenu.ogg`, 110 BPM)
- `main_menu_plain` (`mainmenuplain.ogg`, 110 BPM)
- `intro` (`intro.ogg`, 92 BPM)
- `explore` (`walktrhouht.ogg`, 105 BPM) — `liminal_office`
- `explore_alt` (`waldkfr2.ogg`, 98 BPM) — `tiled_corridor`, `liminal_bedroom`
- `combat_first` (`FirstEncounter.ogg`, 128 BPM) — regular combat
- `combat_boss` (`rebel.ogg`, 142 BPM) — `brick_bunker`, `mystic_cave`
- `combat_heavy` (`uponyour unglyheir.ogg`, 150 BPM) — `bsod_closet`
- `combat_urgent` (`WHAT ARE YOUWAINTINFOOOOR.ogg`, 160 BPM) — urgent / phase 2
- `shop_nyanbert` (`nyanbert.ogg`, 118 BPM) — `overgrown_shop`, `retro_diner`
- `dialog_duo_literacy` (`duo of literacy.ogg`, 102 BPM) — Lost Pair
- `dialog_duo_loneliness` (`duo of loneliness.ogg`, 88 BPM) — Lost Pair (alt)
- `dialog_mother_sorry` (`sorry.ogg`, 84 BPM) — Motherly Figure *(Note: currently in `gamemusic/OGGS/sfx/sorry.ogg`, not yet copied to `res://assets/audio/music/`)*

> **Unwired in `gamemusic/OGGS/`:** `characters/does doors dream of no kicks.ogg` (good fit for Boss Door ambush), plus `mp3/` drafts (`cattheme1-3`, `meow1-5`, `completewaste`, `deception`, `sun`, `uppeal`, `Project_*`).

---

## 2. SFX — Needed (Missing / Placeholders)

These are either explicit empty `""` hooks in `AudioManager.gd` or required by `docs/specs/`.

### Combat
- `defend_block` — `$def` / shield block / parry
- `enemy_death` — enemy defeated / dissolve
- `player_death` — player HP hits 0 / loop reset
- `bsod_crash` — Win95 BSOD trigger / `FATAL EXCEPTION 0E`
- `take_damage` — dedicated player hit SFX *(currently reusing `skillisue.ogg`)*
- `enemy_counter` — enemy counter-hit / riposte (Fluffy Rabbit, Static Hound armor clang, Rust Warden wire-cut fail)
- `debuff_applied` — Syntax Leech buffer shrink / Flag Jammer verb lock / Null Auditor banned key

### Items, Pickups & Shop
- `heal_med` — `*use med` / HP restore
- `bomb_explode` — `*use bmb` / bomb blast
- `shop_buy` — shop purchase chime / coin spend
- `coin_drop` — enemy coin drop / pickup *(optional, can share `pickup`)*

### Rooms & Doors
- `door_locked` — locked door rattle / denied entry

### Terminal & Tablet UI
- `key_type` — crisp mechanical/retro terminal keypress (subtle, pitch-jitter friendly)
- `key_enter` — terminal command submit (`;` or `Enter`)
- `tablet_flip` — `Alt` / `@flip` 3D tablet flip whoosh/clack
- `tablet_zoom` — `Ctrl +/-` tablet zoom servo/click
- `bios_open` / `bios_select` — settings/BIOS menu navigation *(optional)*

### Character Voices
- `voice_mother` — Motherly Figure dialogue blip *(Lost Pair `duo1`/`duo2` and `nyanbert speaks` already exist)*

---

## 3. SFX — Already Wired (`res://assets/audio/sfx/`)

- **Combat:** `attack` (`goodoneshot.ogg`), `attack_crit` / `attack_pipe` (`NICCCCCCCCESHOT.ogg`)
- **Items / Chests:** `item_attained` / `pickup` (`item_attained.ogg`), `item_shiny` / `chest_open` (`oohhhhshiine.ogg`)
- **Rooms / Doors:** `door_open` / `room_enter` / `boss_door_wake` (`doorssss.ogg`)
- **Terminal Errors:** `bad_command` / `over_limit` (`skillisue.ogg`)
- **Voices:** `voice_duo_1` (`duo1.ogg`), `voice_duo_2` (`duo2.ogg`), `voice_nyanbert` (`nyanbert speaks.ogg`)
