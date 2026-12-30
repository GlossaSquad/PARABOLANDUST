extends RefCounted

## Timing rules for the tablet parry / counter quick-time event that plays
## during the enemy turn (after the player ends their turn with `;`).
##
## Flow of one enemy attack (times in seconds from the start of that attack):
##   wind-up  ->  "!" cue (CUE_LEAD before impact)  ->  lunge  ->  impact
## Press F inside the window around the impact to parry (0 DMG).
## Parry EVERY attack of the enemy turn, then press F again within COUNTER_WINDOW to
## smash all enemies with the tablet held in both hands. One missed parry = no smash.
##
## Pure static helpers only, so tests can check them headless.
## Loaded with preload() (no class_name) so a fresh clone runs without an editor re-import.

const OUTCOME_HIT := "hit"
const OUTCOME_PARRY := "parry"

const PRESS_EARLY := "early"
const PRESS_PARRY := "parry"
const PRESS_LATE := "late"

const WINDUP_BASE := 0.85 ## pull-back before the strike
const WINDUP_JITTER := 0.30 ## random extra wind-up so the rhythm can't just be counted
const STRIKE_TIME := 0.14 ## lunge length; the impact lands at its end
const CUE_LEAD := 0.28 ## "!" appears this long before the impact (about one human reaction)
const WINDOW_BEFORE := 0.07 ## parry accepted this long before the impact...
const WINDOW_AFTER := 0.04 ## ...and this long after it
const WIDE_WINDOW_BEFORE := 0.14 ## with a pry / mirror / ward stance active
const WIDE_WINDOW_AFTER := 0.08
const COUNTER_WINDOW := 0.65 ## time to press F again after the last attack was parried too
const SWING_HIT_TIME := 0.60 ## counter swing: the moment the tablet connects
const SWING_TOTAL := 1.10
const RECOVER_TIME := 0.45 ## pause before the next enemy attacks

const PARRY_CHAR_COST := 5 ## every parry takes this many chars from the next player turn
const PARRY_MIN_CHARS := 10 ## ...but parries alone never push that turn below this

## Wind-up multiplier per enemy (lower = faster attack).
const ENEMY_SPEED := {
	"syntax_leech": 0.75,
	"static_hound": 0.85,
	"rust_warden": 1.15,
	"meowbert": 1.5, # tutorial sparring: slow enough to watch the turn scale
	"win95_bsod": 0.98,
	"bsod_98": 0.86,
	"bsod_xp": 0.74,
}

static func impact_time(enemy_id: String, jitter01: float) -> float:
	var speed := float(ENEMY_SPEED.get(enemy_id, 1.0))
	return (WINDUP_BASE + WINDUP_JITTER * clampf(jitter01, 0.0, 1.0)) * speed + STRIKE_TIME

## x = seconds accepted before the impact, y = seconds accepted after it.
static func window(wide: bool) -> Vector2:
	if wide:
		return Vector2(WIDE_WINDOW_BEFORE, WIDE_WINDOW_AFTER)
	return Vector2(WINDOW_BEFORE, WINDOW_AFTER)

## PRESS_EARLY: before the window (the swing is wasted for this attack),
## PRESS_PARRY: inside the window, PRESS_LATE: after it closed.
static func judge_press(press_t: float, impact_t: float, wide: bool) -> String:
	var w := window(wide)
	if press_t < impact_t - w.x:
		return PRESS_EARLY
	if press_t <= impact_t + w.y:
		return PRESS_PARRY
	return PRESS_LATE

## Seconds from one impact to the start of the next enemy's wind-up. The same after a hit
## and after a parry, so the turn scale can show the exact time of every attack.
static func gap(wide: bool) -> float:
	return window(wide).y + RECOVER_TIME

## Seconds until each impact, when the first wind-up starts in `lead` seconds.
## impacts = impact_time() of each attacker, in attack order.
static func schedule(impacts: Array, wide: bool, lead: float = 0.0) -> Array[float]:
	var out: Array[float] = []
	var t := lead
	for imp in impacts:
		out.append(t + float(imp))
		t += float(imp) + gap(wide)
	return out

static func counter_damage(base_atk: int) -> int:
	return maxi(1, base_atk)
