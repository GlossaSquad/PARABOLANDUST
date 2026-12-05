class_name DoorMinigame
extends RefCounted

## Interactive Door Minigames for Parabolan Dust:
## 1) simon_says     — Repeat the door's color/token sequence to unlock (-5 HP on fail, retry cleanly).
## 2) depressed_door — Talk a depressed door back from deleting itself; hopeful words fill Hope (30/30).

const SIMON_TOKENS: Array[String] = ["R", "G", "B", "Y"]
const SIMON_COLORS := {
	"R": "red",
	"G": "lime",
	"B": "aqua",
	"Y": "yellow",
}
const SIMON_ALIASES := {
	"r": "R", "red": "R", "1": "R",
	"g": "G", "green": "G", "2": "G",
	"b": "B", "blue": "B", "3": "B",
	"y": "Y", "yellow": "Y", "4": "Y",
}

const HOPE_TARGET := 30

const HOPE_WORDS := {
	"matter": 18, "worthy": 18, "enough": 18, "proud": 18, "care": 16,
	"hope": 16, "believe": 16, "tomorrow": 16, "together": 16, "meaning": 16,
	"purpose": 16, "listen": 15, "friend": 15, "valid": 15, "loved": 16,
	"bright": 14, "stay": 14, "breathe": 14, "support": 14, "alive": 14,
	"here": 12, "okay": 12, "strong": 12, "better": 12, "help": 12,
	"important": 16, "needed": 18, "safe": 14, "warm": 10, "kind": 12,
	"heal": 14, "light": 14, "value": 15, "great": 12, "good": 10,
}

const HARSH_WORDS := {
	"worthless": -15, "useless": -15, "nobody": -12, "nothing": -12,
	"broken": -10, "quit": -12, "give": -8, "shut": -10, "leave": -10,
	"bored": -10, "whatever": -10, "hate": -15, "stupid": -12, "fail": -12,
	"delete": -15, "gone": -10, "end": -10, "pointless": -15,
}

