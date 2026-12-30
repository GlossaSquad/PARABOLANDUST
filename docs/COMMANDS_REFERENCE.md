# ParabolanDust — Commands Reference (Player & Admin)

## How to Activate Privileged (Admin / `sudo`) Commands

1. **Secret Dev Code (Recommended):** Open the **BIOS** settings (`F10` or `bios`), then type **`00220011`**.
   - Shows `[SUDO RIGHTS GRANTED] Full test & debug access unlocked.` and unlocks all admin commands immediately.
2. **In-Game Item:** Hold the `sudo` item in your run inventory.

---

## 1. Player Commands — Free / Utility (No Char Limit, No Turn Cost)

| Command | What It Does | When Activated |
| --- | --- | --- |
| `help` | Shows basic commands and up to 3 undiscovered intuition hints | Always |
| `clear`, `cls` | Clears terminal output; resets Flag Jammer's verb-lock | Always |
| `;` (or end-turn keyword) | Ends your turn (append `;` to a command to auto-end turn) | Combat / Tutorial fight |
| `s` | Prints compact syntax cheat-sheet | Always |
| `st` / `st -i` / `st -e` / `st -m` | Shows HP (`st`), full stats (`-i`), room info (`-e`), or cross-loop memory/clues/NPCs (`-m`) | Always |
| `inv`, `inventar` | Lists owned items, pickups, and coins | Always |
| `look` (`*look`) | Describes the current room and visible exits/props | Always |
| `inspect <target\|1..N>` (`*inspect`) | Inspects props/items/enemies; in combat grants `+3` char limit (1/room) | Always |
| `ls [path]` | Lists virtual filesystem (`/`, `/room`, `/inv`) | Always |
| `cat <path\|code>` | Reads virtual file or item/pickup/enemy entry | Always |
| `worm <path> <key> <±1..3>` (`*worm`, `$worm`) | Shifts numeric stat in `/room/enemy.cfg` or `/inv/stats.cfg` (±1..3, 1/room) | When `worm` item is owned |
| `use <code>` (`*use`) | Uses pickup (`med`, `key`, `pick`, `bmb`, `ptr`) | When pickup is in inventory |
| `enter <forward\|left\|right>` (`@enter`) | Moves through room exit | Room cleared / free-time zone |
| `call nyanbert`, `nyanbert` | Summons Nyanbert for contextual room/enemy hints | Always |
| `note <text>` | Saves a permanent note on the back of the tablet | Always |
| `py <code>` / `python`, `cpp <code>` / `c++` | Runs built-in Python / C++ mini-interpreter | Always |
| `tutorial`, `@tutorial` | Starts/restarts Meowbert's tutorial | Always |
| `reset` | Starts a clean run | Always |
| `bios`, `@bios` | Opens BIOS / Settings overlay | Always |
| `F10` key (or `Esc`, then `F10`) | Pauses the game and opens the same BIOS / Settings screen | Always, also mid-fight |
| `fov [40-76]`, `set fov` | Displays or changes the camera field of view (default 52) | Always |
| `aspect [4:3\|16:9]`, `set aspect`, `@aspect` | Displays or switches screen aspect ratio | Always |
| `@flip` | Flips the 3D tablet front/back | Always |
| `@intro`, `@rareintro`, `@menu` | Replays intro / rare intro / returns to main menu | Always |
| `quit`, `exit`, `q:`, `@quit`, `@exit` | Prompts `y/n` to exit the game | Always |

---

## 2. Player Commands — Room & Combat Actions (30-Char Limit, Supports `|` Piping)

