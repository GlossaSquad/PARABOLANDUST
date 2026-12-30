extends SceneTree

## Headless checks for BSOD Boss Overhaul (PR #16 Parry + Win95/98/XP Chaos):
##  1. WinSfxSynth generates valid non-empty 16-bit 22050Hz AudioStreamWAV for every sound ID
##  2. ParryTiming.impact_time() scales down cleanly across win95_bsod -> bsod_98 -> bsod_xp
##  3. Win95BsodDesktop enters BARRAGE, drives EnemyTurnScale schema, advances COUNTER_WAIT -> COUNTER_SWING
##     on perfect parries (+10 parry bonus), escalates OS tier 0 -> 1 -> 2, and never softlocks on misses
##  4. Mini Klondike Solitaire deals a valid 10-card 2-suit board, auto-moves legal cards, and triggers
##     bouncing card waterfall -> BARRAGE when both foundations reach rank 5
## Run: godot --headless --path . -s res://tests/test_bsod_boss.gd

const ParryTiming = preload("res://scripts/systems/ParryTiming.gd")
const WinSfxSynth = preload("res://scripts/audio/WinSfxSynth.gd")
const Win95BsodDesktopScript = preload("res://scripts/ui/Win95BsodDesktop.gd")
const Tablet3DScript = preload("res://scripts/ui/Tablet3D.gd")

