extends Control

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")

## Basic Console Interface (Win95 aesthetic placeholder).
## Handles non-space char counter, red over-limit block, free commands (s, st, inv), ";" end turn, and clickbait.

@onready var header_label: Label = %HeaderLabel
@onready var log_output: RichTextLabel = %LogOutput
@onready var command_input: LineEdit = %CommandInput
@onready var char_counter: Label = %CharCounter
@onready var end_turn_hint: Label = %EndTurnHint

func _ready() -> void:
	command_input.text_changed.connect(_on_text_changed)
	command_input.text_submitted.connect(_on_text_submitted)
	_refresh_hud()
	_append_log("[b]PARABOLAN DUST[/b]")
	command_input.grab_focus()

func _on_text_changed(new_text: String) -> void:
	var count := CommandParser.count_non_space(new_text)
	var limit := RunState.char_limit
	char_counter.text = "%d/%d" % [count, limit]
	if count > limit and not CommandParser.is_end_turn(new_text, RunState.end_turn_keyword):
		char_counter.add_theme_color_override("font_color", Color.RED)
	else:
		char_counter.remove_theme_color_override("font_color")

func _on_text_submitted(raw_text: String) -> void:
	var parsed := CommandParser.parse_command(raw_text, RunState.char_limit, RunState.end_turn_keyword)
	if not parsed["ok"]:
		if parsed["type"] == "over_limit":
			_append_log("[color=red][BLOCKED] %s Remove %d chars.[/color]" % [parsed["error"], parsed["excess"]])
			return # Do not clear input or consume turn when over limit
		_handle_bad_command(parsed.get("error", "Invalid command."))
		command_input.clear()
		_on_text_changed("")
		return

	command_input.clear()
	_on_text_changed("")

	match parsed["type"]:
		"end_turn":
			_append_log("[color=yellow]>> Turn ended (%s). Enemy phase (TODO).[/color]" % RunState.end_turn_keyword)
			RunState.turn_action_used = false
		"free":
			_execute_free_command(parsed["verb"], parsed["args"])
		"action":
			if RunState.turn_action_used:
				_append_log("[color=red]Action already used this turn. Type %s to end turn.[/color]" % RunState.end_turn_keyword)
			else:
				RunState.turn_action_used = true
				_append_log("[color=aqua]>> Action executed (%d stage(s)). Type %s when ready.[/color]" % [parsed["segments"].size(), RunState.end_turn_keyword])
	_refresh_hud()

func _handle_bad_command(reason: String) -> void:
	if RunState.has_passive_tag("nullify_first_mistake_per_room") and not RunState.clickbait_used_in_room:
		RunState.clickbait_used_in_room = true
		_append_log("[color=orange][CLICKBAIT] Mistake nullified! (1/1 used this room): %s[/color]" % reason)
		return
	RunState.turn_action_used = true
	_append_log("[color=red][BAD COMMAND] %s Turn action wasted.[/color]" % reason)
	_refresh_hud()

func _execute_free_command(verb: String, args: Array) -> void:
	match verb:
		"s":
			_append_log("[b][TABLET HELP][/b] Free: s, st, st -e, st -i, inv, %s | Pipe: cmd1 | cmd2" % RunState.end_turn_keyword)
		"st":
			if args.has("-i"):
				_append_log("[b][PLAYER][/b] HP: %d/%d | ATK: %d | Limit: %d" % [RunState.hp, RunState.max_hp, RunState.base_atk, RunState.char_limit])
			elif args.has("-e"):
				_append_log("[b][ENEMY][/b] TODO: print active Room enemy stats.")
			else:
				_append_log("[b][STATUS][/b] Last exchange log (TODO: combat hook).")
		"inv", "inventar":
			_append_log("[b][INVENTAR][/b] Codes: %s" % str(RunState.inventory_codes))
		"cat", "inspect":
			_append_log("[b][INSPECT][/b] Args: %s (TODO: lookup in GameDB)" % str(args))
		"set", "aspect":
			var mode := ""
			if verb == "aspect" and args.size() >= 1:
				mode = str(args[0])
			elif verb == "set" and args.size() >= 2 and str(args[0]).to_lower() == "aspect":
				mode = str(args[1])
			if mode.is_empty():
				_append_log("[b][ASPECT][/b] Current: %s (4:3 | 16:9)" % Settings.aspect_mode)
			elif Settings.ASPECT_RATIOS.has(mode) or Settings.ASPECT_ALIASES.has(mode):
				Settings.set_aspect_mode(mode)
				_append_log("[b][ASPECT][/b] Set to %s" % Settings.aspect_mode)
			else:
				_append_log("[color=red]Unknown aspect '%s'. Use: 4:3, 16:9[/color]" % mode)

func _refresh_hud() -> void:
	var r := RunState.get_current_room()
	var r_txt := "F%d-R%d" % [RunState.current_floor, RunState.current_room_idx + 1] if r else "N/A"
	header_label.text = "%s | HP %d/%d | Action: %s" % [
		r_txt, RunState.hp, RunState.max_hp, "USED" if RunState.turn_action_used else "READY"
	]
	end_turn_hint.text = "[%s] End Turn" % RunState.end_turn_keyword

func _append_log(bbcode: String) -> void:
	log_output.append_text(bbcode + "\n")
