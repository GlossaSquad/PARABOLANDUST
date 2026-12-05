extends SceneTree

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")
const RoomData = preload("res://scripts/data/RoomData.gd")
const PropPlacementGenerator = preload("res://scripts/systems/PropPlacementGenerator.gd")
const Tablet3DScript = preload("res://scripts/ui/Tablet3D.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")
const GameplayLoop = preload("res://scripts/systems/GameplayLoop.gd")
const WorldFilesystem = preload("res://scripts/systems/WorldFilesystem.gd")
const MiniCodeInterpreter = preload("res://scripts/systems/MiniCodeInterpreter.gd")
const FnfRhythmBattleScript = preload("res://scripts/ui/FnfRhythmBattle.gd")
const FlatHub3DScript = preload("res://scripts/rooms/FlatHub3D.gd")

## Headless Consistency Check Suite (CHK-CODE-01..15) for Parabolan Dust.
## Run with: godot --headless --path D:\PARABOLANDUST\parabolan-dust -s res://tests/test_consistency.gd

var failures: Array[String] = []
var _flat_host: Control = null
var _flat: Control = null
var _done: bool = false

func _init() -> void:

	# CHK-CODE-01: Non-space character counter & over-limit block
	var c1 := CommandParser.count_non_space("attack r | heal")
	if c1 != 12:
		failures.append("CHK-CODE-01 failed: expected 12 non-space chars, got %d" % c1)

	var over := CommandParser.parse_command("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", 30, ";")
	if over["ok"] or over["type"] != "over_limit" or over["excess"] != 1:
		failures.append("CHK-CODE-01 failed: 31-char string must be blocked as over_limit with excess=1")

	# CHK-CODE-02: Free commands (s, st, inv) & ";" end-turn exempt
	var free_s := CommandParser.parse_command("s", 30, ";")
	if not free_s["ok"] or free_s["type"] != "free":
		failures.append("CHK-CODE-02 failed: 's' must parse as free command")

	var end_t := CommandParser.parse_command(";", 30, ";")
	if not end_t["ok"] or end_t["type"] != "end_turn":
		failures.append("CHK-CODE-02 failed: ';' must parse as end_turn")

	# CHK-CODE-03: Pipe parsing
	var piped := CommandParser.parse_command("attack r | defend", 30, ";")
	if not piped["ok"] or piped["segments"].size() != 2:
		failures.append("CHK-CODE-03 failed: valid 2-stage pipe must parse 2 segments")

	# CHK-CODE-04: Multi-pipe non-space count
	var c4 := CommandParser.count_non_space("s | inv")
	if c4 != 5:
		failures.append("CHK-CODE-04 failed: expected 5 non-space chars, got %d" % c4)

	# CHK-CODE-05: Deterministic non-overlapping room prop placement
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var props := PropPlacementGenerator.generate_for_room(RoomData.RoomType.SHOP, rng, 5)
	if props.size() != 5:
		failures.append("CHK-CODE-05 failed: expected 5 prop placements, got %d" % props.size())
	for i in range(props.size()):
		if absf(float(props[i]["x"])) < 0.95:
			failures.append("CHK-CODE-05 failed: prop %s entered center clear zone" % props[i]["prop_id"])
		for j in range(i + 1, props.size()):
			var dx := float(props[i]["x"]) - float(props[j]["x"])
			var dz := float(props[i]["z"]) - float(props[j]["z"])
			if sqrt(dx * dx + dz * dz) < 1.04:
				failures.append("CHK-CODE-05 failed: props %d and %d overlap" % [i, j])

	# CHK-CODE-06: @testroom parses as free command
	var tr := CommandParser.parse_command("@testroom", 30, ";")
	if not tr["ok"] or tr["type"] != "free" or tr["verb"] != "@testroom":
		failures.append("CHK-CODE-06 failed: '@testroom' must parse as free command")

	# CHK-CODE-07: Tablet zoom clamp
	var tab := Tablet3DScript.new()
	tab.adjust_zoom(5.0)
	if tab._zoom_offset > Tablet3DScript.ZOOM_MAX + 0.001:
		failures.append("CHK-CODE-07 failed: tablet zoom exceeded ZOOM_MAX")
	tab.free()

	# CHK-CODE-08: Connectivity graph generates themed liminal 3D room with zones & nature
	var g_rng := RandomNumberGenerator.new()
	g_rng.seed = 777
	var spec := RoomConnectivityGraph.generate_connected_room(g_rng, "shop")
	if spec["theme_id"] != "overgrown_shop" or spec["placements"].size() < 8:
		failures.append("CHK-CODE-08 failed: invalid connected room spec")
	var has_tabletop := false
	var has_nature := false
	for p in spec["placements"]:
		if p.get("zone") == "tabletop" and float(p.get("y", 0.0)) > 0.4:
			has_tabletop = true
		if p.get("zone") == "nature_intrusion" and bool(p.get("allow_wall_clip", false)):
			has_nature = true
	if not has_tabletop or not has_nature:
		failures.append("CHK-CODE-08 failed: missing tabletop socket or wall-clipping nature zone")

	# CHK-CODE-09: GameplayLoop mode sigils, pipe combat, and room progression
	var fight_room := RoomData.new()
	fight_room.room_type = RoomData.RoomType.ACTION_FIGHT
	if GameplayLoop.get_room_mode(fight_room) != "$":
		failures.append("CHK-CODE-09 failed: ACTION_FIGHT mode must be '$'")
	var dialog_room := RoomData.new()
	dialog_room.room_type = RoomData.RoomType.ACTION_DIALOG
	if GameplayLoop.get_room_mode(dialog_room) != "#":
		failures.append("CHK-CODE-09 failed: ACTION_DIALOG mode must be '#'")
	var rs_node := get_root().get_node_or_null("RunState")
	if rs_node != null:
		var four_pipe := CommandParser.parse_command("$atk | $atk | $atk | $atk", 30, ";")
		var over_pipe_res := GameplayLoop.execute_action(rs_node, four_pipe)
		if over_pipe_res.get("ok", true):
			failures.append("CHK-CODE-09 failed: >3 pipe stages must be rejected")
		rs_node.enter_room(1)
		var start_hp: int = rs_node.enemy_hp
		var atk_cmd := CommandParser.parse_command("$foc | $atk", 30, ";")
		var atk_res := GameplayLoop.execute_action(rs_node, atk_cmd)
		if not atk_res.get("ok", false) or rs_node.enemy_hp >= start_hp:
			failures.append("CHK-CODE-09 failed: $foc | $atk must damage enemy in Action 1")

	# CHK-CODE-10: Debug spawn & stat commands parse as free commands
	var dbg_spawn := CommandParser.parse_command("debug --spawn enemy rust_warden", 30, ";")
	var dbg_stat := CommandParser.parse_command("debug --stat atk 99", 30, ";")
	if not dbg_spawn["ok"] or dbg_spawn["type"] != "free" or not dbg_stat["ok"] or dbg_stat["type"] != "free":
		failures.append("CHK-CODE-10 failed: debug --spawn and --stat must parse as free commands")

	# CHK-CODE-11: Free-time zones, *look/*inspect, and persistent cross-floor NPC state
	if GameplayLoop.is_free_time_zone(fight_room):
		failures.append("CHK-CODE-11 failed: active ACTION_FIGHT must not be a free-time zone")
	if not GameplayLoop.is_free_time_zone(dialog_room):
		failures.append("CHK-CODE-11 failed: ACTION_DIALOG must be a free-time zone")
	if rs_node != null:
		rs_node.reset_run(true)
		rs_node.enter_room(0) # SPAWN
		var coins_before: int = rs_node.money
		var look_res := GameplayLoop.execute_action(rs_node, CommandParser.parse_command("*look", 30, ";"))
		var insp1 := GameplayLoop.execute_action(rs_node, CommandParser.parse_command("*inspect note", 30, ";"))
		var insp2 := GameplayLoop.execute_action(rs_node, CommandParser.parse_command("*inspect note", 30, ";"))
		if not look_res.get("ok", false) or not insp1.get("ok", false) or not insp2.get("ok", false):
			failures.append("CHK-CODE-11 failed: *look and *inspect note must succeed in SPAWN")
		if rs_node.money != coins_before + 2:
			failures.append("CHK-CODE-11 failed: first room *inspect must grant +2 coins once (got delta %d)" % (rs_node.money - coins_before))

		rs_node.enter_room(2) # ACTION_DIALOG (Arp on Floor 1)
		var talk_res := GameplayLoop.execute_action(rs_node, CommandParser.parse_command("#talk", 30, ";"))
		var reply_res := GameplayLoop.execute_action(rs_node, CommandParser.parse_command("#reply 1", 30, ";"))
		if not talk_res.get("ok", false) or not reply_res.get("ok", false):
			failures.append("CHK-CODE-11 failed: #talk and #reply 1 must succeed in ACTION_DIALOG")
		rs_node.generate_floor(2)
		var arp_state: Dictionary = rs_node.get_npc_state("arp")
		if int(arp_state.get("attitude", 0)) != 1 or int(arp_state.get("scene_count", 0)) != 1:
			failures.append("CHK-CODE-11 failed: NPC state must persist across floors (got %s)" % str(arp_state))

	# CHK-CODE-12: World-as-a-Filesystem (ls, cat, worm ±1..3 guardrails & 1/room limit)
	var ls_cmd := CommandParser.parse_command("ls /room", 30, ";")
	var worm_cmd := CommandParser.parse_command("worm /room/enemy.stat atk -3", 30, ";")
	if not ls_cmd["ok"] or ls_cmd["type"] != "free" or not worm_cmd["ok"] or worm_cmd["type"] != "free":
		failures.append("CHK-CODE-12 failed: ls and worm must parse as free commands")
	if rs_node != null:
		rs_node.reset_run(true)
		rs_node.enter_room(1) # ACTION_FIGHT
		var ls_root := WorldFilesystem.list_dir(rs_node, "/")
		var cat_enemy := WorldFilesystem.read_file(rs_node, "/room/enemy.stat")
		if not ls_root.get("ok", false) or not cat_enemy.get("ok", false):
			failures.append("CHK-CODE-12 failed: ls / and cat /room/enemy.stat must succeed in combat room")
		# Without worm item -> blocked
		var no_item := WorldFilesystem.apply_worm(rs_node, ["/room/enemy.stat", "atk", "-2"])
		if no_item.get("ok", true):
			failures.append("CHK-CODE-12 failed: worm must require 'worm' item in inventory")
		rs_node.add_item("worm")
		# Over-step delta -> blocked
		var bad_step := WorldFilesystem.apply_worm(rs_node, ["/room/enemy.stat", "hp", "-50"])
		if bad_step.get("ok", true):
			failures.append("CHK-CODE-12 failed: worm must reject delta outside ±1..3")
		# Read-only file -> blocked
		var ro_file := WorldFilesystem.apply_worm(rs_node, ["/room/info.txt", "floor", "1"])
		if ro_file.get("ok", true):
			failures.append("CHK-CODE-12 failed: worm must reject read-only file /room/info.txt")
		# Valid shift -> succeeds and consumes 1/room limit
		var before_atk: int = rs_node.enemy_atk_override
		var ok_worm := WorldFilesystem.apply_worm(rs_node, ["/room/enemy.stat", "atk", "-3"])
		if not ok_worm.get("ok", false) or rs_node.enemy_atk_override != maxi(1, before_atk - 3):
			failures.append("CHK-CODE-12 failed: worm /room/enemy.stat atk -3 must reduce enemy ATK by 3")
		# Second edit in same room -> blocked
		var second_edit := WorldFilesystem.apply_worm(rs_node, ["/inv/stats.cfg", "atk", "2"])
		if second_edit.get("ok", true):
			failures.append("CHK-CODE-12 failed: worm must enforce 1 edit per room")

	# CHK-CODE-13: Tablet back per-run notes/discovery, help/sudo, and Python/C++ interpreter
	for fc in ["help", "note test", "sudo kill", "py print(1)", "cpp cout<<1;"]:
		var p := CommandParser.parse_command(fc, 30, ";")
		if not p["ok"] or p["type"] != "free":
			failures.append("CHK-CODE-13 failed: '%s' must parse as free command" % fc)
	if rs_node != null:
		rs_node.reset_run(true)
		var first_disc: bool = rs_node.register_discovered_command("$atk")
		var second_disc: bool = rs_node.register_discovered_command("$atk")
		rs_node.add_tablet_back_note("remember wire c1-a2")
		if not first_disc or second_disc or rs_node.get_command_color("$atk", true) != "#ff66cc":
			failures.append("CHK-CODE-13 failed: new command discovery & unique #ff66cc color failed")
		rs_node.reset_run(true)
		if not rs_node.discovered_commands.is_empty() or rs_node.tablet_back_notes != [""]:
			failures.append("CHK-CODE-13 failed: tablet back notes/commands must clear on new run")
		# sudo bypasses worm item & step limits
		rs_node.enter_room(1)
		rs_node.add_item("sudo")
		var sudo_worm := WorldFilesystem.apply_worm(rs_node, ["/room/enemy.stat", "hp", "-50"])
		if not sudo_worm.get("ok", false) or rs_node.enemy_hp != 0:
			failures.append("CHK-CODE-13 failed: sudo item must allow unbounded worm edit")

	var interp := MiniCodeInterpreter.new()
	var py_res := interp.run_python("x = 0; for i in range(1, 6): x += i; print(x)")
	if not py_res.get("ok", false) or str(py_res["lines"][0]).find("15") < 0:
		failures.append("CHK-CODE-13 failed: Python interpreter expected 15, got %s" % str(py_res))
	var cpp_res := interp.run_cpp("int s = 0; for (int i = 1; i <= 4; i++) { s = s + i; } cout << s << endl;")
	if not cpp_res.get("ok", false) or str(cpp_res["lines"][0]).find("10") < 0:
		failures.append("CHK-CODE-13 failed: C++ interpreter expected 10, got %s" % str(cpp_res))
	var loop_guard := interp.run_python("while True: x = 1")
	if loop_guard.get("ok", true):
		failures.append("CHK-CODE-13 failed: infinite loop guard must stop execution cleanly")

	# CHK-CODE-14: Verge-of-death audio & FNF rhythm battle chart/command
	var fnf_cmd := CommandParser.parse_command("@fnf", 30, ";")
	if not fnf_cmd["ok"] or fnf_cmd["type"] != "free":
		failures.append("CHK-CODE-14 failed: @fnf must parse as free command")
	var chart := FnfRhythmBattleScript.generate_chart(142.0, 24, 7)
	if chart.size() < 20:
		failures.append("CHK-CODE-14 failed: FNF chart too small (%d)" % chart.size())
	for note in chart:
		var l: int = int(note.get("lane", -1))
		if l < 0 or l > 3 or float(note.get("time", 0.0)) < 2.0:
			failures.append("CHK-CODE-14 failed: invalid FNF note %s" % str(note))
			break
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/audio/sfx/onvergeofdeath.ogg")):
		failures.append("CHK-CODE-14 failed: onvergeofdeath.ogg missing from assets/audio/sfx/")

