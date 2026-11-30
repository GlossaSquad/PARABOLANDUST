extends Control

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")

## Literal Unix-style inline console with Left/Right cursor traversal,
## Up/Down history, color-coded output, and instant @flip hook.

@onready var log_output: RichTextLabel = %LogOutput

const MODE_PROMPTS := {
	"world": "user*>",
	"attack": "user$>",
	"dialog": "user#>",
	"system": "user@>",
}

var current_mode: String = "world"
var _lines: Array[String] = []
var _input_buf: String = ""
var _cursor_pos: int = 0
var _cmd_history: Array[String] = []
var _hist_idx: int = -1
var _cursor_timer: float = 0.0
var _cursor_on: bool = true
var _font_size: int = 18

const MIN_FONT_SIZE: int = 12
const MAX_FONT_SIZE: int = 32

func _ready() -> void:
	if log_output:
		var sb := log_output.get_v_scroll_bar()
		if sb:
			sb.visible = false
			sb.modulate.a = 0.0
			sb.scale = Vector2.ZERO
	_lines.append("[b]PARABOLAN DUST[/b]")
	_redraw()
	AudioManager.play_music("explore")

func _process(delta: float) -> void:
	_cursor_timer += delta
	if _cursor_timer >= 0.45:
		_cursor_timer = 0.0
		_cursor_on = not _cursor_on
		_redraw()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var k := event as InputEventKey
	if k.ctrl_pressed and k.shift_pressed:
		if k.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			adjust_font_size(2)
			get_viewport().set_input_as_handled()
			return
		elif k.keycode in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_UNDERSCORE]:
			adjust_font_size(-2)
			get_viewport().set_input_as_handled()
			return
	if k.ctrl_pressed or k.alt_pressed:
		return

	match k.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_submit_current()
			get_viewport().set_input_as_handled()
		KEY_LEFT:
			if _cursor_pos > 0:
				_cursor_pos -= 1
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_RIGHT:
			if _cursor_pos < _input_buf.length():
				_cursor_pos += 1
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_HOME:
			_cursor_pos = 0
			_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_END:
			_cursor_pos = _input_buf.length()
			_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_BACKSPACE:
			if _cursor_pos > 0:
				_input_buf = _input_buf.substr(0, _cursor_pos - 1) + _input_buf.substr(_cursor_pos)
				_cursor_pos -= 1
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_DELETE:
			if _cursor_pos < _input_buf.length():
				_input_buf = _input_buf.substr(0, _cursor_pos) + _input_buf.substr(_cursor_pos + 1)
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_UP:
			if _cmd_history.size() > 0:
				_hist_idx = clampi(_hist_idx - 1 if _hist_idx >= 0 else _cmd_history.size() - 1, 0, _cmd_history.size() - 1)
				_input_buf = _cmd_history[_hist_idx]
				_cursor_pos = _input_buf.length()
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_DOWN:
			if _hist_idx >= 0:
				_hist_idx += 1
				if _hist_idx >= _cmd_history.size():
					_hist_idx = -1
					_input_buf = ""
				else:
					_input_buf = _cmd_history[_hist_idx]
				_cursor_pos = _input_buf.length()
				_reset_blink()
			get_viewport().set_input_as_handled()
		_:
			if k.unicode >= 32:
				var ch := char(k.unicode)
				_input_buf = _input_buf.substr(0, _cursor_pos) + ch + _input_buf.substr(_cursor_pos)
				_cursor_pos += 1
				AudioManager.play_sfx("key_type")
				_reset_blink()
				get_viewport().set_input_as_handled()

func _reset_blink() -> void:
	_cursor_on = true
	_cursor_timer = 0.0
	_redraw()

func _submit_current() -> void:
	var raw_text := _input_buf
	var prompt_str: String = MODE_PROMPTS.get(current_mode, "user*>")
	var parsed := CommandParser.parse_command(raw_text, RunState.char_limit, RunState.end_turn_keyword)

	if not parsed["ok"] and parsed["type"] == "over_limit":
		AudioManager.play_sfx("over_limit")
		_append_log("[color=red][BLOCKED] %s Remove %d chars.[/color]" % [parsed["error"], parsed["excess"]])
		return

	AudioManager.play_sfx("key_enter")

	_lines.append("[color=lime]%s[/color][b]%s[/b]" % [prompt_str, _escape_bbcode(raw_text.strip_edges())])
	if not raw_text.strip_edges().is_empty():
		_cmd_history.append(raw_text.strip_edges())
	_hist_idx = -1
	_input_buf = ""
	_cursor_pos = 0

	if not parsed["ok"]:
		if parsed["type"] != "empty":
			_handle_bad_command(parsed.get("error", "Invalid command."))
		_redraw()
		return

	match parsed["type"]:
		"end_turn":
			_append_log("[color=yellow]turn ended (%s)[/color]" % RunState.end_turn_keyword)
			RunState.turn_action_used = false
		"free":
			_execute_free_command(parsed["verb"], parsed["args"])
		"action":
			if RunState.turn_action_used:
				AudioManager.play_sfx("bad_command")
				_append_log("[color=red]action used. enter %s to end turn.[/color]" % RunState.end_turn_keyword)
			else:
				RunState.turn_action_used = true
				var segs: Array = parsed["segments"]
				AudioManager.play_sfx("attack_pipe" if segs.size() > 1 else "attack")
				_append_log("[color=aqua]executed (%d stage)[/color]" % segs.size())
	_redraw()

