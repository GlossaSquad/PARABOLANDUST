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
const TabletBackCanvasScript = preload("res://scripts/ui/TabletBackCanvas.gd")
const MeowbertTutorialOverlayScript = preload("res://scripts/ui/MeowbertTutorialOverlay.gd")
const RoomStage3DScript = preload("res://scripts/rooms/RoomStage3D.gd")
const RoomBillboard2DScript = preload("res://scripts/rooms/RoomBillboard2D.gd")
const VhsPauseOverlayScript = preload("res://scripts/ui/VhsPauseOverlay.gd")

## Headless Consistency Check Suite (CHK-CODE-01..26) for Parabolan Dust.
## Run with: godot --headless --path D:\PARABOLANDUST\parabolan-dust -s res://tests/test_consistency.gd

var failures: Array[String] = []
var _flat_host: Control = null
var _flat: Control = null
var _step: int = 0
var _bsod_main: Node = null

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
	if OS.has_environment("CI"):
		return
	_flat_host = Control.new()
	_flat_host.size = Vector2(1024, 768)
	root.add_child(_flat_host)
	_flat = FlatHub3DScript.new()
	_flat_host.add_child(_flat)
	_flat.enter_flat()

func _bsod_click_vp_px(tab3d: Node, tab_cont: Control, tab_vp: SubViewport, term_vp: SubViewport, px: Vector2, btn: int = MOUSE_BUTTON_LEFT) -> void:
	var cam: Camera3D = tab3d.tablet_cam
	var sm: MeshInstance3D = tab3d.screen_mesh
	var qm := sm.mesh as QuadMesh
	var u := px.x / float(term_vp.size.x)
	var v := px.y / float(term_vp.size.y)
	var local_pt := Vector3((u - 0.5) * qm.size.x, (0.5 - v) * qm.size.y, 0.0)
	var world_pt := sm.global_transform * local_pt
	var tab_vp_pt := cam.unproject_position(world_pt)
	var crect := tab_cont.get_global_rect()
	var root_pt := crect.position + Vector2(tab_vp_pt.x / float(tab_vp.size.x) * crect.size.x, tab_vp_pt.y / float(tab_vp.size.y) * crect.size.y)
	var win_pt: Vector2 = root.get_stretch_transform() * root_pt
	var mb := InputEventMouseButton.new()
	mb.button_index = btn
	mb.pressed = true
	mb.position = win_pt
	mb.global_position = win_pt
	root.push_input(mb)

