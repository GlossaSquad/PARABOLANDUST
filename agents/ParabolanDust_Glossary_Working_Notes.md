# Parabolan Dust — Glossary Working Notes

> Captures the project owner's answers from the glossary design interview. These notes are the current direction for the overall game glossary, not a completed or fully specified game design. Keep unresolved details open until confirmed.

## Purpose and document structure

- The glossary should become the project's definitive overall reference and cover game mechanics.
- It may be split into linked files by topic, such as characters, story, mechanics, objects, events, and rooms.
- The initial glossary should capture the overall project information and establish a foundation. Topics can be expanded later.
- A separate story glossary will be created later. The current work should focus on overall information and mechanics.
- Existing source extraction: [ParabolanDust_Game_Overview.md](ParabolanDust_Game_Overview.md). It records information extracted from `allinfopd.md`; these working notes add the owner's decisions and clarify intended direction.

## Core play experience

- The main process is reading logs, story, and other information, then choosing how to act.
- **Logs** are the main text units in the world. All characters refer to them. All information the player receives is presented as logs, including character words, information, and choices.
- In encounters, the player analyzes how best to respond to enemy actions and writes code to attack, defend, act, and use items.
- Combat is turn based. Enemies attack only after the player has completed their turn.
- Player choices are irreversible. Examples include speaking with characters, acting against enemies, taking items, and choosing between routes or rooms. The demo should contain a limited number of such choices while laying the foundation for future development.
- Rank rises in response to good commands, high damage, and effective item or combo use. Rank grants benefits such as dealing more damage and taking less damage, while enemies also become stronger at higher rank.

## The loop and world persistence

- The world traps each person in a loop, described through the ouroboros concept; people cannot escape it.
- The main goal of the whole game is to finish the loop.
- A loop can end mostly with the protagonist's death, by beating the boss, or by finding a secret entrance.
- Each loop ending includes commentary from the main hero and the Purveyor, plus some changes in the world.
- An ending may affect future games, for example by lowering difficulty or changing the rarity of some events.
- Persistent or meta-progression may include Tablet stats, unlocked items, events, bosses, relationships, and other features.
- Across runs, the player may permanently increase HP, build their character, and choose between upgrade tradeoffs such as more code lines versus less HP, or less attack versus more events. Pickups or events can grant meta-progression choices.

## Choices and saving

- The implementation should have a layer that stores the current choice and temporarily modifies the corresponding database field, using a text file or SQLite as possible storage.
- If the player shuts down the game immediately after making a choice and that choice cannot be saved (or is detected as a corrupted save attempt), the player should encounter a secret event and achievement.
- Exact transaction, recovery, and trigger conditions remain to be decided.

## Commands and code input

- Players start with default commands learned from the beginning, including `attack`, `hp`, and `talk`.
- A run can provide parameters using `-` and `--` flags, as well as new commands learned from characters.
- There should be a class or language layer where command syntax and related information are defined. Players can open this reference or learn/discover commands through characters.
- Commands may be entered as a pipe/combo of items and commands or as several lines submitted together.
- Actions in one submission do not happen simultaneously; they resolve in sequence.
- Example pipe:

  ```text
  attack j -i flying feather | heal -i rot apple | upsec -c emily
  ```

- Example multi-line submission:

  ```text
  heal -best
  attack j
  defend
  enter
  ```

- The example feedback for a successful sequence includes a message such as `good combo, rank up`, followed by action results such as `healed 5 hp` and `attacked j, done 15 damage`.
- A bad command produces a tablet vibration and a notification that turns red briefly.
- Each round/turn has a limited number of code lines and the player has limited life. Wasted lines can cost HP when an enemy is able to attack.
- A difficulty enhancer could limit the number of wrong code lines allowed.
- Exact meaning of “line” when commands are separated by pipes, line costs, turn submission rules, error effects, and enemy-phase timing within a batch remain undecided.

## Tablet and player progression

- “Tablet” is a placeholder for the player; player stats live on the `Tablet` class.
- Persistent Tablet progression can include HP, terminal power, special abilities, and a larger core/code-line budget.
- Rank is a combat benefit and also makes enemies stronger; its duration and reset rules remain undecided.

## Items

- The target item roster is 40 items.
- Current intended categories:
  - 20 stat-up items, affecting attributes such as HP, attack, code lines, versatility, and similar stats.
  - 10 passive-ability items. Example: a command can be accepted when only two or four letters are entered instead of the full command name.
  - 5 active-ability items, used for actions such as attacking or defending with an `-i` flag.
  - 5 story-oriented items, based on the earlier 40-item breakdown in the source overview; their precise purpose and effects are not yet confirmed.
- Items can participate in combos with commands and other items.

## Demo direction

- The demo should not contain a large number of irreversible choices or systems, but it should lay the foundation for future development.
- Exact demo content and the minimum systems it must demonstrate remain undecided.

## Decisions still open

The following questions were presented for the next interview round and have not yet been answered:

1. Whether Enter submits a batch whose commands resolve sequentially, whether later valid commands continue after a malformed command, and when the enemy phase begins.
2. Whether the line limit counts each command/action (including pipe-separated actions) or each physical line.
3. Whether the Tablet command reference records all learned commands and parameters, with logs providing hints to hidden uses.
4. Whether the save-interruption secret event triggers only for an actually detected incomplete choice transaction, and how pending choices are journaled and recovered.
5. Whether rank modifiers apply within one encounter and reset for the next encounter, or persist differently.
6. Whether the five story items primarily unlock or alter choices, logs, routes, or events, and whether they have secondary gameplay effects.
7. Whether run events award persistent upgrade options selected between loops, and how currencies/caps work.
8. Whether death, boss victory, and secret entrance each get distinct commentary and persistent world consequences.
9. What the demo must demonstrate, such as a route choice, a character-taught command, a complete command-based fight, and a consequence persisting into a second loop.

