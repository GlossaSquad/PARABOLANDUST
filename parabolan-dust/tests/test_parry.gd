extends SceneTree

## Headless checks for the tablet parry / counter enemy turn:
##  1. ParryTiming: early / parry / late judging, wider window with a pry stance, enemy speed
##  2. resolve_enemy_attack: hit = normal damage, parry = 0 DMG, smash = base_atk to every living enemy
##  3. begin_enemy_turn: stunned or hex-killed enemies don't attack; pry stance widens the window
##  4. end_turn still resolves everything as hits, and pry no longer auto-counters
##  5. every parry costs chars on the next player turn, down to a floor
## Run: godot --headless --path . -s res://tests/test_parry.gd

const ParryTiming = preload("res://scripts/systems/ParryTiming.gd")

var failures: Array[String] = []
var rs: Node

func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)

func _spawn(ids: Array[String]) -> RoomData:
	rs.reset_run(true)
	var room: RoomData = rs.get_current_room()
	room.room_type = RoomData.RoomType.ACTION_FIGHT
	room.enemy_ids.clear()
	for id in ids:
		room.enemy_ids.append(id)
	room.enemy_id = ids[0]
	room.completed = false
	rs._init_room_state(room)
	rs.hp = 100
	rs.max_hp = 100
	rs.player_block = 0
	rs.shield_active = false
	return room

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	rs = root.get_node("RunState")

	# --- 1. Timing
	var imp := 1.0
	var w := ParryTiming.window(false)
	var ww := ParryTiming.window(true)
	_check(ww.x > w.x and ww.y > w.y, "1: pry stance must widen both sides of the window")
	_check(ParryTiming.judge_press(imp - w.x - 0.01, imp, false) == ParryTiming.PRESS_EARLY, "1: press before the window is early")
	_check(ParryTiming.judge_press(imp - w.x + 0.01, imp, false) == ParryTiming.PRESS_PARRY, "1: press at the window start parries")
	_check(ParryTiming.judge_press(imp, imp, false) == ParryTiming.PRESS_PARRY, "1: press on the impact parries")
	_check(ParryTiming.judge_press(imp + w.y + 0.01, imp, false) == ParryTiming.PRESS_LATE, "1: press after the window is late")
	_check(ParryTiming.judge_press(imp - w.x - 0.05, imp, true) == ParryTiming.PRESS_PARRY, "1: wide window accepts a slightly early press")
	_check(ParryTiming.CUE_LEAD > ParryTiming.WINDOW_BEFORE, "1: the ! cue must appear before the window opens")
	_check(ParryTiming.impact_time("syntax_leech", 0.0) < ParryTiming.impact_time("fluffy_rabbit", 0.0), "1: syntax leech must strike faster than the rabbit")
	_check(ParryTiming.impact_time("fluffy_rabbit", 1.0) > ParryTiming.impact_time("fluffy_rabbit", 0.0), "1: wind-up jitter must lengthen the attack")
	_check(ParryTiming.impact_time("syntax_leech", 0.0) - ParryTiming.CUE_LEAD > 0.2, "1: the cue must come after the wind-up starts")

	var plan := ParryTiming.schedule([1.0, 0.8], false, 0.5)
	_check(plan.size() == 2 and is_equal_approx(plan[0], 1.5) and is_equal_approx(plan[1], 1.5 + ParryTiming.gap(false) + 0.8), "1: the turn scale must add wind-ups and gaps (%s)" % str(plan))

	# --- 2. Resolving one attack
	_spawn(["fluffy_rabbit"])
	var atk := int(rs.combat_enemies[0]["atk"])
	var e_hp := int(rs.combat_enemies[0]["hp"])
	var r_hit: Dictionary = GameplayLoop.resolve_enemy_attack(rs, 0, ParryTiming.OUTCOME_HIT)
	_check(rs.hp == 100 - atk and int(r_hit["taken"]) == atk, "2: a hit must deal the enemy ATK (%d, hp %d)" % [atk, rs.hp])

	_spawn(["fluffy_rabbit"])
	var r_par: Dictionary = GameplayLoop.resolve_enemy_attack(rs, 0, ParryTiming.OUTCOME_PARRY)
	_check(rs.hp == 100 and int(r_par["taken"]) == 0, "2: a parry must take 0 DMG")
	_check(int(rs.combat_enemies[0]["hp"]) == e_hp, "2: a parry alone must not hurt the enemy")
	_check("\n".join(r_par["lines"]).find("PARRY") >= 0, "2: a parry must be logged")

	_spawn(["fluffy_rabbit"])
	rs.shield_active = true
	rs.player_block = 5
	GameplayLoop.resolve_enemy_attack(rs, 0, ParryTiming.OUTCOME_PARRY)
	_check(rs.shield_active and rs.player_block == 5, "2: a parried attack must not use up shield or block")

	# the smash after a flawless parry round hits everybody, stunned enemies too
	_spawn(["fluffy_rabbit", "syntax_leech", "flag_jammer"])
	rs.combat_enemies[1]["hp"] = 3
	rs.combat_enemies[2]["stun_turns"] = 1
	var hp_a := int(rs.combat_enemies[0]["hp"])
	var hp_c := int(rs.combat_enemies[2]["hp"])
	var r_cnt: Dictionary = GameplayLoop.resolve_group_counter(rs)
	_check(int(r_cnt["hits"]) == 3 and int(r_cnt["dmg"]) == rs.base_atk, "2: the smash must hit all three enemies for base_atk")
	_check(int(rs.combat_enemies[0]["hp"]) == maxi(0, hp_a - rs.base_atk) and int(rs.combat_enemies[2]["hp"]) == maxi(0, hp_c - rs.base_atk), "2: the smash must damage the first and the stunned enemy")
	_check(int(rs.combat_enemies[1]["hp"]) == 0, "2: the smash can kill")
	_check(rs.hp == 100, "2: the smash must not cost HP")
	_check(int(GameplayLoop.resolve_group_counter(rs)["hits"]) == 2, "2: the smash must skip dead enemies")
	var after_kill := GameplayLoop.resolve_enemy_attack(rs, 1, ParryTiming.OUTCOME_HIT)
	_check((after_kill["lines"] as Array).is_empty() and rs.hp == 100, "2: a dead enemy must not attack")

	# --- 3. Who attacks this turn
	_spawn(["fluffy_rabbit", "syntax_leech", "flag_jammer"])
	rs.combat_enemies[0]["stun_turns"] = 1
	rs.combat_enemies[1]["hex_turns"] = 1
	rs.combat_enemies[1]["hp"] = 2
	var phase: Dictionary = GameplayLoop.begin_enemy_turn(rs)
	_check(str(phase["mode"]) == "combat", "3: a fight must start a combat enemy turn")
	var att3: Array = phase["attackers"]
	_check(att3.size() == 1 and int(att3[0]) == 2, "3: only the jammer should attack (got %s)" % str(phase["attackers"]))
	_check(not bool(phase["wide_parry"]), "3: no stance -> normal window")

	_spawn(["fluffy_rabbit"])
	GameplayLoop.execute_action(rs, CommandParser.parse_command("pry", 99, ";"))
	var p2: Dictionary = GameplayLoop.begin_enemy_turn(rs)
	_check(bool(p2["wide_parry"]), "3: pry must widen the parry window")
	for idx in p2["attackers"]:
		GameplayLoop.resolve_enemy_attack(rs, int(idx), ParryTiming.OUTCOME_PARRY)
	GameplayLoop.finish_enemy_turn(rs, p2)
	_check(not rs.player_parry_active, "3: the stance must end with the enemy turn")

	var nroom := _spawn(["fluffy_rabbit"])
	nroom.room_type = RoomData.RoomType.ACTION_CHEST
	_check(str(GameplayLoop.begin_enemy_turn(rs)["mode"]) == "noncombat", "3: outside a fight there is no enemy turn")

	# --- 4. Instant end_turn (headless / no 3D stage) keeps working
	_spawn(["fluffy_rabbit"])
	GameplayLoop.execute_action(rs, CommandParser.parse_command("pry", 99, ";"))
	var e_hp4 := int(rs.combat_enemies[0]["hp"])
	var blk := int(rs.player_block)
	var lines := "\n".join(GameplayLoop.end_turn(rs))
	_check(int(rs.combat_enemies[0]["hp"]) == e_hp4, "4: pry must not auto-counter any more")
	_check(lines.find("attacks for") >= 0, "4: end_turn must still land the attack (%s)" % lines)
	_check(rs.hp == 100 - maxi(0, atk - blk), "4: pry block must still absorb damage (hp %d)" % rs.hp)
	_check(not rs.player_parry_active, "4: end_turn must clear the stance")

	# --- 5. Parry fatigue
	_spawn(["fluffy_rabbit", "fluffy_rabbit"])
	var full := int(rs.get_effective_char_limit())
	var p5: Dictionary = GameplayLoop.begin_enemy_turn(rs)
	GameplayLoop.resolve_enemy_attack(rs, 0, ParryTiming.OUTCOME_PARRY)
	GameplayLoop.resolve_enemy_attack(rs, 1, ParryTiming.OUTCOME_PARRY)
	GameplayLoop.finish_enemy_turn(rs, p5)
	_check(rs.turn_chars_remaining == full - 2 * ParryTiming.PARRY_CHAR_COST, "5: two parries must cost twice (got %d of %d)" % [rs.turn_chars_remaining, full])
	rs.begin_player_turn()
	_check(rs.turn_chars_remaining == full, "5: the cost must last one turn only")
	rs.parry_char_debt = 999
	rs.begin_player_turn()
	_check(rs.turn_chars_remaining == ParryTiming.PARRY_MIN_CHARS, "5: parries must leave the minimum chars")

	if failures.is_empty():
		print("PARRY: ALL PASSED")
	else:
		for f in failures:
			print("FAIL: ", f)
		print("PARRY: %d FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
