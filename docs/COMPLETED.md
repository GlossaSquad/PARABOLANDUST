# Parabolan Dust — Completed Features Log (`COMPLETED.md`)

> **Updated:** 2026-12-04  
> **Progress:** 5 of 5 planned gameplay slices done + UI/audio/terminal/needs polish complete.

---

## 1. Free-Time Zones & Persistent NPCs (Slice 1)
- **Turn-free exploration:** Unlimited `*` / `#` actions in Spawn, Shop, Dialog, Chest, and cleared rooms until `*enter next` (`GameplayLoop.gd`, `TerminalUI.gd`).
- **Terminal-only room inspection:** `*look` and `*inspect <target>` list NPCs, props, and clues; first inspection per room awards `+2 coins` once.
- **Persistent cross-floor NPC memory:** `arp`, `emma`, `gio`, and `meowbert` persist `attitude` (`-2..2`), `scene_count`, `met_floors`, `last_choice`, and `taught_codes` across floors via `#talk` and `#reply 1-3` (`RunState.gd`).

## 2. World-as-a-Filesystem + `worm` & `sudo` (Slice 2)
- **Virtual world filesystem (`WorldFilesystem.gd`):** `ls` and `cat` on `/`, `/room/*` (`info.txt`, `exits.cfg`, `enemy.stat`, `shop.cfg`, `npc.cfg`), and `/inv/*` (`stats.cfg`, `items.cfg`, `pickups.cfg`).
- **`worm` item (`GameDB.gd`):** Step-bounded `±1..3` numeric shifts and line swaps (`worm <path> <key> <delta>` / `worm <path> swap <a> <b>`), gated to 1 edit per room with read-only & HP `>= 1` guardrails.
- **`sudo` item (`GameDB.gd`):** Root override (`sudo kill|heal|give|skip|worm|<any cmd>`) bypassing FS locks, sigils, and step limits.
- **`help` command:** Lists color-coded basic commands across `$`, `*`, `#`, `@`, and tools.

## 3. Door Minigames (Slice 3)
- **Simon Says Door (`@door simon`):** Flashes 4-color sequence (`R/G/B/Y`); mismatch costs `-5 HP` with clean retry (`DoorMinigame.gd`).
- **Depressed Door (`@door dep`):** Word-scoring Hope system (`30/30` in 4 turns for `+5 coins`); plays `does doors dream of no kicks.ogg`. Failing causes the door to delete itself (`rm -f /room/exit_door`).
- **Floor spawning:** 2 locked minigame doors per floor (alternating Simon Says and Depressed Door).

## 4. Three Signature Bosses & FNF Rhythm Battle (Slice 4)
- **Door Boss (`@boss door`):** 4-room survival chase (`LEFT | CENTER | RIGHT` clues + `seal <dir>`) wired to `boss_door` music (`DoorBossChase.gd`).
- **Win95 BSOD Desktop Boss (`@boss bsod`):** Full Win95 desktop mounted directly on the 3D tablet screen with 1:1 3D-raycasted mouse clicks, real Win95 icons (`Start.png`, `Program.png`, `Paint.png`, `MyComputer.png`), playable **Minesweeper (5×5)**, **Paint VRAM patch**, and **Solitaire (A→6)** on `deception.ogg` (`Win95BsodDesktop.gd`).
- **No-Tablet / Pencil-on-Paper Boss (`@boss pencil`):** Hides the 3D tablet and opens lined paper where mouse pencil strokes are recognized by `HandwritingCommandParser.gd` and transferred straight into `CommandParser.parse_command(...)` (`PencilPaperBoss.gd`).
- **FNF 4-Lane Rhythm Battle (`@fnf` / `@fnf 2`):** In-desktop `FNF.EXE` window (`Arrows`/`WASD`, `SICK!/GOOD/OK/MISS`, combo, tug-of-war HP bar) wired to `Project_9.ogg` (Part 1) and `completewaste.ogg` (Part 2) (`FnfRhythmBattle.gd`).

## 5. Terminal, Tablet, Audio & Visual Polish
- **Built-in Python & C++ interpreter (`MiniCodeInterpreter.gd`):** Run real `py <code>` and `cpp <code>` scripts in the terminal (persistent variables, `if`/`while`/`for`, `print`/`cout`, `5000`-step loop guard).
- **Blank per-run mouse-drawable Tablet Back (`Tablet3D.gd`, `TabletBackCanvas.gd`):** All hardcoded commands removed; flip with `Alt` and left-click/drag to draw freehand on the back of the 3D tablet (right-click clears); newly discovered commands highlight in `#ff66cc` and stay until a new run.
- **VHS Pause Overlay (`VhsPauseOverlay.gd`, `vhs_pause_static.gdshader`):** `ESC` freezes the scene tree & music, plays `turningoffthepc.ogg` + low-volume looping `startup.ogg`, and displays animated VHS static + blinking `|| PAUSE`.
- **Low-HP `onvergeofdeath.ogg` system (`AudioManager.gd`):** Loops the main body louder as HP drops below `35%`, and plays the last `10s` when HP hits `0`.
- **Startup, Camera & Cursor Polish:** Smooth 60fps tablet lowering (`Tablet3D.gd`), thicker gently swaying glitch corner logo on the main screen (`logo_glitch_tint.gdshader`), Retro Desktop cursor (`Settings.gd`), locked camera on main screen & while hovering the tablet (`RoomStage3D.gd`), and `Space`/`Enter` intro skip.

## 6. Post-Loop 3D Free-Roam Small Flat & Survival Needs (Slice 5)
- **3D Free-Roam Small Flat (`FlatHub3D.gd`, `@flat`):** First-person WASD + mouse look + `E`/Click apartment hub with optional buff tasks (**Fridge** = 100% Hunger/Thirst + `+10 Max HP`, **Window Plant** = `+2 ATK`, **Tablet Charger** = `+4 Char Limit`), **Desk Phone** reactive Ouroboros messages, and **Front Door** to enter the next loop (`plsssgetfrompccc.ogg`).
- **Hunger & Thirst + Dynamic BG Music (`RunState.gd`, `AudioManager.gd`):** Depletes on room movement; `food` & `water` pickups available in shops and fridge. Dropping `<= 25%` hunger or thirst switches exploration BG music to `badhabit.ogg`, and feeding/hydrating restores regular `waldkfr2.ogg` / `walktrhouht.ogg` / `thefurtehdskls.ogg`.

---

## Remaining Optional Work
- **Optional:** Hide Godot boot splash in `parabolan-dust/project.godot`.
- **Custom tracks to drop in later:** `boss_door.ogg` and `boss_pencil.ogg` in `parabolan-dust/assets/audio/music/`.
