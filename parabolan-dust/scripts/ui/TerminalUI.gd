extends Control

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")
const IntroSequenceData = preload("res://scripts/data/IntroSequenceData.gd")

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

enum StartupPhase { NONE, OS_SELECT, INTRO_PLAYING, DVD_SCREENSAVER, STARTUP_MENU }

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
var _startup_phase: int = StartupPhase.OS_SELECT
var _os_row: int = 0
var _menu_row: int = 0
var _intro_is_rare: bool = false
var _intro_beats: Array[Dictionary] = []
var _intro_beat_idx: int = 0
var _intro_elapsed: float = 0.0
var _intro_logo_shown: bool = false
var _intro_skip_used: bool = false
var _is_tablet_fullscreen: bool = false
var _intro_logo_rect: TextureRect = null
var _press_any_lbl: Label = null
var _sel_pulse_time: float = 0.0
var _sel_redraw_accum: float = 0.0
var _dvd_vel: Vector2 = Vector2(115.0, 82.0)
var _dvd_color_idx: int = 0
const DVD_COLORS: Array[Color] = [
	Color(1.0, 1.0, 1.0, 1.0),
	Color(0.30, 1.0, 0.45, 1.0),
	Color(0.25, 0.90, 1.0, 1.0),
	Color(1.0, 0.85, 0.25, 1.0),
	Color(1.0, 0.35, 0.72, 1.0),
	Color(0.72, 0.48, 1.0, 1.0),
	Color(1.0, 0.50, 0.22, 1.0),
]

const MIN_FONT_SIZE: int = 12
const MAX_FONT_SIZE: int = 32

func _ready() -> void:
	if log_output:
		var sb := log_output.get_v_scroll_bar()
		if sb:
			sb.visible = false
			sb.modulate.a = 0.0
			sb.scale = Vector2.ZERO
	_cmd_history = Settings.cmd_history.duplicate()
	Settings.aspect_changed.connect(_on_aspect_changed)
	call_deferred("_enter_os_select")

func _process(delta: float) -> void:
	_cursor_timer += delta
	if _cursor_timer >= 0.45:
		_cursor_timer = 0.0
		_cursor_on = not _cursor_on
		if not _bios_open and _startup_phase == StartupPhase.NONE:
			_redraw()
	if _startup_phase == StartupPhase.INTRO_PLAYING and not _bios_open:
		_tick_intro(delta)
	elif _startup_phase == StartupPhase.DVD_SCREENSAVER and not _bios_open:
		_tick_dvd(delta)
	elif (_startup_phase == StartupPhase.OS_SELECT or _startup_phase == StartupPhase.STARTUP_MENU) and not _bios_open:
		_sel_pulse_time += delta
		_sel_redraw_accum += delta
		if _sel_redraw_accum >= 0.05:
			_sel_redraw_accum = 0.0
			_redraw()

