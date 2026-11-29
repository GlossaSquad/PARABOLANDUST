# Actions & Terminal Syntax Specification (`actions.md`)

> **Status:** Active spec. Linked to [ParabolanDust_Terminal_Syntax_Grill_Me.md](../ParabolanDust_Terminal_Syntax_Grill_Me.md).

## Locked Rules
- **Turn Structure:** 1 composed action per turn within **30 non-space characters** (spaces excluded; counter turns red & blocks `Enter` if exceeded).
- **End-Turn Keyword:** `;` by default (player-configurable). Player can send free/inspection/dialogue commands before `;`; enemies act only after `;`.
- **Bad Command Penalty:** Invalid/incomplete command wastes the turn's action (unless nullified by **`clickbait`**, 1/room).
- **Pipe (`|`) Synergy:** Piped commands combine via explicit **multiply / sum rules**.
- **Status & Help Commands (`st`, `s`) — Free Commands Confirmed:**
  - `s`: Returns/opens the **Tablet help view** in console to see usable commands.
  - `st`: Logs damage dealt to enemy & damage taken by player after each attack.
  - `st -e`: Shows remaining enemy stats.
  - `st -i`: Shows player's current stats.
  - `inv` / `inventar`, `cat` / `inspect`: Free inventory code list & full description lookup.
- **Localization Invariant (`CHK-DOC-02`):** Terminal input verbs, flags, target IDs, and item codes stay **strictly English ASCII** in both EN and UA builds.

## Open Questions (Single-Theme Grill-Me: Actions & Terminal Syntax)
1. **Free vs. Turn-Consuming Typos:** Whether mistyping a free inspection command (`inv` vs `inventar`) warns safely or wastes the combat turn.
2. **Pipe (`|`) Multiply vs. Sum Rules:** Exact formula for which piped verb/item combinations sum vs. multiply, and max piped segments per turn.
3. **Configurable End-Turn Keyword:** Exact command to change `;` (e.g., `set end <kw>`) and reserved characters.
4. **Base Verb Roster:** Confirm starter verbs (`attack`, `defend`, `heal`, `use`, `talk`, `buy`, `enter`).
