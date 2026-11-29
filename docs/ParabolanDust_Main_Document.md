# Parabolan Dust — Main Game Reference

Status: working consolidation, awaiting owner refinement. Updated: 2026-11-22.

This is the central entry point for the game’s concept, mechanics, content, technical direction, and unresolved decisions. It brings together existing local notes and Jira/Confluence requirements. It does not establish that planned systems have been implemented. The accompanying interview will turn unresolved intentions into explicit rules.

## 1. Evidence and authority

Use these labels throughout:

- **Owner direction:** decisions captured in the earlier owner interview and the current document-refinement interview. Current explicit corrections supersede earlier notes.
- **Legacy requirement:** earlier vision, coursework, acceptance criteria, or Jira request; retained for context and subject to refinement.
- **Observed:** directly supported by this checkout.
- **Open:** no settled rule was found.
- **Proposal:** a recommendation for the interview, awaiting the owner’s answer.

For this draft, explicit owner direction takes precedence when it clearly refines an older requirement. Where intent remains ambiguous, both statements are retained. The current owner can revise any design decision. Implementation evidence describes what exists, rather than deciding what the game should become.

Sources:

| ID | Source | Role |
| --- | --- | --- |
| S1 | [Local design notes snapshot](sources/2026-11-22-Local-Design-Notes.md) | Earlier game extraction and owner interview; original files live under ignored `agents/` |
| S2 | [Live Jira snapshot: GLOS-91–136](sources/2026-11-22-Jira-Gameplay-Backlog.md) | All 46 gameplay/product stories, including current descriptions and statuses at retrieval |
| S3 | [Confluence user stories and acceptance criteria](https://glossasquad.atlassian.net/wiki/spaces/SD/pages/557057) | Earlier consolidated requirements and use-case mapping |
| S4 | [Source conflicts snapshot](sources/2026-11-22-Source-Conflicts.md) | Platform, architecture, service, persistence, and QA conflicts |
| S5 | [Godot project](../parabolan-dust/project.godot), [entry scene](../parabolan-dust/node_2d.tscn) | Actual local project structure |
| S6 | Owner clarification in the document-refinement interview, 2026-11-22 | One command per turn, Enter submission, character budget, free menus/catalog, run-long rank, demo coverage |
| S7 | Owner clarification in the document-refinement interview, 2026-11-22, composition/combo/demo/Room follow-up | Linux-style composition; per-turn predefined damage comparison; pair storyline; three bosses; simple Room orchestrator |
| S8 | Owner clarification in the document-refinement interview, 2026-11-22, explicit end-turn and “all upper yes” follow-up | Commands combine into an action; `end turn` ends turn; Q14–18 confirmed, with Q13's automatic turn ending superseded by explicit correction |
| S9 | Owner clarification in the document-refinement interview, 2026-11-22, Q19–21 | One composed action per turn; Enter executes immediately; enemies wait for `end turn`; visible count of non-space characters |
| S10 | Owner clarification in the document-refinement interview, 2026-11-22, Q22–25 (“all yes”) | Initial limit 30, item capacity upgrades, over-limit execution blocked, invalid input costs action/combo, enemy intent logs |

The original `allinfopd.md` and its underlying archive were not found in this checkout. S1 is a derived extraction, not a fresh verification of the original documents. Search also reported incomplete coverage of some connected sources. The retrieved Jira range is complete for GLOS-91–136, but is not a claim that every project artifact has been reviewed.

## 2. Game identity

**Owner direction:** Parabolan Dust is a game in which the player reads information and uses a console to choose and execute actions.

**Legacy requirement:** a first-person strategic role-playing roguelike set in **Nowhereland**, a frightening, unreal world. The player is a stranger whose identity and immediate goal are initially unknown. Words and actions have consequences.

The intended tone mixes darkness, threat, humor, surprises, and Easter eggs. One earlier example is an apparently cute rabbit that attacks. Strategy, roguelikes, code-like interaction, and intellectual challenges describe the main audience; casual players and content creators also appear in the product material.

Parabolan Dust is the current working title. Earlier placeholders include Parabolan, Parabol/Dungeon Master, `#INSERTNAME#`, and `#THENAME#`. The final title, camera presentation, and art direction remain open.

## 3. Core experience and loop

**Owner direction:**

1. Read logs describing the room, characters, story, choices, and threats.
2. Interpret the information and choose an action.
3. Enter a command expression to attack, defend, talk, use items, or otherwise act, within the character limit. Composed commands combine into the turn's single action; a visible counter counts characters excluding spaces.
4. Press Enter to execute that action immediately. After it resolves, another action requires a new turn. Write `end turn` to finish the current turn. Menu/reference access remains free before and after the action.
5. In combat, enemies act after the player ends their turn.
6. Experience the consequences, then continue through rooms and routes.
7. End a loop, receive commentary and world changes, then begin again with applicable persistent changes.

**Logs** are the main text units in the world. Character speech, information, and choices are presented as logs, and characters themselves refer to logs. This is a world and interface concept, distinct from developer diagnostics and the proposed server-side “Run Log” history.

Choices are intended to be irreversible: speaking to characters, acting against enemies, taking items, and selecting rooms or routes. The demo should show a limited number of meaningful choices while creating a foundation for expansion. Exact commitment points, confirmation behavior, and recovery rules are open.

## 4. Console, commands, and learning

**Owner direction:** default commands include `attack`, `hp`, and `talk`. Characters can teach new commands or parameters. Parameters use `-` and `--` flags. A language/class layer should define syntax and related information, which the player can consult.

Historical owner examples, retained for syntax context rather than current turn structure:

```text
attack j -i flying feather | heal -i rot apple | upsec -c emily
```

```text
heal -best
attack j
defend
enter
```

**Confirmed turn model:** the player performs **one composed action per turn**. Enter executes it immediately so its result is visible before ending the turn. The player then writes **`end turn`** before performing another action; enemies wait for that explicit turn ending. Catalog and menus remain freely available between the action and `end turn`.

Composition uses Linux-style logic including `|` and similar operators. Left-to-right evaluation is accepted as the direction, but pipes compose the single action rather than granting independent actions. Exact operator semantics remain open. Linux-style logic is a gameplay syntax direction; it does not imply executing operating-system shell commands.

Basic attack commands remain consistent and can be consulted in the **catalog**. Typing `catalog`, pressing Esc, using options, and similar menu/reference access open the requested menu **without consuming a turn**. Their exact mappings and whether other informational commands such as `hp` are free remain open.

**Confirmed invalid-input rule:** submitting an incomplete or invalid command consumes the turn's action and reduces combo. Explain the error immediately. Enemies still wait for `end turn`; an invalid submission does not automatically start their phase. The tutorial must explain this rule and explicitly warn of negative consequences later. Tutorial wording, any tutorial-only exemption, and the size of the combo reduction remain open. A live incomplete-command warning while typing or a confirmation prompt has not been approved; over-limit feedback is separately confirmed below.

Successful feedback may include `good combo, rank up`, `healed 5 hp`, and `attacked j, done 15 damage`. Bad commands cause a tablet vibration and a notification that briefly turns red.

**Legacy requirement:** an on-screen laptop sits at the bottom of the screen; Enter executes a valid command and displays its result. Older examples are `Use #Item 1#`, `Examine room`, and `Talk to ...`. Invalid syntax executes no action, shows an error, and decreases combo/rank.

Do not treat both syntax styles as supported aliases until decided. Exact grammar, case sensitivity, target naming, quoting multiword items, optional arguments, autocomplete, history, editing, catalog contents beyond basic attacks, and command-discovery behavior are open. See [GLOS-91](https://glossasquad.atlassian.net/browse/GLOS-91), [GLOS-98](https://glossasquad.atlassian.net/browse/GLOS-98), and [GLOS-100](https://glossasquad.atlassian.net/browse/GLOS-100).

### Command budget

**Confirmed budget:** one composed action is allowed per turn. The **character limit** applies across its entire expression, including flags and item/target names, but **spaces do not count**. A visible counter shows the current number of counted characters. Free menu commands and `end turn` are exempt from the action budget. The earlier code-line budget is superseded. The player also has limited HP.

The **initial limit is 30 non-space characters**, adjustable during playtesting. Items can increase capacity. Players can continue editing an oversized expression, but cannot execute it: the counter turns red and feedback states how many counted characters must be removed. This input-length block is distinct from an incomplete/invalid command that is actually submitted; a length-blocked execution does not reach command resolution.

**Legacy example:** the first room allows three commands and a 15-character limit. The three-command turn interpretation and 15-character maximum are superseded by the current single-action/30-character rules. Room-specific variation has not been confirmed.

Open: item capacity-upgrade amounts, any room-specific variation, combo-loss amount on invalid input, unavailable-target/item failure handling, and supported composition operators/evaluation rules. See [GLOS-97](https://glossasquad.atlassian.net/browse/GLOS-97).

## 5. Combat, rank, and difficulty

**Owner direction:** combat is turn based. The player analyzes enemy actions and enters code to attack, defend, act, and use items. Enemies attack after the player explicitly finishes with `end turn`; submitting an action alone does not automatically finish the turn.

**Confirmed enemy intent:** logs reveal what enemies intend to do before the player chooses an action, with enough information to make attack, defense, and item decisions deliberate. Exact intent wording, whether numerical damage is shown, and how intent changes after the player's action remain open.

**Current owner direction:** rank is a combo system and persists through the entire run, including room and encounter transitions. It does not reset at each encounter. Its starting/reset value when a new run begins remains open.

**Confirmed combo outcomes:** best possible damage increases combo; worst damage reduces combo; intermediate damage preserves combo. Deliberate healing, defense, and dialogue preserve combo unless an encounter explicitly scores those actions. Combo/rank continues across rooms throughout the run.

**Confirmed benchmark:** predefined per-turn best/worst damage accounts for the player's current items, stats, character limit, and enemy state. Thresholds are held in the room's current status and reflect what the player can actually achieve. Exact values, when thresholds refresh, ties (including best equaling worst), and comparison timing within an explicitly ended turn remain open. An exhaustive search implementation is not required by this design statement.

Earlier owner direction says higher rank can increase outgoing damage and reduce incoming damage, while also making enemies stronger. The difficulty increase and defensive benefit must eventually be specified together. Older generic descriptions of rewarding good commands/items do not override the current per-turn damage criterion.

**Legacy examples:**

- Three accurate attacks without code errors raise Regular to Better and give 15% more subsequent damage.
- Errors or a broken streak at Powerful reduce rank to Better and remove a bonus.
- Positive names include Regular, Better, Powerful, Superstrong.
- Negative names include Bad, Utter disappointment, Complete waste, Ultrastink.

These are example criteria and names, not a finalized complete ladder. Combo gain/loss magnitudes, new-run reset value, threshold values, multiplier order, rounding, stacking, and enemy scaling remain open. Run-long duration, best/worst/intermediate outcome rules, and advance intent logs are settled. Exact intent detail/updates, targeting, defense duration, turn order among enemies, status effects, victory, fleeing, and death timing also need rules.

Referenced stats include HP, attack/damage, endurance, special damage, versatility, and terminal power. Earlier code-line stats/upgrades need reinterpretation or removal under the current character-limit model; they are not current multi-command allowances. There are no confirmed starting values, formulas, caps, or complete stat list. See [GLOS-99](https://glossasquad.atlassian.net/browse/GLOS-99) and [GLOS-106](https://glossasquad.atlassian.net/browse/GLOS-106).

## 6. Rooms, exploration, and obstacles

**Legacy requirement:** forward room progression with “no way back.” Rooms contain encounters, characters, enemies, objects, pickups, and doors. Requested room types are treasure, shop, enemy, and secret. Room generation is planned; neither its algorithm nor procedural extent is defined.

Locked doors may be solved with keys, lockpicks, bombs, or other suitable items. A documented bomb example consumes the bomb, destroys the door, and opens the path onward. Trying to use a missing key leaves the door locked and shows insufficient-items feedback. Key consumption, lockpick risk, failure costs, and alternative recipes are open.

**Owner direction:** route/room choices can be irreversible. Clarify whether “no way back” forbids revisiting a room, undoing choices, or both. Room count, route structure, room completion conditions, shop economy, resource guarantees, and avoidance of unwinnable routes are open. See [GLOS-96](https://glossasquad.atlassian.net/browse/GLOS-96), [GLOS-103](https://glossasquad.atlassian.net/browse/GLOS-103), and [GLOS-104](https://glossasquad.atlassian.net/browse/GLOS-104).

**Current owner structure:** Room is a simple **orchestrator** holding three things:

| Part | Responsibility |
| --- | --- |
| Terminal | Player and all player items, stats, and related state |
| Event | The room's encounter/content: boss, enemy, secret, basic event, characters, item, or shop |
| Current status | What can currently be done in the room, predefined stats, and available actions |

Coordinate input, the current event, and allowed actions through this small structure. Do not add frameworks or extra architectural layers without a concrete need. These are the owner's conceptual responsibilities; exact classes remain to be decided. Terminal's cross-room lifetime is confirmed below. The room-event roster covers item, event, battle/enemy, character interaction, shop, secret, and boss content. Whether these are separate map room categories or variants of the same Room is a content decision, not a requirement for separate Room subclasses.

**Confirmed state lifetime:** the **same Terminal** carries the player, items, stats, and related run state between rooms. Each Room supplies its own event and current status, including allowed actions and damage thresholds. Cross-room Terminal lifetime is settled; exact class implementation remains open.

## 7. Items, resources, classes, and abilities

The intended full target is **40 items**. The owner’s working breakdown is:

| Category | Count | Current intention |
| --- | --- | --- |
| Stat-up | 20 | Modify HP, attack, versatility, or similar attributes; legacy code-line bonuses need revision under the character-limit model |
| Passive ability | 10 | Change behavior; example: accepting shortened command names |
| Active ability | 5 | Explicit use, including attack/defense through `-i` |
| Story-oriented | 5 | Provisional; exact role is unconfirmed |

The five story items are recorded in the interview notes as an earlier breakdown, but the local extraction does not substantiate that detail independently. Treat their category and effects as provisional.

Legacy material allows both positive and negative stat effects and says item use immediately recalculates stats. Pickups include healing supplies, money, keys, lockpicks, and bombs. The distinction between a collectible item, a pickup/resource, and equipment remains open.

Synergies can connect items, commands, resources, and character information. A character might reveal a combination of words and objects that tames a later enemy. No complete item catalogue or synergy recipes exist in the reviewed sources.

Classes, active/passive abilities, and character-specific minigames are intended to vary play. Earlier examples include Minesweeper, tic-tac-toe, seducing enemies, or convincing enemies to help. Their inclusion in the demo is unconfirmed. Inventory capacity, acquisition, charges, stacking, equipment, rarity, and unlock conditions need design. See [GLOS-105](https://glossasquad.atlassian.net/browse/GLOS-105) and [GLOS-133](https://glossasquad.atlassian.net/browse/GLOS-133).

## 8. Characters, relationships, and narrative

Legacy demo cast: six characters total, counting the lost pair separately.

| Character | Known role |
| --- | --- |
| Player/protagonist | Stranger; identity and immediate goal initially unknown |
| Purveyor | Merchant; comments on loop endings |
| Lost character A | One of a pair; one searches for the other |
| Lost character B | Second member of the pair |
| Mean character | Role placeholder |
| Overbearing character | Role placeholder |

Character designs were reportedly under development in Miro; that material was not retrieved. Final names, biographies, dialogue graphs, and encounter order are open. A separate story glossary is intended later.

Older materials also say “6 architectures.” Its meaning is unresolved; it should not silently replace the six-character target.

Some inhabitants are newcomers adapting to Nowhereland; others have been there much longer. Characters can teach commands, provide hints, help, disrupt progress, or become hostile. Character information should matter to later encounters.

**Owner direction:** relationships may persist across loops. Legacy karma examples say helpful actions raise a relationship and can unlock future aid; aggression can cause refusal, hostility, or lost access to advice/goods. The numeric model, thresholds, witnesses, per-character versus global karma, forgiveness, and exact persistent fields are open.

The world traps people in an ouroboros-like loop. The overall goal is to finish the loop; legacy material also implies escape, so the meaning of finishing versus escaping needs narrative clarification. Meta-storytelling, lore clues, secrets, Easter eggs, and a demo cliffhanger are intended. No complete plot, ending catalogue, or world-rule list was found.

**Confirmed demo story direction:** tell and close a small story about the pair. Repeated runs advance that story through milestones until the final boss becomes accessible. Use story milestones rather than a rigid attempt counter to achieve the intended “few retries.” The roster is **three bosses: two level bosses and the motherly figure herself as the final boss**. The pair's small story resolves through that final encounter. Specific milestones, encounters, motivations, and resolution details still need authoring.

## 9. Loop endings, persistence, and saving

**Owner direction:** a loop can end through protagonist death, defeating the boss, or finding a secret entrance. Each ending includes commentary from the protagonist and Purveyor and causes some world changes. Whether every ending is a victory remains open.

Possible persistent changes include Tablet stats, item unlocks, event/boss unlocks, relationships, event rarity, and difficulty. Earlier examples of permanent choices include HP increases, more code lines at the cost of HP, or less attack in exchange for more events. Code-line upgrades require revision under the current one-command/character-limit model. These are intended possibilities, not a finalized upgrade economy. Rank persists within a run; cross-run rank persistence has not been approved.

Earlier notes used “Tablet” as a player placeholder and proposed a `Tablet` class owning stats. The current Room structure instead places the player, items, stats, and related state under **Terminal**. Treat the earlier class proposal as historical terminology pending final naming, rather than adding a second player-state owner. Neither class is implemented in this checkout.

Saving is intended to record irreversible choices and update relevant state, with a text file or SQLite mentioned as alternatives. An interrupted or corrupted choice-save attempt may trigger a secret event and achievement. Exact detection, transaction recovery, and distinction between ordinary interruption and deliberate manipulation are unresolved.

Older diagrams reset karma on death, conflicting with remembered NPC behavior across runs. The newer owner direction favors cross-loop persistence, but exact resets remain open. A future state inventory must specify, for every field, scope (turn/encounter/room/run/profile), update point, reset condition, and save behavior. See [GLOS-101](https://glossasquad.atlassian.net/browse/GLOS-101), [GLOS-110](https://glossasquad.atlassian.net/browse/GLOS-110), and S4.

## 10. Presentation, onboarding, and product goals

Planned presentation includes distinctive art, readable terminal feedback, sound cues, memorable music, and action effects. Exact visual references, camera, layout, sound mapping, controls, localization, accessibility, and effect intensity are open. The old “first-person” description does not establish a finalized 3D presentation.

A main menu should lead into the playable entry state. A tutorial should teach console interaction and explicitly explain that incomplete commands will have negative consequences later. Its remaining script, skip policy, retries, completion rules, and any tutorial exemption from punishment are open.

**Current owner direction:** the demo must show a few enemies, introduce a few characters, close a small storyline about the pair, and show each kind of room/event. The current roster is **item, basic event, battle/enemy, character interaction, shop, secret, and boss**. Treasure is a legacy term whose relationship to item content can be settled during content authoring.

The boss scope is **three bosses: two level bosses and the motherly figure as final boss**, replacing the earlier single-boss target. Story milestones across repeated runs unlock the final encounter and the pair's small story resolves through it. Exact milestones, whether prior bosses repeat, and whether completion requires defeating all three remain open. A one-run-only demo is not assumed.

The legacy demo target is approximately 40 minutes, with 40–60 minutes also appearing in presentation material. It is an unvalidated target requiring playtesting. Six characters and 40 items are older demo ambitions; exact enemy/character counts, the pair-story resolution, boss details, room counts, and demo ending still need definition. The previously proposed mandatory second-loop consequence was not explicitly confirmed.

Wishlist/store links, donations, updates, audience engagement, and shareable moments appear as product stories. They do not establish a price, active store, payment mechanism, clip exporter, or guaranteed enjoyment/virality. Analytics, if used, needs an event purpose, schema, storage, and evaluation criteria.

Timed challenges, weakest-item challenge runs, weapons, and an ambiguously phrased escape/eaten story are discovery requests. Their mechanics and demo inclusion are unapproved. See GLOS-127–136 in S2.

## 11. Technical direction and actual implementation

**Observed in this checkout:**

- Godot project configured for 4.7, Forward Plus, Windows D3D12, and Jolt.
- Entry scene `node_2d.tscn` contains a single Node2D with no attached gameplay script.
- No GDScript or C# gameplay implementation was found.
- Asset directories include `3d-models/`, `textures/`, `kits/`, and `gamemusic/`. Presence does not establish use, completeness, or final art direction.
- Git ignores `agents/`, `godot/`, and `gamemusic/`. This main reference and its source snapshots live in `docs/`.

Local asset inventory includes Blender main-menu/model sources, wood/rock material textures, and a Retro Desktop kit with window controls, icons, cursors, CRT monitors, and pixel fonts. Music sources/exports include beforeintro, intro, FirstEncounter, mainmenuplain, juice, nyanbert, and duo of literacy/loneliness, with related sound effects and FL Studio files. None is connected to the entry scene. Names alone do not establish character identities or final soundtrack selections. The root `textures/` directory is empty.

The Retro Desktop readme permits personal/commercial use and modification, appreciates credit to SeeOne, and prohibits redistribution of raw assets. Other asset rights were not reviewed. Local reference shortcuts point to Blender to Pixels, Retro3DGraphicsCollection, and a Windows 95 Figma UI kit; these are references rather than an approved style specification.

**Legacy technical proposals:** Windows 10/11 64-bit and Ubuntu 20.04+; dual-core 2 GHz, 4 GB RAM, about 2 GB disk, OpenGL 3.3/Vulkan; 60 FPS target. Specific CPU/GPU, renderer compatibility, resolution, frame-time criteria, and measured results remain unconfirmed.

Lab5 describes Godot/C#/GDScript plus .NET/ASP.NET Core/Blazor, PostgreSQL, REST/JSON, accounts, profiles, Run Log history, feedback CRUD, authentication, and statistics. Other sources defer server scope entirely. [GLOS-136](https://glossasquad.atlassian.net/browse/GLOS-136) requires a scope decision; none of these hosted components is assumed necessary for the game or demo.

Conditional server requirements include HTTPS, ownership checks, selected auth flow, and a statistics response target below 200 ms. Exact load and measurement boundaries are open. Older DoD references Python/pytest and ASCII/CUI, conflicting with the Godot direction. CI, Docker, Steam, and itch.io are proposals rather than observed release infrastructure.

Historical QA records conflict: one source says Not Run, another records passes/failures and defects for “v0.1.” Those records do not verify this local scaffold. No gameplay tests were run for this documentation task. See S4.

## 12. Decision register and interview tree

These questions retain the earlier interview’s unanswered branches. Recommendations in the conversation remain proposals until the owner responds.

| ID | Open decision | Prerequisites |
| --- | --- | --- |
| D01 | Settled: Enter immediately executes one composed action; invalid/incomplete submissions spend action and reduce combo; enemies wait for `end turn`; menus free; composition/tutorial warning. Open: operator semantics, missing target/item failures, combo-loss amount | Q19–20 and Q24 confirmed |
| D02 | Settled: 30 initial non-space characters, entire expression including flags/names, visible count, item capacity upgrades; oversized input editable, execution blocked, red counter with excess count; menus/end turn exempt. Open: upgrade amounts, room variation | Q21–23 confirmed with space-counting correction |
| D03 | Settled: consistent basic attacks, catalog, free menu/reference access. Open: catalog coverage and other free information commands | Current owner clarification |
| D04 | Settled: run-long combo; best damage increases, worst reduces, intermediate preserves; healing/defense/dialogue preserve unless scored; benchmark uses current capabilities/enemy and lives in Room status. Open: amounts, refresh/scoring timing, ties, new-run value | Q14–15 confirmed |
| D05 | Choice commitment, save interruption, recovery, secret trigger | Commitment rules before storage implementation |
| D06 | Loop-ending meaning and persistent/reset state | Loop and cross-run direction already established |
| D07 | Story items and full item/resource taxonomy | Item target exists; catalogue follows taxonomy |
| D08 | Persistent upgrade acquisition, choice timing, currency, caps | D06 |
| D09 | Settled: few enemies/characters, pair story resolves through motherly figure final encounter; two level bosses; story milestones across retries unlock final; all event kinds. Open: milestones, authored resolution, counts, ending | Q16–17 confirmed |
| D10 | Settled: simple Room holds Terminal, Event, current status/actions; same Terminal carries player state between rooms. Open: routes, backtracking, generation, exits | Q18 confirmed; avoid overengineering |
| D11 | Settled: advance enemy intent in logs. Open: exact intent detail/updates, targeting, defense, status effects, defeat | Q25 confirmed; D01–D02 |
| D12 | Grammar, parsing, aliases, history, tutorial | D01–D03; exact grammar follows command roster |
| D13 | Characters, karma model, knowledge, dialogue, story boundaries | D06 and D09; separate story glossary later |
| D14 | Art, camera, sound, accessibility, input devices | D09 and intended presentation |
| D15 | Platforms, offline behavior, backend scope, delivery | Demo and product needs before architecture |
| D16 | Stat values, rank bonuses, item recipes, enemy balance | Relevant mechanics and demo scope settled first |
| D17 | Final title, audience priority, demo duration, success measures | Can discuss identity now; validation follows demo scope |

Answers through Q25 are recorded above. Remaining branches include composition semantics, combat edge cases, catalog coverage, rank values, room routes, persistent state, authored story milestones, and demo content. Answers update the relevant sections and retain unresolved follow-ups; they do not silently approve dependent mechanics.

## 13. Jira index

Descriptions, original use cases, acceptance criteria, dependencies, and unresolved details are preserved in S2. A ticket’s presence does not establish demo scope or implementation.

| Jira | Topic |
| --- | --- |
| [GLOS-91](https://glossasquad.atlassian.net/browse/GLOS-91) | Terminal |
| [GLOS-92](https://glossasquad.atlassian.net/browse/GLOS-92) | Main Menu |
| [GLOS-93](https://glossasquad.atlassian.net/browse/GLOS-93) | Debugging |
| [GLOS-94](https://glossasquad.atlassian.net/browse/GLOS-94) | Narrative Tools |
| [GLOS-95](https://glossasquad.atlassian.net/browse/GLOS-95) | Tutorial |
| [GLOS-96](https://glossasquad.atlassian.net/browse/GLOS-96) | Doors |
| [GLOS-97](https://glossasquad.atlassian.net/browse/GLOS-97) | Command Limit |
| [GLOS-98](https://glossasquad.atlassian.net/browse/GLOS-98) | Input Feedback |
| [GLOS-99](https://glossasquad.atlassian.net/browse/GLOS-99) | Combos |
| [GLOS-100](https://glossasquad.atlassian.net/browse/GLOS-100) | Dialogue |
| [GLOS-101](https://glossasquad.atlassian.net/browse/GLOS-101) | Karma |
| [GLOS-102](https://glossasquad.atlassian.net/browse/GLOS-102) | Hostility |
| [GLOS-103](https://glossasquad.atlassian.net/browse/GLOS-103) | Challenges |
| [GLOS-104](https://glossasquad.atlassian.net/browse/GLOS-104) | Rooms |
| [GLOS-105](https://glossasquad.atlassian.net/browse/GLOS-105) | Synergies |
| [GLOS-106](https://glossasquad.atlassian.net/browse/GLOS-106) | Tactical Difficulty |
| [GLOS-107](https://glossasquad.atlassian.net/browse/GLOS-107) | Analytics |
| [GLOS-108](https://glossasquad.atlassian.net/browse/GLOS-108) | Secret Tools |
| [GLOS-109](https://glossasquad.atlassian.net/browse/GLOS-109) | Characters |
| [GLOS-110](https://glossasquad.atlassian.net/browse/GLOS-110) | Consequences |
| [GLOS-111](https://glossasquad.atlassian.net/browse/GLOS-111) | Character Discovery |
| [GLOS-112](https://glossasquad.atlassian.net/browse/GLOS-112) | World |
| [GLOS-113](https://glossasquad.atlassian.net/browse/GLOS-113) | Allies |
| [GLOS-114](https://glossasquad.atlassian.net/browse/GLOS-114) | Player Identity |
| [GLOS-115](https://glossasquad.atlassian.net/browse/GLOS-115) | Intro |
| [GLOS-116](https://glossasquad.atlassian.net/browse/GLOS-116) | Art |
| [GLOS-117](https://glossasquad.atlassian.net/browse/GLOS-117) | Sound |
| [GLOS-118](https://glossasquad.atlassian.net/browse/GLOS-118) | Music |
| [GLOS-119](https://glossasquad.atlassian.net/browse/GLOS-119) | Effects |
| [GLOS-120](https://glossasquad.atlassian.net/browse/GLOS-120) | Events |
| [GLOS-121](https://glossasquad.atlassian.net/browse/GLOS-121) | Secrets |
| [GLOS-122](https://glossasquad.atlassian.net/browse/GLOS-122) | Easter Eggs |
| [GLOS-123](https://glossasquad.atlassian.net/browse/GLOS-123) | References |
| [GLOS-124](https://glossasquad.atlassian.net/browse/GLOS-124) | Lore Clues |
| [GLOS-125](https://glossasquad.atlassian.net/browse/GLOS-125) | Cliffhanger |
| [GLOS-126](https://glossasquad.atlassian.net/browse/GLOS-126) | Clip Moments |
| [GLOS-127](https://glossasquad.atlassian.net/browse/GLOS-127) | Demo |
| [GLOS-128](https://glossasquad.atlassian.net/browse/GLOS-128) | Engagement |
| [GLOS-129](https://glossasquad.atlassian.net/browse/GLOS-129) | Wishlist |
| [GLOS-130](https://glossasquad.atlassian.net/browse/GLOS-130) | Donations |
| [GLOS-131](https://glossasquad.atlassian.net/browse/GLOS-131) | Updates |
| [GLOS-132](https://glossasquad.atlassian.net/browse/GLOS-132) | Timed Challenge |
| [GLOS-133](https://glossasquad.atlassian.net/browse/GLOS-133) | Weapons |
| [GLOS-134](https://glossasquad.atlassian.net/browse/GLOS-134) | Challenge Runs |
| [GLOS-135](https://glossasquad.atlassian.net/browse/GLOS-135) | Escape Routes |
| [GLOS-136](https://glossasquad.atlassian.net/browse/GLOS-136) | Server Scope |

## 14. Change record

- **2026-11-22:** Created this main reference from the existing local extraction, prior owner interview, all 46 Jira stories GLOS-91–136, and the Confluence source-conflict register. Preserved source snapshots under `docs/sources/`. No new game rules have been approved in this round.
- **2026-11-22, owner refinement round 1:** Replaced batch/code-line turns with one command per turn submitted by Enter and a character limit. Recorded incomplete-command punishment feedback as needing precise rules; catalog/menu access is free; basic attack commands are consistent; combo rank lasts throughout the run. Defined demo coverage as a few enemies and characters, one completed storyline, one boss encounter, and each room kind. Historical source snapshots remain unchanged.
- **2026-11-22, tutorial clarification:** The tutorial explains incomplete commands and explicitly warns of negative consequences later. No specific punishment, tutorial immunity, live input warning, or confirmation prompt was approved by this answer. Other round 2 questions remain unanswered.
- **2026-11-22, composition/combo/demo/Room clarification:** Approved Linux-style composed commands including pipes. Combo compares damage with predefined per-turn outcomes: best earns combo, worst fails; exact failure effect remains open. Demo closes a small pair story and includes two level bosses plus a final boss for a motherly figure, with main fight after a few retries. Room simply coordinates Terminal/player state, Event, and current status/actions. The standalone “yes” in this answer has an ambiguous referent and is not used to approve the previously proposed invalid-command punishment or other unanswered recommendations.
- **2026-11-22, explicit end-turn and “all upper yes” clarification:** Commands combine into an action, and `end turn` ends the turn, superseding automatic enemy response on action submission. Confirmed Q14–18: best/worst/intermediate combo outcomes and non-damage exceptions; capability-aware benchmarks in Room status; story-milestone unlocks across retries; motherly figure as final boss resolving the pair story; same Terminal carries player state between rooms. Action allowance and character-budget scope before explicit end turn remain open. The explicit turn-ending correction takes precedence over Q13's proposed automatic ending.
- **2026-11-22, Q19–21:** Confirmed one composed action per turn, immediate execution on Enter, explicit `end turn` before the next action, and free menus between action and turn ending. Count characters across the expression including flags/names, exclude spaces, and show the count. Menu commands and `end turn` are exempt. Initial maximum and invalid/over-limit handling remain open.
- **2026-11-22, Q22–25 (“all yes”):** Confirmed initial capacity of 30 non-space characters (playtest-adjustable), increased by items. Oversized expressions remain editable but cannot execute, with red count and excess feedback. Incomplete/invalid submissions consume the action and reduce combo, with immediate explanation; enemies wait for `end turn`. Logs reveal enemy intent before the action. These decisions settle the corresponding open points in earlier change entries.