func _toggle_window_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _startup_phase == StartupPhase.INTRO_PLAYING and not _bios_open:
			if not _intro_skip_used:
				_intro_skip_used = true
				_finish_intro_sequence()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var k := event as InputEventKey
	if not k.echo and k.keycode == KEY_F11:
		_toggle_window_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if (_bios_open or _startup_phase != StartupPhase.NONE) and not k.echo and not k.ctrl_pressed and not k.alt_pressed and (k.keycode == KEY_F or k.physical_keycode == KEY_F):
		_toggle_window_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if _bios_open:
		if k.keycode == KEY_ESCAPE and not k.echo:
			_set_bios_open(false)
			get_viewport().set_input_as_handled()
			return
		_handle_bios_input(k)
		get_viewport().set_input_as_handled()
		return
	if _startup_phase != StartupPhase.NONE:
		_handle_startup_input(k)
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
				AudioManager.play_sfx("key_type", 0.08, 0.09)
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_DELETE:
			if _cursor_pos < _input_buf.length():
				_input_buf = _input_buf.substr(0, _cursor_pos) + _input_buf.substr(_cursor_pos + 1)
				AudioManager.play_sfx("key_type", 0.08, 0.09)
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
				AudioManager.play_sfx("key_type", 0.08, 0.09)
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
			_quit_with_sound()
			return
		_append_log("[color=gray]exit cancelled.[/color]")
		return

	var expanded := _expand_alias(raw_text)
	var parsed := CommandParser.parse_command(expanded, RunState.char_limit, RunState.end_turn_keyword)

	if not parsed["ok"] and parsed["type"] == "over_limit":
		AudioManager.play_sfx("over_limit")
		_append_log("[color=red][BLOCKED] %s Remove %d chars.[/color]" % [parsed["error"], parsed["excess"]])
		return

	AudioManager.play_sfx("key_enter", 0.04, 0.12)

	var trimmed_cmd := raw_text.strip_edges()
	_lines.append("[color=lime]%s[/color][b]%s[/b]" % [prompt_str, _escape_bbcode(trimmed_cmd)])
	if not trimmed_cmd.is_empty():
		var existing_idx := _cmd_history.find(trimmed_cmd)
		if existing_idx >= 0:
			_cmd_history.remove_at(existing_idx)
		_cmd_history.append(trimmed_cmd)
		Settings.record_cmd_history(trimmed_cmd)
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
				var ok := bool(res.get("ok", false))
				if ok:
					if target_code == "med":
						AudioManager.play_sfx("heal_med", 0.04)
					elif target_code == "bmb":
						AudioManager.play_sfx("bomb_explode", 0.04)
				var col := "lime" if ok else "red"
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
		"@rareintro":
			_start_intro_sequence(true)
		"@intro":
			_start_intro_sequence(false)
		"@menu":
			_enter_startup_menu()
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
	AudioManager.play_sfx("footstep", 0.06)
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
	if _startup_phase == StartupPhase.OS_SELECT:
		_redraw_os_select()
		return
	if _startup_phase == StartupPhase.STARTUP_MENU:
		_redraw_startup_menu()
		return
	if _startup_phase == StartupPhase.DVD_SCREENSAVER:
		log_output.text = ""
		return
	if _startup_phase == StartupPhase.INTRO_PLAYING:
		log_output.text = "[left]" + "\n".join(_lines) + "[/left]"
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
	if k.keycode == KEY_TAB or k.physical_keycode == KEY_TAB or k.keycode == KEY_BACKTAB:
		if k.echo:
			return
		var step := BIOS_TABS.size() - 1 if (k.shift_pressed or k.keycode == KEY_BACKTAB) else 1
		_bios_tab = (_bios_tab + step) % BIOS_TABS.size()
		_bios_row = 0
		AudioManager.play_sfx("menu_move", 0.05, 0.10)
		_redraw()
		return
	match k.keycode:
		KEY_F10, KEY_Q:
			AudioManager.play_sfx("menu_select", 0.04, 0.11)
			_set_bios_open(false)
		KEY_1:
			_bios_tab = 0
			_bios_row = 0
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_2:
			_bios_tab = 1
			_bios_row = 0
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_3:
			_bios_tab = 2
			_bios_row = 0
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_BRACKETRIGHT, KEY_PAGEDOWN:
			_bios_tab = (_bios_tab + 1) % BIOS_TABS.size()
			_bios_row = 0
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_BRACKETLEFT, KEY_PAGEUP:
			_bios_tab = (_bios_tab + BIOS_TABS.size() - 1) % BIOS_TABS.size()
			_bios_row = 0
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_UP:
			var rc := _bios_row_count()
			if rc > 0:
				_bios_row = (_bios_row - 1 + rc) % rc
				AudioManager.play_sfx("menu_move", 0.05, 0.10)
				_redraw()
		KEY_DOWN:
			var rc := _bios_row_count()
			if rc > 0:
				_bios_row = (_bios_row + 1) % rc
				AudioManager.play_sfx("menu_move", 0.05, 0.10)
				_redraw()
		KEY_LEFT:
			AudioManager.play_sfx("menu_select", 0.05, 0.10)
			_bios_adjust(-1)
		KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			AudioManager.play_sfx("menu_select", 0.05, 0.10)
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
	out.append("[color=#7aa2f7]Tab/1-3:Page  Up/Dn:Row  Lt/Rt:Adjust  Esc:Exit[/color][/left]")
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


var _fullscreen_tween: Tween = null


func is_startup_active() -> bool:
	return _startup_phase != StartupPhase.NONE

