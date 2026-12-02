extends Control

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")

## Literal Unix-style inline console with Left/Right cursor traversal,
## Up/Down history, color-coded output, and instant @flip hook.

@onready var log_output: RichTextLabel = %LogOutput
@onready var screen_bg: ColorRect = get_node_or_null("ScreenBG")

const MODE_PROMPTS := {
	"world": "user*>",
	"attack": "user$>",
	"dialog": "user#>",
	"system": "user@>",
}

const BIOS_TABS: Array[String] = ["DISPLAY & AUDIO", "CONTROLS", "ALIASES"]
const TERM_BG_COLOR := Color(0.08, 0.08, 0.08, 1.0)
const BIOS_BG_COLOR := Color(0.02, 0.05, 0.16, 1.0)

var current_mode: String = "world"
var _lines: Array[String] = []
var _input_buf: String = ""
var _cursor_pos: int = 0
var _cmd_history: Array[String] = []
var _hist_idx: int = -1
var _cursor_timer: float = 0.0
var _cursor_on: bool = true
var _font_size: int = 18
var _current_room_spec: Dictionary = {}
var _bios_open: bool = false
var _bios_tab: int = 0
var _bios_row: int = 0
var _confirm_quit: bool = false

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
	call_deferred("_enter_3d_room", "")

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
	if k.keycode == KEY_ESCAPE and not k.echo:
		_set_bios_open(not _bios_open)
		get_viewport().set_input_as_handled()
		return
	if _bios_open:
		_handle_bios_input(k)
		get_viewport().set_input_as_handled()
		return
	if k.ctrl_pressed and k.shift_pressed:
		if k.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
			adjust_font_size(2)
			get_viewport().set_input_as_handled()
			return
		elif k.keycode in [KEY_MINUS, KEY_KP_SUBTRACT, KEY_UNDERSCORE]:
			adjust_font_size(-2)
			get_viewport().set_input_as_handled()
			return
	# Copy: Ctrl+C or Ctrl+Insert
	if k.ctrl_pressed and (k.keycode == KEY_C or k.keycode == KEY_INSERT):
		var to_copy := _input_buf if not _input_buf.is_empty() else (_cmd_history[_cmd_history.size() - 1] if _cmd_history.size() > 0 else "")
		if not to_copy.is_empty():
			DisplayServer.clipboard_set(to_copy)
		get_viewport().set_input_as_handled()
		return
	# Paste: Ctrl+V or Shift+Insert
	if (k.ctrl_pressed and k.keycode == KEY_V) or (k.shift_pressed and k.keycode == KEY_INSERT):
		var clip := DisplayServer.clipboard_get().replace("\r\n", " ").replace("\n", " ").replace("\r", " ")
		if not clip.is_empty():
			_input_buf = _input_buf.substr(0, _cursor_pos) + clip + _input_buf.substr(_cursor_pos)
			_cursor_pos += clip.length()
			_reset_blink()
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

	if _confirm_quit:
		var ans := raw_text.strip_edges().to_lower()
		_lines.append("[color=lime]%s[/color][b]%s[/b]" % [prompt_str, _escape_bbcode(raw_text.strip_edges())])
		_input_buf = ""
		_cursor_pos = 0
		_confirm_quit = false
		if ans == "y" or ans == "yes":
			get_tree().quit()
			return
		_append_log("[color=gray]exit cancelled.[/color]")
		return

	var expanded := _expand_alias(raw_text)
	var parsed := CommandParser.parse_command(expanded, RunState.char_limit, RunState.end_turn_keyword)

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
			_append_log("s, st [-i|-e], inv, cat <code>, bios, @enter <back|left|right>, @slotroom, @debugslots, @flip, @quit")
		"st":
			if args.has("-i"):
				_append_log("HP:%d/%d ATK:%d LIM:%d" % [RunState.hp, RunState.max_hp, RunState.base_atk, RunState.char_limit])
			elif args.has("-e"):
				_append_log("enemy: none")
			else:
				_append_log("F%d-R%d | HP %d/%d" % [RunState.current_floor, RunState.current_room_idx + 1, RunState.hp, RunState.max_hp])
		"inv", "inventar":
			var it_str := ", ".join(RunState.inventory_codes) if not RunState.inventory_codes.is_empty() else "none"
			var pk_parts: Array[String] = []
			for pk in RunState.pickup_counts.keys():
				pk_parts.append("%sx%d" % [str(pk), int(RunState.pickup_counts[pk])])
			var pk_str := ", ".join(pk_parts) if not pk_parts.is_empty() else "none"
			_append_log("[color=yellow]items:[/color] %s | [color=aqua]pickups:[/color] %s | [color=lime]coins: %d[/color]" % [it_str, pk_str, RunState.money])
		"cat", "inspect":
			if args.is_empty():
				_append_log("[color=yellow]usage: cat <code> (items: %d, pickups: %d, enemies: %d)[/color]" % [GameDB.items.size(), GameDB.pickups.size(), GameDB.enemies.size()])
			else:
				var q := str(args[0]).to_lower()
				var it := GameDB.get_item_by_code(q)
				var pk := GameDB.get_pickup_by_code(q)
				var en := GameDB.get_enemy_by_id_or_tag(q)
				if it != null:
					_append_log("[color=lime]%s[/color] (%s) — %s" % [it.code, it.display_name_key, it.description_key])
				elif pk != null:
					_append_log("[color=aqua]%s[/color] — %s" % [pk.code, pk.display_name_key])
				elif en != null:
					_append_log("[color=red]%s[/color] (HP:%d ATK:%d) — %s" % [en.display_name_key, en.max_hp, en.base_atk, en.rule_description_key])
				else:
					_append_log("[color=red]unknown code '%s'[/color]" % q)
		"use", "*use":
			var target_code := ""
			for a in args:
				var s := str(a).to_lower()
				if s != "-i":
					target_code = s
					break
			if target_code.is_empty():
				_append_log("[color=yellow]usage: *use <code> (med, key, pick, bmb, ptr)[/color]")
			else:
				var res := RunState.use_pickup(target_code)
				var col := "lime" if bool(res.get("ok", false)) else "red"
				_append_log("[color=%s]%s[/color]" % [col, str(res.get("msg", ""))])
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
		"q:", "exit", "quit", "@quit", "@exit":
			_confirm_quit = true
			_append_log("[color=yellow]Are you sure you want to exit? (y/n)[/color]")
		"@flip":
			var tab := get_tree().root.find_child("Tablet3D", true, false)
			if tab and tab.has_method("toggle_flip"):
				tab.toggle_flip()
		"bios", "@bios":
			_set_bios_open(true)
		"@enter", "enter":
			_handle_enter_door(args)
		"@debugslots":
			var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
			if stage3d and stage3d.has_method("toggle_debug_slots"):
				var res: Dictionary = stage3d.toggle_debug_slots()
				var state := "ON" if bool(res.get("visible", false)) else "OFF"
				_append_log("[color=yellow]debug slots: %s (%d slots)[/color]" % [state, int(res.get("count", 0))])
			else:
				_append_log("[color=red]RoomStage3D not found[/color]")
		"@regenslots":
			var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
			if stage3d and stage3d.has_method("regenerate_slots"):
				var sv := int(args[0]) if (args.size() >= 1 and str(args[0]).is_valid_int()) else -1
				var res: Dictionary = stage3d.regenerate_slots(sv)
				_append_log("[color=cyan]regenslots -> total=%d (manual=%d, auto=%d)[/color]" % [int(res.get("total", 0)), int(res.get("manual", 0)), int(res.get("auto", 0))])
			else:
				_append_log("[color=red]RoomStage3D not found[/color]")
		"@regenfill", "@slotroom":
			var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
			var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
			var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
			if stage2d: stage2d.visible = false
			if r3d_cont: r3d_cont.visible = true
			if stage3d and stage3d.has_method("generate_slot_room"):
				var sv := int(args[0]) if (args.size() >= 1 and str(args[0]).is_valid_int()) else -1
				var res: Dictionary = stage3d.generate_slot_room(sv)
				var val: Dictionary = res.get("validation", {})
				_append_log("[color=lime]slotroom seed=%d placed=%d (+%d surface)[/color]" % [int(res.get("seed", 0)), int(res.get("placed", 0)), int(res.get("child_slots", 0))])
				_append_log("[color=cyan]%s[/color]" % str(val.get("summary", "")))
				for iss in val.get("issues", []):
					_append_log("[color=orange]  - %s[/color]" % str(iss))
			else:
				_append_log("[color=red]RoomStage3D not found[/color]")
		"@validate":
			var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
			if stage3d and stage3d.has_method("get_last_validation"):
				var val: Dictionary = stage3d.get_last_validation()
				if val.is_empty():
					_append_log("[color=yellow]run @slotroom first[/color]")
				else:
					_append_log("[color=cyan]%s[/color]" % str(val.get("summary", "")))
					for iss in val.get("issues", []):
						_append_log("[color=orange]  - %s[/color]" % str(iss))
		"@testroom":
			var theme_arg := ""
			var seed_val := -1
			for a in args:
				var s := str(a).to_lower()
				if s.is_valid_int():
					seed_val = int(s)
				else:
					theme_arg = s
			if theme_arg == "2d":
				var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
				var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
				if r3d_cont: r3d_cont.visible = false
				if stage2d: stage2d.visible = true
				_append_log("[color=cyan]@testroom -> 2D stage[/color]")
				return
			_enter_3d_room(theme_arg, seed_val)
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
				var code := str(args[1]).to_lower()
				if RunState.add_item(code):
					_append_log("[color=magenta]+item: %s (HP:%d/%d ATK:%d LIM:%d)[/color]" % [code, RunState.hp, RunState.max_hp, RunState.base_atk, RunState.char_limit])
				elif RunState.add_pickup(code, 1):
					_append_log("[color=magenta]+pickup: %s[/color]" % code)
				else:
					_append_log("[color=red]unknown item/pickup '%s'[/color]" % code)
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

