# Local design sources snapshot

Retrieved 2026-11-22 from `agents/ParabolanDust_Game_Overview.md` and `agents/ParabolanDust_Glossary_Working_Notes.md`. The agents directory is ignored by Git. This snapshot preserves the inputs to the main document. The original `allinfopd.md` referenced by the extraction was not found in this checkout.

# Parabolan Dust — Game Information Extraction

> This file consolidates game-related information found in `allinfopd.md`. It does not add mechanics beyond that source. Repeated descriptions have been combined; ambiguities and missing details are called out explicitly. Project administration and coursework material are excluded unless they describe the game.

## 1. Game identity and concept

- **Working names in source:** Parabolan Dust, Parabolan, Parabol/Dungeon Master, `#INSERTNAME#`, and `#THENAME#`. No single final title is established.
- **Genre:** First-person strategic roguelike, also described as a strategic role-playing roguelike.
- **Setting:** Nowhereland, an unreal, frightening world.
- **Core premise:** The player is a stranger with an unknown goal and must make decisions carefully because words and actions have consequences.
- **Core interaction:** The player enters commands/code through a laptop interface at the bottom of the screen.
- **Tone:** Dark and threatening, combined with humor, surprises, and Easter eggs. A “cute and fluffy” rabbit that attacks the player is given as an example.
- **Intended audience:** Players interested in strategy, roguelikes, coding, and intellectual challenges. Project material also mentions content makers and casual gamers.

## 2. Run and progression structure

- The vision describes a roguelike run with one attempt to travel from beginning to end.
- Runs proceed forward; the vision states “no way back” and warns that there are rules about this.
- Replayability is intended to come from varied actions, item and character systems, and remembered character relationships.
- The source also describes actions remembered by characters across future runs, and meta-storytelling.
- The exact meaning of “one attempt,” the restart/death rules, run length, and ending conditions are not specified.
- Room generation is listed as a planned system, but its method and degree of procedural generation are not described.

## 3. Suggested gameplay flow

The source supports this high-level sequence, but does not define a complete formal loop:

1. Enter a room and inspect it.
2. Interact with characters, enemies, objects, or obstacles using terminal commands.
3. Gather resources, use items, fight enemies, or solve the room's challenge.
4. Use information learned from characters and earlier rooms to inform later decisions.
5. Continue forward through the run.
6. Experience consequences from actions, including possible effects on character interactions in future runs.

Room order, movement rules, encounter scheduling, and the exact transition conditions are unspecified.

## 4. Terminal and command mechanic

The command-input mechanic is the central gameplay feature. The player types commands into an on-screen laptop/terminal.

### Example commands in the source

- `Use #Item 1#`
- `Examine room`
- `Talk to ...`

The intended command uses include examining rooms, talking to characters, using items, and acting in combat. The source says commands can synergize with words or information supplied by characters.

### Command constraints and error handling

- The first room is described as allowing **three commands** with a **15-character** limit.
- Command length limits may vary by room.
- A room may also limit the number of commands; an example mentions a limit of three.
- A penalty trigger may occur when the command allowance is exhausted.
- Invalid commands or syntax errors do not execute; the system displays an error. One acceptance criterion says the combo/rank counter decreases after such an error.
- Requirements say command success can depend on information received from characters in previous rooms.
- Full grammar, available commands, exact counting rules, and the nature of the exhaustion penalty are not specified.

## 5. Rooms, obstacles, and exploration

- The game is structured around rooms and forward movement.
- Rooms can contain characters, enemies, doors, pickups, and challenges.
- Some later rooms may require more command capacity or improved stats than the first room.
- Doors may be locked and can have alternative solutions using items or tools.
- The source mentions room generation but does not define the layout system or generation algorithm.
- Room count, map presentation, backtracking rules beyond the “no way back” vision, and room types are unspecified.

## 6. Combat, combos, and ranks

- Enemy fights are a planned core mechanic.
- The player uses code/commands to make attacks; effective code is associated with higher damage and rank progression.
- Ranks affect stats and/or abilities.
- A combo/rank system is intended to reward effective, accurate sequences and penalize mistakes or failed attack streaks.

### Rank names mentioned

Positive progression examples:

- Regular
- Better
- Powerful
- Superstrong (also rendered as “Superstrong” in the English vision)

Negative progression examples:

- Bad
- Utter disappointment
- Complete waste
- Ultrastink

A shortened business-rules summary gives positive ranks as Regular → Better → Powerful → “Надсильний” and negative ranks as Bad → “Цілковите розчарування” → “Повна марнота” → “Ультрасморід.” These appear to be translated equivalents of the English examples; the source does not establish a definitive localization.

### Acceptance criteria examples

- Three accurate, successful attacks in sequence without code errors raise rank from **Regular** to **Better**.
- Subsequent attack damage increases by **15%** in that example.
- If a player at **Powerful** makes code errors or breaks an attack streak, rank falls one level to **Better** and the stat bonus is removed.

The complete rank ladder, damage calculation, combo reset rules, attack timing, and combat turn structure are unspecified.

## 7. Stats

Stats are intended to change the player's ability to handle rooms and combat. The source names:

- Health
- Damage
- Endurance
- Special damage
- Other stats, not enumerated

Items and pickups can increase or decrease stats. Ranks can also modify stats. The source does not provide starting values, formulas, caps, or a complete stat list.

## 8. Items, pickups, and item synergies

### Items

- The MVP target is **40 items**.
- The vision says the item list will be decided later; it is not included in full.
- Items may increase or decrease health, damage, endurance, special damage, and other stats.
- Some items grant special abilities.
- The business-rules summary says item use immediately recalculates stats.

### Pickups and resources

Examples named in the source include:

- Healing supplies
- Money
- Keys
- Lockpicks
- Bombs