func _ensure_fullscreen_overlay() -> TextureRect:
	if not is_inside_tree():
		return null
	var game_cont := get_tree().root.find_child("GameContainer", true, false) as Control
	if game_cont == null:
		return null
	var existing := game_cont.get_node_or_null("FullscreenScreen") as TextureRect
	if existing != null:
		return existing
	var tr := TextureRect.new()
	tr.name = "FullscreenScreen"
	tr.mouse_filter = Control.MOUSE_FILTER_STOP
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.texture = get_viewport().get_texture()
	var sh := load("res://assets/shaders/crt_intro.gdshader") as Shader
	if sh:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("crt_strength", 1.0)
		tr.material = mat
	game_cont.add_child(tr)
	return tr


func _get_fullscreen_vp_size() -> Vector2i:
	return Vector2i(960, 540) if Settings.aspect_mode == "16:9" else Vector2i(720, 540)


func _apply_tablet_container_anchors(cont: Control) -> void:
	if cont == null:
		return
	if Settings.aspect_mode == "16:9":
		cont.anchor_left = 0.22
		cont.anchor_top = 0.50
		cont.anchor_right = 0.78
		cont.anchor_bottom = 1.02
	else:
		cont.anchor_left = 0.14
		cont.anchor_top = 0.52
		cont.anchor_right = 0.86
		cont.anchor_bottom = 1.02


func _get_overlay_docked_anchors() -> Array[float]:
	if Settings.aspect_mode == "16:9":
		return [0.28, 0.56, 0.72, 0.94]
	return [0.22, 0.58, 0.78, 0.94]


func _on_aspect_changed(_new_ratio: float, _mode_name: String) -> void:
	if not is_inside_tree():
		return
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	_apply_tablet_container_anchors(cont)
	var term_vp := get_viewport() as SubViewport
	if term_vp and _is_tablet_fullscreen:
		term_vp.size = _get_fullscreen_vp_size()
	_redraw()


func _set_tablet_fullscreen(up: bool, instant: bool = false, lower_duration: float = 2.4) -> void:
	if not is_inside_tree():
		return
	_is_tablet_fullscreen = up
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	var overlay := _ensure_fullscreen_overlay()
	var term_vp := get_viewport() as SubViewport
	_apply_tablet_container_anchors(cont)
	if overlay == null:
		return
	if _fullscreen_tween and _fullscreen_tween.is_valid():
		_fullscreen_tween.kill()
	var smat := overlay.material as ShaderMaterial
	var docked := _get_overlay_docked_anchors()
	if up:
		if term_vp:
			term_vp.size = _get_fullscreen_vp_size()
		var already_full := overlay.visible and overlay.anchor_top <= 0.01 and overlay.modulate.a >= 0.99
		overlay.visible = true
		if instant or already_full:
			overlay.anchor_left = 0.0
			overlay.anchor_top = 0.0
			overlay.anchor_right = 1.0
			overlay.anchor_bottom = 1.0
			overlay.modulate.a = 1.0
			if smat:
				smat.set_shader_parameter("crt_strength", 1.0)
			if cont:
				cont.visible = false
			return
		overlay.anchor_left = docked[0]
		overlay.anchor_top = docked[1]
		overlay.anchor_right = docked[2]
		overlay.anchor_bottom = docked[3]
		overlay.modulate.a = 0.0
		if smat:
			smat.set_shader_parameter("crt_strength", 0.0)
		var tw := overlay.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_fullscreen_tween = tw
		tw.tween_property(overlay, "anchor_left", 0.0, 0.65)
		tw.tween_property(overlay, "anchor_top", 0.0, 0.65)
		tw.tween_property(overlay, "anchor_right", 1.0, 0.65)
		tw.tween_property(overlay, "anchor_bottom", 1.0, 0.65)
		tw.tween_property(overlay, "modulate:a", 1.0, 0.25)
		if smat:
			tw.tween_method(func(v: float) -> void: smat.set_shader_parameter("crt_strength", v), 0.0, 1.0, 0.65)
		tw.chain().tween_callback(func() -> void:
			if cont:
				cont.visible = false
		)
	else:
		if term_vp:
			term_vp.size = Vector2i(560, 280)
		if cont:
			cont.visible = true
		if instant or not overlay.visible:
			_apply_tablet_container_anchors(cont)
			overlay.visible = false
			return
		# Seamless black-screen -> 3D tablet transition:
		# Start Tablet3DContainer full-rect so the 3D tablet lowers from center without clipping,
		# while crossfading the flat overlay out into the live 3D tablet.
		var tgt_l := 0.22 if Settings.aspect_mode == "16:9" else 0.14
		var tgt_t := 0.50 if Settings.aspect_mode == "16:9" else 0.52
		var tgt_r := 0.78 if Settings.aspect_mode == "16:9" else 0.86
		var tgt_b := 1.02
		if cont:
			cont.anchor_left = 0.0
			cont.anchor_top = 0.0
			cont.anchor_right = 1.0
			cont.anchor_bottom = 1.0
		var tab := get_tree().root.find_child("Tablet3D", true, false)
		if tab and tab.has_method("play_lower_from_fullscreen"):
			tab.play_lower_from_fullscreen(lower_duration)
		overlay.visible = true
		overlay.modulate.a = 1.0
		var fade_dur := minf(0.45, lower_duration * 0.25)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_fullscreen_tween = tw
		if cont:
			tw.tween_property(cont, "anchor_left", tgt_l, lower_duration)
			tw.tween_property(cont, "anchor_top", tgt_t, lower_duration)
			tw.tween_property(cont, "anchor_right", tgt_r, lower_duration)
			tw.tween_property(cont, "anchor_bottom", tgt_b, lower_duration)
		tw.tween_property(overlay, "modulate:a", 0.0, fade_dur)
		if smat:
			tw.tween_method(func(v: float) -> void: smat.set_shader_parameter("crt_strength", v), 1.0, 0.0, fade_dur)
		tw.chain().tween_callback(func() -> void:
			overlay.visible = false
		)


