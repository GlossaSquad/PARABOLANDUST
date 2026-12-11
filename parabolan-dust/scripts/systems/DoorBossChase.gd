class_name DoorBossChase
extends RefCounted

## The Door Boss — 4-Room Survival Chase.
## Survive 4 rooms by reading doorway clues, picking safe exits (left/center/right),
## or sealing the pursuer before reaching the final exit room.

const TOTAL_ROOMS := 4
const DIRS: Array[String] = ["left", "center", "right"]

static func create_state(seed_val: int = 1, repeat_tier: int = 1) -> Dictionary:
	var rooms_n := TOTAL_ROOMS + (1 if repeat_tier >= 2 else 0)
	var st := {
		"room_num": 1,
		"total_rooms": rooms_n,
		"seed": seed_val,
		"safe_dir": "center",
		"trap_dir": "left",
		"boss_dir": "right",
		"sealed_once": false,
		"clues": [],
		"won": false,
		"failed": false,
	}
	_roll_room(st)
	return st

static func _roll_room(state: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(state.get("seed", 1)) + int(state.get("room_num", 1)) * 97
	var shuffled: Array[String] = DIRS.duplicate()
	# Deterministic Fisher-Yates shuffle
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: String = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	state["safe_dir"] = shuffled[0]
	state["trap_dir"] = shuffled[1]
	state["boss_dir"] = shuffled[2]
	state["sealed_once"] = false

	var safe_clues := [
		"A cool, steady breeze slips under the %s door.",
		"The %s doorway hums with clean static. No footsteps.",
		"Light leaks cleanly around the %s doorframe.",
	]
	var trap_clues := [
		"Rusty wire coils jam the %s handle.",
		"The %s door's hinges drip dark oil.",
		"The %s lock rattles violently by itself.",
	]
	var boss_clues := [
		"Heavy KNOCKING shakes the %s wall from the other side!",
		"Long wooden fingers scrape behind the %s doorframe!",
		"Breathing echoes right behind the %s door!",
	]
	var c_list: Array[String] = [
		safe_clues[rng.randi_range(0, safe_clues.size() - 1)] % shuffled[0].to_upper(),
		trap_clues[rng.randi_range(0, trap_clues.size() - 1)] % shuffled[1].to_upper(),
		boss_clues[rng.randi_range(0, boss_clues.size() - 1)] % shuffled[2].to_upper(),
	]
	# Shuffle clue print order so position doesn't give it away
	for i in range(c_list.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := c_list[i]
		c_list[i] = c_list[j]
		c_list[j] = tmp
	state["clues"] = c_list

static func format_room(state: Dictionary) -> Array[String]:
	var r := int(state.get("room_num", 1))
	var tot := int(state.get("total_rooms", TOTAL_ROOMS))
	var lines: Array[String] = [
		"[color=red]== DOOR BOSS CHASE: ROOM %d/%d ==[/color]" % [r, tot],
		"[color=yellow]Three doors stand ahead: LEFT | CENTER | RIGHT[/color]",
		"[color=aqua]HOW TO READ CLUES:[/color] [color=lime]Breeze/Light/Calm hum = SAFE[/color] | [color=orange]Rust/Oil/Rattle = TRAP (-12 HP)[/color] | [color=red]Knocking/Fingers/Breathing = BOSS (-22 HP)[/color]"
	]
	for c in state.get("clues", []):
		lines.append("  - %s" % str(c))
	lines.append("[color=gray]Type: left / center / right (or 'seal <dir>' to bar the BOSS door & halve hit DMG; 'back' to flee).[/color]")
	return lines

static func process_input(run_state: Node, state: Dictionary, raw: String) -> Dictionary:
	var trimmed := raw.strip_edges().to_lower()
	if trimmed.is_empty():
		return {"ok": false, "done": false, "won": false, "lines": ["Choose: left, center, right, or seal <dir>."]}
	if trimmed in ["back", "flee", "cancel"]:
		return {"ok": true, "done": true, "won": false, "lines": ["[color=yellow]You escaped the Door Boss corridor.[/color]"]}

	if run_state != null and run_state.has_method("has_sudo") and bool(run_state.has_sudo()) and trimmed.begins_with("sudo"):
		state["won"] = true
		return {"ok": true, "done": true, "won": true, "lines": ["[color=#ff66cc][SUDO] Door Boss process unmounted. Chase broken![/color]"]}

	var tokens := trimmed.split(" ", false)
	var cmd := tokens[0].trim_prefix("*").trim_prefix("$")

	if cmd == "seal":
		if bool(state.get("sealed_once", false)):
			return {"ok": false, "done": false, "won": false, "lines": ["[color=yellow]No time to seal twice. Pick an exit.[/color]"]}
		var target := str(tokens[1]) if tokens.size() >= 2 else ""
		if not (target in DIRS):
			return {"ok": false, "done": false, "won": false, "lines": ["Usage: seal <left|center|right>"]}
		state["sealed_once"] = true
		if target == str(state["boss_dir"]):
			return {"ok": true, "done": false, "won": false, "lines": ["[color=lime]You jammed the %s door. Something slams into it. Pick your exit.[/color]" % target.to_upper()]}
		return {"ok": true, "done": false, "won": false, "lines": ["[color=gray]Sealed %s, but the knocking didn't stop! Pick an exit![/color]" % target.to_upper()]}

	var dir := cmd
	if cmd == "enter" and tokens.size() >= 2:
		dir = tokens[1]
	if dir == "l": dir = "left"
	elif dir == "c" or dir == "mid" or dir == "middle": dir = "center"
	elif dir == "r": dir = "right"

	if not (dir in DIRS):
		return {"ok": false, "done": false, "won": false, "lines": ["Unknown exit '%s'. Type left, center, or right." % dir]}

	var lines: Array[String] = []
	if dir == str(state["safe_dir"]):
		var next_r := int(state.get("room_num", 1)) + 1
		if next_r > int(state.get("total_rooms", TOTAL_ROOMS)):
			state["won"] = true
			if run_state != null:
				run_state.add_pickup("coins", 35)
			lines.append("[color=lime][ESCAPED!] You burst through the final safe doorway! The Door Boss crashes behind you! (+35 coins)[/color]")
			return {"ok": true, "done": true, "won": true, "lines": lines}
		state["room_num"] = next_r
		_roll_room(state)
		lines.append("[color=lime]Safe! You slip through the %s door into the next room![/color]" % dir.to_upper())
		lines.append_array(format_room(state))
		return {"ok": true, "done": false, "won": false, "lines": lines}

	# Trap or Boss hit
	var dmg := 12 if dir == str(state["trap_dir"]) else 22
	if bool(state.get("sealed_once", false)) and dir == str(state["boss_dir"]):
		dmg = 10
	if run_state != null:
		run_state.hp = maxi(0, int(run_state.hp) - dmg)
	if dir == str(state["boss_dir"]):
		lines.append("[color=red]THE DOOR BOSS LUNGE-SLAMS YOU through the %s doorway! -%d HP![/color]" % [dir.to_upper(), dmg])
	else:
		lines.append("[color=red]TRAP DOOR! Rusted latches slice you at %s! -%d HP![/color]" % [dir.to_upper(), dmg])

	if run_state != null and int(run_state.hp) <= 0:
		state["failed"] = true
		lines.append("[color=red][DEFEAT] The Door Boss caught you![/color]")
		return {"ok": false, "done": true, "won": false, "lines": lines}

	if run_state != null:
		lines.append("[color=yellow]HP: %d/%d — Pick another exit![/color]" % [int(run_state.hp), int(run_state.max_hp)])
	return {"ok": false, "done": false, "won": false, "lines": lines}