func _handle_bad_command(reason: String) -> void:
	AudioManager.play_sfx("bad_command")
	if RunState.has_passive_tag("nullify_first_mistake_per_room") and not RunState.clickbait_used_in_room:
		RunState.clickbait_used_in_room = true
		_append_log("[color=orange][clickbait] %s[/color]" % reason)
		return
	RunState.turn_action_used = true
	_append_log("[color=red]%s[/color]" % reason)

func _execute_free_command(verb: String, args: Array) -> void:
	match verb:
		"s":
			_append_log("s, st [-i|-e], inv, cat <code>, @aspect 4:3|16:9, @flip, @quit, debug --all")
		"st":
			if args.has("-i"):
				_append_log("HP:%d/%d ATK:%d LIM:%d" % [RunState.hp, RunState.max_hp, RunState.base_atk, RunState.char_limit])
			elif args.has("-e"):
				_append_log("enemy: none")
			else:
				_append_log("F%d-R%d | HP %d/%d" % [RunState.current_floor, RunState.current_room_idx + 1, RunState.hp, RunState.max_hp])
		"inv", "inventar":
			_append_log("inv: %s" % str(RunState.inventory_codes))
		"cat", "inspect":
			_append_log("inspect: %s" % str(args))
		"set", "aspect", "@aspect":
			var mode := ""
			if (verb == "aspect" or verb == "@aspect") and args.size() >= 1:
				mode = str(args[0])
			elif verb == "set" and args.size() >= 2 and str(args[0]).to_lower() == "aspect":
				mode = str(args[1])
			if mode.is_empty():
				_append_log("[color=yellow]aspect: %s (4:3 | 16:9)[/color]" % Settings.aspect_mode)
			elif Settings.ASPECT_RATIOS.has(mode) or Settings.ASPECT_ALIASES.has(mode):
				Settings.set_aspect_mode(mode)
				_append_log("[color=yellow]aspect -> %s[/color]" % Settings.aspect_mode)
			else:
				_append_log("[color=red]unknown aspect '%s'[/color]" % mode)
		"@quit", "@exit":
			get_tree().quit()
		"@flip":
			var tab := get_tree().root.find_child("Tablet3D", true, false)
			if tab and tab.has_method("toggle_flip"):
				tab.toggle_flip()
		"@testroom":
			var theme_arg := ""
			var seed_val := -1
			for a in args:
				var s := str(a).to_lower()
				if s.is_valid_int():
					seed_val = int(s)
				else:
					theme_arg = s
			var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
			var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
			var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
			if theme_arg == "2d":
				if r3d_cont: r3d_cont.visible = false
				if stage2d: stage2d.visible = true
				_append_log("[color=cyan]@testroom -> 2D stage[/color]")
				return
			var rng := RandomNumberGenerator.new()
			if seed_val >= 0:
				rng.seed = seed_val
			else:
				rng.randomize()
			var spec := RoomConnectivityGraph.generate_connected_room(rng, theme_arg)
			if stage2d: stage2d.visible = false
			if r3d_cont: r3d_cont.visible = true
			if stage3d and stage3d.has_method("apply_room_spec"):
				stage3d.apply_room_spec(spec)
			AudioManager.play_sfx("door_open")
			var theme_music := {
				"liminal_office": "explore",
				"tiled_corridor": "explore_alt",
				"overgrown_shop": "shop_nyanbert",
				"brick_bunker": "combat_boss",
				"bsod_closet": "combat_heavy",
			}
			AudioManager.play_music(str(theme_music.get(spec["theme_id"], "explore")))
			var prop_names: Array[String] = []
			for p in spec["placements"]:
				prop_names.append(str(p.get("prop_id", "")))
			_append_log("[color=cyan]@testroom [3D] theme=%s anchor=%s props(%d): %s[/color]" % [
				spec["theme_id"],
				spec["anchor_id"],
				prop_names.size(),
				", ".join(prop_names)
			])
		"@sfx":
			if args.is_empty():
				_append_log("[color=yellow]sfx: %s[/color]" % ", ".join(AudioManager.SFX_CLIPS.keys()))
				_append_log("[color=gray]placeholders: %s[/color]" % ", ".join(AudioManager.get_placeholder_sfx_ids()))
			else:
				var sid := str(args[0]).to_lower()
				if AudioManager.play_sfx(sid):
					_append_log("[color=lime]sfx -> %s[/color]" % sid)
				elif AudioManager.SFX_CLIPS.has(sid):
					_append_log("[color=yellow]sfx '%s' is a placeholder (assign file in AudioManager.gd)[/color]" % sid)
				else:
					_append_log("[color=red]unknown sfx '%s'[/color]" % sid)
		"@music":
			if args.is_empty():
				_append_log("[color=yellow]music: %s | stop[/color]" % ", ".join(AudioManager.MUSIC_TRACKS.keys()))
			elif str(args[0]).to_lower() == "stop":
				AudioManager.stop_music()
				_append_log("[color=yellow]music stopped[/color]")
			else:
				var mid := str(args[0]).to_lower()
				if AudioManager.play_music(mid):
					_append_log("[color=lime]music -> %s[/color]" % mid)
				else:
					_append_log("[color=red]unknown music '%s'[/color]" % mid)
		"debug":
			_execute_debug(args)