func _ensure_black_reveal() -> ColorRect:
	if not is_inside_tree():
		return null
	var game_cont := get_tree().root.find_child("GameContainer", true, false) as Control
	if game_cont == null:
		return null
	var existing := game_cont.get_node_or_null("BlackReveal") as ColorRect
	if existing != null:
		return existing
	var cr := ColorRect.new()
	cr.name = "BlackReveal"
	cr.color = Color(0.0, 0.0, 0.0, 0.0)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.visible = false
	var tab_cont := game_cont.get_node_or_null("Tablet3DContainer")
	game_cont.add_child(cr)
	if tab_cont != null:
		game_cont.move_child(cr, tab_cont.get_index())
	return cr


func _play_black_reveal(fade_dur: float = 2.2) -> void:
	var cr := _ensure_black_reveal()
	if cr == null:
		return
	cr.visible = true
	cr.color = Color(0.0, 0.0, 0.0, 1.0)
	var tw := cr.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cr, "color:a", 0.0, fade_dur)
	tw.tween_callback(func() -> void: cr.visible = false)


func _ensure_intro_logo() -> TextureRect:
	if _intro_logo_rect == null:
		_intro_logo_rect = TextureRect.new()
		_intro_logo_rect.name = "IntroLogo"
		_intro_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_intro_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_intro_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_intro_logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var sh := load("res://assets/shaders/logo_mask_tint.gdshader") as Shader
		if sh != null:
			var smat := ShaderMaterial.new()
			smat.shader = sh
			smat.set_shader_parameter("tint_color", Color(1.0, 1.0, 1.0, 1.0))
			_intro_logo_rect.material = smat
		var tex: Texture2D = null
		if ResourceLoader.exists(IntroSequenceData.LOGO_PATH):
			tex = load(IntroSequenceData.LOGO_PATH) as Texture2D
		if tex == null:
			var abs_logo := ProjectSettings.globalize_path(IntroSequenceData.LOGO_PATH)
			if FileAccess.file_exists(abs_logo):
				var img := Image.load_from_file(abs_logo)
				if img != null:
					tex = ImageTexture.create_from_image(img)
		if tex != null:
			_intro_logo_rect.texture = tex
		add_child(_intro_logo_rect)
	return _intro_logo_rect


func _set_logo_tint(col: Color) -> void:
	if _intro_logo_rect == null:
		return
	var smat := _intro_logo_rect.material as ShaderMaterial
	if smat != null:
		smat.set_shader_parameter("tint_color", col)
		_intro_logo_rect.modulate = Color(1.0, 1.0, 1.0, _intro_logo_rect.modulate.a)
	else:
		_intro_logo_rect.modulate = col