var failures: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# --- 1. Procedural Retro Windows SFX Synth
	var ids := WinSfxSynth.get_all_ids()
	_check(ids.size() >= 9, "1: expected at least 9 WinSfxSynth IDs, got %d" % ids.size())
	for sid in ids:
		var wav := WinSfxSynth.get_stream(sid)
		_check(wav != null and wav is AudioStreamWAV, "1: %s must return AudioStreamWAV" % sid)
		if wav != null:
			_check(wav.format == AudioStreamWAV.FORMAT_16_BITS, "1: %s must be 16-bit" % sid)
			_check(wav.mix_rate == WinSfxSynth.SAMPLE_RATE, "1: %s mix_rate must be %d" % [sid, WinSfxSynth.SAMPLE_RATE])
			_check(wav.data.size() > 100, "1: %s must have non-empty PCM data (%d bytes)" % [sid, wav.data.size()])

	# --- 2. ParryTiming BSOD escalation speeds
	var t95 := ParryTiming.impact_time("win95_bsod", 0.5)
	var t98 := ParryTiming.impact_time("bsod_98", 0.5)
	var txp := ParryTiming.impact_time("bsod_xp", 0.5)
	_check(t95 > t98 and t98 > txp, "2: impact_time must decrease win95_bsod (%.3f) > bsod_98 (%.3f) > bsod_xp (%.3f)" % [t95, t98, txp])
	_check(txp - ParryTiming.CUE_LEAD > 0.2, "2: bsod_xp cue must leave readable wind-up")

	# --- 3. Win95BsodDesktop state machine, EnemyTurnScale schema, OS escalation & no-softlock
	var rs := root.get_node_or_null("RunState")
	if rs != null:
		rs.reset_run(true)
		rs.hp = 100
		rs.max_hp = 100

	var bsod: Control = Win95BsodDesktopScript.new()
	bsod.size = Vector2(560.0, 280.0)
	root.add_child(bsod)
	bsod.start_boss()
	_check(bsod.is_boss_active(), "3: boss must be active after start_boss()")
	_check(bsod.get_os_tier() == 0, "3: boss must start on Win95 (tier 0)")
	_check(bsod.get_turn_scale_override().is_empty(), "3: turn scale override must be empty during calm solving")

	# App 1 clear (Minesweeper on Win95 -> 2-hit barrage) with perfect parries + counter smash
	bsod.start_barrage("minesweeper", 0.5)
	_check(bsod.get_phase() == Win95BsodDesktopScript.BossPhase.BARRAGE, "3: must enter BARRAGE on app clear")
	var ts: Dictionary = bsod.get_turn_scale_override()
	for req_key in ["live", "items", "done", "window", "all_parried", "smash", "swing"]:
		_check(ts.has(req_key), "3: turn scale override missing key '%s'" % req_key)
	_check(bool(ts.get("live", false)) == true and (ts.get("items", []) as Array).size() == 2, "3: Win95 barrage must schedule 2 hits")

	# Parry both hits perfectly
	var imp95 := ParryTiming.impact_time("win95_bsod", 0.5)
	bsod.step_boss(imp95) # hit 1 impact
	bsod.press_parry_key()
	bsod.step_boss(ParryTiming.gap(false) + 0.02) # finish recover -> hit 2 starts
	bsod.step_boss(imp95) # hit 2 impact
	bsod.press_parry_key()
	_check(bsod.get_phase() == Win95BsodDesktopScript.BossPhase.COUNTER_WAIT, "3: perfect barrage must enter COUNTER_WAIT")
	var ts_cw: Dictionary = bsod.get_turn_scale_override()
	_check(float(ts_cw.get("smash", -1.0)) > 0.0, "3: COUNTER_WAIT must expose positive smash countdown")

	# Press F for two-handed tablet smash
	bsod.press_parry_key()
	_check(bsod.get_phase() == Win95BsodDesktopScript.BossPhase.COUNTER_SWING, "3: F in COUNTER_WAIT must enter COUNTER_SWING")
	_check(bool(bsod.get_turn_scale_override().get("swing", false)) == true, "3: COUNTER_SWING must set swing=true")
	bsod.step_boss(ParryTiming.SWING_TOTAL + 0.05)
	_check(bsod.get_phase() == Win95BsodDesktopScript.BossPhase.SOLVING, "3: COUNTER_SWING must return to SOLVING")
	_check(bsod.get_os_tier() == 1, "3: clearing 1st app must escalate to Win98 (tier 1), got %d" % bsod.get_os_tier())
	_check(bsod.get_parry_bonus() == 10, "3: 1 perfect smash must grant +10 parry bonus, got %d" % bsod.get_parry_bonus())

	# App 2 clear (Paint on Win98 -> 3-hit barrage) with ALL MISSES -> must NOT softlock and must escalate to WinXP
	var hp_before := int(rs.hp) if rs != null else 100
	bsod.start_barrage("paint", 0.5)
	var ts98: Dictionary = bsod.get_turn_scale_override()
	_check((ts98.get("items", []) as Array).size() == 3, "3: Win98 barrage must schedule 3 hits")
	for _step in range(120):
		if bsod.get_phase() == Win95BsodDesktopScript.BossPhase.SOLVING:
			break
		bsod.step_boss(0.1)
	_check(bsod.get_phase() == Win95BsodDesktopScript.BossPhase.SOLVING, "3: missed barrage must finish without softlock")
	_check(bsod.get_os_tier() == 2, "3: clearing 2nd app must escalate to WinXP (tier 2), got %d" % bsod.get_os_tier())
	if rs != null:
		_check(int(rs.hp) < hp_before, "3: missed barrage hits must deal HP damage")

	# --- 4. Mini Klondike Solitaire + Bouncing Card Waterfall
	var st: Dictionary = bsod.solitaire_get_state()
	var total_cards := (st["stock"] as Array).size() + (st["waste"] as Array).size()
	var seen: Dictionary = {}
	for c in st["stock"]:
		seen["%d_%d" % [int(c["suit"]), int(c["rank"])]] = true
	for col in st["tableau"]:
		total_cards += (col as Array).size()
		for c in col:
			seen["%d_%d" % [int(c["suit"]), int(c["rank"])]] = true
	_check(total_cards == 10 and seen.size() == 10, "4: Mini Klondike must deal 10 unique cards (2 suits x 1..5), got %d/%d" % [total_cards, seen.size()])

	# Flip stock -> moves card to waste
	var stock_n := (st["stock"] as Array).size()
	bsod.solitaire_click_stock()
	_check((bsod.solitaire_get_state()["waste"] as Array).size() == 1 and (bsod.solitaire_get_state()["stock"] as Array).size() == stock_n - 1, "4: clicking stock must deal 1 card to waste")

	# Place final 5S onto foundation [5, 4] -> triggers bouncing card waterfall -> BARRAGE
	bsod._sol_foundations.assign([5, 4])
	bsod._sol_waste.assign([{"suit": 1, "rank": 5, "up": true}])
	var moved: bool = bsod._sol_try_auto_move("waste")
	_check(moved, "4: legal 5S from waste must auto-move to foundation")
	_check(bool(bsod.solitaire_get_state()["waterfall"]) == true, "4: completing both foundations must trigger bouncing card waterfall")
	for _wstep in range(30):
		bsod.step_boss(0.1)
		if bsod.get_phase() == Win95BsodDesktopScript.BossPhase.BARRAGE:
			break
	_check(bsod.get_phase() == Win95BsodDesktopScript.BossPhase.BARRAGE, "4: waterfall must transition into final WinXP BARRAGE")
	_check((bsod.get_turn_scale_override().get("items", []) as Array).size() == 4, "4: WinXP barrage must schedule 4 hits")

	# --- 5. Tablet3D finger movement + BSOD boss finger hijack
	var tab: Node3D = Tablet3DScript.new()
	tab.point_finger_at_screen(Vector2(140.0, 70.0), true)
	var fs1: Dictionary = tab.get_finger_state()
	_check(bool(fs1["on"]) == true and float(fs1["press"]) > 0.0, "5: point_finger_at_screen must activate finger and tap press")
	var t_left: Vector2 = fs1["target"]
	tab.point_finger_at_screen(Vector2(420.0, 210.0), false)
	var t_right: Vector2 = (tab.get_finger_state() as Dictionary)["target"]
	_check(t_right.x > t_left.x and t_right.y < t_left.y, "5: finger target must track screen X/Y across tablet (left=%s right=%s)" % [str(t_left), str(t_right)])
	tab.nudge_finger_to_screen(Vector2(280.0, 140.0), 0.45, true)
	var fs_h: Dictionary = tab.get_finger_state()
	_check(float(fs_h["hijack_t"]) > 0.0, "5: nudge_finger_to_screen must engage boss finger hijack")
	tab._tick_typing(0.2)
	tab.release_finger_hijack()
	_check(float((tab.get_finger_state() as Dictionary)["hijack_t"]) == 0.0, "5: release_finger_hijack must clear hijack timer")
	tab.free()

	# --- 6. Lethal damage in BSOD ends boss (won=false) and death transitions through black screen -> Main Menu
	var death_bsod: Control = Win95BsodDesktopScript.new()
	death_bsod.size = Vector2(560.0, 280.0)
	root.add_child(death_bsod)
	var lost_signal := [false]
	death_bsod.boss_finished.connect(func(w: bool) -> void:
		if not w:
			lost_signal[0] = true
	)
	death_bsod.start_boss()
	if rs != null:
		rs.hp = 3
	death_bsod.start_barrage("minesweeper", 0.5)
	for _dstep in range(30):
		if not death_bsod.is_boss_active():
			break
		death_bsod.step_boss(0.1)
	_check(rs == null or int(rs.hp) == 0, "6: lethal BSOD barrage hit must drop HP to 0")
	_check(lost_signal[0] and not death_bsod.is_boss_active(), "6: lethal BSOD hit must emit boss_finished(false)")
	death_bsod.queue_free()

	var term_script := load("res://scripts/ui/TerminalUI.gd") as GDScript
	_check(term_script != null, "6: TerminalUI.gd must compile cleanly")
	if term_script != null:
		var term_ui: Control = term_script.new()
		var dummy_log := RichTextLabel.new()
		dummy_log.name = "LogOutput"
		dummy_log.unique_name_in_owner = true
		term_ui.add_child(dummy_log)
		root.add_child(term_ui)
		term_ui._trigger_player_death()
		_check(term_ui.is_death_active(), "6: _trigger_player_death must activate black-screen death state")
		term_ui._exit_death_screen()
		_check(not term_ui.is_death_active(), "6: _exit_death_screen must clear death state")
		_check(int(term_ui._startup_phase) == int(term_script.StartupPhase.STARTUP_MENU), "6: death must land directly on Main Menu (STARTUP_MENU)")
		term_ui.queue_free()

	# --- 7. Paint.exe flower pattern recognition scorer
	var empty_pt: Array[int] = []
	empty_pt.resize(Win95BsodDesktopScript.PT_W * Win95BsodDesktopScript.PT_H)
	empty_pt.fill(0)
	var r_empty: Dictionary = Win95BsodDesktopScript.evaluate_flower_drawing(empty_pt)
	_check(not bool(r_empty["passed"]) and int(r_empty["score"]) < 60, "7: blank canvas must fail flower rating")

	var flood_pt: Array[int] = empty_pt.duplicate()
	flood_pt.fill(3)
	var r_flood: Dictionary = Win95BsodDesktopScript.evaluate_flower_drawing(flood_pt)
	_check(not bool(r_flood["passed"]), "7: solid painted wall must fail flower rating")

	var flower_pt: Array[int] = empty_pt.duplicate()
	var pw := Win95BsodDesktopScript.PT_W
	# Green stem down from (12, 8) to (12, 14) + two leaves
	for sy in range(8, 15):
		flower_pt[sy * pw + 12] = 1
	flower_pt[11 * pw + 10] = 1
	flower_pt[11 * pw + 11] = 1
	flower_pt[12 * pw + 13] = 1
	flower_pt[12 * pw + 14] = 1
	# Yellow center at (12, 5)
	flower_pt[5 * pw + 12] = 2
	flower_pt[5 * pw + 11] = 2
	flower_pt[6 * pw + 12] = 2
	# Red petals surrounding center in all directions
	for p in [Vector2i(12, 3), Vector2i(11, 3), Vector2i(13, 3), Vector2i(10, 4), Vector2i(14, 4), Vector2i(9, 5), Vector2i(15, 5), Vector2i(10, 6), Vector2i(14, 6), Vector2i(11, 7), Vector2i(13, 7)]:
		flower_pt[p.y * pw + p.x] = 3
	var r_flw: Dictionary = Win95BsodDesktopScript.evaluate_flower_drawing(flower_pt)
	_check(bool(r_flw["passed"]) and int(r_flw["score"]) >= 80, "7: proper flower drawing must pass cleanly (got %d: %s)" % [int(r_flw["score"]), str(r_flw["feedback"])])

	bsod.queue_free()

	if failures.is_empty():
		print("BSOD_BOSS: ALL PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
		quit(1)
		return
	quit(0)