func _execute_debug(args: Array) -> void:
	if args.is_empty() or args.has("--all") or args.has("--help") or args.has("-h"):
		_append_log("[color=magenta]debug: -a($) -d(#) -w(*) -s(@) --room <0-5> --give <code> --exec <cmd>[/color]")
		return
	var flag := str(args[0]).to_lower()
	match flag:
		"-a", "--attack":
			current_mode = "attack"
			_append_log("[color=red]mode: attack ($)[/color]")
		"-d", "--dialog":
			current_mode = "dialog"
			_append_log("[color=cyan]mode: dialog (#)[/color]")
		"-w", "--world":
			current_mode = "world"
			_append_log("[color=yellow]mode: world (*)[/color]")
		"-s", "--system":
			current_mode = "system"
			_append_log("[color=lime]mode: system (@)[/color]")
		"--room":
			if args.size() >= 2 and str(args[1]).is_valid_int():
				var idx := int(args[1])
				RunState.enter_room(idx)
				_append_log("[color=magenta]room -> F%d-R%d[/color]" % [RunState.current_floor, idx + 1])
			else:
				_append_log("[color=red]usage: debug --room <0-5>[/color]")
		"--give":
			if args.size() >= 2:
				var code := str(args[1])
				RunState.inventory_codes.append(code)
				_append_log("[color=magenta]+item: %s[/color]" % code)
			else:
				_append_log("[color=red]usage: debug --give <code>[/color]")
		"--exec", "--cmd":
			if args.size() >= 2:
				var sub_cmd := " ".join(args.slice(1))
				var parsed := CommandParser.parse_command(sub_cmd, 999, RunState.end_turn_keyword)
				_append_log("[color=gray]%s[/color]" % str(parsed))
			else:
				_append_log("[color=red]usage: debug --exec <command>[/color]")
		_:
			_append_log("[color=red]unknown flag '%s'[/color]" % flag)

func _append_log(bbcode: String) -> void:
	_lines.append(bbcode)
	if _lines.size() > 80:
		_lines = _lines.slice(_lines.size() - 80)
	_redraw()

func _redraw() -> void:
	if not log_output:
		return
	var prompt_str: String = MODE_PROMPTS.get(current_mode, "user*>")
	var over := CommandParser.is_over_limit(_input_buf, RunState.char_limit) and not CommandParser.is_end_turn(_input_buf, RunState.end_turn_keyword)
	var input_col := "red" if over else "lime"
	var left_part := _escape_bbcode(_input_buf.substr(0, _cursor_pos))
	var right_part := _escape_bbcode(_input_buf.substr(_cursor_pos))
	var cursor := "|" if _cursor_on else " "
	var live_line := "[color=lime]%s[/color][color=%s][b]%s[/b][/color][color=white]%s[/color][color=%s][b]%s[/b][/color]" % [
		prompt_str, input_col, left_part, cursor, input_col, right_part
	]
	log_output.text = "\n".join(_lines) + "\n" + live_line

func adjust_font_size(delta: int) -> void:
	_font_size = clampi(_font_size + delta, MIN_FONT_SIZE, MAX_FONT_SIZE)
	if log_output:
		log_output.add_theme_font_size_override("normal_font_size", _font_size)
		log_output.add_theme_font_size_override("bold_font_size", _font_size)

func _escape_bbcode(s: String) -> String:
	return s.replace("[", "[lb]")