The source describes pickups as strategic resources useful for moving through rooms and solving obstacles.

### Locked-door examples

A locked door may be opened or bypassed with a key, lockpick, bomb, or another item that breaks the door.

Acceptance criteria give these examples:

- Using a bomb on a locked door destroys the door, grants access to the next room, and consumes the bomb.
- Trying to use a key without the required key/item returns an insufficient-items message and leaves the door locked.

The source does not provide all item effects, item acquisition rates, inventory limits, or detailed synergy recipes.

### Synergies

- Synergy is a planned system involving items, pickups, characters, and/or command wording.
- Example: a character in one room gives information that an enemy in the next room can be tamed with a particular combination of words, items, and pickups.
- No complete synergy rules or specific recipes are provided.

## 9. Characters and MVP cast

The MVP vision targets six characters, counted as follows:

1. The player.
2. Purveyor, a merchant.
3. Two lost characters treated as a pair; one is searching for the other.
4. A mean character.
5. An overbearing character.

This list totals six when the two lost characters are counted separately. Character names and complete designs are stated to be under development in Miro. No final names or full character specifications are provided here.

Characters are intended to form a connected world rather than isolated encounters. Some are newcomers to Nowhereland, while others have lived there longer and may help the player in unusual situations.

## 10. Dialogue, karma, and remembered actions

- The player can talk to characters through commands (example: `Talk to ...`).
- Characters may provide useful information, advice, comfort, or humor.
- The source describes a karma system in which characters remember how the player treated them.
- Helping a character can increase karma with them; the character may remember the choice and help in later runs.
- Negative actions or aggression can lead a character to refuse dialogue, become aggressive, or block access to advice or goods.
- Character relationships and player choices are intended to unlock different story content and support replayability.
- An acceptance criterion states that a successfully completed helpful action, such as giving a needed item, raises karma with that character.
- The numeric karma scale, exact action values, persistence storage, and full list of resulting behaviors are unspecified.

## 11. Special abilities and character classes

- The game plans active and passive abilities gained through items, pickups, character classes, actions, or enemy fights.
- Abilities may substantially change gameplay.
- One example is character-specific combat minigames such as Minesweeper or tic-tac-toe.
- Other examples include abilities that let the player seduce or convince enemies that the player is like them, causing the enemies to help.
- Character classes are intended to make runs more varied.
- The number and names of classes, abilities, minigames, and their exact rules are unspecified.

## 12. Story, world, and presentation

- The setting is Nowhereland, described as large, scary, and governed by rules.
- The player is a stranger with an unknown goal; lost characters are also newcomers.
- Part of the story concerns newcomers adapting to the place.
- Some inhabitants have lived there for a long time and may help in unusual situations.
- The world is intended to react to player choices; characters may act according to what they have learned from the world and the player's behavior.
- Meta-storytelling, humor, and Easter eggs are planned.
- The player is warned to choose words carefully because actions and words have consequences.

The source does not provide a full plot, chapter structure, ending list, or final world rules.

## 13. MVP / demo scope stated in the vision

The Project Vision sets these targets for the demo version:

- Introduce six characters (the player, merchant, two lost characters, mean character, overbearing character).
- Introduce 40 items, including stat-changing items and items that grant special abilities.
- Implement the terminal command mechanic.
- Include room challenges and enemy fights.
- Include character interaction and remembered actions/karma.
- Include items, pickups, synergies, and stat changes.
- Include a rank system based on combos.
- Include special abilities and character classes as planned mechanics.

Other project documents use the phrase “6 architectures” when describing an MVP/demo. This conflicts with the Project Vision's six-character target or is unclear; the source does not explain it.

## 14. Explicit acceptance-criteria examples

The acceptance-criteria section provides these concrete examples:

1. **Command execution:** A valid command entered and submitted with Enter is processed; the laptop/terminal displays the result.
2. **Command errors:** An invalid command or syntax error is not executed; an error message is shown; the combo/rank counter decreases.
3. **Positive karma:** Successfully helping a character (for example, giving a needed item) raises karma with that character, who remembers the action for future runs.
4. **Negative karma:** After an aggressive action, a character may refuse conversation or become aggressive, blocking advice or goods.
5. **Rank increase:** Three accurate attacks without errors raise Regular to Better and increase subsequent attack damage by 15%.
6. **Rank decrease:** Errors or a failed attack streak at Powerful reduce rank to Better and remove the stat bonus.
7. **Bomb on door:** Bomb use destroys the locked door, grants access onward, and removes the bomb from inventory.
8. **Missing key/item:** Attempting to open a door without the required item returns an insufficient-items message; the door remains locked.

These are examples from the requirements, not proof that every described system is implemented.

## 15. Open details and source ambiguities

The source does not fully specify:

- The final product title and final names of characters.
- Whether “one attempt” means permadeath and how a new run begins.
- Run-ending conditions, victory conditions, and failure conditions.
- Room sequence, procedural generation details, and room count.
- Complete terminal syntax, command catalogue, command counting, and all penalties.
- Full combat rules and enemy roster.
- Full rank ladder and rank-to-stat/ability effects.
- Stat formulas and values.
- The 40-item list, acquisition, inventory limits, and item balance.
- Synergy recipes and rules.
- Karma scale and exact persistence rules.
- Class roster and complete ability/minigame designs.
- The meaning of “6 architectures” in the MVP references.

## 16. Source coverage note

`allinfopd.md` also contains team rosters, stakeholder records, schedules, business objectives, budgets, technical architecture, platform requirements, and coursework artifacts. Those are project-management or technical planning materials and are not included here as game mechanics. Where the source described a proposed game system but left its rules incomplete, this extraction retains it as a plan or example rather than presenting it as a finished specification.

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