static func create_state(kind: String, seed_val: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	if kind == "simon_says":
		var seq: Array[String] = []
		for _i in range(4):
			seq.append(SIMON_TOKENS[rng.randi_range(0, SIMON_TOKENS.size() - 1)])
		return {
			"kind": "simon_says",
			"sequence": seq,
			"attempts": 0,
			"unlocked": false,
		}
	return {
		"kind": "depressed_door",
		"hope": 12,
		"target": HOPE_TARGET,
		"turns_left": 4,
		"used_words": [],
		"unlocked": false,
		"deleted": false,
	}

static func format_intro(state: Dictionary) -> Array[String]:
	var kind := str(state.get("kind", ""))
	if kind == "simon_says":
		var seq: Array = state.get("sequence", [])
		var colored: Array[String] = []
		for tok in seq:
			var t := str(tok)
			colored.append("[color=%s][b]%s[/b][/color]" % [str(SIMON_COLORS.get(t, "white")), t])
		return [
			"[color=yellow]== LOCKED DOOR: SIMON SAYS ==[/color]",
			"The lock flashes:  " + " - ".join(colored),
			"[color=gray]Type the 4-color sequence (e.g. 'r g b y' or 'rgby') to unlock. Type 'back' to step away.[/color]"
		]
	return [
		"[color=aqua]== LOCKED DOOR: DEPRESSED DOOR ==[/color]",
		"[color=aqua]Door:[/color] '...why even open? People only walk through me and leave...'",
		_format_hope_bar(int(state.get("hope", 12)), int(state.get("target", HOPE_TARGET)), int(state.get("turns_left", 4))),
		"[color=gray]Comfort the door with hopeful words to reach %d/%d Hope before turns run out — if you fail, the door deletes itself.[/color]" % [int(state.get("target", HOPE_TARGET)), int(state.get("target", HOPE_TARGET))]
	]

static func process_input(run_state: Node, state: Dictionary, raw_input: String) -> Dictionary:
	var trimmed := raw_input.strip_edges()
	if trimmed.is_empty():
		return {"ok": false, "unlocked": false, "cancelled": false, "lines": ["Type your answer (or 'back' to cancel)."]}
	if trimmed.to_lower() in ["back", "cancel", "leave"]:
		return {"ok": true, "unlocked": false, "cancelled": true, "lines": ["[color=gray]Stepped back from the locked door.[/color]"]}

	# Sudo instant unlock
	if run_state != null and run_state.has_method("has_sudo") and bool(run_state.has_sudo()) and trimmed.to_lower().begins_with("sudo"):
		state["unlocked"] = true
		return {"ok": true, "unlocked": true, "cancelled": false, "lines": ["[color=#ff66cc][SUDO] Door override accepted. Unlocked![/color]"]}

	var kind := str(state.get("kind", ""))
	if kind == "simon_says":
		return _process_simon(run_state, state, trimmed)
	return _process_depressed(run_state, state, trimmed)

static func _process_simon(run_state: Node, state: Dictionary, raw: String) -> Dictionary:
	var expected: Array = state.get("sequence", [])
	var parsed: Array[String] = []
	var lower := raw.to_lower().replace(",", " ").replace("-", " ")
	var parts := lower.split(" ", false)
	if parts.size() == 1 and parts[0].length() == expected.size():
		for i in range(parts[0].length()):
			var ch := parts[0].substr(i, 1)
			if SIMON_ALIASES.has(ch):
				parsed.append(SIMON_ALIASES[ch])
	else:
		for p in parts:
			if SIMON_ALIASES.has(p):
				parsed.append(SIMON_ALIASES[p])

	state["attempts"] = int(state.get("attempts", 0)) + 1
	if parsed == expected:
		state["unlocked"] = true
		return {
			"ok": true,
			"unlocked": true,
			"cancelled": false,
			"lines": ["[color=lime][UNLOCKED] Click! Simon Says sequence matched![/color]"]
		}

	var lines: Array[String] = ["[color=red][BUZZ] Wrong sequence! The lock shocks you for -5 HP.[/color]"]
	if run_state != null:
		run_state.hp = maxi(1, int(run_state.hp) - 5)
		lines.append("[color=yellow]HP: %d/%d — Try again:[/color]" % [int(run_state.hp), int(run_state.max_hp)])
	var colored: Array[String] = []
	for tok in expected:
		var t := str(tok)
		colored.append("[color=%s][b]%s[/b][/color]" % [str(SIMON_COLORS.get(t, "white")), t])
	lines.append("  " + " - ".join(colored))
	return {"ok": false, "unlocked": false, "cancelled": false, "lines": lines}

static func _format_hope_bar(hope: int, target: int, turns_left: int) -> String:
	var filled := int(round(float(hope) / maxf(float(target), 1.0) * 10.0))
	var bar := "#".repeat(clampi(filled, 0, 10)) + "-".repeat(clampi(10 - filled, 0, 10))
	return "[color=aqua]Hope: [%s] %d/%d  (Turns left: %d)[/color]" % [bar, hope, target, turns_left]

static func _process_depressed(run_state: Node, state: Dictionary, raw: String) -> Dictionary:
	var cleaned := raw.to_lower()
	for ch in [".", ",", "!", "?", ";", ":", "\"", "'", "#", "*"]:
		cleaned = cleaned.replace(ch, " ")
	var words := cleaned.split(" ", false)
	var used: Array = state.get("used_words", [])
	var delta := 0
	var matched_hope: Array[String] = []
	var matched_harsh: Array[String] = []

	for w in words:
		if HOPE_WORDS.has(w):
			var pts: int = int(HOPE_WORDS[w])
			if used.has(w):
				delta += 2
			else:
				delta += pts
				used.append(w)
				matched_hope.append("%s(+%d)" % [w, pts])
		elif HARSH_WORDS.has(w):
			var pen: int = int(HARSH_WORDS[w])
			delta += pen
			matched_harsh.append("%s(%d)" % [w, pen])

	state["used_words"] = used
	var turns_left := int(state.get("turns_left", 4)) - 1
	state["turns_left"] = turns_left
	var target := int(state.get("target", HOPE_TARGET))
	var hope := clampi(int(state.get("hope", 12)) + delta, 0, target)
	state["hope"] = hope
	var lines: Array[String] = []

	if not matched_harsh.is_empty():
		lines.append("[color=red]Door trembles: '...I knew it...' (%s)[/color]" % ", ".join(matched_harsh))
	elif not matched_hope.is_empty():
		lines.append("[color=aqua]Door perks up slightly: '...really? Thank you for saying that.' (%s)[/color]" % ", ".join(matched_hope))
	else:
		lines.append("[color=gray]Door stares at the floor... (try encouraging words: matter, worthy, hope, care, friend, stay, proud...)[/color]")

	lines.append(_format_hope_bar(hope, target, maxi(0, turns_left)))

	if hope >= target:
		state["unlocked"] = true
		if run_state != null:
			run_state.add_pickup("coins", 5)
		lines.append("[color=lime]Door smiles warmly: 'I feel ready to open again. Thank you!' (+5 coins) [UNLOCKED!][/color]")
		return {"ok": true, "unlocked": true, "deleted": false, "cancelled": false, "lines": lines}

	if hope <= 0 or turns_left <= 0:
		state["deleted"] = true
		state["unlocked"] = true
		lines.append("[color=red]Door whispers: '...nobody needs a door anyway.'[/color]")
		lines.append("[color=orange][SYSTEM] rm -f /room/exit_door — The door deleted itself from existence. Only an empty frame remains.[/color]")
		lines.append("[color=lime][EXIT OPEN] You can walk straight through the empty frame (no softlock).[/color]")
		return {"ok": false, "unlocked": true, "deleted": true, "cancelled": false, "lines": lines}

	return {"ok": delta > 0, "unlocked": false, "deleted": false, "cancelled": false, "lines": lines}
