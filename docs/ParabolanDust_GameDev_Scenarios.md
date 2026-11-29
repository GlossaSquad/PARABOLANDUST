# Parabolan Dust — Best-Practice Game Dev Scenarios & Action Playbook

> **Purpose:** Concrete "If X happens, do Y" decision playbook tailored to **Parabolan Dust** (Godot 4.7, 2D CRT terminal roguelike, EN/UA, indie/student team).

---

## Scenario 1: Starting From Zero Code ("The Week-1 Vertical Slice")
**Situation:** You have rich docs (`GLOS-91`–`148`), 8 OST tracks, and UI/3D assets, but 0 lines of GDScript in `parabolan-dust/`.
**Best Approach:**
1. **Lock the 4-File Godot Scaffold First:**
   - `Autoload/RunState.gd` (`Terminal` stats, `combo_rank`, inventory, `pending_choice_tx`)
   - `Parser/CommandParser.gd` (EBNF tokenizer, 30-char non-space counter, atomic `|` validation)
   - `Data/ItemData.gd` & `Data/EnemyData.gd` (`Resource` schemas)
   - `Scenes/TerminalDesktop.tscn` (2D CRT `Control` layout: Log feed, Status/Target bar, `LineEdit` input)
2. **Build 1 Room Only:** 1 enemy (`[r] Rabbit`), 3 base commands (`look`, `attack`, `et`), 2 items (`feather`, `apple`), and 1 non-numerical rule.
3. **Wire `CHK-CODE-01..06` Headless Tests Day 1:** Run `godot --headless -s res://tests/test_consistency.gd` after every change so parser and turn-lock invariants never regress.

---

## Scenario 2: Balancing 40 Items & Pipe Combos ("Avoiding Spreadsheet Hell")
**Situation:** Multiple items, rank multipliers, and 3-stage pipes interact, making manual balance guesswork unreliable.
**Best Approach:**
1. **Anchor Everything to 3 Archetypes:** Every new item must clearly serve *Code-Golfer* (pipe/alias compression), *Heavy Parser* (high single-hit stats), or *Social Engineer* (karma/taming/utility).
2. **Enforce `CHK-DOC-03` (3–7 Char ASCII Slugs):** Never balance an item by giving it a 14-character name. Keep all base slugs compact.
3. **Headless Combat Simulator:** Write a 50-line GDScript CLI script that simulates 500 turns of each archetype against your 5 demo enemies and prints average turns-to-kill and HP remaining. Fix math outliers in data (`.tres`/JSON), not in code.

---

## Scenario 3: First Blind Playtest ("Players Quit Over Typos or Confusion")
**Situation:** You hand the build to 3–5 fresh players who haven't read your docs.
**Best Approach:**
1. **Zero-Explanation Rule:** Sit silently while they play Room 1 ("Killer Rabbit" tutorial). Note every moment they hesitate for >10 seconds.
2. **Log Telemetry Locally (`GLOS-107`):** Record every failed command string, typo rate, and death room to `user://run_logs.json`.
3. **Diagnostic Thresholds:**
   - If **>20% of failed turns** are typos/unknown flags → Improve live green/red syntax highlighting and keep active target IDs + syntax hints pinned on the HUD.
   - If **players spam 1 command** (`attack r` every turn) → Strengthen `GLOS-106` non-numerical enemy counters (e.g., *Pipe Armor* or *Verb Lock*).
   - If **runs stall** → Add the Turn-4 Impatience escalation clock (`GD-1.4`).

---

## Scenario 4: Deadline Crunch / Scope Creep ("Cutting Without Killing the Game")
**Situation:** Course/release deadline approaches and 40 items + 6 characters + 3D + backend won't all finish at high quality.
**Best Approach — Strict Cut Order (Protect the Core Hook):**
1. **Cut First (Zero Gameplay Loss):** Lab5 `.NET/Blazor/PostgreSQL` backend (`GLOS-136` → use `user://save.json`), real-time timers (`GLOS-132`), and seeded challenge runs (`GLOS-134`).
2. **Cut Second (Pipeline Simplification):** 3D Blender room / Jolt physics → ship pure 2D CRT Desktop (`gl_compatibility` renderer) so it runs at 60 FPS everywhere + Web.
3. **Cut Third (Content Compression):** Trim 40 items → **15 handcrafted high-impact items** (`SWOT C2`), and 6 characters → **Player + Purveyor + Lost Pair A/B + Motherly Figure** (merging Mean/Overbearing traits).
4. **Never Cut:** The 30-char pipe parser, live enemy intent logs, Lost Pair milestone loop, 1 secret/save-scum fourth-wall moment, and crisp CRT audio-visual feedback.

---

## Scenario 5: Demo Release & Marketing ("itch.io Web First → Steam Next Fest")
**Situation:** You need 5,000+ demo downloads, 10,000+ wishlists (`SMART.docx`), and streamer traction (`SWOT A10`).
**Best Approach:**
1. **Launch Free on itch.io (Web HTML5 + Windows) First:** Browser play has zero download friction—streamers and Reddit/Discord playtesters click and play in 5 seconds.
2. **Instrument "3-Second Clip Moments" (`GLOS-126`):** Ensure the Killer Rabbit bait-and-switch (Room 1), the Purveyor Save-Scum Glitch Room, and a 28-char 3-pipe boss kill have punchy screen shake, CRT color shifts, and an auto-generated shareable **"Winning One-Liner Card"** screenshot.
3. **Patch Fast, Then Steam Demo:** Fix top 5 friction points from itch.io `run_logs.json` feedback, lock EN/UA localization, add Steam Wishlist CTA (`GLOS-129`) on the Main Menu and Demo Cliffhanger, and submit to Steam Next Fest.
