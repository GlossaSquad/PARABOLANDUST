extends SceneTree

## Headless regression checks for the multi-enemy combat fixes:
##  1. tactical rules belong to the enemy that owns them (not the room's first enemy)
##  2. standalone `use bmb` damages an enemy in a real fight
##  3. each pipe stage hits its own target
##  4. Answer Room needs the clues BEFORE the phone answer is recorded
##  6. Null Auditor's banned char is shown before the first turn
##  7. minigame floor bosses show their own header; fallback fight shows the stat-boss
##  8. forbidden-key heal updates the real (scaled) boss HP
## Run: godot --headless --path . -s res://tests/test_combat_fixes.gd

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
	rs.last_combat_verb = ""
	rs.hp = 100
	rs.max_hp = 100
	return room

func _act(cmd: String) -> Dictionary:
	return GameplayLoop.execute_action(rs, CommandParser.parse_command(cmd, 99, ";"))

func _idx(code: String) -> int:
	for i in range(rs.combat_enemies.size()):
		if str(rs.combat_enemies[i]["code"]) == code:
			return i
	return -1

func _hp(code: String) -> int:
	return int(rs.combat_enemies[_idx(code)]["hp"])

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	rs = root.get_node("RunState")

	# --- 1a. Rabbit first: attacking the Jammer must NOT trigger the rabbit counter
	_spawn(["fluffy_rabbit", "flag_jammer"])
	var fj := _hp("fj1")
	var hp0: int = rs.hp
	_act("atk fj1")
	_check(_hp("fj1") < fj, "1a: atk fj1 should damage the jammer")
	_check(rs.hp == hp0, "1a: rabbit must not counter an attack aimed at the jammer")

	# --- 1b. Jammer second in list still blocks a repeated verb
	var res := _act("atk fj1")
	_check(not bool(res.get("ok", true)), "1b: jammer (not first) must block repeated 'atk'")

	# --- 1c. Single atk on the rabbit is countered
	rs.last_combat_verb = ""
	var fr := _hp("fr1")
	hp0 = rs.hp
	_act("atk fr1")
	_check(_hp("fr1") == fr and rs.hp == hp0 - 4, "1c: rabbit must counter unpiped atk on itself")

	# --- 1d. Dead rabbit no longer counters
	rs.combat_enemies[_idx("fr1")]["hp"] = 0
	rs.sync_legacy_enemy_fields()
	rs.last_combat_verb = ""
	fj = _hp("fj1")
	hp0 = rs.hp
	_act("atk fj1")
	_check(rs.hp == hp0 and _hp("fj1") < fj, "1d: dead rabbit must not counter")

	# --- 1e. Rabbit second in list still counters; stunned rabbit does not
	_spawn(["flag_jammer", "fluffy_rabbit"])
	fr = _hp("fr1")
	hp0 = rs.hp
	_act("atk fr1")
	_check(_hp("fr1") == fr and rs.hp == hp0 - 4, "1e: rabbit (not first) must counter atk on itself")
	rs.last_combat_verb = ""
	rs.combat_enemies[_idx("fr1")]["stun_turns"] = 1
	_act("atk fr1")
	_check(_hp("fr1") < fr, "1e: stunned rabbit must not counter")

	# --- 1f. Syntax Leech not first still shrinks the buffer at end of turn
	_spawn(["flag_jammer", "syntax_leech"])
	rs.char_limit_override = 0
	GameplayLoop.end_turn(rs)
	_check(int(rs.char_limit_override) == 18, "1f: leech (not first) must shrink char limit")

	# --- 1g. 'clear' resets the verb lock when the jammer isn't first
	_spawn(["fluffy_rabbit", "flag_jammer"])
	rs.last_combat_verb = "swp"
	_check(GameplayLoop.clear_verb_lock_on_clear(rs), "1g: clear must reset jammer lock")

	# --- 3a. Per-stage targets: brk fj1 | drn sl1
	_spawn(["flag_jammer", "syntax_leech", "fluffy_rabbit"])
	fj = _hp("fj1")
	var sl := _hp("sl1")
	_act("brk fj1 | drn sl1")
	_check(_hp("fj1") < fj, "3a: brk fj1 must damage fj1")
	_check(_hp("sl1") < sl, "3a: drn sl1 must damage sl1")
	_check(int(rs.combat_enemies[_idx("fj1")]["stun_turns"]) > 0, "3a: fj1 must be stunned")
	_check(int(rs.combat_enemies[_idx("sl1")]["stun_turns"]) == 0, "3a: sl1 must NOT be stunned")

	# --- 3b. Untargeted stage inherits the pipe's explicit target
	_spawn(["flag_jammer", "syntax_leech"])
	fj = _hp("fj1")
	sl = _hp("sl1")
	_act("brk | drn sl1")
	_check(_hp("fj1") == fj and _hp("sl1") < sl, "3b: 'brk | drn sl1' should hit only sl1")
	_check(int(rs.combat_enemies[_idx("sl1")]["stun_turns"]) > 0, "3b: sl1 must be stunned")

	# --- 3c. Focus multiplier still applies to the targeted stage
	_spawn(["syntax_leech", "flag_jammer"])
	var base_atk: int = rs.base_atk
	fj = _hp("fj1")
	_act("foc fj1 | atk fj1")
	_check(fj - _hp("fj1") == int(round(base_atk * 1.5)), "3c: foc|atk should deal 1.5x ATK to fj1 (got %d)" % (fj - _hp("fj1")))

	# --- 2. Standalone bomb damages the chosen enemy
	_spawn(["fluffy_rabbit", "flag_jammer"])
	fj = _hp("fj1")
	var b := GameplayLoop.apply_bomb_in_combat(rs, "fj1")
	_check(fj - _hp("fj1") == 30 and int(b.get("dmg_dealt", 0)) == 30, "2: bomb must deal 30 to fj1")
	rs.combat_enemies[_idx("fr1")]["hp"] = 10
	rs.combat_enemies[_idx("fj1")]["hp"] = 0
	rs.sync_legacy_enemy_fields()
	var room: RoomData = rs.get_current_room()
	GameplayLoop.apply_bomb_in_combat(rs, "")
	_check(_hp("fr1") == 0 and room.completed, "2: bomb killing the last enemy must clear the room")

	# --- 4. Answer Room: 1 clue is not enough, 2 clues unlock
	rs.reset_run(true)
	var ar := RoomData.new()
	ar.room_type = RoomData.RoomType.ANSWER_ROOM
	rs.story_clues.clear()
	rs.phone_answers.clear()
	rs.story_clues["clue_a"] = true
	var a1 := GameplayLoop._handle_answer_room(rs, ar, "1")
	_check(not bool(a1.get("transition", false)), "4: 1 clue must NOT unlock the final boss")
	var a1b := GameplayLoop._handle_answer_room(rs, ar, "1")
	_check(not bool(a1b.get("transition", false)), "4: retrying with 1 clue must still be refused")
	rs.story_clues["clue_b"] = true
	var a2 := GameplayLoop._handle_answer_room(rs, ar, "1")
	_check(bool(a2.get("transition", false)), "4: 2 clues must unlock the final boss")

	# --- 6. Banned char visible in the fight header before the first turn
	var nroom := _spawn(["null_auditor"])
	nroom.room_type = RoomData.RoomType.BOSS
	var hdr := "\n".join(GameplayLoop.describe_room(rs))
	_check(not str(rs.boss_banned_char).is_empty() and hdr.find("banned char: '%s'" % rs.boss_banned_char) >= 0, "6: banned char must be in the header (%s)" % hdr)

	# --- 8. Forbidden key heals the scaled boss entry, message uses its max HP
	var na: Dictionary = rs.combat_enemies[0]
	var na_max := int(na["max_hp"])
	na["hp"] = na_max - 20
	rs.sync_legacy_enemy_fields()
	var bc: String = rs.boss_banned_char
	var fk := _act("foc | atk" if bc == "|" else "foc %s" % bc)
	var fk_txt := "\n".join(fk.get("lines", []))
	_check(int(na["hp"]) == na_max - 10, "8: boss entry must heal +10 (hp %d, max %d)" % [int(na["hp"]), na_max])
	_check(fk_txt.find("(%d/%d)" % [na_max - 10, na_max]) >= 0, "8: heal message must use the real HP/max (%s)" % fk_txt)

	# --- 7. Minigame boss header / fallback header
	var dh := "\n".join(GameplayLoop.minigame_boss_header(rs, "door_boss"))
	_check(dh.find("Door Boss") >= 0 and dh.find("Rust Warden") < 0, "7: door chase header must name the Door Boss (%s)" % dh)
	var bh := "\n".join(GameplayLoop.minigame_boss_header(rs, "win95_bsod"))
	_check(bh.find("BSOD") >= 0 and bh.find("Null Auditor") < 0, "7: BSOD header must name Win95 BSOD (%s)" % bh)
	var wroom := _spawn(["rust_warden"])
	wroom.room_type = RoomData.RoomType.BOSS
	var fb := "\n".join(GameplayLoop.fallback_boss_lines(rs))
	_check(fb.find("Rust Warden") >= 0, "7: fallback after fleeing must show Rust Warden (%s)" % fb)
	wroom.completed = true
	_check(GameplayLoop.fallback_boss_lines(rs).is_empty(), "7: no fallback header once the boss room is cleared")

	# --- 9. Boss cannot be permastunned every consecutive turn
	var froom := _spawn(["rust_warden"])
	froom.room_type = RoomData.RoomType.FINAL_BOSS
	var b1 := _act("brk")
	_check(int(rs.combat_enemies[0].get("stun_turns", 0)) == 1, "9: first brk must stun boss")
	GameplayLoop.end_turn(rs)
	rs.begin_player_turn()
	var b2 := _act("brk")
	_check(int(rs.combat_enemies[0].get("stun_turns", 0)) == 0, "9: second consecutive brk must be resisted by boss")
	var hp_before_boss_hit := int(rs.hp)
	GameplayLoop.end_turn(rs)
	_check(int(rs.hp) < hp_before_boss_hit or int(rs.player_block) == 0, "9: boss must attack on recovery turn")

	# --- 10. Shop shows items on enter, talk, and empty buy with dynamic 1-N range
	rs.reset_run(true)
	rs.debug_spawn_shop()
	var sroom: RoomData = rs.get_current_room()
	if sroom.character_ids.is_empty():
		sroom.character_ids.append("meowbert")
	var s_desc := "\n".join(GameplayLoop.describe_room(rs))
	_check(s_desc.find("6)") >= 0 or rs.shop_stock.size() < 6, "10: shop enter must list all stock items (%s)" % s_desc)
	var s_talk := "\n".join(_act("talk").get("lines", []))
	_check(s_talk.find("1-%d" % rs.shop_stock.size()) >= 0 and s_talk.find("1)") >= 0, "10: shop talk must show dynamic 1-N and items (%s)" % s_talk)
	var s_buy := "\n".join(GameplayLoop._handle_shop_buy(rs, sroom, "").get("lines", []))
	_check(s_buy.find("1-%d" % rs.shop_stock.size()) >= 0 and s_buy.find("1)") >= 0, "10: empty buy must show dynamic 1-N and items (%s)" % s_buy)

	# --- 11. Terminal mouse disabled by default in Settings
	var settings_node := root.get_node_or_null("Settings")
	_check(settings_node != null and not bool(settings_node.get("terminal_mouse_enabled")), "11: terminal_mouse_enabled must default to false")

	# --- 12. tip command & non-repeatable limited help
	var tip_p := CommandParser.parse_command("tip", 30, ";")
	_check(bool(tip_p.get("ok", false)) and str(tip_p.get("type", "")) == "free", "12: tip must parse as free command")
	rs.reset_run(true)
	var t1: String = rs.next_tip_line()
	var t2: String = rs.next_tip_line()
	_check(not t1.is_empty() and t1 != t2, "12: tip must rotate through non-empty tips")
	var pool: Array[Dictionary] = [
		{"cmd": "foc | atk", "desc": "chained"},
		{"cmd": "brk", "desc": "stun"},
		{"cmd": "pry", "desc": "counter"},
		{"cmd": "drn", "desc": "drain"},
	]
	var h1: Dictionary = rs.consume_next_help_hint(pool)
	var h2: Dictionary = rs.consume_next_help_hint(pool)
	var h3: Dictionary = rs.consume_next_help_hint(pool)
	var h4: Dictionary = rs.consume_next_help_hint(pool)
	_check(str(h1.get("status", "")) == "ok" and str(h2.get("status", "")) == "ok" and str(h3.get("status", "")) == "ok", "12: first 3 help calls must succeed")
	_check(str(h1.get("cmd", "")) != str(h2.get("cmd", "")) and str(h2.get("cmd", "")) != str(h3.get("cmd", "")), "12: help must not repeat commands")
	_check(str(h4.get("status", "")) == "limit", "12: 4th help call must hit run limit")

	# --- 13. Repeating commands punished (DMG decay, recoil, 100% memory fault/3x tax) & more room commands
	rs.reset_run(true)
	_check(rs.run_unique_commands.size() >= 10, "13: run must generate at least 10 unique commands (got %d)" % rs.run_unique_commands.size())
	var spawn_r: RoomData = rs.get_current_room()
	if spawn_r != null and spawn_r.prop_placements.size() >= 2:
		var p0: String = str(spawn_r.prop_placements[0].get("prop_id", ""))
		var p1: String = str(spawn_r.prop_placements[1].get("prop_id", ""))
		var uc0: Dictionary = rs.get_prop_unique_command(spawn_r, p0)
		if not uc0.is_empty():
			rs.register_discovered_command(str(uc0.get("cmd", "")))
		var uc1: Dictionary = rs.get_prop_unique_command(spawn_r, p1)
		_check(not uc0.is_empty() and not uc1.is_empty() and str(uc0.get("cmd", "")) != str(uc1.get("cmd", "")), "13: SPAWN must yield 2 distinct commands on first 2 props")
	_spawn(["syntax_leech"])
	var r1 := _act("atk")
	var d1 := int(r1.get("dmg_dealt", 0))
	var r2 := _act("atk")
	var d2 := int(r2.get("dmg_dealt", 0))
	_check(d2 < d1 and rs.command_memory.has("atk"), "13: repeating atk must reduce DMG (%d < %d) and flag memory" % [d2, d1])
	var hp_pre_recoil := int(rs.hp)
	_act("atk")
	_check(int(rs.hp) == hp_pre_recoil - 3, "13: 3rd consecutive atk must deal 3 HP recoil")
	rs.begin_player_turn()
	_check(rs.turn_locked_verbs.has("atk") or rs.turn_double_cost_verbs.has("atk"), "13: flagged verb must always be locked or taxed next turn")
	var base_def_cost: int = rs.get_command_char_cost([{"verb": "def", "tokens": []}], 3)
	var arc_cost: int = rs.get_command_char_cost([{"verb": "arc", "tokens": []}], 3)
	var nova_cost: int = rs.get_command_char_cost([{"verb": "nova", "tokens": []}], 4)
	_check(arc_cost == 6 and nova_cost == 8 and arc_cost > base_def_cost, "13: discovered commands must cost extra chars (def=%d, arc=%d, nova=%d)" % [base_def_cost, arc_cost, nova_cost])

	if failures.is_empty():
		print("COMBAT_FIXES: ALL PASSED")
	else:
		for f in failures:
			print("FAIL: ", f)
		print("COMBAT_FIXES: %d FAILED" % failures.size())
	quit(0 if failures.is_empty() else 1)