func _enter_3d_room(theme_arg: String, seed_val: int = -1) -> void:
	var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()
	var spec := RoomConnectivityGraph.generate_connected_room(rng, theme_arg)
	_current_room_spec = spec
	if stage2d: stage2d.visible = false
	if r3d_cont: r3d_cont.visible = true
	if stage3d and stage3d.has_method("generate_slot_room"):
		stage3d.generate_slot_room(seed_val, spec)
	elif stage3d and stage3d.has_method("apply_room_spec"):
		stage3d.apply_room_spec(spec)
	AudioManager.play_sfx("door_open")
	var theme_music := {
		"liminal_office": "explore",
		"tiled_corridor": "explore_alt",
		"overgrown_shop": "shop_nyanbert",
		"brick_bunker": "combat_boss",
		"bsod_closet": "combat_heavy",
		"liminal_bedroom": "explore_alt",
		"retro_diner": "shop_nyanbert",
		"mystic_cave": "combat_boss",
	}
	AudioManager.play_music(str(theme_music.get(spec["theme_id"], "explore")))
	var door_labels: Array[String] = []
	for d in spec.get("doors", []):
		door_labels.append("(%s) %s" % [str(d.get("wall", "")), _escape_bbcode(str(d.get("label", "")))])
	_append_log("[color=cyan]room: %s | doors: %s[/color]" % [spec["theme_id"], " | ".join(door_labels)])