func _ensure_press_any_label() -> Label:
	if _press_any_lbl == null:
		_press_any_lbl = Label.new()
		_press_any_lbl.name = "PressAnyKey"
		_press_any_lbl.text = "press any key to start"
		_press_any_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_press_any_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_press_any_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_press_any_lbl.set_anchors_preset(Control.PRESET_CENTER)
		_press_any_lbl.offset_left = -200.0
		_press_any_lbl.offset_top = -14.0
		_press_any_lbl.offset_right = 200.0
		_press_any_lbl.offset_bottom = 14.0
		var f := load("res://assets/fonts/consolab.ttf") as Font
		if f != null:
			_press_any_lbl.add_theme_font_override("font", f)
		_press_any_lbl.add_theme_font_size_override("font_size", 13)
		_press_any_lbl.add_theme_color_override("font_color", Color(0.82, 0.92, 0.85, 0.88))
		_press_any_lbl.visible = false
		add_child(_press_any_lbl)
	return _press_any_lbl


func _show_press_any_label(show_lbl: bool) -> void:
	if show_lbl:
		var l := _ensure_press_any_label()
		l.visible = true
	elif _press_any_lbl != null:
		_press_any_lbl.visible = false


func _show_intro_logo(show_logo: bool) -> void:
	if show_logo:
		var lr := _ensure_intro_logo()
		lr.set_anchors_preset(Control.PRESET_CENTER)
		lr.offset_left = -340.0
		lr.offset_top = -42.5
		lr.offset_right = 340.0
		lr.offset_bottom = 42.5
		_set_logo_tint(Color(1.0, 1.0, 1.0, 1.0))
		lr.modulate = Color(1.0, 1.0, 1.0, 0.0)
		lr.visible = true
		var tw := lr.create_tween()
		tw.tween_property(lr, "modulate:a", 1.0, 1.2)
	elif _intro_logo_rect != null:
		_intro_logo_rect.visible = false


func _reset_tablet_if_present() -> void:
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab and tab.has_method("reset_tablet_state"):
		tab.reset_tablet_state()


func _enter_dvd_screensaver() -> void:
	_startup_phase = StartupPhase.DVD_SCREENSAVER
	_sel_pulse_time = 0.0
	_lines.clear()
	_reset_tablet_if_present()
	_prepare_menu_backdrop()
	_play_black_reveal(2.2)
	_set_tablet_fullscreen(false, false, 2.6)
	AudioManager.play_music("main_menu", 0.75, true)
	var lr := _ensure_intro_logo()
	lr.set_anchors_preset(Control.PRESET_TOP_LEFT)
	lr.size = Vector2(360.0, 45.0)
	var vp_size := Vector2(560.0, 280.0)
	lr.position = (vp_size - lr.size) * 0.5
	_dvd_color_idx = 0
	lr.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_set_logo_tint(DVD_COLORS[_dvd_color_idx])
	lr.visible = true
	_dvd_vel = Vector2(95.0, 72.0)
	_show_press_any_label(true)
	_redraw()


func _tick_dvd(delta: float) -> void:
	_sel_pulse_time += delta
	if _press_any_lbl != null and _press_any_lbl.visible:
		_press_any_lbl.modulate.a = 0.45 + 0.55 * (0.5 - 0.5 * cos(_sel_pulse_time * 2.6))
	if _intro_logo_rect == null or not _intro_logo_rect.visible:
		return
	var bounds := size
	if bounds.x < 10.0 or bounds.y < 10.0:
		bounds = Vector2(560.0, 280.0)
	var pos := _intro_logo_rect.position + _dvd_vel * delta
	var sz := _intro_logo_rect.size
	var bounced := false
	if pos.x <= 0.0:
		pos.x = 0.0
		_dvd_vel.x = absf(_dvd_vel.x)
		bounced = true
	elif pos.x + sz.x >= bounds.x:
		pos.x = maxf(bounds.x - sz.x, 0.0)
		_dvd_vel.x = -absf(_dvd_vel.x)
		bounced = true
	if pos.y <= 0.0:
		pos.y = 0.0
		_dvd_vel.y = absf(_dvd_vel.y)
		bounced = true
	elif pos.y + sz.y >= bounds.y:
		pos.y = maxf(bounds.y - sz.y, 0.0)
		_dvd_vel.y = -absf(_dvd_vel.y)
		bounced = true
	_intro_logo_rect.position = pos
	if bounced:
		_dvd_color_idx = (_dvd_color_idx + 1) % DVD_COLORS.size()
		_set_logo_tint(DVD_COLORS[_dvd_color_idx])