func _process(_delta: float) -> bool:
	_step += 1
	if _step == 1:
		_run_step_1()
		return false
	if _step == 3:
		if _bsod_main == null:
			return false
		var term: Node = _bsod_main.find_child("TerminalUI", true, false)
		if term == null:
			return false
		term._startup_phase = 0
		term._show_intro_logo(false)
		term._show_press_any_label(false)
		term._set_tablet_fullscreen(false, true)
		var rs2: Node = root.get_node_or_null("RunState")
		if rs2 != null:
			rs2.reset_run(true)
		var rs_bsod: Node = root.get_node_or_null("RunState")
		if rs_bsod != null:
			rs_bsod.add_item("sudo")
		term._execute_free_command("boss", ["bsod"])
		return false
	if _step == 5:
		var rs3: Node = root.get_node_or_null("RunState")
		var term: Node = _bsod_main.find_child("TerminalUI", true, false) if _bsod_main != null else null
		if _bsod_main != null:
			var tab3d: Node = _bsod_main.find_child("Tablet3D", true, false)
			var bsod: Control = term._bsod_desktop_app if term != null else null
			var tab_cont := _bsod_main.find_child("Tablet3DContainer", true, false) as Control
			var tab_vp := _bsod_main.find_child("Tablet3DViewport", true, false) as SubViewport
			var term_vp := _bsod_main.find_child("TerminalViewport", true, false) as SubViewport

			if bsod == null or not bsod.is_boss_active() or not bsod.visible:
				failures.append("CHK-CODE-21 failed: Win95BsodDesktop did not activate on 'boss bsod'")
			else:
				# 1. Click Paint desktop icon via 3D tablet screen raycast
				var paint_rect: Rect2 = bsod._btn_rects["paint"]
				_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, paint_rect.get_center())
				if bsod._current_app != "paint":
					failures.append("CHK-CODE-21 failed: clicking Paint icon via root->Tablet3D did not switch to paint (got %s)" % bsod._current_app)

				# 2. Clear all corrupt Paint blocks
				var wr: Rect2 = bsod._get_window_rect()
				var p_cell := minf(44.0, (wr.size.y - 96.0) / float(bsod.PT_H))
				var p_gx: float = wr.position.x + (wr.size.x - p_cell * float(bsod.PT_W)) * 0.5
				var p_gy := wr.position.y + 52.0
				for py_i in range(int(bsod.PT_H)):
					for px_i in range(int(bsod.PT_W)):
						if bsod._pt_corrupt[py_i * int(bsod.PT_W) + px_i]:
							var pt_c := Vector2(p_gx + (float(px_i) + 0.5) * p_cell, p_gy + (float(py_i) + 0.5) * p_cell)
							_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, pt_c)
				if not bool(bsod._done_apps["paint"]):
					failures.append("CHK-CODE-21 failed: Paint app was not cleared after clicking all corrupt blocks")

				# 3. Switch to Solitaire icon
				var sol_rect: Rect2 = bsod._btn_rects["solitaire"]
				_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, sol_rect.get_center())
				if bsod._current_app != "solitaire":
					failures.append("CHK-CODE-21 failed: clicking Solitaire icon did not switch to solitaire")

				# 4. Wheel event and re-clicking cleared card must NOT deduct HP
				var sol_lay: Dictionary = bsod._get_solitaire_layout(wr)
				var card_w: float = float(sol_lay["card_w"])
				var card_h: float = float(sol_lay["card_h"])
				var gap: float = float(sol_lay["gap"])
				var sx: float = float(sol_lay["sx"])
				var sy: float = float(sol_lay["sy"])
				var hp_before: int = int(rs3.hp) if rs3 != null else 0
				_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, Vector2(sx + card_w * 0.5, sy + card_h * 0.5), MOUSE_BUTTON_WHEEL_UP)
				if rs3 != null and int(rs3.hp) != hp_before:
					failures.append("CHK-CODE-21 failed: mouse wheel event damaged player HP in Solitaire")

				var idx_card1: int = bsod._sol_cards.find(1)
				var card1_center := Vector2(sx + float(idx_card1) * (card_w + gap) + card_w * 0.5, sy + card_h * 0.5)
				_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, card1_center)
				_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, card1_center) # repeat click on already-cleared A
				if rs3 != null and int(rs3.hp) != hp_before:
					failures.append("CHK-CODE-21 failed: re-clicking cleared Solitaire card A damaged player HP")
				for target_val in range(2, 7):
					var ci: int = bsod._sol_cards.find(target_val)
					var cc := Vector2(sx + float(ci) * (card_w + gap) + card_w * 0.5, sy + card_h * 0.5)
					_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, cc)
				if not bool(bsod._done_apps["solitaire"]):
					failures.append("CHK-CODE-21 failed: Solitaire app was not cleared after clicking A..6")

				# 5. Switch to Minesweeper and clear all safe cells -> wins BSOD boss
				var ms_rect: Rect2 = bsod._btn_rects["minesweeper"]
				_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, ms_rect.get_center())
				if bsod._current_app != "minesweeper":
					failures.append("CHK-CODE-21 failed: clicking Minesweeper icon did not switch to minesweeper")
				var m_cell := minf(40.0, (wr.size.y - 96.0) / float(bsod.MS_H))
				var m_gx: float = wr.position.x + (wr.size.x - m_cell * float(bsod.MS_W)) * 0.5
				var m_gy := wr.position.y + 46.0
				for my_i in range(int(bsod.MS_H)):
					for mx_i in range(int(bsod.MS_W)):
						var m_idx: int = my_i * int(bsod.MS_W) + mx_i
						if not bsod._ms_mines[m_idx] and not bsod._ms_open[m_idx]:
							var mc := Vector2(m_gx + (float(mx_i) + 0.5) * m_cell, m_gy + (float(my_i) + 0.5) * m_cell)
							_bsod_click_vp_px(tab3d, tab_cont, tab_vp, term_vp, mc)
				if not bool(bsod._done_apps["minesweeper"]) or bsod.is_boss_active():
					failures.append("CHK-CODE-21 failed: clearing all 3 apps must defeat and close Win95BsodDesktop")

		# CHK-CODE-22: Boss sprite art (door_boss, win95_bsod, pencil_boss, rhythm_phantom) & RoomStage3D spawning
		var stage3d: Node = _bsod_main.find_child("RoomStage3D", true, false) if _bsod_main != null else null
		for bid in ["door_boss", "win95_bsod", "pencil_boss", "rhythm_phantom"]:
			for bfile in ["idle_0.png", "idle_1.png", "idle_2.png", "attack_0.png", "attack_1.png", "hurt.png"]:
				var bp := "res://assets/pngs/%s/%s" % [bid, bfile]
				if not FileAccess.file_exists(ProjectSettings.globalize_path(bp)):
					failures.append("CHK-CODE-22 failed: missing boss sprite %s" % bp)
			var b_img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pngs/%s/idle_0.png" % bid))
			if b_img == null or b_img.get_height() != 144:
				failures.append("CHK-CODE-22 failed: %s/idle_0.png must load at height 144" % bid)
			if _bsod_main != null and (stage3d == null or not bool(stage3d.spawn_enemy(bid, true))):
				failures.append("CHK-CODE-22 failed: RoomStage3D.spawn_enemy('%s', true) returned false" % bid)
		if stage3d != null and stage3d.has_method("clear_enemy"):
			stage3d.clear_enemy()

		# CHK-CODE-23: Machine-bound tutorial completion (same computer skips, different computer runs tutorial)
		if rs3 == null:
			failures.append("CHK-CODE-23 failed: RunState autoload not found")
		else:
			var fp1: String = rs3.get_machine_fingerprint()
			var fp2: String = rs3.get_machine_fingerprint()
			if fp1.length() != 64 or fp1 != fp2:
				failures.append("CHK-CODE-23 failed: machine fingerprint invalid or unstable (%s)" % fp1)
			var prev_done: bool = bool(rs3.tutorial_completed)
			var prev_mid: String = str(rs3.tutorial_machine_id)
			rs3.mark_tutorial_completed(fp1, false)
			if not bool(rs3.is_tutorial_completed_on_this_machine(fp1)):
				failures.append("CHK-CODE-23 failed: same-computer fingerprint must count as completed tutorial")
			if bool(rs3.is_tutorial_completed_on_this_machine("different_pc_fingerprint")):
				failures.append("CHK-CODE-23 failed: different-computer fingerprint must require running tutorial")
			rs3.tutorial_completed = false
			if bool(rs3.is_tutorial_completed_on_this_machine(fp1)):
				failures.append("CHK-CODE-23 failed: incomplete tutorial flag must not pass")
			rs3.tutorial_completed = prev_done
			rs3.tutorial_machine_id = prev_mid

		# CHK-CODE-24: Story canon beats (Ed silence merge, Emma final boss trigger, silent unknown cmds, numbered inspect)
		var em_cmd := CommandParser.parse_command("@edmerge", 30, ";")
		if not em_cmd["ok"] or em_cmd["type"] != "free" or em_cmd["verb"] != "@edmerge":
			failures.append("CHK-CODE-24 failed: '@edmerge' must parse as free command")
		if rs3 != null:
			rs3.reset_run(true)
			var bad_world := GameplayLoop.execute_action(rs3, CommandParser.parse_command("nonexistentxyz", 30, ";"))
			if not bool(bad_world.get("silent", false)) or not bad_world.get("lines", ["x"]).is_empty():
				failures.append("CHK-CODE-24 failed: unknown world action must fail silently with empty lines")
			var cur_insp: RoomData = rs3.get_current_room()
			if cur_insp != null:
				var insp_n := GameplayLoop._handle_inspect(rs3, cur_insp, "n")
				if not bool(insp_n.get("ok", false)):
					failures.append("CHK-CODE-24 failed: 'inspect n' shortcut must resolve note")
			rs3.ed_reunited = false
			rs3.ed_merge_ruined = false
			rs3.emma_rejections = 0
			rs3.emma_calls_declined = 0
			if rs3.should_trigger_emma_final_boss():
				failures.append("CHK-CODE-24 failed: Emma final boss must not trigger with 0 rejections/calls/reunion")
			rs3.emma_rejections = 1
			rs3.emma_calls_declined = 1
			if not rs3.should_trigger_emma_final_boss():
				failures.append("CHK-CODE-24 failed: Emma final boss must trigger with 1 rejection + 1 declined call")
			rs3.emma_rejections = 0
			rs3.emma_calls_declined = 0
			rs3.ed_reunited = true
			if not rs3.should_trigger_emma_final_boss():
				failures.append("CHK-CODE-24 failed: Emma final boss must trigger when ed_reunited is true")
			# Organic launch_ed_merge trigger when both meetup_arp and meetup_gio clues exist
			rs3.ed_reunited = false
			rs3.ed_merge_ruined = false
			rs3.story_clues["meetup_arp"] = true
			rs3.story_clues["meetup_gio"] = true
			var r_prev: RoomData = rs3.get_current_room()
			if r_prev != null and not r_prev.open_exits.is_empty():
				r_prev.completed = true
				var next_i: int = r_prev.open_exits[0]
				var r_next: RoomData = rs3.floor_rooms[next_i]
				r_next.room_type = RoomData.RoomType.ACTION_DIALOG
				r_next.completed = false
				r_next.character_ids = ["arp"]
				var ent_ed := GameplayLoop._handle_enter_next(rs3, r_prev)
				if not bool(ent_ed.get("launch_ed_merge", false)) or r_next.character_ids != ["arp", "gio"]:
					failures.append("CHK-CODE-24 failed: entering Arp/Gio dialog with both clues must trigger launch_ed_merge")
			# Organic launch_emma_boss trigger when entering FINAL_BOSS with condition met
			rs3.generate_floor(3)
			rs3.ed_reunited = true
			var ans_r: RoomData = rs3.get_current_room()
			if ans_r != null:
				ans_r.completed = true
				ans_r.event_resolved = true
				var ent_emma := GameplayLoop._handle_enter_next(rs3, ans_r)
				if not bool(ent_emma.get("launch_emma_boss", false)):
					failures.append("CHK-CODE-24 failed: entering FINAL_BOSS with Emma condition met must trigger launch_emma_boss")

		# CHK-CODE-25: Combat inspect +3 char tactical edge (1/room), Arp/Gio breadcrumb, and 'st -m' memory summary
		if rs3 != null:
			rs3.reset_run(true)
			rs3.debug_spawn_enemy("fluffy_rabbit")
			var fight_r: RoomData = rs3.get_current_room()
			if fight_r != null:
				fight_r.completed = false
				var chars_before: int = int(rs3.turn_chars_remaining)
				var insp1 := GameplayLoop._handle_inspect(rs3, fight_r, "n")
				if not bool(insp1.get("ok", false)) or int(rs3.turn_chars_remaining) != chars_before + 3:
					failures.append("CHK-CODE-25 failed: first combat inspect must grant +3 turn_chars_remaining")
				var insp2 := GameplayLoop._handle_inspect(rs3, fight_r, "n")
				if not bool(insp2.get("ok", false)) or int(rs3.turn_chars_remaining) != chars_before + 3:
					failures.append("CHK-CODE-25 failed: second combat inspect in same room must not stack +3 chars")
			rs3.reset_run(true)
			rs3.ed_reunited = false
			rs3.story_clues["meetup_arp"] = true
			rs3.debug_spawn_dialog("gio")
			var gio_r: RoomData = rs3.get_current_room()
			if gio_r != null:
				var gio_rep := GameplayLoop._handle_dialog_reply(rs3, gio_r, "1")
				var joined_gio := "\n".join(gio_rep.get("lines", []))
				if joined_gio.find("stay quiet") < 0:
					failures.append("CHK-CODE-25 failed: Gio story reply with meetup_arp clue must include silence breadcrumb")
			if term != null:
				var before_lines: int = term._lines.size()
				term._execute_free_command("st", ["-m"])
				if term._lines.size() <= before_lines or "\n".join(term._lines.slice(before_lines)).find("MEMORY") < 0:
					failures.append("CHK-CODE-25 failed: 'st -m' must output cross-loop MEMORY summary")

		# CHK-CODE-26: Simple, distinct inspectable prop names & unique descriptions + non-duplicate room props
		var seen_cat_names: Dictionary = {}
		for k in GameplayLoop.PROP_INSPECT_CATALOG.keys():
			var dname: String = str(GameplayLoop.PROP_INSPECT_CATALOG[k]["name"])
			if dname.is_empty() or dname.find("_") >= 0 or seen_cat_names.has(dname):
				failures.append("CHK-CODE-26 failed: prop display name '%s' for '%s' is invalid or duplicated" % [dname, str(k)])
			seen_cat_names[dname] = true
		var uniq_rng := RandomNumberGenerator.new()
		uniq_rng.seed = 4242
		var uniq_props := PropPlacementGenerator.generate_for_room(RoomData.RoomType.SPAWN, uniq_rng, 5)
		var room_seen: Dictionary = {}
		for up in uniq_props:
			var upid := str(up["prop_id"])
			if room_seen.has(upid):
				failures.append("CHK-CODE-26 failed: duplicate prop_id '%s' generated in same room" % upid)
			room_seen[upid] = true
		if rs3 != null:
			rs3.reset_run(true)
			var insp_r: RoomData = rs3.get_current_room()
			if insp_r != null:
				insp_r.prop_placements = [{"prop_id": "classic_laptop", "x": -1.5, "z": 1.2, "rot_y": 0.0, "scale": 1.0}, {"prop_id": "WetFloorSign_01", "x": 1.5, "z": 1.2, "rot_y": 0.0, "scale": 1.0}]
				var entries26 := GameplayLoop.get_room_inspect_entries(insp_r)
				var names26: Array[String] = []
				for e26 in entries26:
					names26.append(str(e26["name"]))
				if not names26.has("laptop") or not names26.has("sign"):
					failures.append("CHK-CODE-26 failed: expected simple names 'laptop' and 'sign', got %s" % str(names26))
				var r_lap := GameplayLoop._handle_inspect(rs3, insp_r, "laptop")
				var r_sgn := GameplayLoop._handle_inspect(rs3, insp_r, "sign")
				if not bool(r_lap.get("ok", false)) or not bool(r_sgn.get("ok", false)) or str(r_lap["lines"][0]) == str(r_sgn["lines"][0]):
					failures.append("CHK-CODE-26 failed: inspecting 'laptop' and 'sign' must succeed with distinct descriptions")

		# CHK-CODE-27: Death motivational screen API & per-PC / per-install fresh DB isolation
		if term != null:
			if not term.has_method("is_death_active"):
				failures.append("CHK-CODE-27 failed: TerminalUI missing is_death_active()")
			if term.DEATH_MOTIVATIONAL_SETS.size() < 3:
				failures.append("CHK-CODE-27 failed: TerminalUI.DEATH_MOTIVATIONAL_SETS must have >= 3 sets")
		if rs3 != null:
			var cur_fp27: String = rs3.get_machine_fingerprint()
			var prev_iid_checked: bool = bool(rs3._install_id_checked)
			var prev_iid_val: String = str(rs3._cached_install_id)
			rs3._install_id_checked = true
			rs3._cached_install_id = "install-pc-a"
			if not rs3._is_save_owned_by_this_install({"save_machine_id": cur_fp27, "install_id": "install-pc-a"}, cur_fp27):
				failures.append("CHK-CODE-27 failed: matching machine + install_id save must be accepted")
			if rs3._is_save_owned_by_this_install({"save_machine_id": cur_fp27, "install_id": "install-pc-b"}, cur_fp27):
				failures.append("CHK-CODE-27 failed: mismatched install_id save must be rejected for fresh DB")
			if rs3._is_save_owned_by_this_install({"save_machine_id": "other-pc-fp", "install_id": "install-pc-a"}, cur_fp27):
				failures.append("CHK-CODE-27 failed: mismatched machine fingerprint save must be rejected")
			rs3._install_id_checked = prev_iid_checked
			rs3._cached_install_id = prev_iid_val

		# CHK-CODE-28: Enemy gimmick fixes (Flag Jammer alias block, Static Hound <=50% 3-stage armor) & Settings 00220011 sudo gate
		if rs3 != null:
			# Flag Jammer blocks alias 'attack' right after 'atk'
			rs3.reset_run(true)
			rs3.debug_spawn_enemy("flag_jammer")
			GameplayLoop.execute_action(rs3, CommandParser.parse_command("$atk", 30, ";"))
			var fj_alias := GameplayLoop.execute_action(rs3, CommandParser.parse_command("$attack", 30, ";"))
			if bool(fj_alias.get("ok", true)):
				failures.append("CHK-CODE-28 failed: Flag Jammer must block alias 'attack' after 'atk'")
			# Static Hound <=50% HP requires 3-stage pipe
			rs3.reset_run(true)
			rs3.debug_spawn_enemy("static_hound")
			rs3.enemy_hp = 20
			if not rs3.combat_enemies.is_empty():
				rs3.combat_enemies[0]["hp"] = 20
			var sh_2stage := GameplayLoop.execute_action(rs3, CommandParser.parse_command("$foc | atk", 30, ";"))
			if rs3.enemy_hp < 20:
				failures.append("CHK-CODE-28 failed: Static Hound <=50%% HP must block 2-stage pipe (%s)" % str(sh_2stage))
			var sh_3stage := GameplayLoop.execute_action(rs3, CommandParser.parse_command("$foc | def | atk", 30, ";"))
			if rs3.enemy_hp >= 20:
				failures.append("CHK-CODE-28 failed: Static Hound <=50%% HP must take DMG from 3-stage pipe (%s)" % str(sh_3stage))
		if term != null and rs3 != null:
			var st_node := root.get_node_or_null("Settings")
			var prev_dev_sudo := bool(st_node.dev_sudo_unlocked) if st_node != null else false
			if st_node != null:
				st_node.dev_sudo_unlocked = false
			rs3.inventory_codes.erase("sudo")
			var before_deny: int = term._lines.size()
			term._execute_free_command("@testroom", [])
			var deny_out := "\n".join(term._lines.slice(before_deny))
			if deny_out.find("Permission denied") < 0:
				failures.append("CHK-CODE-28 failed: @testroom must be denied without sudo rights")
			# Simulate typing secret combo 00220011 in BIOS Settings
			term._set_bios_open(true)
			for ch in "00220011":
				var ev := InputEventKey.new()
				ev.pressed = true
				ev.keycode = KEY_0 + int(ch)
				term._handle_bios_input(ev)
			term._set_bios_open(false)
			if st_node == null or not bool(st_node.is_dev_sudo_unlocked()) or not bool(rs3.has_sudo()):
				failures.append("CHK-CODE-28 failed: typing 00220011 in BIOS Settings must grant sudo rights")
			if st_node != null:
				st_node.dev_sudo_unlocked = prev_dev_sudo

		# CHK-CODE-29: Death -> DVD -> Startup Menu visual/state guards & RunState install ownership
		if term != null and rs3 != null:
			# Verify RunState install_id ownership check
			var prev_iid_checked: bool = rs3._install_id_checked
			var prev_iid_val: String = rs3._cached_install_id
			rs3._install_id_checked = true
			rs3._cached_install_id = "test-install-uuid-1"
			var mid_now: String = rs3.get_machine_fingerprint()
			if not rs3._is_save_owned_by_this_install({"save_machine_id": mid_now, "install_id": "test-install-uuid-1"}, mid_now):
				failures.append("CHK-CODE-29 failed: matching install_id must own save")
			if rs3._is_save_owned_by_this_install({"save_machine_id": mid_now, "install_id": "other-install-uuid-2"}, mid_now):
				failures.append("CHK-CODE-29 failed: mismatched install_id must not own save")
			rs3._install_id_checked = prev_iid_checked
			rs3._cached_install_id = prev_iid_val

			# Verify death -> DVD screensaver -> startup menu transition & text suppression while lowering
			var prev_tut_flag: bool = rs3.tutorial_completed
			var prev_tut_mid: String = rs3.tutorial_machine_id
			rs3.mark_tutorial_completed("", false)
			term._set_bios_open(true)
			term._trigger_player_death()
			if not term._death_screen_active or term._bios_open:
				failures.append("CHK-CODE-29 failed: _trigger_player_death must activate death screen and close BIOS")
			term._exit_death_screen()
			if term._death_screen_active or term._startup_phase != term.StartupPhase.DVD_SCREENSAVER:
				failures.append("CHK-CODE-29 failed: _exit_death_screen must transition to DVD_SCREENSAVER")
			if term.log_output != null and not term.log_output.text.is_empty():
				failures.append("CHK-CODE-29 failed: DVD_SCREENSAVER after death must not show menu text")
			# Simulate _enter_startup_menu while still fullscreen -> must blank text & lock input until lowered
			term._is_tablet_fullscreen = true
			term._enter_startup_menu()
			if term._startup_menu_input_ready or (term.log_output != null and not term.log_output.text.is_empty()):
				failures.append("CHK-CODE-29 failed: _enter_startup_menu from fullscreen must defer text and input")
			# When already docked -> menu text & input are immediately ready
			term._is_tablet_fullscreen = false
			term._enter_startup_menu()
			if not term._startup_menu_input_ready or (term.log_output != null and term.log_output.text.find("New Game") < 0):
				failures.append("CHK-CODE-29 failed: docked _enter_startup_menu must render menu and enable input")
			rs3.tutorial_completed = prev_tut_flag
			rs3.tutorial_machine_id = prev_tut_mid

			# CHK-CODE-30: Death resets run in save (start over at F1 R0) & Nyanbert tablet-back carvings + help
			rs3.current_floor = 2
			rs3.current_room_idx = 2
			rs3.money = 77
			rs3.hp = 5
			term._trigger_player_death()
			term._exit_death_screen()
			if rs3.current_floor != 1 or rs3.current_room_idx != 0 or rs3.money != 0 or rs3.hp != rs3.max_hp or rs3.last_loop_outcome != "defeat":
				failures.append("CHK-CODE-30 failed: death must reset run to Floor 1 Room 0 with full HP and 0 money")
			var tab3d_chk30 := _bsod_main.find_child("Tablet3D", true, false)
			if tab3d_chk30 != null:
				tab3d_chk30._refresh_tablet_back()
				if tab3d_chk30.carved_commands == null or tab3d_chk30.carved_commands.text.find("carved by Nyanbert") < 0 or tab3d_chk30.carved_commands.text.find("help") < 0:
					failures.append("CHK-CODE-30 failed: Tablet3D back must show Nyanbert carved basic commands + help")
			var before_help: int = term._lines.size()
			term._execute_free_command("help", [])
			var help_out := "\n".join(term._lines.slice(before_help))
			if help_out.find("Nyanbert") < 0:
				failures.append("CHK-CODE-30 failed: help output must reference Nyanbert's tablet-back carvings")
			var ex_parse := CommandParser.parse_command("examine oil", 30, ";")
			if not bool(ex_parse.get("ok", false)) or str(ex_parse.get("type", "")) != "free":
				failures.append("CHK-CODE-30 failed: 'examine' must parse as free command")
			rs3.add_item("oil")
			var before_ex: int = term._lines.size()
			term._execute_free_command("examine", ["oil"])
			var ex_out := "\n".join(term._lines.slice(before_ex))
			if ex_out.find("oil") < 0:
				failures.append("CHK-CODE-30 failed: examine oil must print item details")
			var use_oil: Dictionary = rs3.use_pickup("oil")
			if str(use_oil.get("msg", "")).find("unknown pickup") >= 0:
				failures.append("CHK-CODE-30 failed: use oil must not say 'unknown pickup'")

			# CHK-CODE-31: Dead enemy sprites exist for all enemies & dead bodies remain examinable
			for de_folder in ["door_boss", "flag_jammer", "fluffy_rabbit", "null_auditor", "pencil_boss", "rhythm_phantom", "rust_warden", "static_hound", "syntax_leech", "win95_bsod", "emma"]:
				var dp := "res://assets/pngs/%s/dead.png" % de_folder
				if not FileAccess.file_exists(ProjectSettings.globalize_path(dp)):
					failures.append("CHK-CODE-31 failed: missing dead sprite %s" % dp)
			rs3.reset_run(true)
			rs3.debug_spawn_enemy("fluffy_rabbit")
			var dr: RoomData = rs3.get_current_room()
			if dr != null:
				dr.completed = true
				var before_body: int = term._lines.size()
				term._execute_free_command("examine", ["body"])
				var body_out := "\n".join(term._lines.slice(before_body))
				if body_out.find("DEFEATED") < 0:
					failures.append("CHK-CODE-31 failed: examine body must inspect defeated enemy remains")
				var insp_body := GameplayLoop.execute_action(rs3, CommandParser.parse_command("*inspect body", 30, ";"))
				if not bool(insp_body.get("ok", false)) or "\n".join(insp_body.get("lines", [])).find("Defeated") < 0:
					failures.append("CHK-CODE-31 failed: *inspect body must inspect defeated enemy remains")
			# Command discovery never repeats an already-discovered command
			rs3.discovered_commands.clear()
			var c_first: Dictionary = rs3.get_next_undiscovered_command()
			var c_first_cmd := str(c_first.get("cmd", ""))
			if c_first_cmd.is_empty():
				failures.append("CHK-CODE-31 failed: expected an undiscovered command")
			else:
				rs3.register_discovered_command(c_first_cmd)
				var c_second: Dictionary = rs3.get_next_undiscovered_command()
				if str(c_second.get("cmd", "")) == c_first_cmd:
					failures.append("CHK-CODE-31 failed: get_next_undiscovered_command repeated already-discovered command '%s'" % c_first_cmd)

			# CHK-CODE-32: Shop list command, item sprites, and floating 3D shop display
			var gdb3: Node = root.get_node_or_null("GameDB")
			if gdb3 != null:
				for ic in gdb3.items_by_code.keys():
					var ip := "res://assets/pngs/items/%s.png" % str(ic).to_lower()
					if not FileAccess.file_exists(ProjectSettings.globalize_path(ip)):
						failures.append("CHK-CODE-32 failed: missing item sprite %s" % ip)
				for pc in gdb3.pickups_by_code.keys():
					var pp := "res://assets/pngs/items/%s.png" % str(pc).to_lower()
					if not FileAccess.file_exists(ProjectSettings.globalize_path(pp)):
						failures.append("CHK-CODE-32 failed: missing pickup sprite %s" % pp)
			rs3._generate_shop_stock(1)
			var shop_lines := GameplayLoop.format_shop_list(rs3)
			if shop_lines.size() < 4:
				failures.append("CHK-CODE-32 failed: format_shop_list must list shop items")
			var s3d_shop_chk := _bsod_main.find_child("RoomStage3D", true, false) if _bsod_main != null else null
			if s3d_shop_chk != null and s3d_shop_chk.has_method("spawn_shop_items"):
				s3d_shop_chk.spawn_shop_items(rs3.shop_stock)
				if s3d_shop_chk._shop_items_root == null or s3d_shop_chk._shop_items_root.get_child_count() != rs3.shop_stock.size():
					failures.append("CHK-CODE-32 failed: spawn_shop_items must spawn 3D floating items with prices")
				s3d_shop_chk.clear_shop_items()

			# CHK-CODE-33: New music tracks, flat volume, and expanded combat command pool
			var am3: Node = root.get_node_or_null("AudioManager")
			if am3 == null or not am3.TRACK_VOLUME_MULT.is_empty():
				failures.append("CHK-CODE-33 failed: AudioManager.TRACK_VOLUME_MULT must be empty for uniform OGG volume")
			for tr_key in ["boss_door", "boss_pencil", "boss_bsod_rare", "shop_nyanbert_alt", "explore_dercdes", "explore_uppeal", "explore_testautoeq", "explore_shoegaze", "ending_credits"]:
				var tr_path := str(am3.MUSIC_TRACKS.get(tr_key, "")) if am3 != null else ""
				if tr_path.is_empty() or not FileAccess.file_exists(ProjectSettings.globalize_path(tr_path)):
					failures.append("CHK-CODE-33 failed: missing music track %s -> %s" % [tr_key, tr_path])
			rs3.reset_run(true)
			rs3.debug_spawn_enemy("fluffy_rabbit")
			for extra_cmd in ["flare", "null", "rift", "volt", "spike", "mend", "arc", "bash", "lash", "burn", "ward", "leech", "rend", "nova"]:
				rs3.debug_spawn_enemy("fluffy_rabbit")
				rs3.register_discovered_command(extra_cmd)
				rs3.turn_action_used = false
				var cres := GameplayLoop.execute_action(rs3, CommandParser.parse_command("$" + extra_cmd, 30, ";"))
				if not bool(cres.get("ok", false)):
					failures.append("CHK-CODE-33 failed: new command $%s failed in combat" % extra_cmd)

		if _bsod_main != null:
			_bsod_main.free()
			_bsod_main = null

		if failures.is_empty():
			print("ALL CONSISTENCY CHECKS PASSED (CHK-CODE-01..33)")
			quit(0)
		else:
			for f in failures:
				push_error(f)
			quit(1)
		return true
	return false

