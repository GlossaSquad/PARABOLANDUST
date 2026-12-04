# Parabolan Dust — Current State, Architecture & Council Review (`v0.1.1-demo`)

> **Date:** 2026-12-04  
> **Scope:** Full feature inventory, technical root-cause analysis of Tablet hiding, 3D Room construction, and Flat Hub (`FlatHub3D.gd`), plus the 5-Advisor LLM Council verdict on bosses and systems ahead of the Dec 14 demo target.

---

## 1. Full Inventory of Existing Features (`v0.1.1-demo`)

### 1.1 Boot, Intro & Main Screen
- **OS Boot & BIOS Settings** (`parabolan-dust/scripts/ui/TerminalUI.gd`, `parabolan-dust/scripts/ui/SettingsPanel.gd`):
  - OS boot selector (`NOWHERE-DOS`, `PARABOLAN-UNIX`, `BIOS` settings, and Credits tab).
  - Retro Desktop custom cursor and aspect-ratio framing (`16:9` / `4:3` in `ViewportFrame.gd`).
- **Intro & Main Menu** (`parabolan-dust/scripts/data/IntroSequenceData.gd`, `parabolan-dust/scripts/ui/TerminalUI.gd`):
  - Timed intro phrases synced with `intro.ogg` and tablet writing SFX, 1-click / `Space` / `Enter` skip, and `@rareintro`.
  - Fullscreen-to-tablet lowering into DVD screensaver (`press any key to start`).
  - Main Menu with glitch logo shader (`parabolan-dust/assets/shaders/logo_glitch_tint.gdshader`), locked 3D background camera, and 51s `mainmenu.ogg` chain.

### 1.2 3D Tablet & Retro Terminal
- **3D Tablet Hardware** (`parabolan-dust/scripts/ui/Tablet3D.gd`, `parabolan-dust/scripts/ui/TabletBackCanvas.gd`):
  - 3D tablet mesh (`TabletPivot`, `CasingMesh`, `ScreenMesh`, `BackMesh`) displaying `TerminalViewport` (`SubViewportTexture`) on the front and `BackViewport` on the back.
  - `Ctrl` + `+` / `-` zoom (`ZOOM_MIN = -0.24`, `ZOOM_MAX = 0.18`).
  - `Alt` / `@flip` instant 180° flip; blank per-run freehand drawing on the tablet back (LMB draw, RMB clear) + `#ff66cc` newly discovered command tracking.
- **Terminal Parser & Shell** (`parabolan-dust/scripts/terminal/CommandParser.gd`, `parabolan-dust/scripts/ui/TerminalUI.gd`):
  - 30 non-space character budget (`count_non_space`), `;` end-turn keyword, and `|` pipe chaining.
  - Mode sigils (`*` explore, `$` fight, `#` dialog), command history, copy/paste, and `help` command.

### 1.3 Core Exploration, NPCs & Survival Needs
- **Free-Time Zones & Room Loop** (`parabolan-dust/scripts/systems/GameplayLoop.gd`, `parabolan-dust/autoload/RunState.gd`):
  - Turn-free actions in Spawn, Shop, Dialog, Chest, and cleared rooms until `*enter next`.
  - `*look` and `*inspect <target>` (`+2 coins` on first room inspection).
- **Persistent NPCs** (`parabolan-dust/autoload/RunState.gd`, `parabolan-dust/scripts/data/CharacterData.gd`):
  - `Arp`, `Emma`, `Gio`, and `Meowbert` via `#talk` and `#reply 1-3`; `attitude` (`-2..2`) and counts persist across floors.
- **Hunger, Thirst & Low-HP Audio** (`parabolan-dust/autoload/RunState.gd`, `parabolan-dust/autoload/AudioManager.gd`):
  - Moving rooms depletes Hunger/Thirst; `food`/`water` pickups restore them.
  - Dropping `<= 25%` switches exploration BG music to `badhabit.ogg`.
  - Dropping `< 35%` HP ramps `onvergeofdeath.ogg`, and hitting `0` HP plays the 10s death finale.