func _format_list_row(index: int, label_text: String, is_selected: bool) -> String:
	if is_selected:
		var pulse := 0.5 - 0.5 * cos(_sel_pulse_time * 2.2)
		var col_hex := Color(0.25, 0.95, 0.35).lerp(Color(1.0, 1.0, 1.0), pulse).to_html(false)
		return "[font_size=%d][color=#%s]> %d) %s[/color][/font_size]" % [_font_size + 1, col_hex, index + 1, label_text]
	return "  %d) %s" % [index + 1, label_text]


func _enter_os_select() -> void:
	_startup_phase = StartupPhase.OS_SELECT
	_os_row = 0
	_sel_pulse_time = 0.0
	_reset_tablet_if_present()
	var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
	if stage2d:
		stage2d.visible = false
	_prepare_menu_backdrop()
	_show_intro_logo(false)
	_show_press_any_label(false)
	_set_tablet_fullscreen(true, true)
	AudioManager.play_music("pc_boot", 0.15, true)
	_redraw()


func _redraw_os_select() -> void:
	var out: Array[String] = []
	for i in range(IntroSequenceData.OS_OPTIONS.size()):
		var opt: Dictionary = IntroSequenceData.OS_OPTIONS[i]
		out.append(_format_list_row(i, str(opt["label"]), i == _os_row))
	log_output.text = "[left]" + "\n".join(out) + "[/left]"


func _start_intro_sequence(is_rare: bool) -> void:
	_startup_phase = StartupPhase.INTRO_PLAYING
	_intro_is_rare = is_rare
	_intro_beat_idx = 0
	_intro_elapsed = 0.0
	_intro_logo_shown = false
	_intro_skip_used = false
	_lines.clear()
	_show_intro_logo(false)
	_set_tablet_fullscreen(true, false)
	var track := IntroSequenceData.RARE_TRACK if is_rare else IntroSequenceData.NORMAL_TRACK
	_intro_beats = IntroSequenceData.RARE_BEATS if is_rare else IntroSequenceData.NORMAL_BEATS
	AudioManager.play_music(track, 0.25, false)
	_redraw()
	_tick_intro(0.0)


func _tick_intro(delta: float) -> void:
	_intro_elapsed += delta
	var music_pos := AudioManager.get_music_position()
	var t := music_pos if music_pos > 0.05 else _intro_elapsed
	var changed := false
	while _intro_beat_idx < _intro_beats.size():
		var beat: Dictionary = _intro_beats[_intro_beat_idx]
		if t >= float(beat.get("time", 0.0)):
			if bool(beat.get("clear", false)):
				_lines.clear()
			_lines.append(IntroSequenceData.format_line(str(beat.get("text", ""))))
			_intro_beat_idx += 1
			changed = true
		else:
			break
	if not _intro_logo_shown and t >= IntroSequenceData.LOGO_SHOW_TIME:
		_intro_logo_shown = true
		_lines.clear()
		_show_intro_logo(true)
		changed = true
	if t >= IntroSequenceData.LOGO_LOWER_TIME:
		_finish_intro_sequence()
		return
	if changed:
		if _lines.size() > 80:
			_lines = _lines.slice(_lines.size() - 80)
		_redraw()


func _finish_intro_sequence() -> void:
	_enter_dvd_screensaver()


func _enter_startup_menu() -> void:
	_startup_phase = StartupPhase.STARTUP_MENU
	_menu_row = 0
	_sel_pulse_time = 0.0
	_show_intro_logo(false)
	_show_press_any_label(false)
	_prepare_menu_backdrop()
	if _is_tablet_fullscreen:
		_play_black_reveal(2.2)
		_set_tablet_fullscreen(false, false, 2.6)
	AudioManager.play_music("main_menu", 0.75, true)
	_redraw()


