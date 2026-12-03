# Parabolan Dust — Playtest & Review Checklist (`QA_CHECKLIST_REVIEW.md`)

> **How to use:** Play through each section in `play_demo.bat`, mark `[x]` if good or write your fix note next to it, then paste your notes back so we refine each part in the exact direction you want.

---

## 1. Startup, Intro & Main Menu
- [ ] **Boot Splash:** Confirm if Godot splash should be removed (`boot_splash/show_image=false`).
- [ ] **OS Select (`NOWHERE-DOS` / `PARABOLAN-UNIX` / `BIOS`):** Navigation, sounds, `Space`/`Enter` confirm.
- [ ] **Intro Sequence:** Phrase timing vs. `intro.ogg`, `Space`/`Enter` skip works, no unwanted timer/HUD.
- [ ] **Tablet Lowering:** Smooth 60fps lowering into DVD screensaver (`press any key to start`).
- [ ] **Main Menu:** Bigger menu text (`26px/28px`), top-left corner glitch logo (thicker lines, gentle turn), locked camera, full 51s `mainmenu.ogg` loop.
- *Notes / direction to improve:*

---

## 2. 3D Tablet, Camera & VHS Pause
- [ ] **Tablet Back Drawing (`Alt` / `@flip`):** Completely blank surface, hold left-click to draw visible dark lines, right-click clears, drawings stay until new run.
- [ ] **New Command Discovery:** First-time commands highlight in `#ff66cc` and appear on the tablet back for the current run.
- [ ] **Camera Hover Lock:** 3D room camera freezes while mouse is over the tablet/terminal, resumes when outside.
- [ ] **Retro Desktop Cursor:** Custom arrow/I-beam cursor feels crisp.
- [ ] **VHS Pause (`ESC`):** Freezes game & music, plays `turningoffthepc.ogg` + low-volume `startup.ogg` hum, shows VHS static + blinking `|| PAUSE`.
- *Notes / direction to improve:*

---

## 3. Core Exploration, NPCs & Needs
- [ ] **Free-Time Zones:** Unlimited actions in Spawn, Shop, Dialog, Chest, and cleared rooms (`*look`, `*inspect <target>`).
- [ ] **Persistent NPCs:** `#talk` and `#reply 1-3` with `Arp`, `Emma`, `Gio`, `Meowbert`; choices persist across floors.
- [ ] **Hunger & Thirst + BG Music:** Moving rooms depletes Hunger/Thirst (`st -i`); dropping `<= 25%` switches exploration BG music to `badhabit.ogg`; eating/drinking (`food`/`water`) returns to normal `waldkfr2.ogg` / `walktrhouht.ogg` (39s loop).
- [ ] **Room Decor:** Verify zero door PNGs or wood slabs appear as wall decor.
- *Notes / direction to improve:*

---

## 4. Terminal Tools & World Filesystem
- [ ] **`help` command:** Clear list of basic commands.
- [ ] **World FS (`ls`, `cat`, `worm`):** `ls /room`, `cat /room/enemy.stat`, `cat /inv/stats.cfg`, `worm` item `±1..3` edits (1/room).
- [ ] **`sudo` item:** Unlocks `sudo kill|heal|give|skip|worm|<any cmd>` and bypasses limits.
- [ ] **Python & C++ Interpreter:** Try `py for i in range(5): print(i*i)` and `cpp int s=0; for(int i=1;i<=4;i++){s=s+i;} cout<<s<<endl;`.
- *Notes / direction to improve:*

---

## 5. Door Minigames, Bosses, Rhythm & Flat Hub
- [ ] **Door Minigames:** `@door simon` (4-color sequence) and `@door dep` (Depressed Door on `does doors dream of no kicks.ogg`, deletes itself on fail).
- [ ] **Door Boss (`@boss door`):** 4-room survival chase (`left/center/right` + `seal <dir>`).
- [ ] **Win95 BSOD Desktop (`@boss bsod`):** Mounted on the 3D tablet screen with 1:1 mouse clicks, playable Minesweeper + Paint + Solitaire on `deception.ogg`.
- [ ] **Pencil-on-Paper Boss (`@boss pencil`):** Hides 3D tablet, hand-drawn letters recognized and sent into `CommandParser`.
- [ ] **FNF Rhythm Battle (`@fnf` / `@fnf 2`):** 4-lane arrows inside tablet desktop on `Project_9.ogg` and `completewaste.ogg`.
- [ ] **Low-HP `onvergeofdeath.ogg`:** Gets louder below `35%` HP; plays last `10s` on death.
- [ ] **Post-Loop 3D Flat (`@flat`):** WASD + mouse look, `E`/click Fridge/Plant/Charger/Phone/Front Door on `plsssgetfrompccc.ogg`.
- *Notes / direction to improve:*