func _handle_enter_door(args: Array) -> void:
	var doors: Array = _current_room_spec.get("doors", [])
	if doors.is_empty():
		_enter_3d_room("")
		return
	if args.is_empty():
		var opts: Array[String] = []
		for i in range(doors.size()):
			var d: Dictionary = doors[i]
			opts.append("%d:%s (%s)" % [i + 1, str(d.get("wall", "")), str(d.get("label", ""))])
		_append_log("[color=yellow]usage: @enter <back|left|right|1-%d> -> %s[/color]" % [doors.size(), ", ".join(opts)])
		return

	var q := str(args[0]).to_lower()
	var chosen: Dictionary = {}
	if q.is_valid_int():
		var idx := int(q) - 1
		if idx >= 0 and idx < doors.size():
			chosen = doors[idx]
	else:
		for d in doors:
			var wall := str(d.get("wall", "")).to_lower()
			var tgt := str(d.get("target_theme", "")).to_lower()
			if wall == q or tgt.contains(q):
				chosen = d
				break

	if chosen.is_empty():
		_append_log("[color=red]no door matching '%s'[/color]" % q)
		return
	if bool(chosen.get("locked", false)):
		AudioManager.play_sfx("door_locked")
		_append_log("[color=red]%s[/color]" % str(chosen.get("label", "LOCKED")))
		return

	AudioManager.stop_music()
	_enter_3d_room(str(chosen.get("target_theme", "")))