func _prepare_menu_backdrop() -> void:
	if not is_inside_tree():
		return
	var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	if stage2d:
		stage2d.visible = false
	if r3d_cont:
		r3d_cont.visible = true
	if stage3d and _current_room_spec.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var spec := RoomConnectivityGraph.generate_connected_room(rng, "")
		_current_room_spec = spec
		if stage3d.has_method("generate_slot_room"):
			stage3d.generate_slot_room(-1, spec)


func _redraw_startup_menu() -> void:
	var out: Array[String] = []
	for i in range(IntroSequenceData.STARTUP_MENU_ITEMS.size()):
		var item: Dictionary = IntroSequenceData.STARTUP_MENU_ITEMS[i]
		out.append(_format_list_row(i, str(item["label"]), i == _menu_row))
	log_output.text = "[left]" + "\n".join(out) + "[/left]"


func _begin_gameplay() -> void:
	_startup_phase = StartupPhase.NONE
	_reset_tablet_if_present()
	_show_intro_logo(false)
	_show_press_any_label(false)
	_lines.clear()
	_lines.append("[b]PARABOLAN DUST[/b]")
	_set_tablet_fullscreen(false, false)
	_redraw()
	call_deferred("_enter_3d_room", "")


func _activate_os_option(idx: int) -> void:
	if idx < 0 or idx >= IntroSequenceData.OS_OPTIONS.size():
		return
	var action := str(IntroSequenceData.OS_OPTIONS[idx].get("action", "boot"))
	if action == "bios":
		_set_bios_open(true)
	else:
		_start_intro_sequence(Settings.consume_boot_intro_is_rare())


func _activate_startup_menu(idx: int) -> void:
	if idx < 0 or idx >= IntroSequenceData.STARTUP_MENU_ITEMS.size():
		return
	var id := str(IntroSequenceData.STARTUP_MENU_ITEMS[idx].get("id", ""))
	match id:
		"new_game", "continue", "saves":
			_begin_gameplay()
		"bios":
			_set_bios_open(true)
		"quit":
			_quit_with_sound()


func _quit_with_sound() -> void:
	AudioManager.stop_music()
	AudioManager.play_sfx("pc_shutdown", 0.0)
	var t := get_tree().create_timer(0.45)
	t.timeout.connect(func() -> void: get_tree().quit())


func _handle_startup_input(k: InputEventKey) -> void:
	if _startup_phase == StartupPhase.OS_SELECT:
		var count := IntroSequenceData.OS_OPTIONS.size()
		match k.keycode:
			KEY_UP:
				_os_row = (_os_row - 1 + count) % count
				_sel_pulse_time = 0.0
				AudioManager.play_sfx("menu_move", 0.05, 0.10)
				_redraw()
			KEY_DOWN:
				_os_row = (_os_row + 1) % count
				_sel_pulse_time = 0.0
				AudioManager.play_sfx("menu_move", 0.05, 0.10)
				_redraw()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_os_option(_os_row)
			KEY_1:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_os_option(0)
			KEY_2:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_os_option(1)
			KEY_3:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_os_option(2)
	elif _startup_phase == StartupPhase.INTRO_PLAYING:
		if not _intro_skip_used and not k.echo and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			_intro_skip_used = true
			_finish_intro_sequence()
	elif _startup_phase == StartupPhase.DVD_SCREENSAVER:
		if not k.echo:
			AudioManager.play_sfx("menu_select", 0.03, 0.12)
			_enter_startup_menu()
	elif _startup_phase == StartupPhase.STARTUP_MENU:
		var mcount := IntroSequenceData.STARTUP_MENU_ITEMS.size()
		match k.keycode:
			KEY_UP:
				_menu_row = (_menu_row - 1 + mcount) % mcount
				_sel_pulse_time = 0.0
				AudioManager.play_sfx("menu_move", 0.05, 0.10)
				_redraw()
			KEY_DOWN:
				_menu_row = (_menu_row + 1) % mcount
				_sel_pulse_time = 0.0
				AudioManager.play_sfx("menu_move", 0.05, 0.10)
				_redraw()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_startup_menu(_menu_row)
			KEY_1:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_startup_menu(0)
			KEY_2:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_startup_menu(1)
			KEY_3:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_startup_menu(2)
			KEY_4:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_startup_menu(3)
			KEY_5:
				AudioManager.play_sfx("menu_select", 0.03, 0.12)
				_activate_startup_menu(4)