### 1.4 World Filesystem & Code Interpreters
- **World-as-a-Filesystem** (`parabolan-dust/scripts/systems/WorldFilesystem.gd`):
  - `ls` and `cat` on `/` (`info.txt`, `exits.cfg`, `enemy.stat`, `shop.cfg`, `npc.cfg` under `/room/*`, plus `/inv/*`).
  - `worm` item: `±1..3` numeric edits and line swaps (`1/room` limit, read-only & HP `>= 1` guardrails).
  - `sudo` item: root override (`sudo kill | heal | give | skip | worm | <any cmd>`).
- **Built-in Python & C++ Interpreter** (`parabolan-dust/scripts/systems/MiniCodeInterpreter.gd`):
  - `py <code>` and `cpp <code>` in-terminal execution with persistent variables, `if`/`while`/`for`, `print`/`cout`, and a `5000`-step infinite-loop guard.

### 1.5 Door Minigames, Bosses, Rhythm, Pause & Flat
- **Door Minigames** (`parabolan-dust/scripts/systems/DoorMinigame.gd`):
  - `@door simon` (4-color sequence, `-5 HP` on mismatch) and `@door dep` (Depressed Door on `does doors dream of no kicks.ogg`, deletes exit door `rm -f` on fail).
- **Three Signature Bosses & FNF Rhythm**:
  - **Door Boss** (`parabolan-dust/scripts/systems/DoorBossChase.gd`, `@boss door`): 4-room text chase (`left/center/right` + `seal <dir>`).
  - **Win95 BSOD Boss** (`parabolan-dust/scripts/ui/Win95BsodDesktop.gd`, `@boss bsod`): Win95 desktop mounted on the tablet screen with 1:1 raycasted clicks; clear 5×5 Minesweeper, Paint VRAM patch, and Solitaire (`A..6`).
  - **Pencil-on-Paper Boss** (`parabolan-dust/scripts/ui/PencilPaperBoss.gd`, `@boss pencil`): Hides 3D tablet; mouse-drawn letters recognized by `HandwritingCommandParser.gd` and sent into `CommandParser`.
  - **FNF Rhythm Battle** (`parabolan-dust/scripts/ui/FnfRhythmBattle.gd`, `@fnf` / `@fnf 2`): 4-lane arrow rhythm overlay (`Project_9.ogg` / `completewaste.ogg`).
- **VHS Pause & Small Flat** (`parabolan-dust/scripts/ui/VhsPauseOverlay.gd`, `parabolan-dust/scripts/rooms/FlatHub3D.gd`):
  - `ESC` freezes the scene tree & music, plays `turningoffthepc.ogg` + `startup.ogg` hum, and renders VHS static + `|| PAUSE`.
  - `@flat` opens the first-person 3D Small Flat hub (Fridge, Window Plant, Desk Phone, Tablet Charger, Front Door).

---

## 2. Tablet Put-Down / Hiding Architecture (Why It Looks Bad & How to Fix It)

### Current Implementation (3 Inconsistent Paths)
1. **Intro Lowering** (`TerminalUI.gd:1394-1425`, `Tablet3D.gd:147-180`):
   - A 2D overlay (`modulate:a -> 0`) fades out while `Tablet3DContainer`'s 2D layout anchors shrink (`0.0..1.0` → `0.14..0.86`, `0.52..1.02` via `Tween.TRANS_CUBIC`) **at the same time** `Tablet3D.gd` tweens `_lower_progress` (`1.0 -> 0.0`) moving `tablet_pivot.position` (`y`/`z`) and adding `sin(p * PI) * 10.0` pitch kick.
   - Because `Tablet3DContainer` (`main.tscn:99-109`) has `stretch = true`, animating its 2D anchors resizes `Tablet3DViewport` every frame, warping the 3D camera aspect ratio mid-motion.
2. **Room Transitions** (`TerminalUI.gd:1015-1049`):
   - Runs a linear `0.22s` anchor expand (`0.04..0.96`) + `play_fnaf_raise(0.22)` (`Tween.TRANS_LINEAR`), waits `0.42s`, then linearly shrinks back (`0.24s`).
3. **Flat Hub & Pencil Boss** (`FlatHub3D.gd:422-435`, `PencilPaperBoss.gd:36-41`):
   - Snaps `Tablet3DContainer.visible = false` in 1 frame with zero lowering animation.

