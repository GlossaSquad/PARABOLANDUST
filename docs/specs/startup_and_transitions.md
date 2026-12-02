# Startup Sequence, Main Menu & Room Transitions (`startup_and_transitions.md`)

> **Status:** Locked Direction — Waiting on user's time-coded intro text & logo confirmation before implementation.

## 1. Boot & Startup Flow
1. **OS Selection:** Game boots into an **OS Selection** screen, then launches into the **Terminal**.
   - *Change:* Remove `ESC` opening BIOS in the first place; BIOS is opened via the tablet startup menu (`BIOS`) or terminal command.
2. **Time-Coded Intro Story + ASCII Art:**
   - Terminal prints story text synchronized to user-provided **time codes**.
   - **ASCII art** renders after the story text.
3. **Element-by-Element Logo Reveal:**
   - Logo (from `references/logos/`, e.g. `logo.png` + user-provided text/elements) appears slowly **element by element**.
4. **Tablet Lowering + DVD Screensaver -> Startup Menu:**
   - Tablet **slowly lowers down** to its resting position, revealing the **startup screen**.
   - Logo switches into **DVD-bouncing mode**, changing color on each bounce / press.
   - Pressing a key/input **dismisses the DVD logo** from the tablet and shows the **Startup Menu list**:
     - `New Game`
     - `Continue`
     - `Saves`
     - `BIOS`
     - *(etc. — e.g. `Quit`)*

---

## 2. Startup Room Rule
- Each **startup room** is **randomized**, but must contain **only 1 door**.

---

## 3. Room Transition Sequence (Tablet Up -> Switch -> Down)
- **"Up"** = tablet rises to **occupy full screen**.
- Every time the player passes through a door to another room:
  1. Tablet goes **up** (full screen), showing the transition list / room-change log.
  2. Room transitions to the next room behind the tablet.
  3. Tablet goes **down** to its normal resting state.

---

## 4. Assets & Inputs Pending from User
- Full **intro text + time codes** and **ASCII art**.
- Confirmation of exact logo file in `references/logos/` (currently present: `logo.png`, `rec.png`, `short*.png`, `*.png` ASCII-named files) or text-element breakdown.