func _run_step_1() -> void:
	if _flat != null:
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
		_flat_host.queue_free()
		_flat_host = null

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

		# CHK-CODE-17: Permanent tablet-back archive across runs (20% ghosting) & tutorial intro text
		rs.reset_run(true)
		rs.add_tablet_back_note("run1 wire c1-a2")
		rs.tablet_back_strokes.append([Vector2(10.0, 10.0), Vector2(40.0, 25.0)])
		rs.reset_run(false)
		if rs.tablet_back_notes != [""] or not rs.tablet_back_strokes.is_empty():
			failures.append("CHK-CODE-17 failed: current-run tablet-back buffers must reset after archiving")
		if rs.tablet_back_archived_notes != ["run1 wire c1-a2"] or rs.tablet_back_archived_strokes.size() != 1:
			failures.append("CHK-CODE-17 failed: Run 1 tablet-back writing must archive permanently on new run")
		rs.add_tablet_back_note("run2 rabbit pipe")
		rs.tablet_back_strokes.append([Vector2(50.0, 50.0), Vector2(80.0, 60.0)])
		rs.reset_run(false)
		if rs.tablet_back_archived_notes.size() != 2 or rs.tablet_back_archived_strokes.size() != 2:
			failures.append("CHK-CODE-17 failed: ALL prior-run tablet-back writings must accumulate across runs")
		if absf(TabletBackCanvasScript.ARCHIVED_STROKE_COLOR.a - 0.20) >= 0.01:
			failures.append("CHK-CODE-17 failed: archived stroke alpha must be 0.20")
		rs.reset_run(true)
		if not rs.tablet_back_archived_notes.is_empty() or not rs.tablet_back_archived_strokes.is_empty():
			failures.append("CHK-CODE-17 failed: reset_run(true) must clear archived tablet-back buffers")
		for line in MeowbertTutorialOverlayScript.INTRO_LINES:
			if str(line).find("[PLACEHOLDER]") >= 0:
				failures.append("CHK-CODE-17 failed: MeowbertTutorialOverlay.INTRO_LINES still contains [PLACEHOLDER]")
				break

	# CHK-CODE-18: 2D animated enemy/NPC sprites, Emma attitude stage mapping, and RoomBillboard2D API
	for eid in ["fluffy_rabbit", "static_hound", "syntax_leech", "flag_jammer", "rust_warden", "null_auditor"]:
		for fname in ["idle_0.png", "idle_1.png", "attack_0.png", "hurt.png"]:
			var ep := "res://assets/pngs/%s/%s" % [eid, fname]
			if not FileAccess.file_exists(ProjectSettings.globalize_path(ep)):
				failures.append("CHK-CODE-18 failed: missing enemy sprite %s" % ep)
	for cid in ["arp", "gio"]:
		for cfile in ["idle_0.png", "talk.png"]:
			var cp := "res://assets/pngs/%s/%s" % [cid, cfile]
			if not FileAccess.file_exists(ProjectSettings.globalize_path(cp)):
				failures.append("CHK-CODE-18 failed: missing character sprite %s" % cp)
	for efile in ["stage_0_calm.png", "stage_1_tense.png", "stage_2_angry.png", "stage_3_furious.png", "attack_0.png", "hurt.png"]:
		var emp := "res://assets/pngs/emma/%s" % efile
		if not FileAccess.file_exists(ProjectSettings.globalize_path(emp)):
			failures.append("CHK-CODE-18 failed: missing Emma sprite %s" % emp)
	if RoomStage3DScript.get_emma_stage_for_attitude(2) != 0 or RoomStage3DScript.get_emma_stage_for_attitude(1) != 0 or RoomStage3DScript.get_emma_stage_for_attitude(0) != 1 or RoomStage3DScript.get_emma_stage_for_attitude(-1) != 2 or RoomStage3DScript.get_emma_stage_for_attitude(-2) != 3:
		failures.append("CHK-CODE-18 failed: Emma attitude stage mapping mismatch")
	var bb_test := RoomBillboard2DScript.new()
	bb_test.setup("res://assets/pngs/fluffy_rabbit/idle_0.png", 1.5, 128, true, 0.45)
	bb_test.set_idle_frames(["res://assets/pngs/fluffy_rabbit/idle_0.png", "res://assets/pngs/fluffy_rabbit/idle_1.png"], 3.0, 128)
	bb_test.play_oneshot(["res://assets/pngs/fluffy_rabbit/attack_0.png"], 8.0, 128, 0.1)
	bb_test.set_jitter(0.5)
	bb_test.free()

	# CHK-CODE-19: Flag Jammer 'clear' verb-lock bypass & VHS Pause secret freeroam hook
	if rs != null:
		rs.reset_run(true)
		rs.debug_spawn_enemy("flag_jammer")
		var atk_cmd1 := CommandParser.parse_command("$atk", 30, ";")
		var fj_res1 := GameplayLoop.execute_action(rs, atk_cmd1)
		if not bool(fj_res1.get("ok", false)) or rs.last_combat_verb != "atk":
			failures.append("CHK-CODE-19 failed: first $atk against Flag Jammer must succeed and set last_combat_verb='atk'")
		var fj_res2 := GameplayLoop.execute_action(rs, CommandParser.parse_command("$atk", 30, ";"))
		if bool(fj_res2.get("ok", false)) or not bool(fj_res2.get("bad", false)):
			failures.append("CHK-CODE-19 failed: repeated $atk against Flag Jammer without clear must be blocked")
		if not GameplayLoop.clear_verb_lock_on_clear(rs) or rs.last_combat_verb != "":
			failures.append("CHK-CODE-19 failed: clear_verb_lock_on_clear must unlock last_combat_verb during Flag Jammer fight")
		var fj_res3 := GameplayLoop.execute_action(rs, CommandParser.parse_command("$atk", 30, ";"))
		if not bool(fj_res3.get("ok", false)):
			failures.append("CHK-CODE-19 failed: $atk must succeed after clear unlocks Flag Jammer verb lock")
	var vhs_test := VhsPauseOverlayScript.new()
	if not vhs_test.has_method("_trigger_secret_freeroam"):
		failures.append("CHK-CODE-19 failed: VhsPauseOverlay missing _trigger_secret_freeroam")
	vhs_test.free()
	if not FileAccess.file_exists(ProjectSettings.globalize_path("res://assets/audio/music/sorry.ogg")):
		failures.append("CHK-CODE-19 failed: sorry.ogg missing from assets/audio/music/")

	# CHK-CODE-20: Arp & Gio Nyanbert-style sprites (144px), voice SFX, duo music & terminal >w< face
	if RoomStage3DScript.get_npc_voice_sfx("gio") != "voice_duo_1" or RoomStage3DScript.get_npc_voice_sfx("arp") != "voice_duo_2" or RoomStage3DScript.get_npc_voice_sfx("nyanbert") != "voice_nyanbert":
		failures.append("CHK-CODE-20 failed: NPC voice SFX mapping mismatch for gio/arp/nyanbert")
	for ap in ["res://assets/audio/music/duo of loneliness.ogg", "res://assets/audio/music/duo of literacy.ogg", "res://assets/audio/sfx/duo1.ogg", "res://assets/audio/sfx/duo2.ogg"]:
		if not FileAccess.file_exists(ProjectSettings.globalize_path(ap)):
			failures.append("CHK-CODE-20 failed: missing audio file %s" % ap)
	for npc_id in ["arp", "gio"]:
		var img_idle := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pngs/%s/idle_0.png" % npc_id))
		var img_talk := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pngs/%s/talk.png" % npc_id))
		if img_idle == null or img_talk == null:
			failures.append("CHK-CODE-20 failed: unable to load %s idle_0.png or talk.png" % npc_id)
		elif img_idle.get_height() != 144 or img_talk.get_height() != 144 or img_idle.get_size() != img_talk.get_size():
			failures.append("CHK-CODE-20 failed: %s sprite dimensions must match at height 144 (got idle=%s talk=%s)" % [npc_id, str(img_idle.get_size()), str(img_talk.get_size())])
	if rs != null:
		rs.reset_run(true)
		var d_arp: Dictionary = rs.debug_spawn_dialog("arp")
		var r_arp: RoomData = rs.get_current_room()
		if not bool(d_arp.get("ok", false)) or r_arp == null or r_arp.character_ids != ["arp"]:
			failures.append("CHK-CODE-20 failed: debug_spawn_dialog('arp') must set character_ids=['arp']")
		var d_gio: Dictionary = rs.debug_spawn_dialog("gio")
		var r_gio: RoomData = rs.get_current_room()
		if not bool(d_gio.get("ok", false)) or r_gio == null or r_gio.character_ids != ["gio"]:
			failures.append("CHK-CODE-20 failed: debug_spawn_dialog('gio') must set character_ids=['gio']")
	var term_src := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://scripts/ui/TerminalUI.gd"))
	if term_src.find("_gwg_tex") < 0 or term_src.find("dialog_duo_loneliness") < 0 or term_src.find("dialog_duo_literacy") < 0:
		failures.append("CHK-CODE-20 failed: TerminalUI.gd missing >w< face or duo music wiring")

	# CHK-CODE-21 (part 1): 'boss bsod' and '@boss bsod' both parse as free commands, and instantiate Main
	var b1 := CommandParser.parse_command("boss bsod", 30, ";")
	var b2 := CommandParser.parse_command("@boss bsod", 30, ";")
	if not b1["ok"] or b1["type"] != "free" or b1["verb"] != "boss":
		failures.append("CHK-CODE-21 failed: 'boss bsod' must parse as free command")
	if not b2["ok"] or b2["type"] != "free" or b2["verb"] != "@boss":
		failures.append("CHK-CODE-21 failed: '@boss bsod' must parse as free command")
	if not OS.has_environment("CI"):
		var main_ps := load("res://scenes/Main.tscn") as PackedScene
		_bsod_main = main_ps.instantiate()
		root.add_child(_bsod_main)
