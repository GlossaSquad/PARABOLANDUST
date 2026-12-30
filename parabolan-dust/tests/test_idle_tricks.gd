extends SceneTree

## Headless checks for Tablet3D AFK Idle Tricks:
##  1. All 9 fine-dining dish PNGs + napkin.png + hologram_idle.gdshader exist and load
##  2. trigger_idle_trick("napkin") activates NAPKIN_DISH with napkin visible & valid dish index
##  3. trigger_idle_trick("holofood") activates HOLO_FOOD with NO napkin
##  4. trigger_idle_trick("arp") & ("gio") activate HOLO_NPC with time-wasting nag dialogue
##  5. stop_spin() cleanly clears active idle state
## Run: godot --headless --path . -s res://tests/test_idle_tricks.gd

const Tablet3DScript = preload("res://scripts/ui/Tablet3D.gd")

var failures: Array[String] = []

func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	# --- 1. Assets & hologram shader
	var sh := load("res://assets/shaders/hologram_idle.gdshader") as Shader
	_check(sh != null, "1: hologram_idle.gdshader must load cleanly")
	var nap_abs := ProjectSettings.globalize_path(Tablet3DScript.IDLE_DISH_DIR + "napkin.png")
	_check(FileAccess.file_exists(nap_abs), "1: napkin.png must exist at %s" % nap_abs)
	for i in range(Tablet3DScript.IDLE_DISH_COUNT):
		var dp := ProjectSettings.globalize_path(Tablet3DScript.IDLE_DISH_DIR + "dish_%d.png" % i)
		_check(FileAccess.file_exists(dp), "1: dish_%d.png must exist" % i)

	# --- 2..5. Idle trick state machine & hand texture loading (zero .ctex errors)
	var tab: Node3D = Tablet3DScript.new()
	for hp in [
		"res://assets/pngs/hands/hand_left.png",
		"res://assets/pngs/hands/hand_right.png",
		"res://assets/pngs/hands/hand_type_up.png",
		"res://assets/pngs/hands/hand_type_down.png",
		"res://assets/pngs/hands/hand_spin.png",
	]:
		_check(tab._load_hand_tex(hp, 160) != null, "1: _load_hand_tex must load %s cleanly" % hp)

	var r_nap: String = tab.trigger_idle_trick("napkin", true)
	var s_nap: Dictionary = tab.get_idle_trick_state()
	_check(r_nap == "napkin" and int(s_nap["trick"]) == Tablet3DScript.IdleTrick.NAPKIN_DISH, "2: napkin trigger must enter NAPKIN_DISH")
	_check(bool(s_nap["napkin_vis"]) == true, "2: napkin must start visible during napkin reveal")
	_check(int(s_nap["dish_idx"]) >= 0 and int(s_nap["dish_idx"]) < Tablet3DScript.IDLE_DISH_COUNT, "2: dish_idx must be within 0..%d" % (Tablet3DScript.IDLE_DISH_COUNT - 1))

	var r_hf: String = tab.trigger_idle_trick("holofood", true)
	var s_hf: Dictionary = tab.get_idle_trick_state()
	_check(r_hf == "holofood" and int(s_hf["trick"]) == Tablet3DScript.IdleTrick.HOLO_FOOD, "3: holofood trigger must enter HOLO_FOOD")
	_check(bool(s_hf["napkin_vis"]) == false and bool(s_hf["dish_vis"]) == false, "3: HOLO_FOOD must NOT show napkin or flat dish")

	var r_arp: String = tab.trigger_idle_trick("arp", true)
	var s_arp: Dictionary = tab.get_idle_trick_state()
	_check(r_arp == "holonpc:arp" and int(s_arp["trick"]) == Tablet3DScript.IdleTrick.HOLO_NPC, "4: arp trigger must enter HOLO_NPC")
	_check(str(s_arp["npc_id"]) == "arp" and not str(s_arp["npc_line"]).is_empty(), "4: Arp hologram must have nag dialogue")

	var r_gio: String = tab.trigger_idle_trick("gio", true)
	var s_gio: Dictionary = tab.get_idle_trick_state()
	_check(r_gio == "holonpc:gio" and str(s_gio["npc_id"]) == "gio" and not str(s_gio["npc_line"]).is_empty(), "4: Gio hologram must have nag dialogue")

	tab.stop_spin()
	var s_stop: Dictionary = tab.get_idle_trick_state()
	_check(int(s_stop["trick"]) == Tablet3DScript.IdleTrick.NONE and bool(s_stop["napkin_vis"]) == false, "5: stop_spin must reset idle state")
	tab.free()

	if failures.is_empty():
		print("IDLE_TRICKS: ALL PASSED")
	else:
		for f in failures:
			printerr("FAIL: " + f)
		quit(1)
		return
	quit(0)