| Command | What It Does | When Activated |
| --- | --- | --- |
| `talk` | Talks to NPC or attempts to pacify nervous enemies | Dialog / Shop / Combat |
| `buy <item>` | Purchases an item or pickup | Shop rooms |
| `atk` (`attack`, `hit`) | Deals `base_atk` damage | Combat |
| `def` (`defend`, `block`) | Adds `+8` block and restores syntax buffer limit | Combat |
| `foc` (`focus`) | Multiplies next/piped damage by `1.5x` (`2.0x` with passive) | Combat |
| `swp` (`sweep`, `aoe`) | Deals AoE damage (`0.75x`, `1.15x` with `swpmod`) to all enemies | Combat |
| `brk` (`break`, `stun`) | Deals `0.6x` (`1.0x` with `brkmod`) damage and stuns/weakens target | Combat |
| `drn` (`drain`) | Deals `0.8x` (`1.1x` with `drnmod`) damage and heals `5` (`8`) HP | Combat |
| `pry` (`parry`), `hex` (`dot`), `bld` (`bleed`, `sac`) | Parry stance (+block, wider F-parry window this enemy turn), DoT hex, or self-bleed/sacrifice | Combat |
| `F` key (not typed) | Parry the enemy strike with the tablet when `!` flashes (0 DMG); parry **every** attack of the turn and press `F` again right after the last one to smash **all** enemies for `base_atk`. The turn scale on top shows who strikes and when. Each parry costs 5 chars on your next turn (parries never leave you below 10). On paper (broken tablet) the enemy rips the sheet instead: still 0 DMG, but no smash | Enemy turn (after `;`) |
| `a`, `d`, `f` | 1-char aliases for `atk`, `def`, `foc` | Combat + `alias` item owned |
| `pulse`, `siphon`, `surge`, `mirror`, `vortex`, `static`, `void`, `echo` | Unique run/item combat abilities | Combat (when unlocked in run) |
| `fnf`, `@fnf` | Launches FNF rhythm battle | Only in `rhythm_phantom` room |

---

## 3. Admin / Privileged Commands (`sudo` Required)

> **Activation:** Type `00220011` in the BIOS settings (`F10` or `bios`), or hold the `sudo` item. Without it, these return `Permission denied` or `user is not in the sudoers file`.

| Command | What It Does | When Activated |
| --- | --- | --- |
| `sudo kill` | Sets active enemy HP to `0` and clears the room | `sudo` active |
| `sudo heal [amt]` | Heals HP by `amt` (or full `max_hp`) | `sudo` active |
| `sudo give <code\|coins> [qty]` | Grants any item, pickup, or coins | `sudo` active |
| `sudo skip`, `sudo enter` | Marks current room complete and advances to next room | `sudo` active |
| `sudo worm <path> <key> <delta>` | Uncapped `worm` edits (any file, any delta, unlimited/room, `hp`/`coins` in `/inv/stats.cfg`) | `sudo` active |
| `sudo <any cmd>` | Executes any command bypassing char limit, mode sigils, door minigames, and door boss chase | `sudo` active |
| `boss <door\|bsod\|pencil\|emma>`, `@boss <...>` | Launches any boss encounter directly | `sudo` active |
| `boss tablet [enemy]`, `@boss tablet [enemy]` | Turns the current room into the broken-tablet trap: one ordinary enemy (`fluffy_rabbit` by default) whose first strike breaks the tablet in two, then commands are written on paper (the sheet is thrown at the enemy with an attack, at the end of the turn or when the chars run out; an attack with a focus in the same command, e.g. `foc \| atk`, flies as a paper plane; `Ctrl` `+` / `-` zoom the sheet). In a normal run it is the first fight of floor 2 | `sudo` active |
| `@door [simon\|depressed]` | Launches door minigame in practice mode | `sudo` active |
| `@edmerge` | Triggers the Arp + Gio → Ed reunion scene/puzzle | `sudo` active |
| `@flat` | Enters the 3D Flat Hub (`FlatHub3D`) | `sudo` active |
| `fnf [1\|2\|track]`, `@fnf [1\|2\|track]` | Launches FNF rhythm battle from any room | `sudo` active |
| `debug ...` | Debug toolkit (`--room`, `--give`, `--spawn`, `--stat`, `--attitude`, `--vfx`, `--exec`) | `sudo` active |
| `@testroom [theme\|2d] [seed]` | Loads 3D themed room or 2D stage | `sudo` active |
| `@slotroom [seed]`, `@regenfill`, `@regenslots [seed]`, `@debugslots`, `@validate` | Generates, toggles, and validates 3D prop-slot rooms | `sudo` active |
| `@sfx [id]`, `@music [id\|stop]` | Lists or plays any SFX clip or music track | `sudo` active |