func _append_log(bbcode: String) -> void:
	_lines.append(bbcode)
	if _lines.size() > 80:
		_lines = _lines.slice(_lines.size() - 80)
	_redraw()

func _redraw() -> void:
	if not log_output:
		return
	if _bios_open:
		_redraw_bios()
		return
	var prompt_str: String = MODE_PROMPTS.get(current_mode, "user*>")
	var over := CommandParser.is_over_limit(_input_buf, RunState.char_limit) and not CommandParser.is_end_turn(_input_buf, RunState.end_turn_keyword)
	var input_col := "red" if over else "lime"
	var left_part := _escape_bbcode(_input_buf.substr(0, _cursor_pos))
	var right_part := _escape_bbcode(_input_buf.substr(_cursor_pos))
	var cursor := "|" if _cursor_on else " "
	var live_line := "[left][color=lime]%s[/color][color=%s][b]%s[/b][/color][color=white]%s[/color][color=%s][b]%s[/b][/color][/left]" % [
		prompt_str, input_col, left_part, cursor, input_col, right_part
	]
	log_output.text = "\n".join(_lines) + "\n" + live_line


func _set_bios_open(open_state: bool) -> void:
	_bios_open = open_state
	if screen_bg:
		screen_bg.color = BIOS_BG_COLOR if _bios_open else TERM_BG_COLOR
	_redraw()


func _bios_row_count() -> int:
	match _bios_tab:
		0: return 3 # Aspect Ratio, Music Volume, SFX Volume
		1: return 1 # End-Turn Keyword
		_: return 0 # Aliases list (read-only view for now)


func _handle_bios_input(k: InputEventKey) -> void:
	match k.keycode:
		KEY_F10, KEY_Q:
			_set_bios_open(false)
		KEY_1:
			_bios_tab = 0
			_bios_row = 0
			_redraw()
		KEY_2:
			_bios_tab = 1
			_bios_row = 0
			_redraw()
		KEY_3:
			_bios_tab = 2
			_bios_row = 0
			_redraw()
		KEY_TAB, KEY_BACKTAB, KEY_BRACKETRIGHT, KEY_PAGEDOWN:
			var step := BIOS_TABS.size() - 1 if (k.shift_pressed or k.keycode == KEY_BACKTAB) else 1
			_bios_tab = (_bios_tab + step) % BIOS_TABS.size()
			_bios_row = 0
			_redraw()
		KEY_BRACKETLEFT, KEY_PAGEUP:
			_bios_tab = (_bios_tab + BIOS_TABS.size() - 1) % BIOS_TABS.size()
			_bios_row = 0
			_redraw()
		KEY_UP:
			var rc := _bios_row_count()
			if rc > 0:
				_bios_row = (_bios_row - 1 + rc) % rc
				_redraw()
		KEY_DOWN:
			var rc := _bios_row_count()
			if rc > 0:
				_bios_row = (_bios_row + 1) % rc
				_redraw()
		KEY_LEFT:
			_bios_adjust(-1)
		KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER:
			_bios_adjust(1)