### Recommended Fix
1. Keep `Tablet3DContainer` locked permanently to `PRESET_FULL_RECT` (`transparent_bg = true`, `mouse_filter = IGNORE`) so its `SubViewport` aspect ratio never warps.
2. Move **all** tablet put-down, raise, and hide motion purely into `Tablet3D.gd` (`TabletPivot.position` + `TabletPivot.rotation_degrees` using `TRANS_CUBIC` / `EASE_IN_OUT`), lowering the tablet cleanly below the bottom camera frustum.
3. Reuse one shared `put_down_tablet()` / `pick_up_tablet()` animation across intro, room transitions, Pencil Boss, and `@flat`.

---

## 3. 3D Rooms Architecture (`RoomStage3D.tscn`, `RoomStage3D.gd`, `RoomConnectivityGraph.gd`)

### How Rooms Are Currently Built
- **Scene Shell** (`parabolan-dust/scenes/rooms/RoomStage3D.tscn:12-67`):
  - Built from 4 flat `PlaneMesh` quads: `FloorMesh` (`11 × 7`), `BackWallMesh` (`11 × 4.5`), `LeftWallMesh` (`7 × 4.5`), and `RightWallMesh` (`7 × 4.5`).
  - One overhead `SpotLight3D` (`KeyLight`, `light_energy = 9.0`, `shadow_enabled = true`) and one `FillLight` (`OmniLight3D`, `light_energy = 2.2`).
- **Atmosphere & Props** (`RoomStage3D.gd:315-485`, `RoomConnectivityGraph.gd:9-114`):
  - `apply_room_spec()` swaps wall/floor `.jpg` textures + tint colors on those 4 planes and sets `memory_load` on `memory_pixelate.gdshader` (`Room3DContainer` at `360 × 270`).
  - Doors spawn either as flat `QuadMesh` PNG cutouts (`pngfind.com-*.png`) 3cm off the wall or 3 colored `BoxMesh`es.
  - Puddles spawn as flat `CylinderMesh` discs; props load from mixed `kaykit_furniture`, `kaykit_restaurant`, `kaykit_dungeon`, and PolyHaven `.glb` files with `TEXTURE_FILTER_NEAREST` forced onto every material.

### Why They Look Bad
1. **No architectural volume:** Every room is the exact same open-top 4-plane box — no ceiling, no trim/baseboards, no recessed doorways, no beams/pillars, and no silhouette variety.
2. **Flat sticker doors:** PNG doors on flat quads look pasted onto walls rather than built into frames.
3. **Clashing asset styles:** Low-poly stylized KayKit models sit next to dark photorealistic PolyHaven scans, then get crushed to `360 × 270` pixelation.
4. **Unmotivated lighting:** One harsh top-down spotlight + flat omni fill instead of localized lamps/sconces/flickering fixtures with depth fog.

---

## 4. Small Flat Hub Architecture (`FlatHub3D.gd`)

### How the Flat Was Realized
- **Procedural `BoxMesh` Shell** (`parabolan-dust/scripts/rooms/FlatHub3D.gd:131-175`):
  - Constructed completely in GDScript inside a `SubViewport` (`7.4m × 6.4m × 2.95m`): floor (`black_painted_planks.jpg`), kitchenette floor inset (`blue_floor_tiles_01.jpg`), walls (`beige_wall_001.jpg`), ceiling (`asbestos_sheet_02.jpg`), a partition wall, and box-primitive door/window frames.
- **Lighting & Props** (`FlatHub3D.gd:85-232`, `367-390`):
  - Three `OmniLight3D` nodes (`main_lamp`, `kitchen_lamp`, `window_light`) with default `shadow_enabled = false`.
  - Furniture props (`fridge_A_decorated.gltf`, `couch_pillows.gltf`, `bed_single_A.gltf`, `WoodenTable_01.glb`, `Television_01.glb`, `korean_public_payphone_01.glb`, `potted_plant_01.glb`, etc.) are spawned and normalized via `_spawn_fitted_prop()` AABB scaling.