func _initialize() -> void:
	_flat_host = Control.new()
	_flat_host.size = Vector2(1024, 768)
	root.add_child(_flat_host)
	_flat = FlatHub3DScript.new()
	_flat_host.add_child(_flat)
	_flat.enter_flat()

func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	# CHK-CODE-15: FlatHub3D full-rect sizing, 3D world/camera, and walking movement
	if _flat.size.x <= 100.0 or _flat.size.y <= 100.0:
		failures.append("CHK-CODE-15 failed: FlatHub3D size stayed collapsed (%s)" % str(_flat.size))
	if _flat._vp_cont == null or _flat._vp_cont.size.x <= 100.0 or _flat._vp_cont.size.y <= 100.0:
		failures.append("CHK-CODE-15 failed: FlatHub3D SubViewportContainer size stayed collapsed (%s)" % str(_flat._vp_cont.size if _flat._vp_cont else Vector2.ZERO))
	if _flat._vp == null or _flat._vp.world_3d == null or _flat._cam == null or not _flat._cam.current:
		failures.append("CHK-CODE-15 failed: FlatHub3D World3D or active Camera3D not initialized")
	var start_z: float = _flat._player.position.z if _flat._player else 0.0
	var moved_ok: bool = _flat.step_movement(Vector2(0.0, 1.0), 0.5)
	var end_z: float = _flat._player.position.z if _flat._player else 0.0
	if not moved_ok or (start_z - end_z) < 0.5:
		failures.append("CHK-CODE-15 failed: FlatHub3D walking did not move forward in -Z (start_z=%.3f end_z=%.3f)" % [start_z, end_z])
	_flat.exit_flat()
	_flat_host.free()

	# CHK-CODE-16: Whole-run pre-generation (F1=6, F2=7, F3=Answer+FinalBoss), events, and Answer Room gate
	var rs: Node = root.get_node_or_null("RunState")
	if rs == null:
		failures.append("CHK-CODE-16 failed: RunState autoload not found")
	else:
		rs.story_clues.clear()
		rs.phone_answers.clear()
		rs.pregenerate_whole_run(4242)
		var f1: Array = rs.all_floors.get(1, [])
		var f2: Array = rs.all_floors.get(2, [])
		var f3: Array = rs.all_floors.get(3, [])
		if f1.size() != 6 or f2.size() != 7 or f3.size() != 2:
			failures.append("CHK-CODE-16 failed: expected floor sizes 6/7/2, got %d/%d/%d" % [f1.size(), f2.size(), f3.size()])
		else:
			if f1[0].room_type != RoomData.RoomType.SPAWN or f1[1].room_type != RoomData.RoomType.ACTION_FIGHT or f1[4].room_type != RoomData.RoomType.SHOP or f1[5].room_type != RoomData.RoomType.BOSS:
				failures.append("CHK-CODE-16 failed: F1 layout mismatch")
			if f2[0].room_type != RoomData.RoomType.SPAWN or f2[1].room_type != RoomData.RoomType.ACTION_FIGHT or f2[5].room_type != RoomData.RoomType.SHOP or f2[6].room_type != RoomData.RoomType.BOSS:
				failures.append("CHK-CODE-16 failed: F2 layout mismatch")
			if f1[0].room_spec.is_empty() or f2[6].room_spec.is_empty():
				failures.append("CHK-CODE-16 failed: room_spec not pre-generated up front")
		# Test Answer Room gate (blocked with 0 clues -> unlocked with 2 clues)
		rs.generate_floor(3)
		var ans_blocked := GameplayLoop.execute_action(rs, {"segments": [{"verb": "#answer", "tokens": ["truth"]}]})
		if bool(ans_blocked.get("ok", false)):
			failures.append("CHK-CODE-16 failed: Answer Room should block Final Boss when clues < 2")
		rs.record_story_clue("meetup_arp")
		rs.record_story_clue("mystery_f2_r2")
		var ans_ok := GameplayLoop.execute_action(rs, {"segments": [{"verb": "#answer", "tokens": ["truth"]}]})
		if not bool(ans_ok.get("ok", false)) or not bool(ans_ok.get("transition", false)):
			failures.append("CHK-CODE-16 failed: Answer Room should unlock Final Boss with 2 clues")

	if failures.is_empty():
		print("ALL CONSISTENCY CHECKS PASSED (CHK-CODE-01..16)")
		quit(0)
	else:
		for f in failures:
			push_error(f)
		quit(1)
	return true