func _bios_adjust(dir: int) -> void:
	if _bios_tab == 0:
		if _bios_row == 0:
			Settings.set_aspect_mode("16:9" if Settings.aspect_mode == "4:3" else "4:3")
		elif _bios_row == 1:
			Settings.set_music_volume(Settings.music_volume + dir * 0.05)
		elif _bios_row == 2:
			Settings.set_sfx_volume(Settings.sfx_volume + dir * 0.05)
	elif _bios_tab == 1 and _bios_row == 0:
		var idx := Settings.END_TURN_OPTIONS.find(Settings.end_turn_key)
		if idx < 0:
			idx = 0
		idx = (idx + dir + Settings.END_TURN_OPTIONS.size()) % Settings.END_TURN_OPTIONS.size()
		Settings.set_end_turn_key(Settings.END_TURN_OPTIONS[idx])
	_redraw()


func _bios_slider(val: float) -> String:
	var n := int(round(clampf(val, 0.0, 1.0) * 14.0))
	return "[lb]%s%s] %3d%%" % ["=".repeat(n), "-".repeat(14 - n), int(round(val * 100.0))]


func _redraw_bios() -> void:
	var out: Array[String] = []
	out.append("[left][color=yellow][b]=== PARABOLAN BIOS SETUP ===[/b][/color]")

	var tab_parts: Array[String] = []
	for i in range(BIOS_TABS.size()):
		if i == _bios_tab:
			tab_parts.append("[color=yellow][b]%d:*%s*[/b][/color]" % [i + 1, BIOS_TABS[i]])
		else:
			tab_parts.append("[color=#7aa2f7]%d:%s[/color]" % [i + 1, BIOS_TABS[i]])
	out.append("  ".join(tab_parts))
	out.append("[color=#3b5998]------------------------------------------------[/color]")

	if _bios_tab == 0:
		var rows := [
			["Aspect Ratio ", "< %s >" % Settings.aspect_mode],
			["Music Volume ", _bios_slider(Settings.music_volume)],
			["SFX Volume   ", _bios_slider(Settings.sfx_volume)],
		]
		for i in range(rows.size()):
			var sel := (i == _bios_row)
			var pref := "> " if sel else "  "
			var col := "yellow" if sel else "#c0d6ff"
			var vcol := "aqua" if sel else "#88b4ff"
			out.append("[color=%s]%s%s[/color]  [color=%s][b]%s[/b][/color]" % [col, pref, rows[i][0], vcol, rows[i][1]])
	elif _bios_tab == 1:
		var sel := (_bios_row == 0)
		var col := "yellow" if sel else "#c0d6ff"
		out.append("[color=%s]%sEnd-Turn Key [/color]  [color=aqua][b]< %s >[/b][/color]" % [col, "> " if sel else "  ", Settings.end_turn_key])
		out.append("")
		out.append("[color=#9ab4e8]Copy/Paste : Ctrl+C/Ins | Ctrl+V/Shift+Ins[/color]")
		out.append("[color=#9ab4e8]Zoom Text  : Ctrl+Shift +/-  | Flip: @flip[/color]")
	else:
		out.append("[color=#9ab4e8]Command Aliases (user://settings.cfg):[/color]")
		for k in Settings.aliases.keys():
			out.append("  [color=aqua]%s[/color] -> [color=#c0d6ff]%s[/color]" % [str(k), str(Settings.aliases[k])])

	out.append("[color=#3b5998]------------------------------------------------[/color]")
	out.append("[color=#7aa2f7]1-3/PgUpDn:Page  Up/Dn:Row  Lt/Rt:Adjust  Esc:Exit[/color][/left]")
	log_output.text = "\n".join(out)

func adjust_font_size(delta: int) -> void:
	_font_size = clampi(_font_size + delta, MIN_FONT_SIZE, MAX_FONT_SIZE)
	if log_output:
		log_output.add_theme_font_size_override("normal_font_size", _font_size)
		log_output.add_theme_font_size_override("bold_font_size", _font_size)

func _expand_alias(text: String) -> String:
	var trimmed := text.strip_edges()
	if trimmed.is_empty():
		return text
	var parts := trimmed.split(" ", false)
	if parts.is_empty():
		return text
	var first := parts[0].to_lower()
	if Settings.aliases.has(first):
		parts[0] = str(Settings.aliases[first])
		return " ".join(parts)
	return text

func _escape_bbcode(s: String) -> String:
	return s.replace("[", "[lb]")
