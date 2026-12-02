# House Interludes (`house_interludes.md`)

> **Status:** Draft Spec — Core concept captured; open questions below need confirmation before implementation.

## 1. Core Loop Integration
- Between runs / at specific story or loop checkpoints, the player **leaves the game** (steps away from the tablet/PC) and enters **their house**.
- Each visit follows a short, grounded routine:
  1. Complete **1–2 small mundane tasks** (e.g., grab a snack, go to the toilet, take out trash, drink water).
  2. Receive **1 phone call** — every interlude guarantees a call from **Mom** or **Dad**.
  3. Return to the tablet/PC to resume the game.

---

## 2. Progressive Decay (House State)
- **Visit 1 (Normal):** Clean, lived-in, ordinary apartment/house.
- **Visit 2+ (Trashier Each Time):** Progressive visual and environmental degradation across visits:
  - Dishes piling up, takeout boxes, overflowing bin, stains/clutter, dimmer/flickering lights, unwashed laundry, etc.
  - Mirrors the player's prolonged isolation / Ouroboros loop obsession.

---

## 3. Small Tasks (Examples)
- `Grab a snack` (kitchen / fridge)
- `Go to the toilet` (bathroom)
- *(Expandable pool: `Drink water`, `Check the door`, `Throw out wrappers`, `Wash face`)*

---

## 4. Parent Phone Calls (Mom / Dad)
- **Trigger:** Occurs **every** house visit (either mid-task or right after finishing the task).
- **Caller:** Alternates or rolls between **Mom** and **Dad**.
- **Tone:** Grounded, slightly concerned or mundane check-ins that contrast with the surreal game world (and subtly react to how long you've been holed up).

---

## 5. Open Questions (Need User Confirmation)
1. **When does a house interlude trigger?** (After every death/run end, after beating a floor/boss, or manual `leave`/`stand up` command?)
2. **Perspective & controls:** Same 3D room + terminal/prompt style, or free-walk 1st-person / clickable room hotspots?
3. **Call presentation:** Voice/SFX + text transcript with dialogue choices, or one-way voicemail/monologue?
4. **How many decay stages** for the demo? (e.g. `3` stages: Normal -> Messy -> Wrecked)