- **Walking & Collision** (`FlatHub3D.gd:445-663`):
  - Uses `Node3D` `_player` + XZ circle-vs-AABB sliding collision (`step_movement()`, `PLAYER_RADIUS = 0.30`), physical + logical `WASD` + Arrow keys, mouse-look, and `E` / Left-Click interaction.

### Why It Looks Awful
1. **Programmer geometry instead of a real level:** Raw `BoxMesh` walls, flat floor/ceiling slabs, and a glowing blue box pretending to be a window feel like a greybox test rather than an authored home.
2. **Zero shadows:** None of the 3 `OmniLight3D`s cast shadows, so furniture appears to float with flat uniform shading.
3. **Style clash inside one box:** Cartoon KayKit appliances/furniture sit directly beside realistic PolyHaven scans (`Television_01.glb`, `WoodenTable_01.glb`, `korean_public_payphone_01.glb`) in one cramped rectangle without real rooms/hallways.

---

## 5. LLM Council Verdict Summary (Bosses, Systems & Dec 14 Demo)

### Where the Council Agrees
1. **Unwired spine is the #1 blocker:** `Floor 1 -> Floor 2 -> Victory/Death -> Flat -> Loop 2` must replace `@boss` / `@flat` debug entry points immediately.
2. **Diegetic weirdness is the core hook:** The 3D room, tiltable tablet, drawable back, VHS pause, and OS-breaking moments are *Parabolan Dust*'s strongest differentiators.
3. **CLI friction needs an in-world crutch:** First-time players need a visible sticky command hint on the tablet bezel for `*look`, `$atk`, `|`, `ls`, `cat`, `worm`, and `sudo`.
4. **Boss onboarding is opaque:** Door Boss needs clearer telegraphing, Win95 BSOD needs explicit UI feedback showing how Minesweeper/Paint/Solitaire hurt the boss, and Depressed Door `rm -f` must not softlock.
5. **Side systems cannot ship disconnected:** `py`/`cpp` and Hunger/Thirst must either tie directly into boss counterplay/survival or be frozen for the demo.

### Where the Council Clashes
- **Cut vs. Connect (`@fnf`, `py`/`cpp`, Hunger/Thirst):** Contrarian & Executor advocate cutting `@fnf` and `py`/`cpp` now to ship cleanly; Expansionist advocates cross-system hooks (`py` tanking FNF lanes, `worm` revealing Minesweeper mines, tablet-back doodles bleeding onto Pencil paper).
- **Win95 BSOD & Pencil Boss viability:** First Principles & Contrarian warn both abandon the CLI verb and risk mouse OCR false negatives (Pencil); Outsider & Expansionist argue breaking the tablet interface is the game's most clippable magic.

### Blind Spots Caught in Peer Review
- **Blind playtesting & softlock recovery:** Budget a 30-minute cold playtest and a player-facing `reset` fallback once `@` debug commands are hidden.
- **Loop 2 state hygiene & payoff:** Define at least 1 altered Flat/terminal reaction in Loop 2 and verify zero leaked state on reset.
- **Release freeze & CTA:** Reserve Dec 13–14 for clean-machine `.exe` packaging and a "Demo Complete" wishlist/share CTA.

### Prioritized Recommendation
1. **Lock the Spine (Dec 5–7):** Wire `Floor 1 (Depressed Door + Door Boss) -> Floor 2 (BSOD Boss) -> Victory/Death -> FlatHub3D -> Loop 2` behind one state machine.
2. **Triage Bosses (Dec 7 Gate):** Keep **Door Boss** and **BSOD Boss** mandatory; keep **Pencil Boss** only if mouse OCR hits `>85%` accuracy by Dec 7; demote **`@fnf`** off the critical path.
3. **Freeze or Hook Side Systems (Dec 8):** Add a sticky bezel CLI hint; freeze `py`/`cpp` and Hunger/Thirst penalties unless wired cleanly in `<2 hours`; keep drawable tablet back & VHS pause.
4. **Loop 2 + Cold Playtest (Dec 9–11):** Add 1 Loop-2 memory payoff + 30-min blind playtest.
5. **Freeze & Ship (Dec 12–14):** Add "Demo Complete" CTA, freeze Dec 12, test clean-machine build Dec 13–14.
