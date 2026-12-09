# Characters Specification (`characters.md`)

> **Status:** Locked canon (Rounds 1–3 finalized 2026-12-09).

## Locked Demo Cast & Allegory
1. **You (The Tester)**
   - Actually did nothing awful—hiding at your PC to forget everything yourself and avoid talking to your parents. Normal Intro stays as-is as unreliable-narrator misdirection.
2. **Nyanbert / Meowbert** *(Represents: You — Subtle, Never Explicitly Revealed)*
   - Always with you (Nyanbert in tutorial, interchanges with Meowbert at shop).
   - Never states the reveal out loud; subtly mirrors you and keeps nudging you to **go outside**.
3. **Emma** *(Represents: Mom — Unkillable Demo Final Boss)*
   - Searches for you and Ed, playing weak/helpless to guilt you into coming home.
   - At earlier meetups, if you tell her to go away / won't go home, **she just leaves** until the Final Boss room.
   - At the Final Boss room (after repeated rejections + turned-down flat phone calls + Ed reuniting): you hear her, **`WHAT ARE YOUWAINTINFOOOOR.ogg` (`combat_urgent`)** starts, she confronts you about **not noticing her**, and the **unwinnable fight** begins.
   - **Finale rule:** Lose a few times while she notices → **rage-quit PC** → stand up into `FlatHub3D` → hear stomps/knocks & turn as the **3D front door visibly shakes** → **END OF DEMO**.
4. **Arp + Gio → Ed** *(Represents: Dad — split by Emma)*
   - **Arp:** Soft, calm, scared of Emma, never blames her; sent out by Emma while secretly searching for Gio.
   - **Gio:** Fast-thinking, restless, all-in, always in Nowhere, blames himself for not standing up to Emma, sometimes pities Arp.
   - **Ed (Silence Timer Rule):** When Arp and Gio meet, choices appear to tempt you—**speaking ruins the merge and they leave**. **Stay silent (~10–12s without typing)** so they merge into Ed and remember everything.
5. **Flat Phone Callers (`FlatHub3D`):**
   - Calls can come from **Mom**, **Dad**, or a **Friend** with everyday generic phrases and reply/decline choices.

## Locked Mechanics
- **5-State Attitude Stat:** Numeric attitude across 5 states (`-2` = Hostile/Bad, `-1`, `0`, `1` = Neutral, `2` = Allied/Good). Persists across loops.
- **10+5 Scene Array:** 10 individual scenes per character + 5 unique shared scenes when characters meet together, indexed by `scene_count` and filtered/skipped by attitude.
- **Talk Tradeoffs (`Item vs. Info vs. Story`):** Drop-list navigated with `Up`/`Down` arrows (or typed); picking a story line can lock out pickups/coins and vice versa. **Attacking NPCs is disabled for the demo.**
- **NPC-Taught Battle Codes:** Characters share secret commands in dialogue that players memorize for combat advantages.
- **Visual Style:** 2D pixelated billboard cutouts (*Danganronpa* style + *DOOM* pixelation) inside 3D rooms.
