# Jira gameplay and product backlog snapshot

Retrieved 2026-11-22 from glossasquad.atlassian.net. Query: `project = GLOS AND key >= GLOS-91 AND key <= GLOS-136 ORDER BY key ASC`. All 46 issues returned; no next page. These are requirements, not proof of implementation. Statuses and descriptions can change.

## GLOS-91 — Terminal

Source: [GLOS-91](https://glossasquad.atlassian.net/browse/GLOS-91). Status at retrieval: To Do.

Use case: UC-003  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-003: Unique gameplay to other games | US-028: Code mechanic

As a player, I want to interact with the world through code-like commands.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The player is in a room with an available target and the laptop visible.

Trigger  
The player initiates the scenario for terminal.

Main flow

1. Focus the laptop input at the bottom of the screen. 2. Enter a valid command supported by the fixture, such as Use #Key#. 3. Press Enter. 4. Observe the action and console result.

Expected result  
The valid action executes once and its result appears in the laptop console. Invalid syntax does not execute, shows an error and decreases the combo/rank counter (Lab8 AC 1.1-1.3).

Alternative flow  
A missing target or item cannot mutate unrelated state; exact messages beyond Lab8 examples require agreement.

Acceptance criteria  
Given The player is in a room with an available target and the laptop visible. When the main flow is completed, then The valid action executes once and its result appears in the laptop console. Invalid syntax does not execute, shows an error and decreases the combo/rank counter (Lab8 AC 1.1-1.3).

Delivery  
Proposed slice: Core. Priority: Highest. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: None identified.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Complete grammar, case sensitivity, command accounting and error penalty magnitude are unspecified.

Tests  
Lab11_Tests.md: TC-003; TC-101; TC-102; TC-103. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-92 — Main Menu

Source: [GLOS-92](https://glossasquad.atlassian.net/browse/GLOS-92). Status at retrieval: To Do.

Use case: UC-012  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-012: to get into game | US-040: Main menu

As a casual gamer, I want to enter the game from a clear main menu.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The demo is installed on a supported test machine.

Trigger  
The casual gamer initiates the scenario for main menu.

Main flow

1. Launch the build. 2. Locate the start action. 3. Start a new session. 4. Observe the first playable room.

Expected result  
The main menu offers a usable start action and transitions to the approved playable entry state.

Alternative flow  
A load or initialization failure produces actionable feedback rather than an unusable screen.

Acceptance criteria  
Given The demo is installed on a supported test machine. When the main flow is completed, then The main menu offers a usable start action and transitions to the approved playable entry state.

Delivery  
Proposed slice: Foundation. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: None identified.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Exact menu options, save-slot behavior and startup time budget need agreement.

Tests  
Lab11_Tests.md: TC-012. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-93 — Debugging

Source: [GLOS-93](https://glossasquad.atlassian.net/browse/GLOS-93). Status at retrieval: To Do.

Use case: UC-001  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-001: Access to debugging tools

As a developer, I want to inspect game state and diagnose failures.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A development build and reproducible scenario are available.

Trigger  
The developer initiates the scenario for debugging.

Main flow

1. Open diagnostics. 2. Inspect room, parser, inventory, karma and rank state. 3. Capture the failure and diagnostic output.

Expected result  
The developer can identify the failing action and associated state without altering the player save.

Alternative flow  
Unavailable diagnostic output is reported clearly; development controls are excluded from the release build.

Acceptance criteria  
Given A development build and reproducible scenario are available. When the main flow is completed, then The developer can identify the failing action and associated state without altering the player save.

Delivery  
Proposed slice: Foundation. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: None identified.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Debug interface and log format are unspecified.

Tests  
Lab11_Tests.md: TC-001. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-94 — Narrative Tools

Source: [GLOS-94](https://glossasquad.atlassian.net/browse/GLOS-94). Status at retrieval: To Do.

Use case: UC-035  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-041: Manage narrative branches

As a developer, I want to manage narrative branches and conditions.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A narrative format and two sample branches are defined.

Trigger  
The developer initiates the scenario for narrative tools.

Main flow

1. Author two conditioned branches. 2. Load each condition fixture. 3. Traverse dialogue. 4. Check selected outcomes.

Expected result  
The selected branch matches the defined conditions and can be revised without corrupting other branches.

Alternative flow  
Missing targets or invalid conditions produce diagnosable errors.

Acceptance criteria  
Given A narrative format and two sample branches are defined. When the main flow is completed, then The selected branch matches the defined conditions and can be revised without corrupting other branches.

Delivery  
Proposed slice: Foundation. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-001.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Authoring tool, graph format and validation rules are unspecified.

Tests  
Lab11_Tests.md: TC-035. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-95 — Tutorial

Source: [GLOS-95](https://glossasquad.atlassian.net/browse/GLOS-95). Status at retrieval: To Do.

Use case: UC-045  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-053: Tutorial

As a casual gamer, I want to learn the command mechanic before demanding encounters.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A first-session tutorial fixture and a supported command are available.

Trigger  
The casual gamer initiates the scenario for tutorial.

Main flow

1. Start the tutorial. 2. Read the input guidance. 3. Enter the taught command. 4. Observe feedback and continue.

Expected result  
The player can learn and execute the supported command and reach the approved first-room state.

Alternative flow  
An invalid attempt receives useful feedback and can be retried under the agreed tutorial rules.

Acceptance criteria  
Given A first-session tutorial fixture and a supported command are available. When the main flow is completed, then The player can learn and execute the supported command and reach the approved first-room state.

Delivery  
Proposed slice: Foundation. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-012.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Tutorial script, retry counting, completion and skip policy need definition.

Tests  
Lab11_Tests.md: TC-045. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-96 — Doors

Source: [GLOS-96](https://glossasquad.atlassian.net/browse/GLOS-96). Status at retrieval: To Do.

Use case: UC-006  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-006: Multiple solusions to situation

As a player, I want to resolve obstacles using alternative items.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A locked-door fixture is available; the player has one Bomb for the positive path and no Key for the negative path.

Trigger  
The player initiates the scenario for doors.

Main flow

1. Target the locked door. 2. Apply the Bomb through the terminal. 3. Attempt forward passage. 4. Reset without a Key and submit Use #Key#.

Expected result  
Bomb use destroys the door, enables passage and removes the Bomb. A missing Key shows insufficient-items feedback and leaves the door locked (Lab8 AC 4.1-4.2).

Alternative flow  
An unavailable item cannot open the door or create inventory items.

Acceptance criteria  
Given A locked-door fixture is available; the player has one Bomb for the positive path and no Key for the negative path. When the main flow is completed, then Bomb use destroys the door, enables passage and removes the Bomb. A missing Key shows insufficient-items feedback and leaves the door locked (Lab8 AC 4.1-4.2).

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Key and lockpick consumption, failed-use counting and all alternative recipes are unspecified.

Tests  
Lab11_Tests.md: TC-006; TC-106; TC-107. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-97 — Command Limit

Source: [GLOS-97](https://glossasquad.atlassian.net/browse/GLOS-97). Status at retrieval: To Do.

Use case: UC-033  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-038: when i am out code lines i want to do something

As a player, I want to continue through an intentional consequence when command capacity runs out.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A room fixture defines its command allowance, length cap, counting and exhaustion policy.

Trigger  
The player initiates the scenario for command limit.

Main flow

1. Enter commands up to the allowance. 2. Inspect the counter. 3. Attempt the next command. 4. Exercise the approved consequence or alternative action.

Expected result  
Input respects the configured cap and allowance; exhaustion triggers exactly the approved consequence while retaining the intended player choices.

Alternative flow  
No negative counters, duplicate consequences or undocumented free actions are permitted by the fixture.

Acceptance criteria  
Given A room fixture defines its command allowance, length cap, counting and exhaustion policy. When the main flow is completed, then Input respects the configured cap and allowance; exhaustion triggers exactly the approved consequence while retaining the intended player choices.

Delivery  
Proposed slice: Core. Priority: Highest. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The first-room examples are three commands and fifteen characters; invalid-input counting, penalty and alternatives remain unspecified.

Tests  
Lab11_Tests.md: TC-033; TC-110; TC-111. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-98 — Input Feedback

Source: [GLOS-98](https://glossasquad.atlassian.net/browse/GLOS-98). Status at retrieval: To Do.

Use case: UC-034  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-039: code mechanic should be responsible and have some references

As a player, I want to receive responsive feedback from code input.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A playable terminal fixture and measurement setup are available.

Trigger  
The player initiates the scenario for input feedback.

Main flow

1. Type and edit commands. 2. Submit valid and invalid commands. 3. Record input-to-result time and visible feedback.

Expected result  
Typing, submission, result and error feedback remain observable; measured latency is reported without claiming a numeric target that the source does not set.

Alternative flow  
Rapid repeated input does not create unintended duplicate actions or a frozen terminal.

Acceptance criteria  
Given A playable terminal fixture and measurement setup are available. When the main flow is completed, then Typing, submission, result and error feedback remain observable; measured latency is reported without claiming a numeric target that the source does not set.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-001.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The source word responsible is interpreted as responsive; latency budget and any command references need confirmation.

Tests  
Lab11_Tests.md: TC-034; TC-112. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-99 — Combos

Source: [GLOS-99](https://glossasquad.atlassian.net/browse/GLOS-99). Status at retrieval: To Do.

Use case: UC-007  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-007: Aurafarm moments

As a proficient gamer, I want to earn impressive combat moments through accurate attacks.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An enemy fixture and deterministic base damage are available; rank starts at Regular.

Trigger  
The proficient gamer initiates the scenario for combos.

Main flow

1. Perform three accurate attacks without errors. 2. Inspect rank. 3. Perform another attack. 4. Reset at Powerful and submit a code error.

Expected result  
Three accurate attacks raise Regular to Better; subsequent damage increases by 15%. An error at Powerful lowers rank to Better and removes the stat bonus (Lab8 AC 3.1-3.2).

Alternative flow  
The boost must not be applied early or compounded repeatedly by reading rank.

Acceptance criteria  
Given An enemy fixture and deterministic base damage are available; rank starts at Regular. When the main flow is completed, then Three accurate attacks raise Regular to Better; subsequent damage increases by 15%. An error at Powerful lowers rank to Better and removes the stat bonus (Lab8 AC 3.1-3.2).

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Complete rank ladder, rounding, timing and bonus stacking rules need definition.

Tests  
Lab11_Tests.md: TC-007; TC-104; TC-105. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-100 — Dialogue

Source: [GLOS-100](https://glossasquad.atlassian.net/browse/GLOS-100). Status at retrieval: To Do.

Use case: UC-042  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-048: Interactive dialogues

As a player, I want to interact with characters through branching conversations.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An NPC, Talk to command and approved dialogue branches are available.

Trigger  
The player initiates the scenario for dialogue.

Main flow

1. Initiate conversation. 2. Select or enter a supported response. 3. Observe the branch. 4. Exit and use any learned information in its approved later context.

Expected result  
The correct dialogue branch and learned information are available and can affect the documented later encounter.

Alternative flow  
Unavailable or hostile dialogue follows the approved refusal path without granting information.

Acceptance criteria  
Given An NPC, Talk to command and approved dialogue branches are available. When the main flow is completed, then The correct dialogue branch and learned information are available and can affect the documented later encounter.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-035.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Dialogue syntax, branching content and knowledge-state representation need definition.

Tests  
Lab11_Tests.md: TC-042. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-101 — Karma

Source: [GLOS-101](https://glossasquad.atlassian.net/browse/GLOS-101). Status at retrieval: To Do.

Use case: UC-032  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-037: i Want to get help from people i helped

As a player, I want to receive help from characters I helped previously.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A character needs a known item and a later encounter can read relationship memory.

Trigger  
The player initiates the scenario for karma.

Main flow

1. Give the needed item successfully. 2. Record karma. 3. Begin the later run fixture. 4. Meet the character and request the defined help.

Expected result  
Successful help raises that character relationship and is remembered in future runs (Lab8 AC 2.1); later assistance follows the approved help rule.

Alternative flow  
A failed item transfer does not award positive karma.

Acceptance criteria  
Given A character needs a known item and a later encounter can read relationship memory. When the main flow is completed, then Successful help raises that character relationship and is remembered in future runs (Lab8 AC 2.1); later assistance follows the approved help rule.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-042.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Assistance rules, persistence boundary and conflict with the death-reset diagram require resolution before cross-run execution.

Tests  
Lab11_Tests.md: TC-032; TC-108; TC-113. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-102 — Hostility

Source: [GLOS-102](https://glossasquad.atlassian.net/browse/GLOS-102). Status at retrieval: To Do.

Use case: UC-019  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-019: I want characters to respond when i choose violence

As a player, I want to see characters react when I choose violence.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A neutral character and a documented hostile action are available.

Trigger  
The player initiates the scenario for hostility.

Main flow

1. Perform the hostile action. 2. Attempt Talk to the same character. 3. Attempt access to its advice or goods.

Expected result  
The character refuses dialogue or becomes aggressive and blocks advice or goods as specified by Lab8 AC 2.2.

Alternative flow  
An invalid command alone is not silently treated as a hostile action without an approved rule.

Acceptance criteria  
Given A neutral character and a documented hostile action are available. When the main flow is completed, then The character refuses dialogue or becomes aggressive and blocks advice or goods as specified by Lab8 AC 2.2.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-042.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Hostile-action catalogue and karma thresholds are unspecified.

Tests  
Lab11_Tests.md: TC-019; TC-109. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-103 — Challenges

Source: [GLOS-103](https://glossasquad.atlassian.net/browse/GLOS-103). Status at retrieval: To Do.

Use case: UC-004  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-004: Interesting challenges

As a proficient gamer, I want to solve interesting room challenges.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved room fixture has a challenge, starting state and success condition.

Trigger  
The proficient gamer initiates the scenario for challenges.

Main flow

1. Inspect the room. 2. Use available knowledge, commands and items. 3. Meet the fixture success condition. 4. Proceed forward.

Expected result  
The room recognizes the defined solution and unlocks the approved forward transition.

Alternative flow  
An incomplete solution retains the obstacle and provides the approved feedback.

Acceptance criteria  
Given An approved room fixture has a challenge, starting state and success condition. When the main flow is completed, then The room recognizes the defined solution and unlocks the approved forward transition.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-033.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Room count, challenge catalogue and transition rules need design.

Tests  
Lab11_Tests.md: TC-004. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-104 — Rooms

Source: [GLOS-104](https://glossasquad.atlassian.net/browse/GLOS-104). Status at retrieval: To Do.

Use case: UC-027  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-029: Rooms(treasure, shop, enemy, secret)

As a player, I want to explore treasure, shop, enemy and secret rooms.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The approved room manifest defines the four story-requested room types.

Trigger  
The player initiates the scenario for rooms.

Main flow

1. Enter each room fixture. 2. Inspect its contents. 3. Perform its defining interaction. 4. Take its approved forward exit.

Expected result  
Each room type supplies its specified encounter and a valid transition path.

Alternative flow  
A missing room fixture is recorded as incomplete content.

Acceptance criteria  
Given The approved room manifest defines the four story-requested room types. When the main flow is completed, then Each room type supplies its specified encounter and a valid transition path.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-006.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Generation algorithm, counts, shop economy and room layouts are unspecified.

Tests  
Lab11_Tests.md: TC-027. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-105 — Synergies

Source: [GLOS-105](https://glossasquad.atlassian.net/browse/GLOS-105). Status at retrieval: To Do.

Use case: UC-022  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-022: i want to get advantage in different ways

As a proficient gamer, I want to gain advantages through different item and knowledge combinations.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved item and character-knowledge combinations and isolated effects are defined.

Trigger  
The proficient gamer initiates the scenario for synergies.

Main flow

1. Record baseline stats or outcome. 2. Collect the required items or knowledge. 3. Apply an approved combination. 4. Compare the effect.

Expected result  
Each approved synergy produces its defined advantage and non-matching combinations do not receive it.

Alternative flow  
Missing prerequisites cannot grant a combination effect.

Acceptance criteria  
Given Approved item and character-knowledge combinations and isolated effects are defined. When the main flow is completed, then Each approved synergy produces its defined advantage and non-matching combinations do not receive it.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003; UC-014.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The forty-item catalogue, synergy recipes, stacking and stat formulas are incomplete.

Tests  
Lab11_Tests.md: TC-022. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-106 — Tactical Difficulty

Source: [GLOS-106](https://glossasquad.atlassian.net/browse/GLOS-106). Status at retrieval: To Do.

Use case: UC-044  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-052: difficulty should not come from raising health of enemies, but rather adding non number parameters

As a proficient gamer, I want to face difficulty from tactical rules rather than only increased enemy health.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Two encounter fixtures have approved tactical differences and comparable recorded health.

Trigger  
The proficient gamer initiates the scenario for tactical difficulty.

Main flow

1. Inspect enemy behavior and room constraints. 2. Play both encounters. 3. Compare successful strategies and record health values.

Expected result  
The harder fixture introduces its approved non-numeric tactical parameter and the difference is observable in play.

Alternative flow  
An encounter that differs only in health fails this story objective.

Acceptance criteria  
Given Two encounter fixtures have approved tactical differences and comparable recorded health. When the main flow is completed, then The harder fixture introduces its approved non-numeric tactical parameter and the difference is observable in play.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-004.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Enemy behaviors, tactical parameters and balance targets are unspecified.

Tests  
Lab11_Tests.md: TC-044. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-107 — Analytics

Source: [GLOS-107](https://glossasquad.atlassian.net/browse/GLOS-107). Status at retrieval: To Do.

Use case: UC-020  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-020: Analytics to balance difficulty

As a developer, I want to use playtest analytics to balance difficulty.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A defined playtest build, event schema and permitted data collection approach are available.

Trigger  
The developer initiates the scenario for analytics.

Main flow

1. Play a known route with command failures and encounters. 2. Capture approved measurements. 3. Inspect a summary. 4. Compare it with the fixture actions.

Expected result  
Recorded measurements reconcile with the known actions and can identify difficulty hotspots without changing gameplay.

Alternative flow  
Missing or duplicated measurements are visible and cannot be interpreted as successful balance.

Acceptance criteria  
Given A defined playtest build, event schema and permitted data collection approach are available. When the main flow is completed, then Recorded measurements reconcile with the known actions and can identify difficulty hotspots without changing gameplay.

Delivery  
Proposed slice: Foundation. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-001.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Event schema, storage, data minimization, participant consent and success measures require definition; no tracking service is assumed.

Tests  
Lab11_Tests.md: TC-020. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-108 — Secret Tools

Source: [GLOS-108](https://glossasquad.atlassian.net/browse/GLOS-108). Status at retrieval: To Do.

Use case: UC-021  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-021: Tools to add easter eggs & secrets

As a developer, I want to author and validate Easter eggs and secrets.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The content authoring format and a sample secret are available.

Trigger  
The developer initiates the scenario for secret tools.

Main flow

1. Add a secret trigger and content using the approved tool. 2. Load the content. 3. Trigger it in a test room. 4. Edit it and repeat.

Expected result  
The developer can add and revise a secret without breaking the room or main route.

Alternative flow  
Invalid or missing content produces a diagnosable error.

Acceptance criteria  
Given The content authoring format and a sample secret are available. When the main flow is completed, then The developer can add and revise a secret without breaking the room or main route.

Delivery  
Proposed slice: Foundation. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-001.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Editor, content format and validation rules are unspecified.

Tests  
Lab11_Tests.md: TC-021. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-109 — Characters

Source: [GLOS-109](https://glossasquad.atlassian.net/browse/GLOS-109). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-014  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-014: Characters | US-030: Deep people and not only

As a player, I want to meet distinctive characters with depth and connected roles.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A content manifest defines the player, merchant, two lost characters, mean character and overbearing character.

Trigger  
The player initiates the scenario for characters.

Main flow

1. Load the demo manifest. 2. Encounter each non-player character. 3. Exercise the documented role-specific interaction. 4. Check narrative connections.

Expected result  
All six source-stated character roles are represented; each encounter follows its approved characterization.

Alternative flow  
A missing character or interaction is recorded as a content gap.

Acceptance criteria  
Given A content manifest defines the player, merchant, two lost characters, mean character and overbearing character. When the main flow is completed, then All six source-stated character roles are represented; each encounter follows its approved characterization.

Delivery  
Proposed slice: Content. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-042.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Final names, character systems and the conflicting six-architectures wording are unresolved.

Tests  
Lab11_Tests.md: TC-014. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-110 — Consequences

Source: [GLOS-110](https://glossasquad.atlassian.net/browse/GLOS-110). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-005  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-005: Choices matters

As a player, I want to see meaningful consequences from choices.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Two comparable fixtures offer a documented consequential choice.

Trigger  
The player initiates the scenario for consequences.

Main flow

1. Choose one action. 2. Record the world and relationship response. 3. Repeat the fixture with the alternate action. 4. Compare the later outcome.

Expected result  
The selected branch produces the response specified by the narrative fixture and remains consistent when revisited.

Alternative flow  
An unavailable branch does not apply another branch outcome.

Acceptance criteria  
Given Two comparable fixtures offer a documented consequential choice. When the main flow is completed, then The selected branch produces the response specified by the narrative fixture and remains consistent when revisited.

Delivery  
Proposed slice: Core. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-042; UC-032; UC-019.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Branch catalogue and persistence rules require approval; the state chart resets karma on death whereas Lab8 describes memory across future runs.

Tests  
Lab11_Tests.md: TC-005. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-111 — Character Discovery

Source: [GLOS-111](https://glossasquad.atlassian.net/browse/GLOS-111). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-025  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-025: Who is this character? | US-051: i want to learn characters by how they reacting on my actions

As a player, I want to learn who characters are through their reactions to my actions.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A character fixture defines different responses to two player actions.

Trigger  
The player initiates the scenario for character discovery.

Main flow

1. Talk to the character. 2. Perform one documented action. 3. Observe the reaction. 4. Repeat the fixture with the alternative action.

Expected result  
The observable reaction matches the selected action and communicates the approved characterization.

Alternative flow  
An unavailable response cannot overwrite another relationship state.

Acceptance criteria  
Given A character fixture defines different responses to two player actions. When the main flow is completed, then The observable reaction matches the selected action and communicates the approved characterization.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-014; UC-005.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Response catalogue and discovery progression need authoring.

Tests  
Lab11_Tests.md: TC-025. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-112 — World

Source: [GLOS-112](https://glossasquad.atlassian.net/browse/GLOS-112). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-037  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-043: What is this world?

As a player, I want to discover what Nowhereland is through exploration.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved world lore and related room/dialogue fixtures are available.

Trigger  
The player initiates the scenario for world.

Main flow

1. Inspect the environment. 2. Ask a character about the world. 3. Discover a relevant world rule.

Expected result  
The observed lore and rules match the approved world material and do not contradict progression.

Alternative flow  
Optional lore can be missed without breaking the required route.

Acceptance criteria  
Given Approved world lore and related room/dialogue fixtures are available. When the main flow is completed, then The observed lore and rules match the approved world material and do not contradict progression.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-042; UC-027.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
World rules, lore list and narrative boundaries are incomplete.

Tests  
Lab11_Tests.md: TC-037. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-113 — Allies

Source: [GLOS-113](https://glossasquad.atlassian.net/browse/GLOS-113). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-038  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-044: Helpful and ones that ruin everything

As a player, I want to encounter helpful and disruptive character behavior.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved fixtures specify helpful and disruptive interactions.

Trigger  
The player initiates the scenario for allies.

Main flow

1. Meet a helpful character and trigger assistance. 2. Repeat with a disruptive interaction. 3. Observe the resulting room state.

Expected result  
Both interactions produce their documented effects and preserve intended progression or an explicit failure outcome.

Alternative flow  
Undocumented obstruction is reported as a potential run-breaking defect.

Acceptance criteria  
Given Approved fixtures specify helpful and disruptive interactions. When the main flow is completed, then Both interactions produce their documented effects and preserve intended progression or an explicit failure outcome.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-014; UC-032.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Assistance, disruption, recovery and failure rules need authoring.

Tests  
Lab11_Tests.md: TC-038. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-114 — Player Identity

Source: [GLOS-114](https://glossasquad.atlassian.net/browse/GLOS-114). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-046  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-054: Who are we?

As a player, I want to discover who the player character is.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved player-identity clues and disclosure boundaries are available.

Trigger  
The player initiates the scenario for player identity.

Main flow

1. Start the opening. 2. Inspect relevant clues or dialogue. 3. Observe the intended identity information.

Expected result  
The approved information is discoverable and consistent with the stranger premise.

Alternative flow  
Optional undiscovered clues do not falsely mark identity content as seen.

Acceptance criteria  
Given Approved player-identity clues and disclosure boundaries are available. When the main flow is completed, then The approved information is discoverable and consistent with the stranger premise.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-029; UC-042.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The player goal and final identity are deliberately unspecified in the source and require narrative authoring.

Tests  
Lab11_Tests.md: TC-046. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-115 — Intro

Source: [GLOS-115](https://glossasquad.atlassian.net/browse/GLOS-115). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-029  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-033: Powerful intro

As a casual gamer, I want to understand the opening premise through a powerful introduction.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The approved opening sequence and first playable room are available.

Trigger  
The casual gamer initiates the scenario for intro.

Main flow

1. Start a fresh run. 2. View the introduction. 3. Enter the first playable room.

Expected result  
The approved opening establishes the intended premise and leads to playable command input.

Alternative flow  
Skip or replay behavior is tested only once its rule is approved.

Acceptance criteria  
Given The approved opening sequence and first playable room are available. When the main flow is completed, then The approved opening establishes the intended premise and leads to playable command input.

Delivery  
Proposed slice: Content. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-012.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Opening script, duration and skip behavior are unspecified; emotional impact needs playtesting.

Tests  
Lab11_Tests.md: TC-029. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-116 — Art

Source: [GLOS-116](https://glossasquad.atlassian.net/browse/GLOS-116). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-016  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-016: Artstyle | US-026: Something not generic and can catch an eye

As a player, I want to recognize a distinctive and readable visual style.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved visual references and representative room, character and terminal assets are available.

Trigger  
The player initiates the scenario for art.

Main flow

1. Inspect the menu and room. 2. Interact with characters and terminal. 3. Compare with the approved art references.

Expected result  
Approved assets follow the agreed style and preserve readable commands, targets and feedback.

Alternative flow  
Missing assets are identified rather than accepted as completed art.

Acceptance criteria  
Given Approved visual references and representative room, character and terminal assets are available. When the main flow is completed, then Approved assets follow the agreed style and preserve readable commands, targets and feedback.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-012; UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Style reference, resolutions and readability thresholds require agreement.

Tests  
Lab11_Tests.md: TC-016. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-117 — Sound

Source: [GLOS-117](https://glossasquad.atlassian.net/browse/GLOS-117). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-015  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-015: Sounddesign

As a player, I want to hear sound feedback that supports actions and atmosphere.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved sound event list and an audible test setup are available.

Trigger  
The player initiates the scenario for sound.

Main flow

1. Start a room. 2. Submit a command and trigger combat, item and dialogue events. 3. Listen to the corresponding cues.

Expected result  
Each mapped event plays its approved cue without losing important dialogue or feedback.

Alternative flow  
A missing optional audio device or asset is handled according to the agreed fallback.

Acceptance criteria  
Given An approved sound event list and an audible test setup are available. When the main flow is completed, then Each mapped event plays its approved cue without losing important dialogue or feedback.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Mix levels, controls, event list and output-device behavior are unspecified.

Tests  
Lab11_Tests.md: TC-015. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-118 — Music

Source: [GLOS-118](https://glossasquad.atlassian.net/browse/GLOS-118). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-028  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-031: Great music to bang head to

As a player, I want to hear memorable music while playing.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved music tracks and playback mappings are available.

Trigger  
The player initiates the scenario for music.

Main flow

1. Start the demo. 2. Traverse mapped scenes and combat. 3. Observe playback and transitions. 4. Repeat a transition.

Expected result  
The intended tracks play at the approved moments without accidental overlap, clipping or abrupt unintended silence.

Alternative flow  
A missing track follows the approved fallback and does not stop the run.

Acceptance criteria  
Given Approved music tracks and playback mappings are available. When the main flow is completed, then The intended tracks play at the approved moments without accidental overlap, clipping or abrupt unintended silence.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-015.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Track list, transition design, controls and mix targets require definition.

Tests  
Lab11_Tests.md: TC-028. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-119 — Effects

Source: [GLOS-119](https://glossasquad.atlassian.net/browse/GLOS-119). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-039  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-045: Interesting effects

As a player, I want to see interesting effects that make actions understandable.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved visual-effect mappings and representative actions are available.

Trigger  
The player initiates the scenario for effects.

Main flow

1. Execute a command, pickup and combat action. 2. Observe the mapped effects. 3. Check that the terminal remains readable.

Expected result  
Each approved effect corresponds to the action and does not obscure required input or feedback.

Alternative flow  
Missing or repeated effects do not silently execute additional game actions.

Acceptance criteria  
Given Approved visual-effect mappings and representative actions are available. When the main flow is completed, then Each approved effect corresponds to the action and does not obscure required input or feedback.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Effect list, accessibility options and intensity settings are unspecified.

Tests  
Lab11_Tests.md: TC-039. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-120 — Events

Source: [GLOS-120](https://glossasquad.atlassian.net/browse/GLOS-120). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-018  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-018: Events | US-049: Random moments

As a player, I want to experience surprising events across runs.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A fixture defines eligible events and reproducible seeds or trigger states.

Trigger  
The player initiates the scenario for events.

Main flow

1. Enter an eligible room. 2. Trigger an event. 3. Resolve it. 4. Repeat using a different approved event state.

Expected result  
Eligible event variants produce their specified outcomes while preserving a valid route.

Alternative flow  
An ineligible event does not trigger; missing event content is reported.

Acceptance criteria  
Given A fixture defines eligible events and reproducible seeds or trigger states. When the main flow is completed, then Eligible event variants produce their specified outcomes while preserving a valid route.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-027.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Event catalogue, randomness, probabilities and reproducibility mechanism need design.

Tests  
Lab11_Tests.md: TC-018. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-121 — Secrets

Source: [GLOS-121](https://glossasquad.atlassian.net/browse/GLOS-121). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-009  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-009: Secrets | US-032: I want to search for secret rooms and items that can give me new experiences

As a player, I want to find secret rooms and items that change the experience.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A fixture specifies a hidden room or item and its discovery condition.

Trigger  
The player initiates the scenario for secrets.

Main flow

1. Explore and inspect clues. 2. Satisfy the discovery condition. 3. Enter the secret room or collect the secret item. 4. Observe its approved effect.

Expected result  
The secret becomes accessible only through its defined condition and its item has the specified effect.

Alternative flow  
An unmet discovery condition keeps the secret undiscovered without preventing the main route.

Acceptance criteria  
Given A fixture specifies a hidden room or item and its discovery condition. When the main flow is completed, then The secret becomes accessible only through its defined condition and its item has the specified effect.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-027; UC-021.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Discovery rules, secret list and item effects require definition.

Tests  
Lab11_Tests.md: TC-009. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-122 — Easter Eggs

Source: [GLOS-122](https://glossasquad.atlassian.net/browse/GLOS-122). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-041  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-047: i want easter eggs

As a player, I want to discover optional Easter eggs.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved Easter egg and trigger are defined.

Trigger  
The player initiates the scenario for easter eggs.

Main flow

1. Reach its location. 2. Perform the trigger. 3. Observe the reward or reference. 4. Continue the run.

Expected result  
The approved Easter egg appears under its trigger conditions and remains optional.

Alternative flow  
Missing the trigger does not block the main route.

Acceptance criteria  
Given An approved Easter egg and trigger are defined. When the main flow is completed, then The approved Easter egg appears under its trigger conditions and remains optional.

Delivery  
Proposed slice: Content. Priority: Low. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-021; UC-027.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Easter egg catalogue, triggers and replay behavior require authoring.

Tests  
Lab11_Tests.md: TC-041. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-123 — References

Source: [GLOS-123](https://glossasquad.atlassian.net/browse/GLOS-123). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-008  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-008: Memes | US-035: I want references to pop culture and memes for my viewers to relate to

As a content maker, I want to discover humor and pop-culture references that viewers can recognize.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved reference or humorous encounter is present in a content fixture.

Trigger  
The content maker initiates the scenario for references.

Main flow

1. Reach the encounter. 2. Trigger its command or dialogue. 3. Observe the reference and resulting gameplay.

Expected result  
The approved reference is recognizable in its intended context and leaves the run playable.

Alternative flow  
Skipping the reference does not block required progression.

Acceptance criteria  
Given An approved reference or humorous encounter is present in a content fixture. When the main flow is completed, then The approved reference is recognizable in its intended context and leaves the run playable.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: None identified.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Specific content, tone and rights review are pending; do not invent licensed assets.

Tests  
Lab11_Tests.md: TC-008. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-124 — Lore Clues

Source: [GLOS-124](https://glossasquad.atlassian.net/browse/GLOS-124). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-011  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-011: Theories

As a content maker, I want to form theories about the story from discoverable clues.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved clues and a narrative consistency reference are available.

Trigger  
The content maker initiates the scenario for lore clues.

Main flow

1. Discover two related clues. 2. Compare them with dialogue and world events. 3. Revisit an available clue.

Expected result  
The approved clues are observable and consistent with the intended narrative interpretation.

Alternative flow  
Missing an optional clue does not prevent completion.

Acceptance criteria  
Given Approved clues and a narrative consistency reference are available. When the main flow is completed, then The approved clues are observable and consistent with the intended narrative interpretation.

Delivery  
Proposed slice: Content. Priority: Low. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: None identified.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Clue catalogue and narrative interpretation need authoring; player engagement requires playtesting.

Tests  
Lab11_Tests.md: TC-011. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-125 — Cliffhanger

Source: [GLOS-125](https://glossasquad.atlassian.net/browse/GLOS-125). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-010  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-010: Clifhanger

As a player, I want to finish the demo wanting to discover the next chapter.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The approved final demo encounter and end sequence are available.

Trigger  
The player initiates the scenario for cliffhanger.

Main flow

1. Complete the final encounter. 2. Watch the ending. 3. Observe the unresolved narrative hook. 4. Leave the ending screen.

Expected result  
The end sequence presents the approved cliffhanger and a usable exit or return path.

Alternative flow  
Skipping the sequence still reaches a usable end screen.

Acceptance criteria  
Given The approved final demo encounter and end sequence are available. When the main flow is completed, then The end sequence presents the approved cliffhanger and a usable exit or return path.

Delivery  
Proposed slice: Content. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-013; UC-035.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The final room, ending, skip behavior and narrative hook are unspecified.

Tests  
Lab11_Tests.md: TC-010. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-126 — Clip Moments

Source: [GLOS-126](https://glossasquad.atlassian.net/browse/GLOS-126). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-040  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-046: i Want to cut it for tiktok and insta, make fun moments

As a content maker, I want to capture funny moments for short videos.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A recordable demo build and approved surprising encounter are available.

Trigger  
The content maker initiates the scenario for clip moments.

Main flow

1. Record a playthrough externally. 2. Trigger the encounter. 3. Review the resulting clip for understandable action and reaction.

Expected result  
The approved encounter yields readable audiovisual cause and effect in a recording; playtester feedback is collected.

Alternative flow  
Recording does not require a built-in export or social-account integration.

Acceptance criteria  
Given A recordable demo build and approved surprising encounter are available. When the main flow is completed, then The approved encounter yields readable audiovisual cause and effect in a recording; playtester feedback is collected.

Delivery  
Proposed slice: Content. Priority: Low. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-018; UC-015; UC-039.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Platform-specific capture formats and a built-in clip exporter are not specified; virality is not an acceptance guarantee.

Tests  
Lab11_Tests.md: TC-040. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-127 — Demo

Source: [GLOS-127](https://glossasquad.atlassian.net/browse/GLOS-127). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-013  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-013: 40 minutes of fun gameplay

As a casual gamer, I want to play approximately forty minutes of enjoyable demo content.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A complete candidate demo and a defined playtest route are available.

Trigger  
The casual gamer initiates the scenario for demo.

Main flow

1. Start a fresh session. 2. Play the representative route. 3. Record active play time, interruptions and completion. 4. Gather enjoyment feedback.

Expected result  
The route reaches the demo ending without run-breaking failures; measured duration is reported against the source forty-minute goal and 40-60 minute presentation range.

Alternative flow  
Unfinished routes and time spent blocked by defects are reported separately.

Acceptance criteria  
Given A complete candidate demo and a defined playtest route are available. When the main flow is completed, then The route reaches the demo ending without run-breaking failures; measured duration is reported against the source forty-minute goal and 40-60 minute presentation range.

Delivery  
Proposed slice: Release. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-012; UC-003; UC-027; UC-014; UC-045.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Enjoyment is a playtest outcome; duration tolerance, sample size and scope need confirmation.

Tests  
Lab11_Tests.md: TC-013. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-128 — Engagement

Source: [GLOS-128](https://glossasquad.atlassian.net/browse/GLOS-128). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-017  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-017: Feel of interest

As a casual gamer, I want to remain interested while discovering the demo.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A representative first-time playtester and feedback prompts are available.

Trigger  
The casual gamer initiates the scenario for engagement.

Main flow

1. Play the opening and representative encounters. 2. Record points of confusion or boredom. 3. Gather interest and continuation feedback.

Expected result  
A playtest report connects observed friction and interest to specific encounters and backlog changes.

Alternative flow  
A stalled playtest records the blocker and incomplete route.

Acceptance criteria  
Given A representative first-time playtester and feedback prompts are available. When the main flow is completed, then A playtest report connects observed friction and interest to specific encounters and backlog changes.

Delivery  
Proposed slice: Release. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-013.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Interest cannot be guaranteed by implementation; sample and evaluation criteria are pending.

Tests  
Lab11_Tests.md: TC-017. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-129 — Wishlist

Source: [GLOS-129](https://glossasquad.atlassian.net/browse/GLOS-129). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-026  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-027: After these 40 minutes i want to buy full game

As a player, I want to find information about the full game after the demo.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A demo ending and an approved full-game destination, if available, are configured.

Trigger  
The player initiates the scenario for wishlist.

Main flow

1. Complete the demo. 2. Inspect the full-game information. 3. Choose the configured external destination or return to the game.

Expected result  
The approved information and destination are usable, optional and accurately describe release availability.

Alternative flow  
An unavailable destination shows an agreed fallback without blocking game exit.

Acceptance criteria  
Given A demo ending and an approved full-game destination, if available, are configured. When the main flow is completed, then The approved information and destination are usable, optional and accurately describe release availability.

Delivery  
Proposed slice: Release. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-013.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
A wishlist or store link is a proposed implementation of purchase interest; no price, store page or released full game is assumed.

Tests  
Lab11_Tests.md: TC-026. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-130 — Donations

Source: [GLOS-130](https://glossasquad.atlassian.net/browse/GLOS-130). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-030  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-034: When i end demo i want to have emotions that will make me donate for this game to know what will be next

As a player, I want to optionally support further development after finishing the demo.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved voluntary-support destination and demo ending are configured.

Trigger  
The player initiates the scenario for donations.

Main flow

1. Finish the demo. 2. Inspect the voluntary-support information. 3. Choose support information or decline. 4. Return or exit.

Expected result  
The demo remains free and complete without donating; an approved information link opens the intended destination.

Alternative flow  
Declining or an unavailable destination does not block exit or completed demo progress.

Acceptance criteria  
Given An approved voluntary-support destination and demo ending are configured. When the main flow is completed, then The demo remains free and complete without donating; an approved information link opens the intended destination.

Delivery  
Proposed slice: Release. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-013.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Funding mechanism, destination and target are unspecified; this use case does not authorize a payment or promise emotional conversion.

Tests  
Lab11_Tests.md: TC-030. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-131 — Updates

Source: [GLOS-131](https://glossasquad.atlassian.net/browse/GLOS-131). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-002  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-002: Deploy updates & patches

As a developer, I want to ship updates and patches to players.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
A versioned demo build and a previous installed build are available.

Trigger  
The developer initiates the scenario for updates.

Main flow

1. Package the new version. 2. Install it over the previous version in a test environment. 3. Launch and smoke-test commands and saved relationships.

Expected result  
The updated build launches and retains data according to an approved compatibility policy; a version identifier distinguishes builds.

Alternative flow  
A failed update preserves the last usable installation or provides the approved recovery procedure.

Acceptance criteria  
Given A versioned demo build and a previous installed build are available. When the main flow is completed, then The updated build launches and retains data according to an approved compatibility policy; a version identifier distinguishes builds.

Delivery  
Proposed slice: Release. Priority: High. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-012; UC-003; UC-032.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Distribution pipeline, save migration and rollback policy require definition; no live publication is authorized by this backlog.

Tests  
Lab11_Tests.md: TC-002; TC-114. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-132 — Timed Challenge

Source: [GLOS-132](https://glossasquad.atlassian.net/browse/GLOS-132). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-023  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-023: i want time-bound challenge

As a proficient gamer, I want to attempt a time-bound challenge.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved timed-challenge specification defines start, timeout and success behavior.

Trigger  
The proficient gamer initiates the scenario for timed challenge.

Main flow

1. Begin the challenge. 2. Observe remaining time. 3. Complete before the deadline. 4. Repeat and let the deadline expire.

Expected result  
Success and timeout each produce the separately approved outcome and cannot both be awarded.

Alternative flow  
Pausing, losing focus or retrying follows an explicit timing policy.

Acceptance criteria  
Given An approved timed-challenge specification defines start, timeout and success behavior. When the main flow is completed, then Success and timeout each produce the separately approved outcome and cannot both be awarded.

Delivery  
Proposed slice: Discovery. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-004.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The story alone requests timing; no duration, pause policy or timeout consequence is specified. Not ready for implementation.

Tests  
Lab11_Tests.md: TC-023. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-133 — Weapons

Source: [GLOS-133](https://glossasquad.atlassian.net/browse/GLOS-133). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-024  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-024: i want to use knife or chain

As a proficient gamer, I want to choose a knife or chain for combat.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
Approved knife and chain behavior and a combat fixture are defined.

Trigger  
The proficient gamer initiates the scenario for weapons.

Main flow

1. Obtain the chosen weapon. 2. Execute its supported attack. 3. Repeat with the alternate weapon. 4. Compare approved behavior.

Expected result  
Each weapon is usable through its documented interaction and applies its specified effect.

Alternative flow  
A missing or unusable weapon cannot perform an attack.

Acceptance criteria  
Given Approved knife and chain behavior and a combat fixture are defined. When the main flow is completed, then Each weapon is usable through its documented interaction and applies its specified effect.

Delivery  
Proposed slice: Discovery. Priority: Medium. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-003.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Weapon existence is requested by the story; damage, range, availability and commands are unspecified. Not ready.

Tests  
Lab11_Tests.md: TC-024. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-134 — Challenge Runs

Source: [GLOS-134](https://glossasquad.atlassian.net/browse/GLOS-134). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-031  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-036: i want to have worst items and beat game at that

As a proficient gamer, I want to attempt to win with weak items.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An agreed low-power loadout and completion fixture are defined.

Trigger  
The proficient gamer initiates the scenario for challenge runs.

Main flow

1. Start with the specified weak loadout. 2. Play the test route. 3. Complete or record a failure and its cause.

Expected result  
The run obeys the approved item rules; playtest evidence records whether the route is feasible without secret forced upgrades.

Alternative flow  
An unwinnable route is reported for balance review rather than silently counted as completed.

Acceptance criteria  
Given An agreed low-power loadout and completion fixture are defined. When the main flow is completed, then The run obeys the approved item rules; playtest evidence records whether the route is feasible without secret forced upgrades.

Delivery  
Proposed slice: Discovery. Priority: Low. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-022; UC-013.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
Weakest-item definition, difficulty target, win condition and feasibility are unconfirmed.

Tests  
Lab11_Tests.md: TC-031. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-135 — Escape Routes

Source: [GLOS-135](https://glossasquad.atlassian.net/browse/GLOS-135). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-043  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-050: Even when you eaten you have two exits

As a player, I want to have alternative escape choices even in a trapped situation.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
An approved interpretation of the eaten/trapped story and two escape paths exists.

Trigger  
The player initiates the scenario for escape routes.

Main flow

1. Enter the specified trapped situation. 2. Inspect both escape choices. 3. Resolve each path in separate fixtures.

Expected result  
Each approved alternative is reachable under its defined prerequisites and produces its specified outcome.

Alternative flow  
Missing prerequisites preserve the trap or apply its approved failure outcome.

Acceptance criteria  
Given An approved interpretation of the eaten/trapped story and two escape paths exists. When the main flow is completed, then Each approved alternative is reachable under its defined prerequisites and produces its specified outcome.

Delivery  
Proposed slice: Discovery. Priority: Low. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: UC-006; UC-004.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
The phrase about being eaten is ambiguous; no trap, escape condition or literal mechanic is approved. Not ready.

Tests  
Lab11_Tests.md: TC-043. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

## GLOS-136 — Server Scope

Source: [GLOS-136](https://glossasquad.atlassian.net/browse/GLOS-136). Status at retrieval: To Do.

Requested delivery board: https://glossasquad.atlassian.net/jira/software/c/projects/GLOS/boards/35

Use case: UC-036  
Source: ParabolanDust_Business_Case_Labs.md > user stories; ParabolanDust_Game_Overview.md; allinfopd.md > Lab4, Lab5, Lab8  
Original story fragments: US-042: Server management

As a developer, I want to determine whether server management is required.

Actor assignment: Inferred from fragment and source context; source actor columns were flattened.

Preconditions  
The desktop-game architecture and server-management story are available for review.

Trigger  
The developer initiates the scenario for server scope.

Main flow

1. Review distribution, analytics and content needs. 2. Identify any actual hosted service. 3. Record its purpose and operational needs or document why none is needed.

Expected result  
A recorded architecture decision defines a concrete service scope or defers server management; no game backend is assumed.

Alternative flow  
Without a validated service requirement, implementation remains blocked on scope.

Acceptance criteria  
Given The desktop-game architecture and server-management story are available for review. When the main flow is completed, then A recorded architecture decision defines a concrete service scope or defers server management; no game backend is assumed.

Delivery  
Proposed slice: Discovery. Priority: Low. Proposed from core-mechanic dependency and documented business risk; not a team estimate.  
Dependencies: None identified.  
Readiness: Refinement required. Estimates, assignee and sprint are not yet agreed.

Open decisions  
No multiplayer, hosted API, accounts, infrastructure or server specification exists in the supplied requirements.

Tests  
Lab11_Tests.md: TC-036. Execution: Not Run; no game build is present in the workspace. CSV: ParabolanDust_Use_Cases.csv.

