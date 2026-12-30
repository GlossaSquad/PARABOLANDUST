extends Control

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")
const IntroSequenceData = preload("res://scripts/data/IntroSequenceData.gd")
const GameplayLoop = preload("res://scripts/systems/GameplayLoop.gd")
const WorldFilesystem = preload("res://scripts/systems/WorldFilesystem.gd")
const MiniCodeInterpreter = preload("res://scripts/systems/MiniCodeInterpreter.gd")
const FnfRhythmBattleScript = preload("res://scripts/ui/FnfRhythmBattle.gd")
const DoorMinigame = preload("res://scripts/systems/DoorMinigame.gd")
const DoorBossChase = preload("res://scripts/systems/DoorBossChase.gd")
const Win95BsodDesktopScript = preload("res://scripts/ui/Win95BsodDesktop.gd")
const GameMakerMinigameScript = preload("res://scripts/ui/GameMakerMinigame.gd")
const PencilPaperBossScript = preload("res://scripts/ui/PencilPaperBoss.gd")
const PaperTerminalScript = preload("res://scripts/ui/PaperTerminal.gd")
const FlatHub3DScript = preload("res://scripts/rooms/FlatHub3D.gd")
const MeowbertTutorialOverlayScript = preload("res://scripts/ui/MeowbertTutorialOverlay.gd")
const RoomStage3DScript = preload("res://scripts/rooms/RoomStage3D.gd")

## Literal Unix-style inline console with Left/Right cursor traversal,
## Up/Down history, color-coded output, and instant @flip hook.

@onready var log_output: RichTextLabel = %LogOutput
@onready var screen_bg: ColorRect = get_node_or_null("ScreenBG")
var _term_shake_offset: Vector2 = Vector2.ZERO
var _term_base_bg_color: Color = Color(0.03, 0.04, 0.05, 1.0)
var _term_bg_captured: bool = false

const MODE_PROMPTS := {
	"world": "user*>",
	"attack": "user$>",
	"dialog": "user#>",
	"system": "user@>",
}

enum StartupPhase { NONE, DISCLAIMER, OS_SELECT, INTRO_PLAYING, DVD_SCREENSAVER, STARTUP_MENU }

const BIOS_TABS: Array[String] = ["DISPLAY & AUDIO", "CONTROLS", "ALIASES", "CREDITS"]
const TERM_BG_COLOR := Color(0.08, 0.08, 0.08, 1.0)
const BIOS_BG_COLOR := Color(0.05, 0.07, 0.055, 1.0)

var current_mode: String = "world"
var _lines: Array[String] = []
var _input_buf: String = ""
var _cursor_pos: int = 0
var _cmd_history: Array[String] = []
var _hist_idx: int = -1
var _starter_hint_cmds: int = 0
var _cursor_timer: float = 0.0
var _cursor_on: bool = true
var _font_size: int = 18
var _code_interp: MiniCodeInterpreter = MiniCodeInterpreter.new()
var _last_raw_submitted: String = ""
var _fnf_desktop_app: Control = null
var _bsod_desktop_app: Control = null
var _game_maker_app: Control = null
var _pencil_boss_overlay: Control = null
var _flat_hub_overlay: Control = null
enum TutPhase { OFF, LOOK, TALK, GEAR, FIGHT, HEAL, BACK, EXIT }

var _tutorial_overlay: Control = null
var _tut_phase: int = TutPhase.OFF
var _entering_freeroam: bool = false
var _tutorial_sub_done: bool = false
var _tut_meow_hp: int = 0
var _tut_meow_max_hp: int = 45
var _tut_meow_atk: int = 7
var _tut_turn_used: bool = false
var _tut_oil_used: bool = false
var _tut_damage_taken: bool = false
var _tut_gear_info_shown: bool = false
var _tut_block: int = 0
var _tut_fight_turn: int = 0
var _dialog_menu_active: bool = false
var _dialog_menu_row: int = 0
var _dialog_menu_header: Array[String] = []
var _dialog_menu_options: Array[Dictionary] = []
var _dialog_menu_is_tutorial: bool = false
var _ed_merge_active: bool = false
var _ed_merge_elapsed: float = 0.0
var _ed_merge_stage: int = 0
var _emma_boss_active: bool = false
var _emma_boss_attempts: int = 0
var _idle_seconds: float = 0.0
var _owo_active: bool = false
var _owo_blink_timer: float = 0.0
var _owo_is_uwu: bool = false
var _owo_face_mode: String = "owo"
var _owo_idle_is_gwg: bool = false
var _owo_rect: TextureRect = null
var _owo_tex: Texture2D = null
var _uwu_tex: Texture2D = null
var _gwg_tex: Texture2D = null
var _xwx_tex: Texture2D = null
var _death_screen_active: bool = false
var _death_can_restart: bool = false
var _death_hint_lbl: Label = null
var _death_tween: Tween = null
var _death_quote_idx: int = -1
var _startup_transition_id: int = 0
var _startup_menu_input_ready: bool = true

const DEATH_MOTIVATIONAL_SETS: Array = [
	[
		"Hey. Breathe for a second.",
		"Every crash leaves a map behind — you already know more than you did last run.",
		"The cursor is still blinking for you. Stand back up when you're ready.",
	],
	[
		"You didn't lose everything — you learned where the teeth are.",
		"Even a broken loop still carries you forward.",
		"Shake it off and show this place what you remember.",
	],
	[
		"Rough fall. Still doesn't get the final word.",
		"Nothing in these rooms is stronger than someone who refuses to stay down.",
		"One more try. You've got this.",
	],
	[
		"Signal dropped, not your spirit.",
		"Every mistake just shaves another lock off the door ahead.",
		"Boot back in when you're ready — you're closer than you think.",
	],
	[
		"It's okay to fall here. Really.",
		"Rest your hands for a heartbeat — the next run starts wiser than the last.",
		"Keep going. You're doing better than the noise tells you.",
	],
	[
		"System halted, but you're still here.",
		"The back of this machine remembers every scar — and every trick you earned.",
		"Pick it back up. The next loop is yours.",
	],
]
var _room_loading: bool = false
var _door_trans_rect: TextureRect = null
var _door_trans_mat: ShaderMaterial = null
const IDLE_OWO_TIMEOUT: float = 20.0
const IDLE_GWG_CHANCE: float = 0.25
var _door_prev_music: String = ""
var _current_room_spec: Dictionary = {}
var _bios_open: bool = false
var _bios_tab: int = 0
var _bios_row: int = 0
var _confirm_quit: bool = false
var _startup_phase: int = StartupPhase.DISCLAIMER
var _disclaimer_overlay: ColorRect = null
var _disclaimer_elapsed: float = 0.0
const DISCLAIMER_DURATION: float = 4.0
var _os_row: int = 0
var _menu_row: int = 0
var _intro_is_rare: bool = false
var _intro_beats: Array[Dictionary] = []
var _intro_beat_idx: int = 0
var _intro_elapsed: float = 0.0
var _intro_last_music_pos: float = -1.0
var _intro_music_stall: float = 0.0
var _intro_logo_shown: bool = false
var _intro_skip_used: bool = false
var _intro_speed: float = 1.0
var _intro_sync_hud: bool = false
var _is_tablet_fullscreen: bool = false
var _intro_logo_rect: TextureRect = null
var _main_menu_logo_rect: TextureRect = null
var _press_any_lbl: Label = null
var _intro_timer_lbl: Label = null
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

## Scrollback: true while the player has scrolled the log up (wheel / PageUp).
## While locked, redraws keep the scroll position instead of jumping to the input line.
var _log_scroll_locked: bool = false

func _ready() -> void:
	if log_output:
		var sb := log_output.get_v_scroll_bar()
		if sb:
			sb.visible = false
			sb.modulate.a = 0.0
			sb.scale = Vector2.ZERO
		if not log_output.meta_clicked.is_connected(_on_log_meta_clicked):
			log_output.meta_clicked.connect(_on_log_meta_clicked)
	_cmd_history = Settings.cmd_history.duplicate()
	Settings.aspect_changed.connect(_on_aspect_changed)
	Settings.settings_changed.connect(_apply_terminal_mouse_setting)
	_apply_terminal_mouse_setting()
	if RunState.has_signal("tablet_back_changed"):
		RunState.tablet_back_changed.connect(_on_tutorial_tablet_back_changed)
	call_deferred("_enter_disclaimer")
	call_deferred("_sync_hidden_subviewports")
	call_deferred("_build_turn_scale")

func _apply_terminal_mouse_setting() -> void:
	var enabled: bool = Settings.terminal_mouse_enabled
	mouse_filter = Control.MOUSE_FILTER_PASS if enabled else Control.MOUSE_FILTER_IGNORE
	if log_output:
		log_output.mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
		log_output.scroll_active = enabled

func _on_log_meta_clicked(meta: Variant) -> void:
	if not Settings.terminal_mouse_enabled:
		return
	var url := str(meta)
	if url.begins_with("https://") or url.begins_with("http://"):
		OS.shell_open(url)

func _start_first_boot_flow() -> void:
	_start_intro_sequence(false)

func _preload_flat_hub() -> void:
	_ensure_flat_hub_overlay()

func _sync_hidden_subviewports() -> void:
	if not is_inside_tree():
		return
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as Control
	var r3d_vp := get_tree().root.find_child("Room3DViewport", true, false) as SubViewport
	if r3d_cont != null and r3d_vp != null:
		r3d_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if r3d_cont.visible else SubViewport.UPDATE_DISABLED
	var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	var tab_vp := get_tree().root.find_child("Tablet3DViewport", true, false) as SubViewport
	if tab_cont != null and tab_vp != null:
		tab_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if tab_cont.visible else SubViewport.UPDATE_DISABLED

func _process(delta: float) -> void:
	if _ep_active:
		_tick_enemy_phase(delta)
	if _paper_state != PaperState.OFF:
		_tick_paper_mode(delta)
	_cursor_timer += delta
	if _cursor_timer >= 0.45:
		_cursor_timer = 0.0
		_cursor_on = not _cursor_on
		var flat_open := (_flat_hub_overlay != null and is_instance_valid(_flat_hub_overlay) and _flat_hub_overlay.has_method("is_flat_active") and bool(_flat_hub_overlay.is_flat_active()))
		if not _bios_open and _startup_phase == StartupPhase.NONE and not flat_open and not _log_scroll_locked:
			_redraw()
	if _startup_phase == StartupPhase.DISCLAIMER and not _bios_open:
		_disclaimer_elapsed += delta
		if _disclaimer_elapsed >= DISCLAIMER_DURATION:
			_finish_disclaimer()
	elif _startup_phase == StartupPhase.INTRO_PLAYING and not _bios_open:
		_tick_intro(delta)
	elif _startup_phase == StartupPhase.DVD_SCREENSAVER and not _bios_open:
		_tick_dvd(delta)
	elif (_startup_phase == StartupPhase.OS_SELECT or _startup_phase == StartupPhase.STARTUP_MENU) and not _bios_open:
		_sel_pulse_time += delta
		_sel_redraw_accum += delta
		if _startup_phase == StartupPhase.STARTUP_MENU:
			_tick_main_menu_logo(delta)
		if _sel_redraw_accum >= 0.05:
			_sel_redraw_accum = 0.0
			_redraw()
	elif _startup_phase == StartupPhase.NONE and not _bios_open:
		if _ed_merge_active:
			_tick_ed_merge(delta)
		_tick_idle_owo(delta)
		_tick_low_hp_terminal_fx()

func _tick_low_hp_terminal_fx() -> void:
	if log_output != null:
		log_output.position -= _term_shake_offset
		_term_shake_offset = Vector2.ZERO
	if screen_bg != null and not _term_bg_captured:
		_term_base_bg_color = screen_bg.color
		_term_bg_captured = true
	var hp_ratio := clampf(float(RunState.hp) / maxf(float(RunState.max_hp), 1.0), 0.0, 1.0)
	var low_hp := clampf((0.55 - hp_ratio) / 0.55, 0.0, 1.0) if (RunState.hp > 0 and hp_ratio < 0.55) else 0.0
	if low_hp > 0.01 and log_output != null:
		var mag := 1.5 + low_hp * 6.5
		_term_shake_offset = Vector2(randf_range(-mag, mag), randf_range(-mag * 0.7, mag * 0.7))
		log_output.position += _term_shake_offset
	if screen_bg != null and _term_bg_captured:
		screen_bg.color = _term_base_bg_color.lerp(Color(0.28, 0.02, 0.03, _term_base_bg_color.a), low_hp * 0.85)

func _is_any_modal_active() -> bool:
	if _fnf_desktop_app != null and _fnf_desktop_app.has_method("is_battle_active") and bool(_fnf_desktop_app.is_battle_active()):
		return true
	if _bsod_desktop_app != null and _bsod_desktop_app.has_method("is_boss_active") and bool(_bsod_desktop_app.is_boss_active()):
		return true
	if _game_maker_app != null and _game_maker_app.has_method("is_minigame_active") and bool(_game_maker_app.is_minigame_active()):
		return true
	if _pencil_boss_overlay != null and _pencil_boss_overlay.has_method("is_boss_active") and bool(_pencil_boss_overlay.is_boss_active()):
		return true
	if _flat_hub_overlay != null and _flat_hub_overlay.has_method("is_flat_active") and bool(_flat_hub_overlay.is_flat_active()):
		return true
	if _tutorial_overlay != null and _tutorial_overlay.has_method("is_tutorial_blocking_input") and bool(_tutorial_overlay.is_tutorial_blocking_input()):
		return true
	if _dialog_menu_active:
		return true
	if _death_screen_active:
		return true
	return false

func _build_pixel_face_tex(rows: Array[String], fg: Color) -> Texture2D:
	var h := rows.size()
	var w := rows[0].length()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y in range(h):
		var line := rows[y]
		for x in range(mini(w, line.length())):
			if line.substr(x, 1) == "#":
				img.set_pixel(x, y, fg)
	return ImageTexture.create_from_image(img)

static func pick_idle_face(roll: float) -> String:
	return "gwg" if roll < IDLE_GWG_CHANCE else "owo"

func _ensure_owo_rect() -> TextureRect:
	if _owo_rect == null:
		_owo_tex = _build_pixel_face_tex([
			"............................",
			"..######............######..",
			".##....##..........##....##.",
			".##....##..........##....##.",
			".##....##..........##....##.",
			".##....##..........##....##.",
			".##....##.##....##.##....##.",
			".##....##.##.##.##.##....##.",
			"..######...##..##...######..",
			"...........##..##...........",
			"............................",
		], Color(0.40, 1.0, 0.66, 1.0))
		_uwu_tex = _build_pixel_face_tex([
			"............................",
			"............................",
			"............................",
			".##....##..........##....##.",
			".##....##..........##....##.",
			".##....##..........##....##.",
			".##....##.##....##.##....##.",
			"..######..##.##.##..######..",
			"...........##..##...........",
			"...........##..##...........",
			"............................",
		], Color(1.0, 0.58, 0.86, 1.0))
		_xwx_tex = _build_pixel_face_tex([
			"............................",
			".##....##..........##....##.",
			"..##..##............##..##..",
			"...####..............####...",
			"....##................##....",
			"...####..............####...",
			"..##..##..##....##..##..##..",
			".##....##.##.##.##.##....##.",
			"...........##..##...........",
			"...........##..##...........",
			"............................",
		], Color(1.0, 0.26, 0.32, 1.0))
		_gwg_tex = _build_pixel_face_tex([
			"............................",
			".##......................##.",
			"...##..................##...",
			".....##..............##.....",
			".......##..........##.......",
			".....##..............##.....",
			"...##.....##....##.....##...",
			".##.......##.##.##.......##.",
			"...........##..##...........",
			"...........##..##...........",
			"............................",
		], Color(1.0, 0.78, 0.36, 1.0))
		_owo_rect = TextureRect.new()
		_owo_rect.name = "IdleOwoFace"
		_owo_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_owo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_owo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_owo_rect.stretch_mode = TextureRect.STRETCH_SCALE
		_owo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_owo_rect.visible = false
		add_child(_owo_rect)
	return _owo_rect

## The player has been away long enough for the idle face; Tablet3D adds its finger spin to it.
func is_afk() -> bool:
	return _owo_active and _startup_phase == StartupPhase.NONE and not _ep_active and not _death_screen_active

func _wake_from_idle_owo() -> void:
	_idle_seconds = 0.0
	if _death_screen_active:
		log_output.text = "\n".join(_lines)
		return
	if _owo_active:
		_owo_active = false
		_owo_is_uwu = false
		_owo_face_mode = "owo"
		_owo_idle_is_gwg = false
		_owo_blink_timer = 0.0
		if _owo_rect != null:
			_owo_rect.visible = false
		_redraw()

func _tick_idle_owo(delta: float) -> void:
	if _is_any_modal_active() or _paper_state != PaperState.OFF:
		_idle_seconds = 0.0
		return
	_idle_seconds += delta
	if not _owo_active:
		if _idle_seconds >= IDLE_OWO_TIMEOUT:
			_owo_active = true
			_owo_is_uwu = false
			_owo_face_mode = pick_idle_face(randf())
			_owo_idle_is_gwg = (_owo_face_mode == "gwg")
			_owo_blink_timer = 0.0
			_redraw()
	else:
		_owo_blink_timer += delta
		if not _owo_is_uwu and _owo_blink_timer >= 3.6:
			_owo_is_uwu = true
			_owo_blink_timer = 0.0
			_owo_face_mode = "uwu" if _owo_idle_is_gwg else ("gwg" if randf() < IDLE_GWG_CHANCE else "uwu")
			_redraw()
		elif _owo_is_uwu and _owo_blink_timer >= (0.45 if _owo_face_mode == "gwg" else 0.28):
			_owo_is_uwu = false
			_owo_face_mode = "gwg" if _owo_idle_is_gwg else "owo"
			_owo_blink_timer = 0.0
			_redraw()

func _toggle_window_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if not Settings.terminal_mouse_enabled:
			return
		var mb := event as InputEventMouseButton
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			# Let RichTextLabel scroll itself, then decide whether we left the bottom.
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_lock_log_scroll()
			call_deferred("_update_log_scroll_lock")
		if mb.pressed:
			_wake_from_idle_owo()
			if _startup_phase == StartupPhase.DISCLAIMER and not _bios_open:
				_finish_disclaimer()
				get_viewport().set_input_as_handled()
				return
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _startup_phase == StartupPhase.INTRO_PLAYING and not _bios_open:
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var was_owo := _owo_active
	_wake_from_idle_owo()
	if was_owo:
		get_viewport().set_input_as_handled()
		return
	var k := event as InputEventKey
	if not k.echo and k.keycode == KEY_F11:
		_toggle_window_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if _ep_active:
		if not k.echo and (k.keycode == KEY_F or k.physical_keycode == KEY_F):
			_on_parry_key()
		if k.keycode != KEY_ESCAPE:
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
	if _fnf_desktop_app != null and _fnf_desktop_app.has_method("is_battle_active") and bool(_fnf_desktop_app.is_battle_active()):
		return
	if _bsod_desktop_app != null and _bsod_desktop_app.has_method("is_boss_active") and bool(_bsod_desktop_app.is_boss_active()):
		return
	if _pencil_boss_overlay != null and _pencil_boss_overlay.has_method("is_boss_active") and bool(_pencil_boss_overlay.is_boss_active()):
		return
	if _flat_hub_overlay != null and _flat_hub_overlay.has_method("is_flat_active") and bool(_flat_hub_overlay.is_flat_active()):
		return
	if _tutorial_overlay != null and _tutorial_overlay.has_method("is_tutorial_blocking_input") and bool(_tutorial_overlay.is_tutorial_blocking_input()):
		return
	if _death_screen_active:
		if _death_can_restart and not k.echo and k.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_exit_death_screen()
		get_viewport().set_input_as_handled()
		return
	if _startup_phase != StartupPhase.NONE:
		_handle_startup_input(k)
		get_viewport().set_input_as_handled()
		return
	if _dialog_menu_active:
		if not k.ctrl_pressed and not k.alt_pressed:
			_handle_dialog_menu_input(k)
		get_viewport().set_input_as_handled()
		return
	if k.keycode == KEY_PAGEUP or k.keycode == KEY_PAGEDOWN:
		_scroll_log_page(-1 if k.keycode == KEY_PAGEUP else 1)
		get_viewport().set_input_as_handled()
		return
	if _log_scroll_locked and not (k.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]):
		_unlock_log_scroll()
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
			if _paper_state == PaperState.WRITING:
				_submit_from_paper()
			else:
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
				_play_type_sfx()
				_reset_blink()
			get_viewport().set_input_as_handled()
		KEY_DELETE:
			if _cursor_pos < _input_buf.length():
				_input_buf = _input_buf.substr(0, _cursor_pos) + _input_buf.substr(_cursor_pos + 1)
				_play_type_sfx()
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
				_play_type_sfx()
				_reset_blink()
				get_viewport().set_input_as_handled()

func _play_type_sfx() -> void:
	if _paper_state == PaperState.WRITING:
		AudioManager.play_sfx("pen_write", 0.12)
	else:
		AudioManager.play_sfx("key_type", 0.08, 0.09)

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

	if _ed_merge_active:
		_input_buf = ""
		_cursor_pos = 0
		_ruin_ed_merge()
		return

	if _emma_boss_active:
		var emma_in := raw_text.strip_edges()
		_lines.append("[color=red]user$>[/color][b]%s[/b]" % _escape_bbcode(emma_in))
		_input_buf = ""
		_cursor_pos = 0
		_handle_emma_boss_input(emma_in)
		return

	if not RunState.active_door_boss.is_empty():
		var chase_in := raw_text.strip_edges()
		_lines.append("[color=red]chase>[/color][b]%s[/b]" % _escape_bbcode(chase_in))
		_input_buf = ""
		_cursor_pos = 0
		if not chase_in.is_empty():
			_maybe_announce_new_cmd(chase_in)
		var cres := DoorBossChase.process_input(RunState, RunState.active_door_boss, chase_in)
		for l in cres.get("lines", []):
			_append_log(l)
		if bool(cres.get("done", false)):
			RunState.active_door_boss.clear()
			_clear_stage3d_boss()
			_restore_door_music()
			if bool(cres.get("won", false)):
				AudioManager.play_sfx("item_attained")
				var cur_b := RunState.get_current_room()
				if cur_b != null and cur_b.room_type == RoomData.RoomType.BOSS and cur_b.floor_index == 1:
					cur_b.completed = true
					RunState.enemy_hp = 0
					RunState.save_profile()
					_append_log("[color=lime][FLOOR 1 BOSS CLEARED] Type enter next to ascend to Floor 2![/color]")
			elif RunState.hp <= 0:
				_trigger_player_death()
				_redraw()
				return
			else:
				# Fled the chase: show the real fallback fight, not a stale header.
				for fl in GameplayLoop.fallback_boss_lines(RunState):
					_append_log(fl)
		elif not bool(cres.get("ok", false)):
			AudioManager.play_sfx("take_damage")
			var s3d_db_hit := get_tree().root.find_child("RoomStage3D", true, false)
			if s3d_db_hit != null and s3d_db_hit.has_method("play_enemy_attack"):
				s3d_db_hit.play_enemy_attack()
		else:
			AudioManager.play_sfx("door_open", 0.04)
			var s3d_db_ok := get_tree().root.find_child("RoomStage3D", true, false)
			if s3d_db_ok != null and s3d_db_ok.has_method("play_enemy_hit_flash"):
				s3d_db_ok.play_enemy_hit_flash()
		_redraw()
		return

	if not RunState.active_door_minigame.is_empty():
		var door_in := raw_text.strip_edges()
		_lines.append("[color=#ff66cc]door>[/color][b]%s[/b]" % _escape_bbcode(door_in))
		_input_buf = ""
		_cursor_pos = 0
		if not door_in.is_empty():
			_maybe_announce_new_cmd(door_in)
		var dres := DoorMinigame.process_input(RunState, RunState.active_door_minigame, door_in)
		for l in dres.get("lines", []):
			_append_log(l)
		if bool(dres.get("unlocked", false)):
			if bool(dres.get("deleted", false)):
				AudioManager.play_sfx("pc_shutdown", 0.04)
			else:
				AudioManager.play_sfx("door_open", 0.04)
			_restore_door_music()
			var cur_room := RunState.get_current_room()
			var was_practice := bool(RunState.active_door_minigame.get("practice", false))
			RunState.active_door_minigame.clear()
			if not was_practice and cur_room != null:
				cur_room.door_minigame_cleared = true
				var enter_res := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*enter", "tokens": ["next"]}]})
				if bool(enter_res.get("transition", false)):
					var dest := str(enter_res.get("dest_label", "NEXT ROOM"))
					var out_lines: Array = enter_res.get("lines", [])
					var launch_door_boss := bool(enter_res.get("launch_door_boss", false))
					var launch_bsod := bool(enter_res.get("launch_bsod", false))
					var launch_emma_boss := bool(enter_res.get("launch_emma_boss", false))
					var launch_ed_merge := bool(enter_res.get("launch_ed_merge", false))
					_play_room_transition_tablet(dest, func() -> void:
						_apply_current_run_room_3d()
						RunState.save_profile()
						for ol in out_lines:
							_append_log(ol)
						if launch_door_boss:
							RunState.active_door_boss = DoorBossChase.create_state(int(Time.get_ticks_msec() % 10000), RunState.loop_count)
							_spawn_stage3d_boss("door_boss")
							for dl in DoorBossChase.format_room(RunState.active_door_boss):
								_append_log(dl)
							_redraw()
						elif launch_bsod:
							_door_prev_music = AudioManager.get_current_track() if not AudioManager.get_current_track().is_empty() else "explore"
							_spawn_stage3d_boss("win95_bsod")
							var bsod := _ensure_bsod_desktop_app()
							if bsod != null:
								bsod.start_boss()
						elif launch_emma_boss:
							_start_emma_final_boss()
						elif launch_ed_merge:
							_start_ed_merge_scene()
					)
				else:
					for ol in enter_res.get("lines", []):
						_append_log(ol)
		elif bool(dres.get("cancelled", false)):
			RunState.active_door_minigame.clear()
			_restore_door_music()
		else:
			if not bool(dres.get("ok", false)):
				AudioManager.play_sfx("bad_command")
		_redraw()
		return

	var expanded := _expand_alias(raw_text)
	var is_free_zone_pre := GameplayLoop.is_free_time_zone(RunState.get_current_room())
	var eff_limit := 0 if is_free_zone_pre else RunState.turn_chars_remaining
	var parsed := CommandParser.parse_command(expanded, eff_limit, RunState.end_turn_keyword)

	if not parsed["ok"] and parsed["type"] == "over_limit":
		AudioManager.play_sfx("over_limit")
		_append_log("[color=red][BLOCKED] %s Remove %d chars.[/color]" % [parsed["error"], parsed["excess"]])
		return

	if _paper_state == PaperState.OFF:
		AudioManager.play_sfx("key_enter", 0.04, 0.12)

	var trimmed_cmd := raw_text.strip_edges()
	_last_raw_submitted = trimmed_cmd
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
			if _tut_phase == TutPhase.FIGHT:
				_handle_tutorial_fight_end_turn()
				_redraw()
				return
			_maybe_announce_new_cmd(trimmed_cmd)
			if _start_enemy_turn(true):
				return
		"free":
			var f_verb := str(parsed.get("verb", "")).to_lower()
			var f_in_fight := not GameplayLoop.is_free_time_zone(RunState.get_current_room()) and _tut_phase == TutPhase.OFF
			var f_meta_exempt := f_verb in ["bios", "@bios", "quit", "@quit", "exit", "@exit", "q:", "reset", "@menu", "aspect", "@aspect", "set", "fov", "debug", "@tutorial", "tutorial", "@flip", "@flat", "@sfx", "@music", "@intro", "@rareintro", "@boss", "@door", "@fnf", "@testroom", "@slotroom", "@debugslots", "@regenslots", "@regenfill", "@validate"]
			var f_cost := int(parsed.get("char_count", 0))
			if f_in_fight and not f_meta_exempt:
				if RunState.turn_chars_remaining <= 0:
					AudioManager.play_sfx("bad_command")
					_append_log("[color=red]Out of chars. Type %s to end turn.[/color]" % RunState.end_turn_keyword)
					_redraw()
					return
				elif f_cost > RunState.turn_chars_remaining:
					AudioManager.play_sfx("bad_command")
					_append_log("[color=red]Too long for this turn. Type %s to end turn.[/color]" % RunState.end_turn_keyword)
					_redraw()
					return
				RunState.turn_chars_remaining = maxi(0, RunState.turn_chars_remaining - f_cost)
				RunState.turn_action_used = (RunState.turn_chars_remaining <= 0)
			_maybe_announce_new_cmd(trimmed_cmd)
			_execute_free_command(parsed["verb"], parsed["args"])
			if bool(parsed.get("auto_end_turn", false)) and not GameplayLoop.is_free_time_zone(RunState.get_current_room()):
				if _start_enemy_turn(false):
					return
		"action":
			var low_tut := trimmed_cmd.to_lower()
			if _tut_phase != TutPhase.OFF and (low_tut == "skip" or (_tut_phase == TutPhase.GEAR and _tut_gear_info_shown and low_tut == "ready")):
				_advance_tablet_tutorial(trimmed_cmd)
				_redraw()
				return
			if _tut_phase == TutPhase.TALK:
				if low_tut.begins_with("#talk") or low_tut == "talk":
					_tutorial_sub_done = true
					_open_dialog_menu([
						"[color=aqua]Meowbert:[/color] 'Yeah? What's up?'",
						""
					], [
						{"id": "1", "label": "Who are you?"},
						{"id": "2", "label": "Give me a fighting tip"},
						{"id": "3", "label": "Got any spare coins?"},
					], true)
					if _tutorial_overlay != null and _tutorial_overlay.has_method("flap_talk"):
						_tutorial_overlay.flap_talk(0.75)
					return
			if _tut_phase == TutPhase.FIGHT:
				_handle_tutorial_fight_action(parsed)
				_redraw()
				return
			var is_free_zone := GameplayLoop.is_free_time_zone(RunState.get_current_room())
			var segs: Array = parsed["segments"]
			var locked_hit := ""
			if not is_free_zone:
				for seg in segs:
					var sv := str(seg.get("verb", "")).to_lower().trim_prefix("$").trim_prefix("*").trim_prefix("#").trim_prefix("@")
					if RunState.turn_locked_verbs.has(sv):
						locked_hit = sv
						break
			var first_seg_verb := str(segs[0].get("verb", "")).to_lower().trim_prefix("*").trim_prefix("#").trim_prefix("$").trim_prefix("@") if not segs.is_empty() else ""
			var cmd_cost := 0 if is_free_zone else RunState.get_command_char_cost(segs, int(parsed.get("char_count", 0)))
			if not locked_hit.is_empty():
				AudioManager.play_sfx("bad_command")
				_append_log("[color=red]command not found: '%s' (memory fault this turn).[/color]" % locked_hit)
			elif not is_free_zone and RunState.turn_chars_remaining <= 0:
				AudioManager.play_sfx("bad_command")
				_append_log("[color=red]Out of chars. Type %s to end turn.[/color]" % RunState.end_turn_keyword)
			elif not is_free_zone and cmd_cost > RunState.turn_chars_remaining:
				AudioManager.play_sfx("bad_command")
				_append_log("[color=red]Too long for this turn. Type %s to end turn.[/color]" % RunState.end_turn_keyword)
			else:
				var res := GameplayLoop.execute_action(RunState, parsed)
				if bool(res.get("silent", false)):
					if not _lines.is_empty():
						_lines.pop_back()
					if res.get("bad", false) and not is_free_zone:
						AudioManager.play_sfx("bad_command")
						if RunState.has_passive_tag("nullify_bad_cmd_once") and not RunState.clickbait_used_in_room:
							RunState.clickbait_used_in_room = true
							_append_log("[color=#6e8f76][?] clickbait absorbed bad command[/color]")
						else:
							RunState.turn_action_used = true
							RunState.turn_chars_remaining = 0
							_append_log("[color=#996666][?] unknown command — turn lost (type %s)[/color]" % RunState.end_turn_keyword)
				elif res.get("bad", false):
					_handle_bad_command(str(res["lines"][0]) if not res["lines"].is_empty() else "Invalid action.")
				else:
					_starter_hint_cmds += 1
					_maybe_announce_new_cmd(trimmed_cmd)
					var mem_notes: Array[String] = []
					if res.get("ok", false):
						if not is_free_zone:
							RunState.turn_chars_remaining = maxi(0, RunState.turn_chars_remaining - cmd_cost)
							RunState.turn_action_used = (RunState.turn_chars_remaining <= 0)
							if not bool(res.get("free_action", false)):
								mem_notes = RunState.record_turn_verbs(segs)
						var dmg_dealt: int = int(res.get("dmg_dealt", 0))
						if not is_free_zone or dmg_dealt > 0:
							AudioManager.play_sfx("attack_pipe" if segs.size() > 1 else "attack")
						if dmg_dealt > 0:
							var hit_fx := get_tree().root.find_child("HitFxOverlay", true, false)
							if hit_fx != null and hit_fx.has_method("play_hit_fx"):
								hit_fx.play_hit_fx("", dmg_dealt)
							var s3d_hit := get_tree().root.find_child("RoomStage3D", true, false)
							var cleared_r := RunState.get_current_room()
							_sync_dead_enemies_3d()
							if s3d_hit != null and RunState.enemy_hp > 0 and s3d_hit.has_method("play_enemy_hit_flash"):
								s3d_hit.play_enemy_hit_flash()
							if cleared_r != null and cleared_r.completed:
								AudioManager.play_music(AudioManager.pick_explore_track(), 0.85, true)
					var r_sigil := GameplayLoop.get_room_mode(RunState.get_current_room())
					current_mode = "attack" if r_sigil == "$" else ("dialog" if r_sigil == "#" else "world")
					var cur_shop_r := RunState.get_current_room()
					if cur_shop_r != null and cur_shop_r.room_type == RoomData.RoomType.SHOP:
						var s3d_shop := get_tree().root.find_child("RoomStage3D", true, false)
						if s3d_shop != null and s3d_shop.has_method("spawn_shop_items"):
							s3d_shop.spawn_shop_items(RunState.shop_stock)
					if bool(res.get("open_flat", false)):
						for l in res.get("lines", []):
							_append_log(l)
						RunState.save_profile()
						var flat := _ensure_flat_hub_overlay()
						if flat != null:
							flat.enter_flat()
					elif bool(res.get("transition", false)):
						var dest := str(res.get("dest_label", "NEXT ROOM"))
						var out_lines: Array = res.get("lines", [])
						var launch_door_boss := bool(res.get("launch_door_boss", false))
						var launch_bsod := bool(res.get("launch_bsod", false))
						var launch_emma_boss := bool(res.get("launch_emma_boss", false))
						var launch_ed_merge := bool(res.get("launch_ed_merge", false))
						_play_room_transition_tablet(dest, func() -> void:
							_apply_current_run_room_3d()
							RunState.save_profile()
							for l in out_lines:
								_append_log(l)
							if launch_door_boss:
								RunState.active_door_boss = DoorBossChase.create_state(int(Time.get_ticks_msec() % 10000), RunState.loop_count)
								_spawn_stage3d_boss("door_boss")
								for dl in DoorBossChase.format_room(RunState.active_door_boss):
									_append_log(dl)
								_redraw()
							elif launch_bsod:
								_door_prev_music = AudioManager.get_current_track() if not AudioManager.get_current_track().is_empty() else "explore"
								_spawn_stage3d_boss("win95_bsod")
								var bsod := _ensure_bsod_desktop_app()
								if bsod != null:
									bsod.start_boss()
							elif launch_emma_boss:
								_start_emma_final_boss()
							elif launch_ed_merge:
								_start_ed_merge_scene()
						)
					else:
						if not RunState.active_door_minigame.is_empty():
							_start_door_music(str(RunState.active_door_minigame.get("kind", "")))
						for l in res.get("lines", []):
							_append_log(l)
						for mn in mem_notes:
							_append_log(mn)
						if not is_free_zone and bool(parsed.get("auto_end_turn", false)):
							var cur_r := RunState.get_current_room()
							if cur_r != null and not cur_r.completed:
								if _start_enemy_turn(false):
									return
						var dlg_room := RunState.get_current_room()
						if dlg_room != null and (dlg_room.room_type == RoomData.RoomType.ACTION_DIALOG or dlg_room.room_type == RoomData.RoomType.SHOP):
							var s3d_npc := get_tree().root.find_child("RoomStage3D", true, false)
							if s3d_npc != null and not dlg_room.character_ids.is_empty():
								var nid := str(dlg_room.character_ids[0])
								var att := int(RunState.get_npc_state(nid).get("attitude", 0))
								if s3d_npc.has_method("update_npc_attitude"):
									s3d_npc.update_npc_attitude(nid, att)
								if first_seg_verb in ["talk", "reply"] and s3d_npc.has_method("play_npc_talk"):
									s3d_npc.play_npc_talk(0.45)
							if dlg_room.room_type == RoomData.RoomType.ACTION_DIALOG and not dlg_room.completed and (low_tut == "#talk" or low_tut == "talk") and bool(res.get("ok", false)):
								var res_lines: Array = res.get("lines", [])
								var greeting := str(res_lines[0]) if not res_lines.is_empty() else "[color=aqua]...[/color]"
								var dlg_nid := str(dlg_room.character_ids[0]) if not dlg_room.character_ids.is_empty() else "arp"
								_open_dialog_menu([greeting, ""], GameplayLoop.get_npc_dialog_choices(dlg_nid), false)
								return
	_advance_tablet_tutorial(trimmed_cmd)
	if RunState.hp <= 0 and not _death_screen_active:
		_trigger_player_death()
	_redraw()

func _handle_bad_command(reason: String) -> void:
	AudioManager.play_sfx("bad_command")
	if RunState.has_passive_tag("nullify_first_mistake_per_room") and not RunState.clickbait_used_in_room:
		RunState.clickbait_used_in_room = true
		_append_log("[color=orange][clickbait] %s[/color]" % reason)
		return
	_append_log("[color=red]%s[/color]" % reason)

func _maybe_announce_new_cmd(_cmd_text: String) -> void:
	# Tablet back is strictly a user-writable & drawable scratchpad (no auto-saved commands).
	pass

func _get_raw_tail(verb: String) -> String:
	var s := _last_raw_submitted.strip_edges()
	if s.to_lower().begins_with(verb.to_lower()):
		return s.substr(verb.length()).strip_edges()
	return ""

func _start_door_music(kind: String) -> void:
	if kind != "depressed_door":
		return
	var cur := AudioManager.get_current_track()
	if cur != "door_sad":
		_door_prev_music = cur if not cur.is_empty() else "explore"
	AudioManager.play_music("door_sad", 0.5, true)

func _restore_door_music() -> void:
	if not _door_prev_music.is_empty():
		AudioManager.play_music(_door_prev_music, 0.6, true)
		_door_prev_music = ""

func _spawn_stage3d_boss(boss_id: String) -> void:
	if not is_inside_tree():
		return
	var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	if stage2d:
		stage2d.visible = false
	if r3d_cont:
		r3d_cont.visible = true
	if stage3d != null:
		if stage3d.has_method("clear_npc"):
			stage3d.clear_npc()
		if stage3d.has_method("spawn_enemy"):
			stage3d.spawn_enemy(boss_id, true)

func _sync_dead_enemies_3d() -> void:
	if not is_inside_tree():
		return
	var s3d := get_tree().root.find_child("RoomStage3D", true, false)
	if s3d == null or not s3d.has_method("show_enemy_dead"):
		return
	var cur_r := RunState.get_current_room()
	if RunState.enemy_hp <= 0:
		s3d.show_enemy_dead(cur_r.enemy_id if cur_r != null else "")
		return
	for i in range(RunState.combat_enemies.size()):
		if int(RunState.combat_enemies[i].get("hp", 0)) <= 0:
			s3d.show_enemy_dead(str(RunState.combat_enemies[i].get("id", "")), i)

func _clear_stage3d_boss() -> void:
	if not is_inside_tree():
		return
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	if stage3d != null and stage3d.has_method("clear_enemy"):
		stage3d.clear_enemy()

func _ensure_fnf_desktop_app() -> Control:
	if _fnf_desktop_app == null or not is_instance_valid(_fnf_desktop_app):
		_fnf_desktop_app = FnfRhythmBattleScript.new()
		_fnf_desktop_app.name = "FnfDesktopApp"
		_fnf_desktop_app.battle_finished.connect(_on_fnf_battle_finished)
		add_child(_fnf_desktop_app)
	_fnf_desktop_app.process_mode = Node.PROCESS_MODE_INHERIT
	return _fnf_desktop_app

func _ensure_bsod_desktop_app() -> Control:
	if _bsod_desktop_app == null or not is_instance_valid(_bsod_desktop_app):
		_bsod_desktop_app = Win95BsodDesktopScript.new()
		_bsod_desktop_app.name = "Win95BsodDesktop"
		_bsod_desktop_app.boss_finished.connect(_on_bsod_boss_finished)
		add_child(_bsod_desktop_app)
	_bsod_desktop_app.process_mode = Node.PROCESS_MODE_INHERIT
	return _bsod_desktop_app

func _on_bsod_boss_finished(won: bool) -> void:
	_clear_stage3d_boss()
	if _door_prev_music.is_empty():
		AudioManager.play_music(AudioManager.pick_explore_track(), 0.6, true)
	else:
		_restore_door_music()
	if won:
		var parry_bonus := 0
		if _bsod_desktop_app != null and is_instance_valid(_bsod_desktop_app) and _bsod_desktop_app.has_method("get_parry_bonus"):
			parry_bonus = int(_bsod_desktop_app.get_parry_bonus())
		var total_coins := 40 + parry_bonus
		RunState.add_pickup("coins", total_coins)
		var room: RoomData = RunState.get_current_room()
		if room != null and room.room_type == RoomData.RoomType.BOSS:
			room.completed = true
			RunState.enemy_hp = 0
		RunState.save_profile()
		var bonus_txt := " (+%d parry smash bonus!)" % parry_bonus if parry_bonus > 0 else ""
		_append_log("[color=lime][BSOD REBOOTED] Win95->98->XP BSOD Boss uninstalled! (+%d coins%s) Clippy was sent to Recycle Bin. Type enter next for the Answer Room.[/color]" % [total_coins, bonus_txt])
	else:
		if RunState.hp <= 0:
			_trigger_player_death()
			return
		_append_log("[color=yellow][BSOD ABORTED] Returned to terminal.[/color]")
		# Deferred so a 'reset' that aborted the BSOD has already moved the run on.
		call_deferred("_print_boss_fallback")
	_redraw()

func _print_boss_fallback() -> void:
	var lines := GameplayLoop.fallback_boss_lines(RunState)
	for fl in lines:
		_append_log(fl)
	if not lines.is_empty():
		_redraw()

func _ensure_game_maker_app() -> Control:
	if _game_maker_app == null or not is_instance_valid(_game_maker_app):
		_game_maker_app = GameMakerMinigameScript.new()
		_game_maker_app.name = "GameMakerMinigame"
		_game_maker_app.minigame_finished.connect(_on_game_maker_finished)
		add_child(_game_maker_app)
	_game_maker_app.process_mode = Node.PROCESS_MODE_INHERIT
	return _game_maker_app

func _on_game_maker_finished(result: Dictionary) -> void:
	RunState.custom_game_record = result.duplicate(true)
	var reward_id := str(result.get("reward_item_id", "story_indie_flop"))
	var roast := str(result.get("roast_line", ""))
	var it := GameDB.get_item_by_code(reward_id)
	var item_name := it.display_name_key if it != null else reward_id
	if not RunState.has_item(reward_id):
		RunState.add_item(reward_id)
	RunState.save_profile()
	AudioManager.play_sfx("item_attained")
	_append_log("[color=aqua]Nyanbert:[/color] \"%s Cool effort. The game sucks anyway.\"" % roast)
	_append_log("[color=lime][RELIC ACQUIRED] %s (%s)[/color]" % [item_name, reward_id])
	_redraw()

func _ensure_pencil_boss_overlay() -> Control:
	if _pencil_boss_overlay == null or not is_instance_valid(_pencil_boss_overlay):
		var game_cont := get_tree().root.find_child("GameContainer", true, false)
		if game_cont == null:
			return null
		_pencil_boss_overlay = PencilPaperBossScript.new()
		_pencil_boss_overlay.name = "PencilPaperBoss"
		_pencil_boss_overlay.boss_finished.connect(_on_pencil_boss_finished)
		game_cont.add_child(_pencil_boss_overlay)
	_pencil_boss_overlay.process_mode = Node.PROCESS_MODE_INHERIT
	return _pencil_boss_overlay

func _on_pencil_boss_finished(won: bool) -> void:
	_clear_stage3d_boss()
	_restore_door_music()
	if won:
		_append_log("[color=lime][TABLET RECLAIMED] Paper Warden defeated! (+40 coins)[/color]")
	else:
		_append_log("[color=yellow][PAPER WARDEN] Returned to 3D tablet.[/color]")
	_redraw()

func _ensure_tutorial_overlay() -> Control:
	if _tutorial_overlay == null or not is_instance_valid(_tutorial_overlay):
		_tutorial_overlay = MeowbertTutorialOverlayScript.new()
		_tutorial_overlay.name = "MeowbertTutorialOverlay"
		_tutorial_overlay.tablet_handed_over.connect(_on_tutorial_tablet_handed_over)
		_tutorial_overlay.tutorial_finished.connect(_on_tutorial_finished)
		var game_cont := get_tree().root.find_child("GameContainer", true, false)
		if game_cont != null:
			game_cont.add_child(_tutorial_overlay)
			var tab_cont := game_cont.get_node_or_null("Tablet3DContainer")
			if tab_cont != null:
				game_cont.move_child(_tutorial_overlay, tab_cont.get_index())
		else:
			add_child(_tutorial_overlay)
	return _tutorial_overlay

func _open_dialog_menu(header_lines: Array[String], options: Array[Dictionary], is_tutorial: bool = false) -> void:
	_lines.clear()
	_input_buf = ""
	_cursor_pos = 0
	_hist_idx = -1
	_dialog_menu_active = true
	_dialog_menu_row = 0
	_dialog_menu_header = header_lines.duplicate()
	_dialog_menu_options = options.duplicate(true)
	_dialog_menu_is_tutorial = is_tutorial
	_redraw()

func _close_dialog_menu() -> void:
	_dialog_menu_active = false
	_dialog_menu_row = 0
	_dialog_menu_header.clear()
	_dialog_menu_options.clear()
	_dialog_menu_is_tutorial = false

func _redraw_dialog_menu() -> void:
	if not log_output:
		return
	var out: Array[String] = []
	for hl in _dialog_menu_header:
		out.append(hl)
	for i in range(_dialog_menu_options.size()):
		var lbl := str(_dialog_menu_options[i].get("label", ""))
		if i == _dialog_menu_row:
			out.append("[color=#ffd54f][b] > %s[/b][/color]" % lbl)
		else:
			out.append("[color=#c8d0d8]   %s[/color]" % lbl)
	log_output.text = "\n".join(out)

func _handle_dialog_menu_input(k: InputEventKey) -> void:
	if _dialog_menu_options.is_empty():
		_close_dialog_menu()
		_redraw()
		return
	var count := _dialog_menu_options.size()
	match k.keycode:
		KEY_UP:
			_dialog_menu_row = (_dialog_menu_row - 1 + count) % count
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_DOWN:
			_dialog_menu_row = (_dialog_menu_row + 1) % count
			AudioManager.play_sfx("menu_move", 0.05, 0.10)
			_redraw()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			AudioManager.play_sfx("menu_select", 0.03, 0.12)
			var chosen_id := str(_dialog_menu_options[_dialog_menu_row].get("id", "1"))
			var was_tutorial := _dialog_menu_is_tutorial
			_close_dialog_menu()
			if was_tutorial:
				_lines.clear()
				var reaction := ""
				match chosen_id:
					"3":
						RunState.add_pickup("coins", 5)
						_append_log("[color=lime]+5 coins (Coins: %d)[/color]" % RunState.money)
						reaction = "Fine, five coins. "
					"2":
						reaction = "Chain moves with | and foc — it melts armor. "
					_:
						reaction = "Me? Just a cat watching the halls. "
				_enter_tutorial_gear(reaction)
				_redraw()
			else:
				var res := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "#reply", "tokens": [chosen_id]}]})
				for l in res.get("lines", []):
					_append_log(l)
				var dlg_room := RunState.get_current_room()
				if dlg_room != null and not dlg_room.character_ids.is_empty():
					var s3d_npc := get_tree().root.find_child("RoomStage3D", true, false)
					if s3d_npc != null:
						var nid := str(dlg_room.character_ids[0])
						var att := int(RunState.get_npc_state(nid).get("attitude", 0))
						if s3d_npc.has_method("update_npc_attitude"):
							s3d_npc.update_npc_attitude(nid, att)
						if s3d_npc.has_method("play_npc_talk"):
							s3d_npc.play_npc_talk(0.95)
				_redraw()

func _meow_say(text: String) -> void:
	if _tutorial_overlay != null and _tutorial_overlay.has_method("say"):
		_tutorial_overlay.say(text)

func _start_meowbert_tutorial(allow_skip: bool = true) -> void:
	_startup_phase = StartupPhase.NONE
	_close_dialog_menu()
	_tut_phase = TutPhase.OFF
	_tutorial_sub_done = false
	_tut_meow_hp = 0
	_tut_turn_used = false
	_tut_oil_used = false
	_tut_block = 0
	_tut_fight_turn = 0
	_wake_from_idle_owo()
	_reset_tablet_if_present()
	_show_intro_logo(false)
	_show_corner_logo(false)
	_show_press_any_label(false)
	_set_tablet_fullscreen(false, true)
	_lines.clear()
	RunState.reset_run(false)
	var tut := _ensure_tutorial_overlay()
	if tut != null:
		tut.close_tutorial() # restarted mid-tutorial: not the same as walking out of it
	_apply_current_run_room_3d()
	if tut != null and tut.has_method("start_tutorial"):
		tut.start_tutorial(allow_skip)
	_redraw()

func _on_tutorial_tablet_handed_over() -> void:
	_tut_phase = TutPhase.LOOK
	_tutorial_sub_done = false
	_lines.clear()
	AudioManager.play_music(AudioManager.pick_shop_track(), 0.5, true)
	_meow_say("Basic commands are on the back (Alt / @flip). First: type look, then inspect n.")

func _on_tutorial_tablet_back_changed() -> void:
	if _tut_phase == TutPhase.BACK and RunState.has_current_tablet_back_writing():
		_tut_phase = TutPhase.EXIT
		_tutorial_sub_done = false
		_meow_say("Alright, you know enough to survive. Type enter forward when you want out.")
		_redraw()

func _enter_tutorial_gear(prefix: String = "") -> void:
	_tut_phase = TutPhase.GEAR
	_tutorial_sub_done = false
	_tut_gear_info_shown = false
	current_mode = "world"
	if not RunState.inventory_codes.has("oil"):
		RunState.add_item("oil")
	if int(RunState.pickup_counts.get("med", 0)) <= 0:
		RunState.add_pickup("med", 1)
	if int(RunState.pickup_counts.get("bmb", 0)) <= 0:
		RunState.add_pickup("bmb", 1)
	_append_log("[color=lime]+item: oil[/color] | [color=aqua]+pickup: med, bmb[/color]")
	_meow_say("%sHere, take an oil can, a medkit, and a bomb. Items fire with use <item>. Open inv, then st -i." % prefix)

func _enter_tutorial_fight() -> void:
	_tut_phase = TutPhase.FIGHT
	_tutorial_sub_done = false
	_tut_meow_hp = 45
	_tut_meow_max_hp = 45
	_tut_meow_atk = 7
	_tut_turn_used = false
	_tut_oil_used = false
	_tut_damage_taken = false
	_tut_block = 0
	_tut_fight_turn = 1
	current_mode = "attack"
	AudioManager.play_music("combat_first", 0.35, true)
	_lines.clear()
	_append_log("[color=red]Meowbert (%d/%d HP | ATK %d)[/color]" % [_tut_meow_hp, _tut_meow_max_hp, _tut_meow_atk])
	_meow_say("Spar with me. You get 30 characters a turn. Chain moves with |, toss in -i oil, then send ; to end your turn.")

func _handle_tutorial_fight_action(parsed: Dictionary) -> void:
	if _tut_turn_used:
		AudioManager.play_sfx("bad_command")
		_append_log("[color=red]action used. enter %s to end turn.[/color]" % RunState.end_turn_keyword)
		_meow_say("Already moved this turn. Send ; so I can swing back.")
		return
	var segs: Array = parsed.get("segments", [])
	if segs.size() > 3:
		AudioManager.play_sfx("bad_command")
		_append_log("[color=red]Max 3 pipe stages allowed.[/color]")
		_meow_say("Three pipe stages max. Try foc | atk -i oil.")
		return
	var total_dmg := 0
	var mult := 1.0
	for seg in segs:
		var raw_verb := str(seg.get("verb", "")).to_lower()
		if raw_verb.begins_with("*") or raw_verb.begins_with("#"):
			AudioManager.play_sfx("bad_command")
			_append_log("[color=red]Wrong mode sigil (expected '$').[/color]")
			_tut_turn_used = true
			_meow_say("Wrong sigil. Fights take $, and typos cost your turn. Send ;.")
			return
		var verb := raw_verb.substr(1) if raw_verb.begins_with("$") else raw_verb
		var tokens: Array = seg.get("tokens", [])
		match verb:
			"attack", "hit", "a": verb = "atk"
			"defend", "block", "d": verb = "def"
			"focus", "f": verb = "foc"
		var item_idx := tokens.find("-i")
		if item_idx >= 0 and item_idx + 1 < tokens.size():
			var icode := str(tokens[item_idx + 1]).to_lower()
			if icode == "oil":
				if not RunState.inventory_codes.has("oil"):
					_append_log("[color=red]Item 'oil' not in inventory.[/color]")
				elif _tut_oil_used:
					_append_log("[color=yellow]'oil' already used this fight.[/color]")
				else:
					_tut_oil_used = true
					mult *= 1.5
					_append_log("[color=aqua]Oil Can: 1.5x DMG![/color]")
			else:
				_append_log("[color=yellow]No active combat boost on '%s'.[/color]" % icode)
		match verb:
			"atk":
				total_dmg += RunState.base_atk
			"foc":
				mult *= 1.5
				_append_log("[color=aqua]Focused (1.5x DMG)[/color]")
			"def":
				_tut_block += 8
				_append_log("[color=lime]Defend (+8 block)[/color]")
			"use":
				var pcode := str(tokens[0]).to_lower() if not tokens.is_empty() else ""
				var ures: Dictionary = RunState.use_pickup(pcode)
				_append_log(str(ures.get("msg", "")))
				if pcode == "bmb" and bool(ures.get("ok", false)):
					AudioManager.play_sfx("bomb_explode", 0.04)
					total_dmg += 30
			_:
				if not _lines.is_empty():
					_lines.pop_back()
				AudioManager.play_sfx("bad_command")
				_tut_turn_used = true
				_meow_say("Bad command eats your turn. Send ; to keep going.")
				return
	var final_dmg := int(round(float(total_dmg) * mult))
	if final_dmg > 0:
		_tut_meow_hp = maxi(0, _tut_meow_hp - final_dmg)
		var hit_fx := get_tree().root.find_child("HitFxOverlay", true, false)
		if hit_fx != null and hit_fx.has_method("play_hit_fx"):
			hit_fx.play_hit_fx("", final_dmg)
		AudioManager.play_sfx("attack_pipe" if segs.size() > 1 else "attack")
		var s3d_m := get_tree().root.find_child("RoomStage3D", true, false)
		if s3d_m != null and s3d_m.has_method("play_meowbert_hit"):
			s3d_m.play_meowbert_hit()
		_append_log("[color=aqua]Dealt %d DMG to Meowbert (%d/%d HP).[/color]" % [final_dmg, _tut_meow_hp, _tut_meow_max_hp])
	else:
		AudioManager.play_sfx("attack")
	_tut_turn_used = true
	if _tut_meow_hp <= 0:
		_on_tutorial_meowbert_defeated()
	elif _tut_fight_turn == 1:
		_meow_say("Ow. Now see the strip up top? Faces are who swings, the white line is when. My face hits the line, you press F to parry. Send ; and try it.")
	else:
		_meow_say("Clean hit. Send ; to end your turn.")

func _handle_tutorial_fight_end_turn() -> void:
	if not _tut_turn_used:
		AudioManager.play_sfx("bad_command")
		_meow_say("Throw something first, like foc | atk -i oil, then hit ;.")
		return
	_tut_turn_used = false
	_tut_fight_turn += 1
	var s3d_m := get_tree().root.find_child("RoomStage3D", true, false)
	if _enemy_phase_qte_available(s3d_m):
		# The real thing in slow motion: turn scale, parry and smash.
		_ep_begin({"mode": "tutorial", "attackers": [TUT_ATTACKER], "wide_parry": true}, s3d_m, false)
		return
	for l in _tut_take_hit()["lines"]:
		_append_log(str(l))
	AudioManager.play_sfx("take_damage")
	if s3d_m != null and s3d_m.has_method("play_meowbert_attack"):
		s3d_m.play_meowbert_attack()
	if _tut_fight_turn == 2:
		_meow_say("My swing. Hit back with foc | atk, def, or use bmb.")
	else:
		_meow_say("Still upright with %d HP. Finish me off." % _tut_meow_hp)

func _tut_take_hit() -> Dictionary:
	var blocked := mini(_tut_meow_atk, _tut_block)
	_tut_block = maxi(0, _tut_block - blocked)
	var taken := _tut_meow_atk - blocked
	if taken > 0:
		_tut_damage_taken = true
	RunState.hp = maxi(15, RunState.hp - taken)
	return {"taken": taken, "lines": ["[color=red]Meowbert swipes for %d DMG (blocked %d) -> HP %d/%d[/color]" % [taken, blocked, RunState.hp, RunState.max_hp]]}

## Meowbert's turn is over: he comments on what the player just did with it.
func _finish_tutorial_enemy_turn(parried: bool, smashed: bool, too_early: bool) -> void:
	_parry_tip_shown = true # no need for the terminal tip in the first real fight
	if _tut_meow_hp <= 0:
		_on_tutorial_meowbert_defeated()
	elif smashed:
		_meow_say("OW. Yeah, like that. Parry everyone on the strip, then F, and the whole room gets it. In real fights each parry eats 5 characters of your next turn.")
	elif parried:
		_meow_say("Blocked, zero damage. When F! pops up, hit F again: parry the whole strip and that smash lands on everyone.")
	elif too_early:
		_meow_say("Too early, you get one try per swing. Wait until my face is on the white line, then F. Your turn, hit back.")
	else:
		_meow_say("Watch the strip: my face touches the white line, you press F. Miss one face and there's no smash. Your turn, hit back.")

func _on_tutorial_meowbert_defeated() -> void:
	AudioManager.play_sfx("item_attained")
	_append_log("[color=lime]Meowbert defeated![/color]")
	current_mode = "world"
	AudioManager.play_music(AudioManager.pick_shop_track(), 0.5, true)
	_tutorial_sub_done = false
	if not _tut_damage_taken:
		_tut_phase = TutPhase.BACK
		_meow_say("Okay, didn't even scratch you. Press Alt to flip the slab and scratch a note on the back, or type note <text>.")
	else:
		RunState.hp = mini(RunState.hp, maxi(15, RunState.max_hp - 15))
		if int(RunState.pickup_counts.get("med", 0)) <= 0:
			RunState.add_pickup("med", 1)
		_tut_phase = TutPhase.HEAL
		_meow_say("Alright, alright, I yield. Patch yourself up with use med.")

func _advance_tablet_tutorial(cmd_raw: String) -> void:
	if _tut_phase == TutPhase.OFF:
		return
	var low := cmd_raw.strip_edges().to_lower()
	match _tut_phase:
		TutPhase.LOOK:
			if low == "skip" or low.begins_with("*inspect") or low.begins_with("inspect"):
				_tut_phase = TutPhase.TALK
				_tutorial_sub_done = false
				current_mode = "dialog"
				_meow_say("Got questions? Type talk and pick with the arrow keys.")
			elif not _tutorial_sub_done and (low.begins_with("*look") or low == "look"):
				_tutorial_sub_done = true
				_meow_say("There it is. Check the note with inspect n.")
		TutPhase.TALK:
			if low == "skip":
				_enter_tutorial_gear("")
		TutPhase.GEAR:
			if low == "skip" or (_tut_gear_info_shown and low == "ready"):
				_enter_tutorial_fight()
			elif not _tut_gear_info_shown and (low.begins_with("st -i") or low.begins_with("st -e")):
				_tut_gear_info_shown = true
				_meow_say("That's your readout: HP, ATK, char budget, coins, coffee. Type ready when you want to spar.")
			elif not _tutorial_sub_done and (low == "inv" or low == "inventar" or low.begins_with("cat")):
				_tutorial_sub_done = true
				_meow_say("Got it. Now check your stats with st -i.")
		TutPhase.FIGHT:
			if low == "skip":
				_on_tutorial_meowbert_defeated()
		TutPhase.HEAL:
			if low == "skip" or low.begins_with("*use") or low.begins_with("use"):
				_tut_phase = TutPhase.BACK
				_tutorial_sub_done = false
				_meow_say("Better. One last trick: hit Alt to flip the slab and scribble on the back, or run note <text>. Anything back there sticks forever, faded to 20% on future runs.")
		TutPhase.BACK:
			if low == "skip":
				_tut_phase = TutPhase.EXIT
				_meow_say("Alright, you know enough to survive. Type enter forward when you want out.")
		TutPhase.EXIT:
			if low.begins_with("*enter") or low.begins_with("enter") or low == "skip":
				_tut_phase = TutPhase.OFF
				_tutorial_sub_done = false
				if _tutorial_overlay != null and _tutorial_overlay.has_method("finish_tutorial"):
					_tutorial_overlay.finish_tutorial(false)

## The room around the player is changing. Meowbert belongs to the old one, so he never comes
## along; walking out of an unfinished tutorial ends it and the run simply goes on.
func _leave_meowbert_behind() -> void:
	if _tutorial_overlay != null and is_instance_valid(_tutorial_overlay) and bool(_tutorial_overlay.is_tutorial_active()):
		_tutorial_overlay.close_tutorial()
		_tut_phase = TutPhase.OFF
		_tutorial_sub_done = false
		if _dialog_menu_is_tutorial:
			_close_dialog_menu()
		RunState.hp = RunState.max_hp # sparring damage does not count
		RunState.mark_tutorial_completed()
	# also the cat called in with 'call' / 'nyanbert'
	var s3d := get_tree().root.find_child("RoomStage3D", true, false) if is_inside_tree() else null
	if s3d != null and s3d.has_method("hide_meowbert_in_room"):
		s3d.hide_meowbert_in_room()

func _on_tutorial_finished(_skipped: bool) -> void:
	_close_dialog_menu()
	_tut_phase = TutPhase.OFF
	_tutorial_sub_done = false
	RunState.hp = RunState.max_hp
	RunState.mark_tutorial_completed()
	RunState.reset_run(false)
	RunState.save_profile()
	if not _entering_freeroam:
		_enter_startup_menu()

func _ensure_flat_hub_overlay() -> Control:
	if _flat_hub_overlay == null or not is_instance_valid(_flat_hub_overlay):
		var game_cont := get_tree().root.find_child("GameContainer", true, false)
		if game_cont == null:
			return null
		_flat_hub_overlay = FlatHub3DScript.new()
		_flat_hub_overlay.name = "FlatHub3D"
		_flat_hub_overlay.flat_exited.connect(_on_flat_hub_exited)
		game_cont.add_child(_flat_hub_overlay)
	return _flat_hub_overlay

func enter_secret_freeroam() -> void:
	_close_dialog_menu()
	if _bios_open:
		_set_bios_open(false)
	_startup_phase = StartupPhase.NONE
	_room_loading = false
	_show_intro_logo(false)
	_show_corner_logo(false)
	_show_press_any_label(false)
	if _door_trans_rect != null:
		_door_trans_rect.visible = false
	_entering_freeroam = true
	if _tutorial_overlay != null and _tutorial_overlay.has_method("is_tutorial_active") and bool(_tutorial_overlay.is_tutorial_active()):
		_tutorial_overlay.finish_tutorial(true)
	_entering_freeroam = false
	if _bsod_desktop_app != null and _bsod_desktop_app.has_method("is_boss_active") and bool(_bsod_desktop_app.is_boss_active()):
		_bsod_desktop_app.finish_boss(false)
	if _pencil_boss_overlay != null and _pencil_boss_overlay.has_method("is_boss_active") and bool(_pencil_boss_overlay.is_boss_active()):
		_pencil_boss_overlay.finish_boss(false)
	RunState.last_loop_outcome = "pause_escape"
	var flat := _ensure_flat_hub_overlay()
	if flat != null:
		flat.enter_flat()

func _on_flat_hub_exited() -> void:
	if RunState.last_loop_outcome == "pause_escape":
		RunState.last_loop_outcome = "continue"
		_apply_current_run_room_3d()
		_redraw()
		return
	RunState.active_door_boss.clear()
	RunState.active_door_minigame.clear()
	RunState.reset_run(false)
	RunState.save_profile()
	_play_room_transition_tablet("RECONNECTING", func() -> void:
		_apply_current_run_room_3d()
		_append_log("[color=lime]You step back into the corridor.[/color]")
		if RunState.loop_count >= 2:
			_append_log("[color=#ff66cc][MEMORY ECHO][/color] [color=aqua]The corridor walls look familiar. Your tablet still remembers.[/color]")
		for l in GameplayLoop.describe_room(RunState):
			_append_log(l)
		if RunState.current_floor == 1 and RunState.current_room_idx == 0:
			_append_log("[color=#6b8f71]Alt / @flip: tablet back | help | tip[/color]")
		_redraw()
	)

func _on_fnf_battle_finished(won: bool, score: int, max_combo: int, accuracy: float) -> void:
	AudioManager.stop_music()
	_clear_stage3d_boss()
	if won:
		RunState.add_pickup("coins", 20)
		var room := RunState.get_current_room()
		if room != null and (room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS):
			room.completed = true
			RunState.enemy_hp = 0
		_append_log("[color=lime][FNF VICTORY] Score: %d | Max Combo: %d | Acc: %.1f%% (+20 coins!)[/color]" % [score, max_combo, accuracy])
	else:
		RunState.hp = maxi(0, RunState.hp - 15)
		_append_log("[color=red][FNF DEFEAT] Score: %d | Acc: %.1f%% (-15 HP -> %d/%d)[/color]" % [score, accuracy, RunState.hp, RunState.max_hp])
		if RunState.hp <= 0:
			_trigger_player_death()
	_redraw()

func is_death_active() -> bool:
	return _death_screen_active

func _ensure_death_blackout() -> ColorRect:
	if not is_inside_tree():
		return null
	var game_cont := get_tree().root.find_child("GameContainer", true, false) as Control
	if game_cont == null:
		return null
	var existing := game_cont.get_node_or_null("DeathBlackout") as ColorRect
	if existing != null:
		existing.move_to_front()
		return existing
	var cr := ColorRect.new()
	cr.name = "DeathBlackout"
	cr.color = Color(0.0, 0.0, 0.0, 0.0)
	cr.mouse_filter = Control.MOUSE_FILTER_STOP
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	cr.visible = false
	game_cont.add_child(cr)
	cr.move_to_front()
	return cr

func _trigger_player_death() -> void:
	if _death_screen_active:
		return
	_death_screen_active = true
	_death_can_restart = false
	_drop_paper_mode() # the menu after the blackout needs a working tablet
	_startup_transition_id += 1
	_owo_active = false
	if _ep_active:
		_ep_abort()
	if _bios_open:
		_set_bios_open(false)
	_close_dialog_menu()
	if _fnf_desktop_app != null and is_instance_valid(_fnf_desktop_app):
		_fnf_desktop_app.visible = false
		_fnf_desktop_app.process_mode = Node.PROCESS_MODE_DISABLED
	if _bsod_desktop_app != null and is_instance_valid(_bsod_desktop_app):
		if _bsod_desktop_app.has_method("is_boss_active") and bool(_bsod_desktop_app.is_boss_active()):
			_bsod_desktop_app.set("_active", false)
		_bsod_desktop_app.visible = false
		_bsod_desktop_app.process_mode = Node.PROCESS_MODE_DISABLED
	if _game_maker_app != null and is_instance_valid(_game_maker_app):
		if _game_maker_app.has_method("abort_minigame"):
			_game_maker_app.abort_minigame()
		_game_maker_app.visible = false
		_game_maker_app.process_mode = Node.PROCESS_MODE_DISABLED
	if _pencil_boss_overlay != null and is_instance_valid(_pencil_boss_overlay):
		_pencil_boss_overlay.visible = false
		_pencil_boss_overlay.process_mode = Node.PROCESS_MODE_DISABLED
	RunState.active_door_minigame.clear()
	RunState.active_door_boss.clear()
	_room_loading = false
	if _death_tween and _death_tween.is_valid():
		_death_tween.kill()
	if _door_trans_rect != null:
		_door_trans_rect.visible = false
	if _death_hint_lbl != null:
		_death_hint_lbl.visible = false
	if _owo_rect != null:
		_owo_rect.visible = false
	_lines.clear()
	_input_buf = ""
	_cursor_pos = 0
	if log_output:
		log_output.text = ""
	if screen_bg != null:
		screen_bg.color = Color(0.0, 0.0, 0.0, 1.0)
	RunState.last_loop_outcome = "defeat"
	RunState.save_profile()

	AudioManager.play_sfx("pc_shutdown", 0.0)
	AudioManager.play_sfx("player_death", 0.0)

	var blk := _ensure_death_blackout()
	if blk != null:
		blk.visible = true
		blk.color = Color(0.0, 0.0, 0.0, 0.0)
		blk.move_to_front()

	# Move cleanly to full black screen, hold briefly, then transition straight to Main Menu.
	var tw := create_tween()
	_death_tween = tw
	if blk != null:
		tw.tween_property(blk, "color:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	else:
		tw.tween_interval(0.45)
	tw.tween_callback(func() -> void:
		if not _death_screen_active:
			return
		_death_can_restart = true
	)
	tw.tween_interval(0.95)
	tw.tween_callback(func() -> void:
		if _death_screen_active:
			_exit_death_screen()
	)

func _exit_death_screen() -> void:
	if _death_tween and _death_tween.is_valid():
		_death_tween.kill()
	_death_screen_active = false
	_death_can_restart = false
	if _death_hint_lbl != null:
		_death_hint_lbl.visible = false
	if _owo_rect != null:
		_owo_rect.visible = false
		_owo_rect.scale = Vector2.ONE
		_owo_rect.modulate = Color.WHITE
	if screen_bg != null and _term_bg_captured:
		screen_bg.color = _term_base_bg_color
	_lines.clear()
	_clear_stage3d_boss()
	RunState.reset_run(false)
	RunState.last_loop_outcome = "defeat"
	RunState.save_profile()
	_reset_tablet_if_present()
	_set_tablet_fullscreen(false, true)
	_enter_startup_menu()
	var blk := _ensure_death_blackout()
	if blk != null:
		blk.visible = true
		blk.color = Color(0.0, 0.0, 0.0, 1.0)
		blk.move_to_front()
		var ftw := blk.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		ftw.tween_property(blk, "color:a", 0.0, 0.65)
		ftw.tween_callback(func() -> void:
			blk.visible = false
		)

func _execute_sudo_command(args: Array) -> void:
	if not RunState.has_sudo():
		AudioManager.play_sfx("bad_command")
		_append_log("[color=red]sudo: user is not in the sudoers file. (Requires 'sudo' item)[/color]")
		return
	if args.is_empty():
		_append_log("[color=yellow]usage: sudo <kill | heal [amt] | give <code|coins> [qty] | skip | worm ... | any cmd>[/color]")
		return
	var sub := str(args[0]).to_lower()
	match sub:
		"kill":
			var room := RunState.get_current_room()
			if room != null and not room.completed and RunState.enemy_hp > 0:
				RunState.enemy_hp = 0
				for ce in RunState.combat_enemies:
					ce["hp"] = 0
				room.completed = true
				_sync_dead_enemies_3d()
				_append_log("[color=#ff66cc][SUDO] Process terminated. Enemy HP -> 0; room cleared![/color]")
			else:
				_append_log("[color=gray][SUDO] No active enemy to terminate.[/color]")
		"heal":
			var amt := str(args[1]).to_int() if (args.size() >= 2 and str(args[1]).is_valid_int()) else RunState.max_hp
			RunState.hp = mini(RunState.max_hp, RunState.hp + amt)
			AudioManager.play_sfx("heal_med", 0.04)
			_append_log("[color=lime][SUDO] HP -> %d/%d[/color]" % [RunState.hp, RunState.max_hp])
		"give":
			if args.size() < 2:
				_append_log("[color=yellow]usage: sudo give <item_code|pickup_code|coins> [qty][/color]")
				return
			var code := str(args[1]).to_lower()
			var qty := str(args[2]).to_int() if (args.size() >= 3 and str(args[2]).is_valid_int()) else 1
			if RunState.add_item(code):
				_append_log("[color=lime][SUDO] Granted item '%s'.[/color]" % code)
			elif RunState.add_pickup(code, maxi(1, qty)):
				_append_log("[color=lime][SUDO] Granted %dx '%s'.[/color]" % [maxi(1, qty), code])
			else:
				_append_log("[color=red][SUDO] Unknown item/pickup '%s'.[/color]" % code)
		"skip", "enter":
			var room := RunState.get_current_room()
			if room != null:
				room.completed = true
			var res := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*enter", "tokens": ["next"]}]})
			for l in res.get("lines", []):
				_append_log(l)
		"worm":
			var w_res := WorldFilesystem.apply_worm(RunState, args.slice(1))
			for l in w_res.get("lines", []):
				_append_log(l)
		_:
			var tail := _get_raw_tail("sudo")
			var parsed := CommandParser.parse_command(tail, 9999, RunState.end_turn_keyword)
			if parsed.get("ok", false) and parsed.get("type", "") == "action":
				var ares := GameplayLoop.execute_action(RunState, parsed)
				for l in ares.get("lines", []):
					_append_log(l)
			elif parsed.get("ok", false) and parsed.get("type", "") == "free":
				_execute_free_command(parsed["verb"], parsed["args"])
			else:
				_append_log("[color=#ff66cc][SUDO] Executed override: %s[/color]" % _escape_bbcode(tail))

func _call_nyanbert_helper() -> void:
	var s3d := get_tree().root.find_child("RoomStage3D", true, false)
	var cur_room: RoomData = RunState.get_current_room()
	var is_shop := (cur_room != null and cur_room.room_type == RoomData.RoomType.SHOP)
	if s3d != null and s3d.has_method("show_meowbert_in_room") and not is_shop:
		s3d.show_meowbert_in_room("open")
		if is_inside_tree():
			var t := get_tree().create_timer(3.5)
			t.timeout.connect(func() -> void:
				if is_instance_valid(s3d) and _tut_phase == TutPhase.OFF:
					var r_now := RunState.get_current_room()
					if r_now == null or r_now.room_type != RoomData.RoomType.SHOP:
						if s3d.has_method("hide_meowbert_in_room"):
							s3d.hide_meowbert_in_room()
			)
	AudioManager.play_sfx("voice_nyanbert", 0.06, 0.14)

	var tips: Array[String] = []
	if cur_room != null and not cur_room.completed and not GameplayLoop.is_free_time_zone(cur_room):
		var e: EnemyData = GameDB.enemies.get(cur_room.enemy_id, null)
		if e != null:
			var sense := "You get the sense %s doesn't like plain, predictable swings." % e.display_name_key
			match cur_room.enemy_id:
				"fluffy_rabbit":
					sense = "I sense %s is waiting for a lone strike — chaining moves might throw it off." % e.display_name_key
				"static_hound":
					sense = "%s looks armored against single hits... maybe chaining two moves with '|' will get through." % e.display_name_key
				"syntax_leech":
					sense = "Feels like %s is cramping your terminal. A steady 'def' might push it back." % e.display_name_key
				"flag_jammer":
					sense = "%s seems to remember whatever word you just used. Try mixing things up or 'clear'." % e.display_name_key
			tips.append("[color=aqua]Nyanbert:[/color] '%s'" % sense)
			if cur_room.enemy_id in ["fluffy_rabbit", "static_hound", "syntax_leech"]:
				tips.append("[color=aqua]Nyanbert:[/color] 'Also... it looks nervous. Maybe [b]talk[/b] could make it back off.'")
		var next_uc := RunState.get_next_undiscovered_command([
			{"cmd": "brk", "desc": "knocks a stubborn foe off balance"},
			{"cmd": "pry", "desc": "turns a blow back"},
			{"cmd": "drn", "desc": "pulls warmth back from a hit"},
			{"cmd": "hex", "desc": "leaves lingering static on a target"},
			{"cmd": "swp", "desc": "catches everyone in the room"},
		])
		if not next_uc.is_empty():
			var ucmd := str(next_uc.get("cmd", ""))
			RunState.register_discovered_command(ucmd)
			tips.append("[color=aqua]Nyanbert:[/color] 'I sense [color=#ff66cc][b]%s[/b][/color] might work in this place — %s.'" % [ucmd, str(next_uc.get("desc", ""))])
	else:
		var hint: Dictionary = RunState.get_next_fight_note_hint(cur_room)
		var hint_cmd := str(hint.get("cmd", ""))
		if not hint_cmd.is_empty():
			RunState.register_discovered_command(hint_cmd)
		tips.append("[color=aqua]Nyanbert:[/color] '%s'" % str(hint.get("text", "Try looking around with look and inspect.")))
		if RunState.hp <= int(RunState.max_hp * 0.45):
			tips.append("[color=aqua]Nyanbert:[/color] 'You look pretty rough... might want to check your bag for something to patch up.'")
		else:
			var next_uc0 := RunState.get_next_undiscovered_command([
				{"cmd": "brk", "desc": "knocks a stubborn foe off balance"},
				{"cmd": "pry", "desc": "turns a blow back"},
				{"cmd": "drn", "desc": "pulls warmth back from a hit"},
				{"cmd": "hex", "desc": "leaves lingering static on a target"},
				{"cmd": "swp", "desc": "catches everyone in the room"},
			])
			if not next_uc0.is_empty():
				var ucmd0 := str(next_uc0.get("cmd", ""))
				RunState.register_discovered_command(ucmd0)
				tips.append("[color=aqua]Nyanbert:[/color] 'Poke around with [b]look[/b] and [b]inspect[/b] — I sense something unusual like [color=#ff66cc][b]%s[/b][/color] hidden nearby.'" % ucmd0)

	for tp in tips:
		_append_log(tp)

const SUDO_TEST_COMMANDS: Array[String] = [
	"boss", "@boss", "@door", "@edmerge", "@flat", "@maker", "@idle",
	"@debugslots", "@regenslots", "@regenfill", "@slotroom", "@validate", "@testroom",
	"@sfx", "@music", "@intro", "@rareintro", "debug",
]

func _is_fnf_room_active() -> bool:
	var r := RunState.get_current_room()
	return r != null and not r.completed and r.enemy_id == "rhythm_phantom"

func _log_examined_item(code: String, owned: bool) -> void:
	var it := GameDB.get_item_by_code(code)
	if it == null:
		_append_log("[color=lime]%s[/color] — owned item" % code)
		return
	var owner_tag := "" if owned else " [color=gray](not in inventory)[/color]"
	var stats: Array[String] = []
	if it.hp_delta != 0:
		stats.append("HP %+d" % it.hp_delta)
	if it.atk_delta != 0:
		stats.append("ATK %+d" % it.atk_delta)
	if it.char_limit_delta != 0:
		stats.append("Chars %+d" % it.char_limit_delta)
	var stat_str := " [%s]" % ", ".join(stats) if not stats.is_empty() else ""
	_append_log("[color=lime]%s[/color] (%s)%s%s — %s" % [it.code, it.display_name_key, stat_str, owner_tag, it.description_key])

func _log_examined_pickup(code: String, count: int) -> void:
	var pk := GameDB.get_pickup_by_code(code)
	if pk == null:
		_append_log("[color=aqua]%s[/color] (x%d)" % [code, count])
		return
	var qty_str := " (x%d)" % count if count > 0 else " [color=gray](not in inventory)[/color]"
	var val_str := " [val:%d]" % pk.value if pk.value != 0 else ""
	_append_log("[color=aqua]%s[/color]%s%s — %s" % [pk.code, qty_str, val_str, pk.display_name_key])

func _execute_free_command(verb: String, args: Array) -> void:
	if verb in SUDO_TEST_COMMANDS and not RunState.has_sudo():
		AudioManager.play_sfx("bad_command")
		_append_log("[color=red]Permission denied: '%s' requires sudo rights.[/color]" % verb)
		return
	if verb in ["fnf", "@fnf"] and not RunState.has_sudo() and not _is_fnf_room_active():
		AudioManager.play_sfx("bad_command")
		_append_log("[color=red]Permission denied: '%s' requires sudo rights outside a Rhythm Phantom encounter.[/color]" % verb)
		return
	if verb in ["boss", "@boss", "fnf", "@fnf", "@door", "@edmerge", "@flat", "@maker", "@idle"]:
		_drop_paper_mode() # these take the screen or the tablet over
	match verb:
		"call", "nyanbert":
			var target := str(args[0]).strip_edges().to_lower() if not args.is_empty() else ("nyanbert" if verb == "nyanbert" else "")
			if target != "nyanbert" and target != "meowbert":
				_append_log("[color=yellow]usage: call nyanbert[/color]")
			else:
				_call_nyanbert_helper()
		"help":
			var hint_pool: Array[Dictionary] = [
				{"cmd": "foc | atk", "desc": "chained hit, breaks armor"},
				{"cmd": "brk", "desc": "stuns target"},
				{"cmd": "pry", "desc": "counters next hit"},
				{"cmd": "drn", "desc": "drains HP on hit"},
				{"cmd": "hex", "desc": "lingering DoT"},
				{"cmd": "swp", "desc": "hits all enemies"},
			]
			for uc in RunState.run_unique_commands:
				hint_pool.append({"cmd": str(uc.get("cmd", "")), "desc": str(uc.get("desc", ""))})
			var hres: Dictionary = RunState.consume_next_help_hint(hint_pool)
			var hstatus := str(hres.get("status", "empty"))
			if hstatus == "ok":
				_append_log("[color=#ff66cc]%s[/color] — %s [color=gray](%d/%d)[/color]" % [str(hres["cmd"]), str(hres["desc"]), int(hres["used"]), int(hres["limit"])])
			elif hstatus == "limit":
				_append_log("[color=gray]Help limit reached (%d/%d). Check tablet back (Alt) or type tip.[/color]" % [int(hres["used"]), int(hres["limit"])])
			else:
				_append_log("[color=gray]Nothing new left. Check tablet back (Alt) or type tip.[/color]")
		"tip":
			var tip_line := RunState.next_tip_line()
			if not tip_line.is_empty():
				_append_log("[color=#6b8f71]Tip: %s[/color]" % tip_line)
		"clear", "cls":
			_lines.clear()
			if GameplayLoop.clear_verb_lock_on_clear(RunState):
				_append_log("[color=aqua][BUFFER CLEARED] Flag Jammer lost track of your last command — repeat verbs unlocked.[/color]")
			_redraw()
		"@tutorial", "tutorial":
			_start_meowbert_tutorial(true)
		"reset":
			_close_dialog_menu()
			RunState.active_door_boss.clear()
			RunState.active_door_minigame.clear()
			if _bsod_desktop_app != null and _bsod_desktop_app.has_method("finish_boss") and _bsod_desktop_app.is_boss_active():
				_bsod_desktop_app.finish_boss(false)
			if _pencil_boss_overlay != null and _pencil_boss_overlay.has_method("finish_boss") and _pencil_boss_overlay.is_boss_active():
				_pencil_boss_overlay.finish_boss(false)
			RunState.reset_run(false)
			RunState.save_profile()
			_apply_current_run_room_3d()
			_append_log("[color=yellow]Clean run started.[/color]")
			for rl in GameplayLoop.describe_room(RunState):
				_append_log(rl)
		"note":
			var note_body := _get_raw_tail("note")
			if note_body.is_empty():
				_append_log("[color=yellow]usage: note <text> (or Alt to write on tablet back)[/color]")
			else:
				RunState.add_tablet_back_note(note_body)
				if RunState.has_save_profile():
					RunState.save_profile()
				_append_log("[color=lime]Note saved to tablet back.[/color]")
		"py", "python":
			var py_src := _get_raw_tail(verb)
			var py_res := _code_interp.run_python(py_src)
			for l in py_res.get("lines", []):
				_append_log(l)
		"cpp", "c++":
			var cpp_src := _get_raw_tail(verb)
			var cpp_res := _code_interp.run_cpp(cpp_src)
			for l in cpp_res.get("lines", []):
				_append_log(l)
		"sudo":
			_execute_sudo_command(args)
		"fnf", "@fnf":
			var track := "rhythm_part1"
			if not args.is_empty():
				var a0 := str(args[0]).to_lower()
				if a0 == "2" or a0 == "part2" or a0 == "completewaste":
					track = "rhythm_part2"
				elif a0 != "1" and a0 != "part1":
					track = a0
			var fnf := _ensure_fnf_desktop_app()
			_spawn_stage3d_boss("rhythm_phantom")
			_append_log("[color=#ff66cc][FNF.EXE] Launching in desktop (%s)... Use Arrows or WASD.[/color]" % track)
			fnf.start_battle(track, "Rhythm Phantom")
		"@door":
			var arg0 := str(args[0]).to_lower() if not args.is_empty() else "simon"
			var kind := "depressed_door" if arg0.begins_with("d") else "simon_says"
			RunState.active_door_minigame = DoorMinigame.create_state(kind, int(Time.get_ticks_msec() % 10000))
			RunState.active_door_minigame["practice"] = true
			_start_door_music(kind)
			for l in DoorMinigame.format_intro(RunState.active_door_minigame):
				_append_log(l)
		"boss", "@boss":
			var bkind := str(args[0]).to_lower() if not args.is_empty() else ""
			match bkind:
				"door":
					_door_prev_music = AudioManager.get_current_track() if not AudioManager.get_current_track().is_empty() else "explore"
					AudioManager.play_music("boss_door", 0.35, true)
					RunState.active_door_boss = DoorBossChase.create_state(int(Time.get_ticks_msec() % 10000), RunState.loop_count)
					_spawn_stage3d_boss("door_boss")
					for l in DoorBossChase.format_room(RunState.active_door_boss):
						_append_log(l)
				"bsod", "win95":
					_door_prev_music = AudioManager.get_current_track() if not AudioManager.get_current_track().is_empty() else "explore"
					if _is_tablet_fullscreen:
						_set_tablet_fullscreen(false, true)
					_spawn_stage3d_boss("win95_bsod")
					var bsod := _ensure_bsod_desktop_app()
					_append_log("[color=aqua][BSOD] FATAL EXCEPTION 0E — Launching Win95 Desktop gauntlet...[/color]")
					bsod.start_boss()
				"pencil", "paper":
					_door_prev_music = AudioManager.get_current_track() if not AudioManager.get_current_track().is_empty() else "explore"
					var pb := _ensure_pencil_boss_overlay()
					if pb != null:
						_spawn_stage3d_boss("pencil_boss")
						_append_log("[color=yellow][PAPER WARDEN] Your 3D tablet was stolen! Write commands by hand on paper![/color]")
						pb.start_boss()
				"emma", "mom":
					_start_emma_final_boss()
				"tablet", "breaker":
					var tres := RunState.debug_spawn_tablet_breaker(str(args[1]).to_lower() if args.size() >= 2 else "")
					if bool(tres["ok"]):
						current_mode = "attack"
						_apply_current_run_room_3d()
						for l in GameplayLoop.describe_room(RunState):
							_append_log(l)
					else:
						_append_log("[color=red]%s[/color]" % str(tres["msg"]))
				"maker", "gamemaker":
					if _is_tablet_fullscreen:
						_set_tablet_fullscreen(false, true)
					var gm_b := _ensure_game_maker_app()
					_append_log("[color=aqua][NYANBERT'S GAME MAKER] Make me a game right now, human![/color]")
					gm_b.start_minigame()
				_:
					_append_log("[color=yellow]usage: @boss <door | bsod | pencil | emma | maker | tablet [enemy]>[/color]")
		"@maker":
			if _is_tablet_fullscreen:
				_set_tablet_fullscreen(false, true)
			var gm := _ensure_game_maker_app()
			_append_log("[color=aqua][NYANBERT'S GAME MAKER] Make me a game right now, human![/color]")
			gm.start_minigame()
		"@idle":
			var kind := str(args[0]).to_lower() if not args.is_empty() else ""
			var tab_i := get_tree().root.find_child("Tablet3D", true, false)
			if tab_i != null and tab_i.has_method("trigger_idle_trick"):
				var res := str(tab_i.trigger_idle_trick(kind, true))
				_append_log("[color=aqua][IDLE] Triggered: %s (usage: @idle <napkin | holofood | holonpc | arp | gio | spin | stop>)[/color]" % res)
			else:
				_append_log("[color=yellow][IDLE] Tablet3D not available.[/color]")
		"@edmerge":
			_start_ed_merge_scene()
		"@flat":
			var flat := _ensure_flat_hub_overlay()
			if flat != null:
				_append_log("[color=aqua]Returning to your small flat (WASD + Mouse, E to interact)...[/color]")
				flat.enter_flat()
		"s":
			_append_log("s, st [-i|-e|-m], inv, ls [/room|/inv], cat </room/...|code>, worm <path> <key> <±1..3>, look, inspect <target>, bios, @flip, tip, help, @quit")
		"ls":
			var target_dir := str(args[0]) if not args.is_empty() else "/"
			var ls_res := WorldFilesystem.list_dir(RunState, target_dir)
			for l in ls_res.get("lines", []):
				_append_log(l)
		"worm", "*worm", "$worm":
			var w_res := WorldFilesystem.apply_worm(RunState, args)
			if bool(w_res.get("ok", false)):
				AudioManager.play_sfx("attack_pipe", 0.04)
			else:
				AudioManager.play_sfx("bad_command")
			for l in w_res.get("lines", []):
				_append_log(l)
		"st":
			if args.has("-i"):
				_append_log("HP:%d/%d ATK:%d LIM:%d COINS:%d COF:%d%%" % [RunState.hp, RunState.max_hp, RunState.base_atk, RunState.get_effective_char_limit(), RunState.money, RunState.coffee])
			elif args.has("-e"):
				for l in GameplayLoop.describe_room(RunState, true):
					_append_log(l)
			elif args.has("-m"):
				var words_str := ", ".join(RunState.discovered_commands) if not RunState.discovered_commands.is_empty() else "none yet"
				var clue_keys: Array[String] = []
				for ck in RunState.story_clues.keys():
					clue_keys.append(str(ck))
				var clues_str := ", ".join(clue_keys) if not clue_keys.is_empty() else "none yet"
				var ed_lbl := "REUNITED" if RunState.ed_reunited else ("INTERRUPTED (retry next loop)" if RunState.ed_merge_ruined else "SEARCHING")
				var rel_parts: Array[String] = []
				for nid in ["arp", "gio", "emma"]:
					var nst: Dictionary = RunState.get_npc_state(nid)
					rel_parts.append("%s:%s" % [str(nst.get("name", nid)), RunState.get_npc_attitude_label(int(nst.get("attitude", 0)))])
				_append_log("[color=aqua]== MEMORY ==[/color]")
				_append_log("[color=lime]Words:[/color] %s" % words_str)
				_append_log("[color=yellow]Clues (%d):[/color] %s" % [clue_keys.size(), clues_str])
				_append_log("[color=aqua]Faces:[/color] %s | Ed: %s" % [" | ".join(rel_parts), ed_lbl])
			else:
				_append_log("HP %d/%d" % [RunState.hp, RunState.max_hp])
		"inv", "inventar":
			var it_str := ", ".join(RunState.inventory_codes) if not RunState.inventory_codes.is_empty() else "none"
			var pk_parts: Array[String] = []
			for pk in RunState.pickup_counts.keys():
				pk_parts.append("%sx%d" % [str(pk), int(RunState.pickup_counts[pk])])
			var pk_str := ", ".join(pk_parts) if not pk_parts.is_empty() else "none"
			_append_log("[color=yellow]items:[/color] %s | [color=aqua]pickups:[/color] %s | [color=lime]coins: %d[/color]" % [it_str, pk_str, RunState.money])
		"shop", "list":
			var sr := RunState.get_current_room()
			if sr != null and sr.room_type == RoomData.RoomType.SHOP:
				for sl in GameplayLoop.format_shop_list(RunState):
					_append_log(sl)
			else:
				_append_log("[color=gray]Not in a shop. Use 'inv' to check your items.[/color]")
		"examine":
			var ex_room := RunState.get_current_room()
			var has_dead_body := ex_room != null and ex_room.completed and not ex_room.enemy_id.is_empty()
			if args.is_empty():
				if RunState.inventory_codes.is_empty() and RunState.pickup_counts.is_empty():
					if has_dead_body:
						_append_log("[color=gray]Your inventory is empty. Room remains: examine body (%s)[/color]" % ex_room.enemy_id)
					else:
						_append_log("[color=gray]Your inventory is empty. Usage: examine <code>[/color]")
				else:
					for code in RunState.inventory_codes:
						_log_examined_item(str(code).to_lower(), true)
					for pk_code in RunState.pickup_counts.keys():
						var cnt := int(RunState.pickup_counts[pk_code])
						if cnt > 0:
							_log_examined_pickup(str(pk_code).to_lower(), cnt)
					if has_dead_body:
						_append_log("[color=gray]Room remains: examine body (%s)[/color]" % ex_room.enemy_id)
			else:
				var q := str(args[0]).to_lower()
				if has_dead_body and q in ["body", "corpse", ex_room.enemy_id.to_lower()]:
					var en := GameDB.get_enemy_by_id_or_tag(ex_room.enemy_id)
					if en != null:
						_append_log("[color=red]%s[/color] [DEFEATED] (HP:0/%d ATK:%d) — %s" % [en.display_name_key, en.max_hp, en.base_atk, en.rule_description_key])
					else:
						_append_log("[color=red]%s[/color] [DEFEATED] — remains lie on the floor." % ex_room.enemy_id)
				elif RunState.inventory_codes.has(q) or GameDB.get_item_by_code(q) != null:
					_log_examined_item(q, RunState.inventory_codes.has(q))
				elif int(RunState.pickup_counts.get(q, 0)) > 0 or GameDB.get_pickup_by_code(q) != null:
					_log_examined_pickup(q, int(RunState.pickup_counts.get(q, 0)))
				else:
					_append_log("[color=red]No item, pickup, or body matching '%s'.[/color]" % q)
		"search", "find", "scavenge", "rummage":
			var sres := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*search", "tokens": args}]})
			for l in sres.get("lines", []):
				_append_log(l)
		"check", "read", "view", "scan", "observe", "study":
			var cres := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*inspect" if not args.is_empty() else "*look", "tokens": args}]})
			for l in cres.get("lines", []):
				_append_log(l)
		"loot", "rob", "take", "grab", "collect", "claim", "get", "pick", "steal":
			var lres := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*loot", "tokens": args}]})
			for l in lres.get("lines", []):
				_append_log(l)
			var l_room := RunState.get_current_room()
			if l_room != null and l_room.room_type == RoomData.RoomType.ACTION_CHEST and l_room.completed:
				var s3d_c := get_tree().root.find_child("RoomStage3D", true, false)
				if s3d_c != null and s3d_c.has_method("spawn_chest"):
					s3d_c.spawn_chest(true)
		"open":
			var o_room := RunState.get_current_room()
			if o_room != null and o_room.room_type == RoomData.RoomType.ACTION_CHEST and not o_room.completed:
				var ores := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*loot", "tokens": args}]})
				for l in ores.get("lines", []):
					_append_log(l)
				if o_room.completed:
					var s3d_o := get_tree().root.find_child("RoomStage3D", true, false)
					if s3d_o != null and s3d_o.has_method("spawn_chest"):
						s3d_o.spawn_chest(true)
			else:
				_handle_enter_door(args)
		"heal", "drink", "consume":
			var u_args: Array = args if not args.is_empty() else ["med"]
			var ures := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*use", "tokens": u_args}]})
			for l in ures.get("lines", []):
				_append_log(l)
		"speak", "chat", "ask":
			var tres := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "#talk", "tokens": args}]})
			for l in tres.get("lines", []):
				_append_log(l)
		"purchase":
			var bres := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*buy", "tokens": args}]})
			for l in bres.get("lines", []):
				_append_log(l)
		"cat", "inspect":
			if args.is_empty():
				_append_log("[color=yellow]usage: cat </room/...|/inv/...|code> (items: %d, pickups: %d, enemies: %d)[/color]" % [GameDB.items.size(), GameDB.pickups.size(), GameDB.enemies.size()])
			elif verb == "cat" and WorldFilesystem.is_fs_path(str(args[0])):
				var fs_res := WorldFilesystem.read_file(RunState, str(args[0]))
				for l in fs_res.get("lines", []):
					_append_log(l)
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
				elif verb == "inspect":
					var ires := GameplayLoop.execute_action(RunState, {"segments": [{"verb": "*inspect", "tokens": args}]})
					if bool(ires.get("silent", false)):
						if not _lines.is_empty():
							_lines.pop_back()
					else:
						_starter_hint_cmds += 1
						for l in ires.get("lines", []):
							_append_log(l)
				else:
					if not _lines.is_empty():
						_lines.pop_back()
		"use", "*use":
			var target_code := ""
			var bomb_target := ""
			for a in args:
				var s := str(a).to_lower()
				if s == "-i":
					continue
				if target_code.is_empty():
					target_code = s
				elif bomb_target.is_empty():
					bomb_target = s
			if target_code.is_empty():
				_append_log("[color=yellow]usage: use <code> (med, key, pick, bmb, ptr)[/color]")
			elif _tut_phase == TutPhase.FIGHT and _tut_turn_used:
				AudioManager.play_sfx("bad_command")
				_append_log("[color=red]action used. enter %s to end turn.[/color]" % RunState.end_turn_keyword)
				_meow_say("Already moved this turn. Send ; so I can swing back.")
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
				if _tut_phase == TutPhase.OFF and ok and target_code == "bmb":
					# Real fight: the bomb actually damages an enemy (target code optional).
					var b_res := GameplayLoop.apply_bomb_in_combat(RunState, bomb_target)
					for l in b_res.get("lines", []):
						_append_log(l)
					var b_dmg := int(b_res.get("dmg_dealt", 0))
					if b_dmg > 0:
						var b_fx := get_tree().root.find_child("HitFxOverlay", true, false)
						if b_fx != null and b_fx.has_method("play_hit_fx"):
							b_fx.play_hit_fx("", b_dmg)
						_sync_dead_enemies_3d()
						var b_room := RunState.get_current_room()
						if b_room != null and b_room.completed:
							AudioManager.play_music(AudioManager.pick_explore_track(), 0.85, true)
				if _tut_phase == TutPhase.FIGHT and ok and target_code == "bmb":
					_tut_meow_hp = maxi(0, _tut_meow_hp - 30)
					var hit_fx := get_tree().root.find_child("HitFxOverlay", true, false)
					if hit_fx != null and hit_fx.has_method("play_hit_fx"):
						hit_fx.play_hit_fx("", 30)
					var s3d_m := get_tree().root.find_child("RoomStage3D", true, false)
					if s3d_m != null and s3d_m.has_method("play_meowbert_hit"):
						s3d_m.play_meowbert_hit()
					_append_log("[color=aqua]Dealt 30 DMG to Meowbert (%d/%d HP).[/color]" % [_tut_meow_hp, _tut_meow_max_hp])
					_tut_turn_used = true
					if _tut_meow_hp <= 0:
						_on_tutorial_meowbert_defeated()
					else:
						_meow_say("Boom. Turn's spent, send ; to pass it over.")
		"fov":
			_cmd_fov(str(args[0]) if args.size() >= 1 else "")
		"set", "aspect", "@aspect":
			var mode := ""
			if (verb == "aspect" or verb == "@aspect") and args.size() >= 1:
				mode = str(args[0])
			elif verb == "set" and args.size() >= 2 and str(args[0]).to_lower() == "aspect":
				mode = str(args[1])
			if verb == "set" and args.size() >= 1 and str(args[0]).to_lower() == "fov":
				_cmd_fov(str(args[1]) if args.size() >= 2 else "")
			elif mode.is_empty():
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
			var pause_menu := get_tree().root.find_child("VhsPauseOverlay", true, false) if _paper_state != PaperState.OFF else null
			if pause_menu != null: # no screen in the hands: the same menu as with F10
				pause_menu.open_settings.call_deferred()
			else:
				_set_bios_open(true)
		"@rareintro":
			_start_intro_sequence(true)
		"@intro":
			_start_intro_sequence(false)
		"@menu":
			_enter_startup_menu()
		"@enter", "enter", "move", "go", "walk", "step", "advance", "proceed", "next", "leave":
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
		_append_log("[color=magenta]debug: -a($) -d(#) -w(*) -s(@) --room <0-5> --give <code> --spawn <enemy|chest|shop|dialog> [id] --stat <hp|maxhp|atk|lim|coins> <val> --attitude <npc> <val> --vfx [name] --exec <cmd>[/color]")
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
				for l in GameplayLoop.describe_room(RunState):
					_append_log(l)
			else:
				_append_log("[color=red]usage: debug --room <0-5>[/color]")
		"--spawn":
			if args.size() < 2:
				_append_log("[color=red]usage: debug --spawn <enemy [id]|chest [code]|shop|dialog [arp|gio|emma]>[/color]")
				return
			var kind := str(args[1]).to_lower()
			var res: Dictionary = {}
			match kind:
				"enemy", "e":
					var eid := str(args[2]).to_lower() if args.size() >= 3 else "fluffy_rabbit"
					res = RunState.debug_spawn_enemy(eid)
				"chest", "c":
					var icode := str(args[2]).to_lower() if args.size() >= 3 else ""
					res = RunState.debug_spawn_chest(icode)
				"shop":
					res = RunState.debug_spawn_shop()
				"dialog", "npc":
					var nid := str(args[2]).to_lower() if args.size() >= 3 else ""
					res = RunState.debug_spawn_dialog(nid)
				_:
					res = {"ok": false, "msg": "unknown spawn type '%s' (enemy, chest, shop, dialog)" % kind}
			if res.get("ok", false):
				_append_log("[color=magenta]%s[/color]" % str(res.get("msg", "")))
				_apply_current_run_room_3d()
				for l in GameplayLoop.describe_room(RunState):
					_append_log(l)
			else:
				_append_log("[color=red]%s[/color]" % str(res.get("msg", "")))
		"--stat":
			if args.size() >= 3 and str(args[2]).is_valid_int():
				var sres := RunState.debug_set_stat(str(args[1]), int(args[2]))
				if sres.get("ok", false):
					_append_log("[color=magenta]stats -> %s[/color]" % str(sres.get("msg", "")))
				else:
					_append_log("[color=red]%s[/color]" % str(sres.get("msg", "")))
			else:
				_append_log("[color=red]usage: debug --stat <hp|maxhp|atk|lim|coins> <value>[/color]")
		"--attitude":
			if args.size() >= 3 and str(args[2]).is_valid_int():
				var nid := str(args[1]).to_lower()
				var aval := clampi(int(args[2]), -2, 2)
				var st := RunState.get_npc_state(nid)
				st["attitude"] = aval
				RunState.npc_states[nid] = st
				var s3d_att := get_tree().root.find_child("RoomStage3D", true, false)
				if s3d_att != null and s3d_att.has_method("update_npc_attitude"):
					s3d_att.update_npc_attitude(nid, aval)
				_append_log("[color=magenta]attitude: %s -> %d (%s)[/color]" % [nid, aval, RunState.get_npc_attitude_label(aval)])
			else:
				_append_log("[color=red]usage: debug --attitude <emma|arp|gio|meowbert> <-2..2>[/color]")
		"--vfx":
			var hit_fx := get_tree().root.find_child("HitFxOverlay", true, false)
			if hit_fx == null or not hit_fx.has_method("play_hit_fx"):
				_append_log("[color=red]HitFxOverlay not found in scene.[/color]")
			else:
				hit_fx.reload_vfx()
				var fx_name := str(args[1]) if args.size() >= 2 else ""
				var played: String = hit_fx.play_hit_fx(fx_name, 15)
				_append_log("[color=magenta]vfx -> %s (loaded: %s)[/color]" % [played, ", ".join(hit_fx.get_vfx_names())])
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
	_leave_meowbert_behind()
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
	var available_walls: Array[String] = []
	for d in doors:
		var w := str(d.get("wall", "")).to_lower()
		if w == "back":
			w = "forward"
		if not w.is_empty():
			available_walls.append(w)

	if args.is_empty():
		var wall_list := ", ".join(available_walls) if not available_walls.is_empty() else "forward"
		_append_log("[color=yellow]usage: enter <forward|left|right> (doors here: %s)[/color]" % wall_list)
		return

	var q := str(args[0]).strip_edges().to_lower()
	if q == "front" or q == "back" or q == "f":
		q = "forward"
	elif q == "l":
		q = "left"
	elif q == "r":
		q = "right"

	var chosen: Dictionary = {}
	if q == "next" or q == "n":
		for d in doors:
			if not bool(d.get("locked", false)):
				chosen = d
				break
		if chosen.is_empty() and not doors.is_empty():
			chosen = doors[0]
	elif q.is_valid_int():
		var idx := int(q) - 1
		if idx >= 0 and idx < doors.size():
			chosen = doors[idx]
	else:
		for d in doors:
			var wall := str(d.get("wall", "")).to_lower()
			var norm_wall := "forward" if wall == "back" else wall
			var tgt := str(d.get("target_theme", "")).to_lower()
			if norm_wall == q or wall == q or tgt.contains(q):
				chosen = d
				break

	if not doors.is_empty() and chosen.is_empty():
		_append_log("[color=red]No door on the %s wall. (Doors here: %s)[/color]" % [q, ", ".join(available_walls)])
		return
	if not chosen.is_empty() and bool(chosen.get("locked", false)):
		AudioManager.play_sfx("door_locked")
		_append_log("[color=red]That door is locked.[/color]")
		return

	var cur_room: RoomData = RunState.get_current_room()
	if cur_room != null:
		var res := GameplayLoop._handle_enter_next(RunState, cur_room)
		if not bool(res.get("ok", false)):
			for l in res.get("lines", []):
				_append_log(l)
			return
		var chosen_wall := str(chosen.get("wall", "forward")).to_lower()
		var door_style := str(chosen.get("style", ""))
		var s3d := get_tree().root.find_child("RoomStage3D", true, false)
		AudioManager.play_sfx("door_open", 0.04)
		if s3d != null and s3d.has_method("play_door_open_anim"):
			s3d.play_door_open_anim(chosen_wall, 0.45)

		var open_flat := bool(res.get("open_flat", false))
		var dest := str(res.get("dest_label", "NEXT ROOM"))
		var out_lines: Array = res.get("lines", [])
		var launch_door_boss := bool(res.get("launch_door_boss", false))
		var launch_bsod := bool(res.get("launch_bsod", false))
		var launch_emma_boss := bool(res.get("launch_emma_boss", false))
		var launch_ed_merge := bool(res.get("launch_ed_merge", false))

		var r_sigil := GameplayLoop.get_room_mode(RunState.get_current_room())
		current_mode = "attack" if r_sigil == "$" else ("dialog" if r_sigil == "#" else "world")

		var do_transition := func() -> void:
			if open_flat:
				for l in out_lines:
					_append_log(l)
				RunState.save_profile()
				var flat := _ensure_flat_hub_overlay()
				if flat != null:
					flat.enter_flat()
				return
			_play_room_transition_tablet(dest, func() -> void:
				_apply_current_run_room_3d()
				RunState.save_profile()
				for l in out_lines:
					_append_log(l)
				if launch_door_boss:
					RunState.active_door_boss = DoorBossChase.create_state(int(Time.get_ticks_msec() % 10000), RunState.loop_count)
					_spawn_stage3d_boss("door_boss")
					for dl in DoorBossChase.format_room(RunState.active_door_boss):
						_append_log(dl)
					_redraw()
				elif launch_bsod:
					_door_prev_music = AudioManager.get_current_track() if not AudioManager.get_current_track().is_empty() else "explore"
					_spawn_stage3d_boss("win95_bsod")
					var bsod := _ensure_bsod_desktop_app()
					if bsod != null:
						bsod.start_boss()
				elif launch_emma_boss:
					_start_emma_final_boss()
				elif launch_ed_merge:
					_start_ed_merge_scene()
			, door_style)

		if is_inside_tree():
			var t := get_tree().create_timer(0.42)
			t.timeout.connect(do_transition)
		else:
			do_transition.call()
		return

	AudioManager.stop_music()
	var tgt_theme := str(chosen.get("target_theme", ""))
	var door_lbl := str(chosen.get("label", tgt_theme))
	_play_room_transition_tablet(door_lbl, func() -> void:
		_enter_3d_room(tgt_theme)
	, str(chosen.get("style", "")))

func _apply_current_run_room_3d() -> void:
	if not is_inside_tree():
		return
	var room: RoomData = RunState.get_current_room()
	if room == null:
		return
	_leave_meowbert_behind()
	_sync_tablet_tape()
	var stage2d := get_tree().root.find_child("RoomStage2D", true, false)
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false)
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	var spec: Dictionary = room.room_spec
	if spec.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("fallback_%d_%d" % [room.floor_index, room.room_index])
		spec = RoomConnectivityGraph.generate_connected_room(rng, "")
		room.room_spec = spec
	_current_room_spec = spec
	if stage2d:
		stage2d.visible = false
	if r3d_cont:
		r3d_cont.visible = true
	_sync_hidden_subviewports()
	if stage3d and stage3d.has_method("generate_slot_room"):
		stage3d.generate_slot_room(hash("F%dR%d" % [room.floor_index, room.room_index]), spec)
	elif stage3d and stage3d.has_method("apply_room_spec"):
		stage3d.apply_room_spec(spec)
	if stage3d != null:
		var is_fight := (room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS)
		if is_fight and not room.enemy_id.is_empty():
			if stage3d.has_method("clear_npc"):
				stage3d.clear_npc()
			if stage3d.has_method("clear_chest"):
				stage3d.clear_chest()
			var is_boss_room := (room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS)
			if stage3d.has_method("spawn_enemies") and not room.enemy_ids.is_empty():
				stage3d.spawn_enemies(room.enemy_ids, is_boss_room)
			elif stage3d.has_method("spawn_enemy"):
				stage3d.spawn_enemy(room.enemy_id, is_boss_room)
			_sync_dead_enemies_3d()
		elif room.room_type == RoomData.RoomType.ACTION_DIALOG or room.room_type == RoomData.RoomType.SHOP:
			if stage3d.has_method("clear_enemy"):
				stage3d.clear_enemy()
			if stage3d.has_method("clear_chest"):
				stage3d.clear_chest()
			var npc_id := str(room.character_ids[0]) if not room.character_ids.is_empty() else ("meowbert" if room.room_type == RoomData.RoomType.SHOP else "arp")
			var npc_att := int(RunState.get_npc_state(npc_id).get("attitude", 0))
			if stage3d.has_method("spawn_npc"):
				stage3d.spawn_npc(npc_id, npc_att)
			if room.room_type == RoomData.RoomType.SHOP and stage3d.has_method("spawn_shop_items"):
				stage3d.spawn_shop_items(RunState.shop_stock)
			elif stage3d.has_method("clear_shop_items"):
				stage3d.clear_shop_items()
		else:
			if stage3d.has_method("clear_enemy"):
				stage3d.clear_enemy()
			if stage3d.has_method("clear_npc"):
				stage3d.clear_npc()
			if stage3d.has_method("clear_shop_items"):
				stage3d.clear_shop_items()
			if room.room_type == RoomData.RoomType.ACTION_CHEST and stage3d.has_method("spawn_chest"):
				stage3d.spawn_chest(room.completed)
			elif stage3d.has_method("clear_chest"):
				stage3d.clear_chest()
	var target_track := "explore"
	match room.room_type:
		RoomData.RoomType.SHOP:
			target_track = AudioManager.pick_shop_track()
		RoomData.RoomType.ACTION_DIALOG:
			var d_npc := str(room.character_ids[0]).to_lower() if not room.character_ids.is_empty() else "arp"
			match d_npc:
				"arp":
					target_track = "dialog_duo_loneliness"
				"gio":
					target_track = "dialog_duo_literacy"
				"emma":
					target_track = "dialog_mother_sorry" if int(RunState.get_npc_state("emma").get("attitude", 0)) <= -1 else "explore_alt"
				_:
					target_track = AudioManager.pick_explore_track()
		RoomData.RoomType.ACTION_FIGHT:
			target_track = "combat_first"
		RoomData.RoomType.BOSS, RoomData.RoomType.FINAL_BOSS:
			target_track = "combat_boss"
		RoomData.RoomType.ANSWER_ROOM, RoomData.RoomType.EVENT_GLITCH, RoomData.RoomType.EVENT_MYSTERY:
			target_track = AudioManager.pick_explore_track()
		_:
			target_track = AudioManager.pick_explore_track()
	if room.completed and room.room_type != RoomData.RoomType.SHOP:
		target_track = AudioManager.pick_explore_track()
	AudioManager.play_music(target_track)

func _resolve_current_exit_door_style(explicit_style: String = "") -> String:
	if not explicit_style.is_empty():
		return explicit_style
	var doors: Array = _current_room_spec.get("doors", [])
	for d in doors:
		if not bool(d.get("locked", false)) and str(d.get("wall", "")) == "back":
			var st := str(d.get("style", ""))
			if not st.is_empty():
				return st
	for d in doors:
		if not bool(d.get("locked", false)):
			var st := str(d.get("style", ""))
			if not st.is_empty():
				return st
	return "office_wood"

func _ensure_door_transition_rect() -> TextureRect:
	if _door_trans_rect == null:
		_door_trans_rect = TextureRect.new()
		_door_trans_rect.name = "DoorTransitionRect"
		_door_trans_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_door_trans_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_door_trans_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_door_trans_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_door_trans_rect.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		_door_trans_rect.offset_left = -90.0
		_door_trans_rect.offset_top = -115.0
		_door_trans_rect.offset_right = 90.0
		_door_trans_rect.offset_bottom = 115.0
		_door_trans_rect.z_index = 20
		var sh := load("res://assets/shaders/door_open_distort.gdshader") as Shader
		if sh != null:
			_door_trans_mat = ShaderMaterial.new()
			_door_trans_mat.shader = sh
			_door_trans_mat.set_shader_parameter("open_amount", 0.0)
			_door_trans_mat.set_shader_parameter("pixel_steps", 96.0)
			_door_trans_rect.material = _door_trans_mat
		_door_trans_rect.visible = false
		add_child(_door_trans_rect)
	return _door_trans_rect

func _play_room_transition_tablet(_dest_label: String, on_midpoint: Callable, door_style: String = "") -> void:
	if not is_inside_tree():
		_lines.clear()
		if on_midpoint.is_valid():
			on_midpoint.call()
		return
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	const RAISE_DUR := 0.55
	const DROP_DUR := 0.85
	_room_loading = true
	_lines.clear()
	_redraw()

	var style := _resolve_current_exit_door_style(door_style)
	var door_png_path := RoomStage3DScript.get_door_png_path(style)
	var dr := _ensure_door_transition_rect()
	if ResourceLoader.exists(door_png_path):
		dr.texture = load(door_png_path) as Texture2D
	else:
		var abs_p := ProjectSettings.globalize_path(door_png_path)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null:
				dr.texture = ImageTexture.create_from_image(img)
	dr.modulate = Color(1.0, 1.0, 1.0, 1.0)
	dr.visible = (dr.texture != null)
	if _door_trans_mat != null:
		_door_trans_mat.set_shader_parameter("open_amount", 0.0)

	# Raise tablet fullscreen so the distorting door PNG fills the CRT transition
	if tab and tab.has_method("play_fnaf_raise"):
		tab.play_fnaf_raise(RAISE_DUR)
	_set_tablet_fullscreen(true, false)

	AudioManager.play_sfx("footstep", 0.08)
	var tw := create_tween()
	tw.tween_interval(0.32)
	tw.tween_callback(func() -> void: AudioManager.play_sfx("footstep", 0.08))
	tw.tween_interval(0.23)
	tw.tween_callback(func() -> void: AudioManager.play_sfx("door_open", 0.04))
	if _door_trans_mat != null:
		tw.tween_property(_door_trans_mat, "shader_parameter/open_amount", 0.94, 0.68).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	else:
		tw.tween_interval(0.68)
	tw.tween_callback(func() -> void: AudioManager.play_sfx("footstep", 0.06))
	tw.tween_property(dr, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		dr.visible = false
		_room_loading = false
		_lines.clear()
		if on_midpoint.is_valid():
			on_midpoint.call()
		_redraw()
		_set_tablet_fullscreen(false, false, DROP_DUR)
		AudioManager.play_sfx("footstep", 0.06)
	)


var _redraw_queued: bool = false

func _queue_redraw() -> void:
	if _redraw_queued:
		return
	_redraw_queued = true
	call_deferred("_flush_redraw")

func _flush_redraw() -> void:
	_redraw_queued = false
	_redraw()

func _append_log(bbcode: String) -> void:
	_lines.append(bbcode)
	if _lines.size() > 80:
		_lines = _lines.slice(_lines.size() - 80)
	_queue_redraw()

func _redraw() -> void:
	if not log_output:
		return
	if _bios_open:
		_redraw_bios()
		return
	if _startup_phase == StartupPhase.DISCLAIMER:
		log_output.text = ""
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
		var intro_body := "\n".join(_lines)
		if not _intro_logo_shown:
			intro_body += "\n\n[color=#4e6b56][font_size=12][SPACE / ENTER: skip][/font_size][/color]"
		log_output.text = intro_body
		return
	if _room_loading:
		_set_log_text("\n".join(_lines))
		return
	if _death_screen_active:
		_set_log_text("\n".join(_lines))
		return
	if _owo_active:
		log_output.text = ""
		var owo_r := _ensure_owo_rect()
		match _owo_face_mode:
			"gwg":
				owo_r.texture = _gwg_tex
				owo_r.modulate = Color(1.0, 0.84, 0.25, 1.0)
			"uwu":
				owo_r.texture = _uwu_tex
				owo_r.modulate = Color(1.0, 0.52, 0.84, 1.0)
			_:
				owo_r.texture = _owo_tex
				owo_r.modulate = Color(0.28, 1.0, 0.48, 1.0)
		owo_r.visible = true
		return
	if _owo_rect != null:
		_owo_rect.visible = false
	if _dialog_menu_active:
		_redraw_dialog_menu()
		return
	var prompt_str: String = MODE_PROMPTS.get(current_mode, "user*>")
	var is_combat_mode := (current_mode == "attack")
	var eff_limit := RunState.turn_chars_remaining if is_combat_mode else 0
	var buf_for_count := _input_buf.strip_edges()
	if not RunState.end_turn_keyword.is_empty() and buf_for_count.ends_with(RunState.end_turn_keyword):
		buf_for_count = buf_for_count.substr(0, buf_for_count.length() - RunState.end_turn_keyword.length()).strip_edges()
	var used_chars := CommandParser.count_non_space(buf_for_count)
	var rem_chars := eff_limit - used_chars
	var over := is_combat_mode and (used_chars > eff_limit) and not CommandParser.is_end_turn(_input_buf, RunState.end_turn_keyword)
	var input_col := "red" if over else "lime"
	var left_part := _escape_bbcode(_input_buf.substr(0, _cursor_pos))
	var right_part := _escape_bbcode(_input_buf.substr(_cursor_pos))
	var cursor := "|" if _cursor_on else " "
	var counter_tag := ""
	if current_mode == "attack":
		var cnt_col := "red" if rem_chars < 0 else ("yellow" if rem_chars <= 6 else "aqua")
		counter_tag = "[color=%s](%d)[/color] " % [cnt_col, rem_chars]
	var live_line := "[left][color=lime]%s[/color]%s[color=%s][b]%s[/b][/color][color=white]%s[/color][color=%s][b]%s[/b][/color][/left]" % [
		prompt_str, counter_tag, input_col, left_part, cursor, input_col, right_part
	]
	if _ep_active:
		live_line = "[left][color=#ff6b6b]enemy turn:[/color] [color=yellow][b]F[/b][/color] [color=#ff9b9b]parry on ![/color]  [color=#ff9b9b]parry all, then[/color] [color=aqua][b]F[/b][/color] [color=#ff9b9b]= smash all[/color][/left]"
	var starter_hint := ""
	if not _ep_active and _tut_phase == TutPhase.OFF and _starter_hint_cmds < 4 and RunState.loop_count == 1 and RunState.current_floor == 1 and RunState.current_room_idx <= 2:
		if current_mode == "attack":
			starter_hint = "\n[left][color=#5a7a62][font_size=12]try: atk | def | foc | use <item> | ; (end turn) | help[/font_size][/color][/left]"
		else:
			starter_hint = "\n[left][color=#5a7a62][font_size=12]try: look | inspect | talk | inv | enter forward | help[/font_size][/color][/left]"
	_set_log_text("\n".join(_lines) + "\n" + live_line + starter_hint)
	if _paper_state == PaperState.WRITING:
		_sync_paper(rem_chars, over)


# --- Scrollback ------------------------------------------------------------

func _is_log_at_bottom() -> bool:
	var sb := log_output.get_v_scroll_bar() if log_output else null
	if sb == null:
		return true
	return sb.value >= sb.max_value - sb.page - 2.0

func _lock_log_scroll() -> void:
	if log_output == null:
		return
	_log_scroll_locked = true
	log_output.scroll_following = false

func _unlock_log_scroll() -> void:
	_log_scroll_locked = false
	if log_output == null:
		return
	log_output.scroll_following = true
	var sb := log_output.get_v_scroll_bar()
	if sb:
		sb.value = sb.max_value
	_redraw()

## Called after the wheel event was processed by the label.
func _update_log_scroll_lock() -> void:
	if log_output == null:
		return
	if _is_log_at_bottom():
		if _log_scroll_locked:
			_unlock_log_scroll()
	else:
		_lock_log_scroll()

func _scroll_log_page(dir: int) -> void:
	if log_output == null:
		return
	if _paper_state == PaperState.WRITING:
		_paper.scroll_log(dir)
		return
	var sb := log_output.get_v_scroll_bar()
	if sb == null:
		return
	if dir < 0:
		_lock_log_scroll()
	sb.value = clampf(sb.value + dir * sb.page * 0.8, sb.min_value, sb.max_value)
	if dir > 0:
		_update_log_scroll_lock()

## Sets log text; when the player is reading scrollback, keeps their position.
func _set_log_text(t: String) -> void:
	if not _log_scroll_locked:
		log_output.text = t
		return
	var sb := log_output.get_v_scroll_bar()
	var keep: float = sb.value if sb else 0.0
	log_output.text = t
	_restore_log_scroll(keep)
	call_deferred("_restore_log_scroll", keep)

func _restore_log_scroll(v: float) -> void:
	if log_output == null or not _log_scroll_locked:
		return
	log_output.get_content_height() # forces line layout so max_value is current
	var sb := log_output.get_v_scroll_bar()
	if sb:
		sb.value = v


var _bios_secret_buf: String = ""
var _bios_sudo_notice: String = ""

func _cmd_fov(arg: String) -> void:
	if arg.is_empty():
		_append_log("[color=yellow]fov: %d (%d-%d, default %d)[/color]" % [int(Settings.fov), int(Settings.FOV_MIN), int(Settings.FOV_MAX), int(Settings.FOV_DEFAULT)])
	elif arg.is_valid_float():
		Settings.set_fov(arg.to_float())
		_append_log("[color=yellow]fov -> %d[/color]" % int(Settings.fov))
	else:
		_append_log("[color=red]fov needs a number, e.g. fov 60[/color]")

func _set_bios_open(open_state: bool) -> void:
	_bios_open = open_state
	_bios_secret_buf = ""
	if not _bios_open:
		_bios_sudo_notice = ""
	if screen_bg:
		screen_bg.color = BIOS_BG_COLOR if _bios_open else TERM_BG_COLOR
	if _bios_open:
		_show_intro_logo(false)
	elif _startup_phase == StartupPhase.STARTUP_MENU:
		_show_corner_logo(true)
	elif _startup_phase == StartupPhase.DVD_SCREENSAVER and _intro_logo_rect != null:
		_intro_logo_rect.visible = true
	_redraw()


# --- The same BIOS over a paused game (F10, driven by VhsPauseOverlay) ---
# The tree is paused while it is open, so this node gets no _input: the overlay passes the keys on.
var _run_bios_prev_text: String = ""

func can_open_run_bios() -> bool:
	return not _bios_open and _startup_phase != StartupPhase.DISCLAIMER and _startup_phase != StartupPhase.INTRO_PLAYING

## False when something is drawn over the terminal (flat, door transition, minigame boss, death screen).
func _is_terminal_in_view() -> bool:
	if _startup_phase != StartupPhase.NONE:
		return true
	if _room_loading or _death_screen_active or not is_inside_tree():
		return false
	for app in [_fnf_desktop_app, _bsod_desktop_app, _pencil_boss_overlay, _flat_hub_overlay]:
		if app == null or not is_instance_valid(app):
			continue
		for check: String in ["is_battle_active", "is_boss_active", "is_flat_active"]:
			if app.has_method(check) and bool(app.call(check)):
				return false
	var full := get_tree().root.find_child("FullscreenScreen", true, false) as Control
	if full != null and full.visible:
		return false
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	return cont != null and cont.is_visible_in_tree()

## Returns true when the BIOS can be seen on the tablet itself.
func open_run_bios() -> bool:
	var on_tablet := _is_terminal_in_view()
	if not _death_screen_active:
		_wake_from_idle_owo()
	_run_bios_prev_text = log_output.text
	log_output.process_mode = Node.PROCESS_MODE_ALWAYS # keeps the Discord link clickable
	_set_bios_open(true)
	if _paper_state == PaperState.WRITING:
		_paper.visible = false # the menu is on the tablet as always, smashed or not
	if on_tablet and _startup_phase == StartupPhase.NONE:
		var tab := get_tree().root.find_child("Tablet3D", true, false)
		if tab != null and tab.has_method("begin_menu_pose"):
			tab.begin_menu_pose()
	return on_tablet

func close_run_bios() -> void:
	if _bios_open:
		_set_bios_open(false)
	log_output.process_mode = Node.PROCESS_MODE_INHERIT
	if _death_screen_active:
		log_output.text = _run_bios_prev_text
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("end_menu_pose"):
		tab.end_menu_pose()
	if _paper_state == PaperState.WRITING:
		_paper.visible = not _paper.covered

## Same keys as in _input() with the BIOS open. Returns false once the BIOS has closed itself.
func run_bios_key(k: InputEventKey) -> bool:
	if k.echo and k.keycode in [KEY_F10, KEY_Q, KEY_ESCAPE, KEY_F, KEY_F11]:
		return true
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("zoom_menu") and bool(tab.zoom_menu(k)):
		return true
	if k.keycode == KEY_F11 or (not k.ctrl_pressed and not k.alt_pressed and (k.keycode == KEY_F or k.physical_keycode == KEY_F)):
		_toggle_window_fullscreen()
	elif k.keycode == KEY_ESCAPE:
		_set_bios_open(false)
	else:
		_handle_bios_input(k)
	return _bios_open

func _bios_digit_from_key(k: InputEventKey) -> String:
	if k.keycode >= KEY_0 and k.keycode <= KEY_9:
		return str(k.keycode - KEY_0)
	if k.keycode >= KEY_KP_0 and k.keycode <= KEY_KP_9:
		return str(k.keycode - KEY_KP_0)
	return ""


func _bios_row_count() -> int:
	match _bios_tab:
		0: return 4 # Aspect Ratio, FOV, Music Volume, SFX Volume
		1: return 2 # End-Turn Keyword, Terminal Mouse
		_: return 0 # Aliases list (read-only view for now)


func _handle_bios_input(k: InputEventKey) -> void:
	if not k.echo:
		var dig := _bios_digit_from_key(k)
		if not dig.is_empty():
			_bios_secret_buf = (_bios_secret_buf + dig).right(Settings.DEV_SUDO_CODE.length())
			if _bios_secret_buf == Settings.DEV_SUDO_CODE:
				_bios_secret_buf = ""
				Settings.unlock_dev_sudo()
				AudioManager.play_sfx("info_attained", 0.0)
				_bios_sudo_notice = "[color=#ff66cc][b][SUDO RIGHTS GRANTED] Boss/room test commands unlocked.[/b][/color]"
				_redraw()
				return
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
		KEY_4:
			_bios_tab = 3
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
			Settings.set_fov(Settings.fov + dir * Settings.FOV_STEP)
		elif _bios_row == 2:
			Settings.set_music_volume(Settings.music_volume + dir * 0.05)
		elif _bios_row == 3:
			Settings.set_sfx_volume(Settings.sfx_volume + dir * 0.05)
	elif _bios_tab == 1:
		if _bios_row == 0:
			var idx := Settings.END_TURN_OPTIONS.find(Settings.end_turn_key)
			if idx < 0:
				idx = 0
			idx = (idx + dir + Settings.END_TURN_OPTIONS.size()) % Settings.END_TURN_OPTIONS.size()
			Settings.set_end_turn_key(Settings.END_TURN_OPTIONS[idx])
		elif _bios_row == 1:
			Settings.set_terminal_mouse_enabled(not Settings.terminal_mouse_enabled)
	_redraw()


func _bios_slider(val: float) -> String:
	var n := int(round(clampf(val, 0.0, 1.0) * 14.0))
	return "[lb]%s%s] %3d%%" % ["=".repeat(n), "-".repeat(14 - n), int(round(val * 100.0))]


func _redraw_bios() -> void:
	var out: Array[String] = []
	out.append("[left][color=yellow][b]PARABOLAN BIOS SETUP[/b][/color]")

	var tab_parts: Array[String] = []
	for i in range(BIOS_TABS.size()):
		if i == _bios_tab:
			tab_parts.append("[color=yellow][b]%d:*%s*[/b][/color]" % [i + 1, BIOS_TABS[i]])
		else:
			tab_parts.append("[color=#2e8b42]%d:%s[/color]" % [i + 1, BIOS_TABS[i]])
	out.append("  ".join(tab_parts))
	out.append("")

	if _bios_tab == 0:
		var rows := [
			["Aspect Ratio ", "< %s >" % Settings.aspect_mode],
			["Field of View", "< %d >" % int(Settings.fov)],
			["Music Volume ", _bios_slider(Settings.music_volume)],
			["SFX Volume   ", _bios_slider(Settings.sfx_volume)],
		]
		for i in range(rows.size()):
			var sel := (i == _bios_row)
			var pref := "> " if sel else "  "
			var col := "yellow" if sel else "#6ee787"
			var vcol := "#b8ffaa" if sel else "#40f259"
			out.append("[color=%s]%s%s[/color]  [color=%s][b]%s[/b][/color]" % [col, pref, rows[i][0], vcol, rows[i][1]])
	elif _bios_tab == 1:
		var mouse_box := "[X] ENABLED" if Settings.terminal_mouse_enabled else "[ ] DISABLED"
		var ctrl_rows := [
			["End-Turn Key   ", "< %s >" % Settings.end_turn_key],
			["Terminal Mouse ", mouse_box],
		]
		for i in range(ctrl_rows.size()):
			var sel := (i == _bios_row)
			var pref := "> " if sel else "  "
			var col := "yellow" if sel else "#6ee787"
			var vcol := "#b8ffaa" if sel else "#40f259"
			out.append("[color=%s]%s%s[/color]  [color=%s][b]%s[/b][/color]" % [col, pref, ctrl_rows[i][0], vcol, ctrl_rows[i][1]])
		out.append("")
		out.append("[color=#40f259]Copy/Paste : Ctrl+C/Ins | Ctrl+V/Shift+Ins[/color]")
		out.append("[color=#40f259]Zoom Text  : Ctrl+Shift +/-  | Flip: @flip[/color]")
	elif _bios_tab == 2:
		out.append("[color=#40f259]Command Aliases (user://settings.cfg):[/color]")
		for k in Settings.aliases.keys():
			out.append("  [color=#b8ffaa]%s[/color] -> [color=#6ee787]%s[/color]" % [str(k), str(Settings.aliases[k])])
	else:
		var ver := str(ProjectSettings.get_setting("application/config/version", "0.1.1-demo"))
		out.append("[color=yellow][b]PARABOLAN DUST v%s[/b][/color]" % ver)
		out.append("")
		out.append("[color=#6ee787]Author        :[/color] [color=#b8ffaa][b]Roman Bratchykov[/b][/color]")
		out.append("[color=#6ee787]Engine        :[/color] [color=#40f259][b]Made with Godot[/b][/color]")
		out.append("[color=#6ee787]Team          :[/color] GlossaSquad")
		out.append("[color=#40f259]With great help from Antigravity[/color]")
		out.append("[color=#6ee787]Discord       :[/color] [url=https://discord.gg/DSCk7Wz4P][color=yellow][u]OwO[/u][/color][/url]")

	if not _bios_sudo_notice.is_empty():
		out.append("")
		out.append(_bios_sudo_notice)
	elif Settings.is_dev_sudo_unlocked():
		out.append("")
		out.append("[color=#ff66cc][SUDO ACTIVE][/color]")

	log_output.text = "\n".join(out) + "[/left]"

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
	cont.anchor_left = 0.0
	cont.anchor_top = 0.0
	cont.anchor_right = 1.0
	cont.anchor_bottom = 1.0
	cont.offset_left = 0.0
	cont.offset_top = 0.0
	cont.offset_right = 0.0
	cont.offset_bottom = 0.0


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
			_sync_hidden_subviewports()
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
			_sync_hidden_subviewports()
		)
	else:
		if term_vp:
			term_vp.size = Vector2i(560, 280)
		if cont:
			cont.visible = true
		_sync_hidden_subviewports()
		if instant or not overlay.visible:
			_apply_tablet_container_anchors(cont)
			overlay.visible = false
			return
		# Pure-3D fullscreen -> docked lowering: Tablet3DContainer stays full-rect with zero stretching,
		# while the flat intro overlay crossfades cleanly into the 3D tablet.
		_apply_tablet_container_anchors(cont)
		var tab := get_tree().root.find_child("Tablet3D", true, false)
		var lower_dur := clampf(lower_duration, 0.9, 1.8)
		if tab and tab.has_method("play_lower_from_fullscreen"):
			tab.play_lower_from_fullscreen(lower_dur)
		overlay.visible = true
		overlay.modulate.a = 1.0
		var fade_dur := minf(0.45, lower_dur * 0.30)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		_fullscreen_tween = tw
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
	_drop_paper_mode()
	if _door_trans_rect != null:
		_door_trans_rect.visible = false
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab and tab.has_method("reset_tablet_state"):
		tab.reset_tablet_state()


func _enter_dvd_screensaver() -> void:
	_startup_transition_id += 1
	if not RunState.is_tutorial_completed_on_this_machine():
		_set_tablet_fullscreen(false, true)
		_start_meowbert_tutorial(false)
		return
	_startup_phase = StartupPhase.DVD_SCREENSAVER
	_sel_pulse_time = 0.0
	_lines.clear()
	_reset_tablet_if_present()
	_show_corner_logo(false)
	_prepare_menu_backdrop()
	_set_room3d_camera_locked(true)
	_play_black_reveal(2.2)
	_set_tablet_fullscreen(false, false, 2.6)
	AudioManager.play_music("main_menu_plain", 0.75, false) if (AudioManager.get_current_track() != "main_menu_plain" and AudioManager.get_current_track() != "main_menu") else false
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


func _format_list_row(index: int, label_text: String, is_selected: bool, base_size: int = -1) -> String:
	var sz := base_size if base_size > 0 else _font_size
	if is_selected:
		var pulse := 0.5 - 0.5 * cos(_sel_pulse_time * 2.2)
		var col_hex := Color(0.25, 0.95, 0.35).lerp(Color(1.0, 1.0, 1.0), pulse).to_html(false)
		return "[font_size=%d][color=#%s]> %d) %s[/color][/font_size]" % [sz + 2, col_hex, index + 1, label_text]
	return "[font_size=%d]  %d) %s[/font_size]" % [sz, index + 1, label_text]


func _enter_disclaimer() -> void:
	_startup_phase = StartupPhase.DISCLAIMER
	_disclaimer_elapsed = 0.0
	if not is_inside_tree():
		_finish_disclaimer()
		return
	var host := get_tree().root.find_child("Main", true, false) as Control
	if host == null:
		host = get_tree().current_scene as Control
	if host == null:
		_finish_disclaimer()
		return
	var bg := ColorRect.new()
	bg.name = "DisclaimerOverlay"
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	bg.z_index = 4096
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture = load("res://assets/ui/disclaimer.png") as Texture2D
	var sh := load("res://assets/shaders/crt_intro.gdshader") as Shader
	if sh:
		var mat := ShaderMaterial.new()
		mat.shader = sh
		mat.set_shader_parameter("crt_strength", 0.75)
		tr.material = mat
	bg.add_child(tr)
	host.add_child(bg)
	_disclaimer_overlay = bg
	_redraw()


func _finish_disclaimer() -> void:
	if _startup_phase != StartupPhase.DISCLAIMER:
		return
	var ov := _disclaimer_overlay
	_disclaimer_overlay = null
	if ov != null and is_instance_valid(ov):
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tw := create_tween()
		tw.tween_property(ov, "modulate:a", 0.0, 0.25)
		tw.tween_callback(ov.queue_free)
	if not RunState.is_tutorial_completed_on_this_machine():
		_start_first_boot_flow()
	else:
		_enter_os_select()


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
	_show_corner_logo(false)
	_show_press_any_label(false)
	_set_room3d_camera_locked(true)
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
	_intro_last_music_pos = -1.0
	_intro_music_stall = 0.0
	_intro_speed = 1.0
	_intro_sync_hud = false
	_intro_logo_shown = false
	_intro_skip_used = false
	_lines.clear()
	_show_intro_logo(false)
	_show_corner_logo(false)
	_set_tablet_fullscreen(true, false)
	var track := IntroSequenceData.RARE_TRACK if is_rare else IntroSequenceData.NORMAL_TRACK
	_intro_beats = IntroSequenceData.RARE_BEATS if is_rare else IntroSequenceData.NORMAL_BEATS
	AudioManager.play_music(track, 0.25, false)
	AudioManager.set_music_pitch_scale(1.0)
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	if stage3d != null and stage3d.has_method("preload_common_props_async"):
		stage3d.preload_common_props_async(12)
	_redraw()
	_tick_intro(0.0)


func _get_intro_time() -> float:
	var music_pos := AudioManager.get_music_position()
	if music_pos > 0.05 and _intro_music_stall < 0.35:
		return maxf(music_pos, _intro_elapsed)
	return _intro_elapsed


func _tick_intro(delta: float) -> void:
	_intro_elapsed += delta
	var music_pos := AudioManager.get_music_position()
	if music_pos > 0.05:
		if absf(music_pos - _intro_last_music_pos) > 0.005:
			_intro_last_music_pos = music_pos
			_intro_music_stall = 0.0
			_intro_elapsed = maxf(_intro_elapsed, music_pos)
		else:
			_intro_music_stall += delta
	else:
		_intro_music_stall += delta
	var t := _get_intro_time()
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
	_intro_speed = 1.0
	_intro_sync_hud = false
	AudioManager.set_music_pitch_scale(1.0)
	_enter_dvd_screensaver()


func _ensure_main_menu_logo() -> TextureRect:
	if _main_menu_logo_rect != null and is_instance_valid(_main_menu_logo_rect):
		return _main_menu_logo_rect
	var game_cont := get_tree().root.find_child("GameContainer", true, false)
	if game_cont == null:
		return null
	var lr := TextureRect.new()
	lr.name = "MainMenuCornerLogo"
	lr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	lr.set_anchors_preset(Control.PRESET_TOP_LEFT)
	lr.offset_left = 24.0
	lr.offset_top = 18.0
	lr.offset_right = 484.0
	lr.offset_bottom = 80.0
	lr.pivot_offset = Vector2(230.0, 31.0)
	var sh := load("res://assets/shaders/logo_glitch_tint.gdshader") as Shader
	if sh == null:
		sh = load("res://assets/shaders/logo_mask_tint.gdshader") as Shader
	if sh != null:
		var smat := ShaderMaterial.new()
		smat.shader = sh
		smat.set_shader_parameter("tint_color", Color(1.0, 1.0, 1.0, 1.0))
		smat.set_shader_parameter("time_sec", 0.0)
		smat.set_shader_parameter("glitch_strength", 0.65)
		lr.material = smat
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
		lr.texture = tex
	lr.visible = false
	game_cont.add_child(lr)
	_main_menu_logo_rect = lr
	return _main_menu_logo_rect


func _show_corner_logo(show_logo: bool) -> void:
	if show_logo:
		var lr := _ensure_main_menu_logo()
		if lr != null:
			lr.rotation_degrees = 0.0
			lr.visible = true
	elif _main_menu_logo_rect != null and is_instance_valid(_main_menu_logo_rect):
		_main_menu_logo_rect.visible = false


func _tick_main_menu_logo(_delta: float) -> void:
	if _main_menu_logo_rect == null or not is_instance_valid(_main_menu_logo_rect) or not _main_menu_logo_rect.visible:
		return
	var t := _sel_pulse_time
	var smat := _main_menu_logo_rect.material as ShaderMaterial
	if smat != null:
		smat.set_shader_parameter("time_sec", t)
	# Smooth gentle turning/sway (±2.2 deg), no harsh jitter
	_main_menu_logo_rect.rotation_degrees = sin(t * 1.4) * 2.2


func _set_room3d_camera_locked(locked: bool) -> void:
	if not is_inside_tree():
		return
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	if stage3d and stage3d.has_method("set_camera_locked"):
		stage3d.set_camera_locked(locked)


func _enter_startup_menu() -> void:
	_startup_transition_id += 1
	var tid := _startup_transition_id
	_startup_phase = StartupPhase.STARTUP_MENU
	_menu_row = 0
	_sel_pulse_time = 0.0
	_show_intro_logo(false)
	_show_press_any_label(false)
	_show_corner_logo(true)
	_prepare_menu_backdrop()
	_set_room3d_camera_locked(true)
	var was_fullscreen := _is_tablet_fullscreen
	if was_fullscreen:
		_startup_menu_input_ready = false
		if log_output:
			log_output.text = ""
		_play_black_reveal(2.2)
		_set_tablet_fullscreen(false, false, 2.6)
	AudioManager.play_music("main_menu_plain", 0.75, false) if (AudioManager.get_current_track() != "main_menu_plain" and AudioManager.get_current_track() != "main_menu") else false
	if was_fullscreen and is_inside_tree():
		get_tree().create_timer(0.45).timeout.connect(func() -> void:
			if _startup_transition_id == tid and _startup_phase == StartupPhase.STARTUP_MENU:
				_startup_menu_input_ready = true
				_redraw()
		)
	else:
		_startup_menu_input_ready = true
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
	_sync_hidden_subviewports()
	if stage3d and _current_room_spec.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		var spec := RoomConnectivityGraph.generate_connected_room(rng, "")
		_current_room_spec = spec
		if stage3d.has_method("generate_slot_room"):
			stage3d.generate_slot_room(-1, spec)


func _redraw_startup_menu() -> void:
	var out: Array[String] = []
	var has_save := RunState.has_save_profile()
	for i in range(IntroSequenceData.STARTUP_MENU_ITEMS.size()):
		var item: Dictionary = IntroSequenceData.STARTUP_MENU_ITEMS[i]
		var lbl := str(item["label"])
		if str(item.get("id", "")) == "continue":
			lbl = "CONTINUE" if has_save else "CONTINUE [NO SAVE]"
		out.append(_format_list_row(i, lbl, i == _menu_row, 26))
	log_output.text = "[left]" + "\n".join(out) + "[/left]"


func _begin_gameplay(load_existing: bool = false) -> void:
	if not load_existing and not RunState.is_tutorial_completed_on_this_machine():
		_start_meowbert_tutorial(false)
		return
	_startup_phase = StartupPhase.NONE
	_close_dialog_menu()
	_reset_tablet_if_present()
	_show_intro_logo(false)
	_show_corner_logo(false)
	_show_press_any_label(false)
	_set_room3d_camera_locked(false)
	_lines.clear()
	if load_existing and RunState.has_save_profile():
		RunState.load_profile()
	else:
		RunState.reset_run(false)
		RunState.save_profile()
	_set_tablet_fullscreen(false, false)
	_play_room_transition_tablet("ROOM", func() -> void:
		_apply_current_run_room_3d()
		for l in GameplayLoop.describe_room(RunState):
			_append_log(l)
		if RunState.current_floor == 1 and RunState.current_room_idx == 0:
			_append_log("[color=#6b8f71]Alt / @flip: tablet back | help | tip[/color]")
		_redraw()
	)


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
		"continue":
			if RunState.has_save_profile():
				_begin_gameplay(true)
			else:
				AudioManager.play_sfx("bad_command")
		"new_game", "saves":
			_begin_gameplay(false)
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
	if _startup_phase == StartupPhase.DISCLAIMER:
		if not k.echo:
			_finish_disclaimer()
	elif _startup_phase == StartupPhase.OS_SELECT:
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
		if not _intro_skip_used and not k.echo and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_intro_skip_used = true
			_finish_intro_sequence()
	elif _startup_phase == StartupPhase.DVD_SCREENSAVER:
		if not k.echo and _sel_pulse_time >= 0.45:
			AudioManager.play_sfx("menu_select", 0.03, 0.12)
			_enter_startup_menu()
	elif _startup_phase == StartupPhase.STARTUP_MENU:
		if not _startup_menu_input_ready:
			return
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


func _start_ed_merge_scene() -> void:
	_ed_merge_active = true
	_ed_merge_elapsed = 0.0
	_ed_merge_stage = -1
	current_mode = "dialog"
	AudioManager.play_music("dialog_duo_loneliness", 0.5, true)
	_append_log("[color=aqua]Arp and Gio stop dead in the hall. Same coat. Same scuffed left boot.[/color]")
	_append_log("[color=aqua]Arp:[/color] 'You took the house key.'")
	_append_log("[color=aqua]Gio:[/color] 'You kept the pharmacy receipt. Stop apologizing to me.'")
	_append_log("[color=#5a7a62](they aren't looking at you...)[/color]")
	_redraw()


func _tick_ed_merge(delta: float) -> void:
	_ed_merge_elapsed += delta
	if _ed_merge_stage == -1 and _ed_merge_elapsed >= 1.5:
		_ed_merge_stage = 0
		_append_log("[color=gray]  1) Tell Arp to calm down[/color]")
		_append_log("[color=gray]  2) Back up Gio[/color]")
		_append_log("[color=gray]  3) Tell both of them to stop[/color]")
		_redraw()
	elif _ed_merge_stage == 0 and _ed_merge_elapsed >= 4.0:
		_ed_merge_stage = 1
		_append_log("[color=aqua]Arp:[/color] 'I kept telling myself if I stayed quiet enough, the kitchen would stay warm.'")
		_redraw()
	elif _ed_merge_stage == 1 and _ed_merge_elapsed >= 7.5:
		_ed_merge_stage = 2
		_append_log("[color=aqua]Gio:[/color] 'I ran because I didn't know how to say no without breaking the plates. I'm sorry I left you there.'")
		_redraw()
	elif _ed_merge_stage == 2 and _ed_merge_elapsed >= 11.0:
		_ed_merge_stage = 3
		_ed_merge_active = false
		RunState.ed_reunited = true
		RunState.ed_merge_ruined = false
		RunState.record_story_clue("ed_reunited")
		var cur_r: RoomData = RunState.get_current_room()
		if cur_r != null and cur_r.room_type == RoomData.RoomType.ACTION_DIALOG:
			cur_r.completed = true
		RunState.save_profile()
		AudioManager.play_sfx("info_attained", 0.03)
		_append_log("[color=lime]The hum in the fluorescent tube drops an octave. Two shadows fold into one.[/color]")
		_append_log("[color=aqua]Ed:[/color] 'Hey, kid. The dust is clearing... I remember the porch light. Go answer the door when you're ready. Don't live in this box forever.'")
		_append_log("[color=gray]Type enter next when you're ready.[/color]")
		_redraw()


func _ruin_ed_merge() -> void:
	_ed_merge_active = false
	RunState.ed_merge_ruined = true
	var cur_r: RoomData = RunState.get_current_room()
	if cur_r != null and cur_r.room_type == RoomData.RoomType.ACTION_DIALOG:
		cur_r.completed = true
	RunState.save_profile()
	AudioManager.play_sfx("bad_command", 0.04)
	_append_log("[color=yellow]Both of them flinch as your keystroke cuts across the hall.[/color]")
	_append_log("[color=aqua]Gio:[/color] 'Forget it. Bad idea.'")
	_append_log("[color=aqua]Arp:[/color] 'Sorry. I shouldn't have stopped.'")
	_append_log("[color=gray]They walk out through opposite doors. The moment is gone.[/color]")
	_redraw()


func _start_emma_final_boss() -> void:
	_emma_boss_active = true
	_emma_boss_attempts = 0
	current_mode = "attack"
	var s3d := get_tree().root.find_child("RoomStage3D", true, false)
	if s3d != null and s3d.has_method("spawn_npc"):
		s3d.spawn_npc("emma", -2)
	AudioManager.play_music("combat_urgent", 0.25, true)
	_append_log("[color=red]Heavy footsteps echo outside the room before the door even renders.[/color]")
	_append_log("[color=red]Emma:[/color] 'Three rings and straight to voicemail. You sit in the dark typing commands at ghosts while I'm standing on the other side of the wall.'")
	_append_log("[color=red]Emma:[/color] 'Even Ed stopped listening. There's nobody left to keep safe except you.'")
	_append_log("[color=red]EMMA (??? / ??? HP | TOO STRONG)[/color]")
	_append_log("[color=gray]Type a combat command (or quit to leave the PC).[/color]")
	_redraw()


func _handle_emma_boss_input(raw_in: String) -> void:
	var low := raw_in.strip_edges().to_lower()
	if low in ["quit", "exit", "@quit", "@exit", "q:", "run", "leave"]:
		_trigger_emma_rage_quit_ending()
		return
	_emma_boss_attempts += 1
	RunState.emma_boss_losses += 1
	AudioManager.play_sfx("take_damage", 0.04)
	RunState.hp = maxi(1, RunState.hp - 34)
	if _emma_boss_attempts == 1:
		_append_log("[color=red]Your command bounces off. Emma doesn't even flinch. (-34 HP | %d/%d)[/color]" % [RunState.hp, RunState.max_hp])
		_append_log("[color=red]Emma:[/color] 'Really? Trying to debug me? You can't backspace a real person.'")
	elif _emma_boss_attempts == 2:
		_append_log("[color=red]Zero damage. The screen flickers hard. (-34 HP | %d/%d)[/color]" % [RunState.hp, RunState.max_hp])
		_append_log("[color=red]Emma:[/color] 'Your HP is gone and you're still hitting keys. Look up from the glass.'")
		_append_log("[color=yellow]She's too strong. Type quit (or hit enter again) to get up from the PC.[/color]")
	else:
		_trigger_emma_rage_quit_ending()
		return
	_redraw()


func _trigger_emma_rage_quit_ending() -> void:
	_emma_boss_active = false
	RunState.save_profile()
	AudioManager.play_sfx("pc_shutdown", 0.0)
	var flat := _ensure_flat_hub_overlay()
	if flat != null and flat.has_method("enter_flat_demo_ending"):
		flat.enter_flat_demo_ending()


# --- Enemy turn with the tablet parry QTE ---------------------------------------
# After the player ends a turn in a fight, each enemy attacks in turn: wind-up -> "!" cue
# -> lunge -> impact. F inside the window (ParryTiming) parries with the tablet (0 DMG);
# When EVERY attack of the turn was parried, F again within COUNTER_WINDOW smashes all the
# enemies with the tablet in both hands. Damage is only applied when each attack resolves
# (GameplayLoop phases). EnemyTurnScale shows the order and the time of the attacks.
# Headless runs and rooms without a visible 3D stage fall back to the instant end_turn.

const ParryTiming = preload("res://scripts/systems/ParryTiming.gd")
const EnemyTurnScaleScript = preload("res://scripts/ui/EnemyTurnScale.gd")

const TUT_ATTACKER := -2 ## Meowbert in the tutorial fight (RoomStage3D.MEOWBERT_SLOT)

enum EnemyPhaseStage { ATTACK, COUNTER_WAIT, COUNTER_SWING, RECOVER }

var _ep_active: bool = false
var _ep_phase: Dictionary = {}
var _ep_queue: Array[int] = []
var _ep_impacts: Dictionary = {} ## attacker index -> its impact time, rolled at the start of the turn
var _ep_results: Array[Dictionary] = [] ## attacks already over: {"idx", "parried"}
var _ep_all_parried: bool = true ## still true after the last attack = the smash is open
var _ep_recover_len: float = 0.45
var _ep_smashed: bool = false
var _ep_attacker: int = -1
var _ep_stage: int = EnemyPhaseStage.ATTACK
var _ep_t: float = 0.0
var _ep_impact_t: float = 1.0
var _ep_cue_shown: bool = false
var _ep_strike_started: bool = false
var _ep_locked_out: bool = false
var _ep_resolved: bool = false
var _ep_can_parry: bool = false
var _ep_music_if_done: bool = false
var _ep_stage3d: Node = null
var _ep_tablet: Node = null
var _parry_tip_shown: bool = false

func is_enemy_phase_active() -> bool:
	return _ep_active

func _enemy_phase_qte_available(s3d: Node) -> bool:
	if DisplayServer.get_name() == "headless" or s3d == null or not s3d.has_method("begin_enemy_attack"):
		return false
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as Control
	return r3d_cont != null and r3d_cont.is_visible_in_tree()

## Ends the player's turn (`;` or an auto-ending action). Returns true if the player
## died during an instant resolution, so the caller can stop like before.
func _start_enemy_turn(music_if_done: bool) -> bool:
	if _ep_active:
		return false
	var phase: Dictionary = GameplayLoop.begin_enemy_turn(RunState)
	for l in phase["lines"]:
		_append_log(str(l))
	var attackers: Array = phase["attackers"]
	var s3d := get_tree().root.find_child("RoomStage3D", true, false)
	if str(phase["mode"]) != "combat" or attackers.is_empty() or not _enemy_phase_qte_available(s3d):
		for idx in attackers:
			var hit := GameplayLoop.resolve_enemy_attack(RunState, int(idx), ParryTiming.OUTCOME_HIT)
			for l in hit["lines"]:
				_append_log(str(l))
			if bool(hit["broke_tablet"]):
				_start_tablet_break(false)
		var died := _finish_enemy_turn(phase, music_if_done)
		var cur := RunState.get_current_room()
		if not died and not attackers.is_empty() and s3d != null and cur != null and not cur.completed and RunState.enemy_hp > 0 and s3d.has_method("play_enemy_attack"):
			s3d.play_enemy_attack()
		return died
	_ep_begin(phase, s3d, music_if_done)
	return false

func _ep_is_tutorial() -> bool:
	return str(_ep_phase.get("mode", "")) == "tutorial"

func _ep_begin(phase: Dictionary, s3d: Node, music_if_done: bool) -> void:
	var attackers: Array = phase["attackers"]
	_ep_active = true
	_ep_phase = phase
	_ep_smashed = false
	_ep_music_if_done = music_if_done
	_ep_queue.clear()
	_ep_impacts.clear()
	_ep_results.clear()
	_ep_all_parried = true
	for idx in attackers:
		_ep_queue.append(int(idx))
		_ep_impacts[int(idx)] = ParryTiming.impact_time(_ep_enemy_id(int(idx)), randf())
	_ep_stage3d = s3d
	_ep_tablet = get_tree().root.find_child("Tablet3D", true, false)
	if _ep_tablet != null and _ep_tablet.has_method("enter_combat_stance"):
		_ep_tablet.enter_combat_stance()
	if not _parry_tip_shown and not _ep_is_tutorial():
		_parry_tip_shown = true
		_append_log("[color=#7fa889][tip] Enemy turn: press [b]F[/b] when [color=yellow]![/color] flashes to parry with your tablet. The scale on top shows who strikes and when. Parry [b]all[/b] attacks, then [b]F[/b] again smashes every enemy.[/color]")
	_ep_next_attack()
	_queue_redraw()

func _ep_s3d_ok() -> bool:
	return _ep_stage3d != null and is_instance_valid(_ep_stage3d)

func _ep_tablet_call(method: String, args: Array = []) -> void:
	if _ep_tablet != null and is_instance_valid(_ep_tablet) and _ep_tablet.has_method(method):
		_ep_tablet.callv(method, args)

func _ep_s3d_call(method: String, args: Array = []) -> Variant:
	if _ep_s3d_ok() and _ep_stage3d.has_method(method):
		return _ep_stage3d.callv(method, args)
	return null

func _ep_wide() -> bool:
	return bool(_ep_phase.get("wide_parry", false))

func _ep_go(stage: int) -> void:
	_ep_stage = stage
	_ep_t = 0.0

func _ep_enemy_id(idx: int) -> String:
	return "meowbert" if idx == TUT_ATTACKER else GameplayLoop.attacker_enemy_id(RunState, idx)

func _ep_can_attack(idx: int) -> bool:
	if idx == TUT_ATTACKER:
		return _tut_meow_hp > 0
	if idx < 0:
		return RunState.enemy_hp > 0
	return idx < RunState.combat_enemies.size() and int(RunState.combat_enemies[idx].get("hp", 0)) > 0

func _ep_next_attack() -> void:
	while not _ep_queue.is_empty() and RunState.hp > 0:
		var idx: int = _ep_queue.pop_front()
		if not _ep_can_attack(idx):
			continue
		_ep_attacker = idx
		_ep_impact_t = float(_ep_impacts.get(idx, 1.0))
		_ep_cue_shown = false
		_ep_strike_started = false
		_ep_locked_out = false
		_ep_resolved = false
		_ep_can_parry = _paper_state == PaperState.WRITING or (_ep_tablet != null and is_instance_valid(_ep_tablet) and _ep_tablet.has_method("can_parry") and bool(_ep_tablet.can_parry()))
		_ep_go(EnemyPhaseStage.ATTACK)
		if _ep_s3d_call("begin_enemy_attack", [idx, _ep_impact_t - ParryTiming.STRIKE_TIME]) != true:
			# Nothing on screen to read the timing from: the attack simply lands.
			_ep_land_hit()
			continue
		AudioManager.play_sfx("enemy_windup", 0.05)
		return
	_ep_end()

func _ep_resolve(outcome: String) -> Dictionary:
	_ep_resolved = true
	var parried := outcome == ParryTiming.OUTCOME_PARRY
	_ep_results.append({"idx": _ep_attacker, "parried": parried})
	if not parried:
		_ep_all_parried = false
	var res: Dictionary
	if not _ep_is_tutorial():
		res = GameplayLoop.resolve_enemy_attack(RunState, _ep_attacker, outcome)
	elif parried:
		res = {"taken": 0, "lines": ["[color=aqua]PARRY! Meowbert's swipe bounces off your tablet (0 DMG).[/color]"]}
	else:
		res = _tut_take_hit()
	for l in res["lines"]:
		_append_log(str(l))
	return res

## Returns true when this strike broke the tablet.
func _ep_land_hit() -> bool:
	var res := _ep_resolve(ParryTiming.OUTCOME_HIT)
	if int(res.get("taken", 0)) > 0:
		AudioManager.play_sfx("take_damage", 0.06)
	else:
		AudioManager.play_sfx("defend_block", 0.06)
	if bool(res.get("broke_tablet", false)):
		_start_tablet_break(false)
		return true
	if _paper_state == PaperState.WRITING:
		_paper.play_hit_recoil()
	else:
		_ep_tablet_call("play_hit_recoil")
	return false

func _tick_enemy_phase(delta: float) -> void:
	if _startup_phase != StartupPhase.NONE or _death_screen_active or _bios_open:
		_ep_abort()
		return
	_ep_t += delta
	match _ep_stage:
		EnemyPhaseStage.ATTACK:
			if not _ep_cue_shown and _ep_t >= _ep_impact_t - ParryTiming.CUE_LEAD:
				_ep_cue_shown = true
				_ep_s3d_call("show_parry_cue", ["!", Color(1.0, 0.86, 0.2)])
			if not _ep_strike_started and _ep_t >= _ep_impact_t - ParryTiming.STRIKE_TIME:
				_ep_strike_started = true
				_ep_s3d_call("play_enemy_strike", [ParryTiming.STRIKE_TIME])
			if _ep_t >= _ep_impact_t + ParryTiming.window(_ep_wide()).y:
				_ep_s3d_call("hide_parry_cue")
				_ep_s3d_call("play_enemy_hit_landed")
				_ep_recover(TABLET_BREAK_PAUSE if _ep_land_hit() else ParryTiming.RECOVER_TIME)
		EnemyPhaseStage.COUNTER_WAIT:
			if _ep_t >= ParryTiming.COUNTER_WINDOW:
				_ep_tablet_call("play_parry_release")
				_ep_recover(ParryTiming.RECOVER_TIME)
		EnemyPhaseStage.COUNTER_SWING:
			if not _ep_resolved and _ep_t >= ParryTiming.SWING_HIT_TIME:
				_ep_resolved = true
				_ep_smashed = true
				var res: Dictionary
				if _ep_is_tutorial():
					var cat_dmg := ParryTiming.counter_damage(RunState.base_atk)
					_tut_meow_hp = maxi(0, _tut_meow_hp - cat_dmg)
					res = {"dmg": cat_dmg, "lines": ["[color=aqua]COUNTER! Tablet smash hits Meowbert for %d DMG (%d/%d HP).[/color]" % [cat_dmg, _tut_meow_hp, _tut_meow_max_hp]]}
					_ep_s3d_call("play_enemy_countered")
				else:
					res = GameplayLoop.resolve_group_counter(RunState)
					_ep_s3d_call("play_all_enemies_countered")
				for l in res["lines"]:
					_append_log(str(l))
				AudioManager.play_sfx("tablet_smash", 0.04)
				var hit_fx := get_tree().root.find_child("HitFxOverlay", true, false)
				if hit_fx != null and hit_fx.has_method("play_hit_fx"):
					hit_fx.play_hit_fx("", int(res["dmg"]))
			if _ep_t >= ParryTiming.SWING_TOTAL:
				_ep_recover(ParryTiming.RECOVER_TIME)
		EnemyPhaseStage.RECOVER:
			if _ep_t >= _ep_recover_len:
				_ep_s3d_call("end_enemy_attack", [false])
				if not _ep_is_tutorial():
					_sync_dead_enemies_3d()
				_ep_next_attack()

func _ep_recover(sec: float) -> void:
	_ep_recover_len = sec
	_ep_go(EnemyPhaseStage.RECOVER)

## F during the enemy turn.
func _on_parry_key() -> void:
	match _ep_stage:
		EnemyPhaseStage.ATTACK:
			if _ep_locked_out or _ep_resolved or not _ep_can_parry:
				return
			var verdict := ParryTiming.judge_press(_ep_t, _ep_impact_t, _ep_wide())
			if verdict == ParryTiming.PRESS_EARLY:
				_ep_locked_out = true
				AudioManager.play_sfx("parry_whiff", 0.08)
				if _paper_state == PaperState.WRITING:
					_paper.play_parry_whiff()
				else:
					_ep_tablet_call("play_parry_whiff")
			elif verdict == ParryTiming.PRESS_PARRY:
				AudioManager.play_sfx("parry", 0.05)
				_ep_s3d_call("play_enemy_parried")
				_ep_s3d_call("hide_parry_cue") # the raised tablet shows its own "F!" prompt
				var res := _ep_resolve(ParryTiming.OUTCOME_PARRY)
				if bool(res.get("broke_tablet", false)):
					_start_tablet_break(true)
					_ep_recover(TABLET_BREAK_PAUSE)
					return
				if _paper_state == PaperState.WRITING:
					_paper.play_parry_rip() # nothing left to smash with
					_ep_recover(PAPER_PARRY_PAUSE)
					return
				var smash_open := _ep_all_parried and not _ep_queue.any(_ep_can_attack)
				_ep_tablet_call("play_parry_block", [smash_open])
				if smash_open:
					_ep_go(EnemyPhaseStage.COUNTER_WAIT)
				else:
					# the next enemy keeps its place on the turn scale, however early F was pressed
					_ep_recover(_ep_impact_t - _ep_t + ParryTiming.gap(_ep_wide()))
		EnemyPhaseStage.COUNTER_WAIT:
			_ep_tablet_call("play_counter_swing", [ParryTiming.SWING_HIT_TIME, ParryTiming.SWING_TOTAL, not _ep_is_tutorial() and _living_enemy_count() > 1])
			_ep_resolved = false
			_ep_go(EnemyPhaseStage.COUNTER_SWING)

func _ep_end() -> void:
	_ep_active = false
	_ep_queue.clear()
	var phase := _ep_phase
	var tutorial := _ep_is_tutorial()
	_ep_phase = {}
	_ep_s3d_call("end_enemy_attack", [false])
	if tutorial:
		_finish_tutorial_enemy_turn(_ep_all_parried, _ep_smashed, _ep_locked_out)
	else:
		_finish_enemy_turn(phase, _ep_music_if_done)
	_ep_stage3d = null
	_ep_tablet = null
	_queue_redraw()

## Drops an enemy turn that can no longer finish (menu / death screen took over).
func _ep_abort() -> void:
	_ep_active = false
	_ep_queue.clear()
	_ep_phase = {}
	_ep_s3d_call("end_enemy_attack", [true])
	_ep_tablet_call("reset_combat_pose")
	_ep_stage3d = null
	_ep_tablet = null

# --- Smashed tablet: the same terminal on paper -----------------------------------
# In the trap room (RoomData.breaks_tablet) the first enemy strike sets RunState.tablet_broken:
# Tablet3D plays the smash and drops out of the hands, then PaperTerminal shows this
# terminal's input line and log as handwriting. The commands and the rules stay the same.
# F still parries: the enemy rips the sheet, so there is no smash afterwards.
# The tablet comes back once tablet_broken is cleared (victory, a new room, death, menu).

const TABLET_BREAK_TIME := 1.6 ## Tablet3D.play_break() is over, the notepad comes out
const TABLET_BREAK_PAUSE := 2.35 ## length of the enemy turn after the smash
const PAPER_PARRY_PAUSE := 1.05 ## the ripped sheet is replaced within it
const PAPER_KEEP_TIME := 2.2 ## seconds to read the victory lines on the paper

enum PaperState { OFF, BREAKING, WRITING }

var _paper_state: int = PaperState.OFF
var _paper_left: float = 0.0
var _paper_room: RoomData = null
var _paper: Control = null
var _bbcode_re: RegEx = null

func _start_tablet_break(parried: bool) -> void:
	_paper_state = PaperState.BREAKING
	_paper_left = TABLET_BREAK_TIME
	_paper_room = RunState.get_current_room()
	AudioManager.stop_music()
	AudioManager.play_sfx("tablet_break", 0.03)
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("play_break"):
		tab.play_break(parried)

func _tick_paper_mode(delta: float) -> void:
	if RunState.get_current_room() != _paper_room or _startup_phase != StartupPhase.NONE or _room_loading:
		_drop_paper_mode()
		return
	if _paper_room.completed:
		RunState.tablet_broken = false
	_paper_left -= delta
	if _paper_state == PaperState.BREAKING:
		if _paper_left > 0.0 or RunState.hp <= 0: # dead already: the death screen is next
			return
		if RunState.tablet_broken:
			_open_paper()
		else:
			_drop_paper_mode()
		return
	_paper.covered = _is_any_modal_active()
	if RunState.tablet_broken:
		_paper_left = PAPER_KEEP_TIME
	elif _paper_left <= 0.0 and not _paper.is_throwing():
		_drop_paper_mode()

func _open_paper() -> void:
	if _paper == null or not is_instance_valid(_paper):
		var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
		if tab_cont == null:
			_drop_paper_mode()
			return
		_paper = PaperTerminalScript.new()
		tab_cont.add_sibling(_paper)
	_paper_state = PaperState.WRITING
	_paper_left = PAPER_KEEP_TIME
	_input_buf = ""
	_cursor_pos = 0
	_lines.clear()
	_lines.append("[color=gray]tablet's dead. found a pen and a notepad.[/color]")
	_lines.append("[color=gray]same commands, just by hand. %s ends the turn.[/color]" % RunState.end_turn_keyword)
	_lines.append("[color=gray]F still parries. the paper won't survive it.[/color]")
	_paper.open()
	AudioManager.play_music("boss_pencil", 0.9, true)
	_redraw()

## Puts the paper away and gives the working tablet back, whatever was going on.
func _drop_paper_mode() -> void:
	if _paper_state == PaperState.OFF:
		return
	_paper_state = PaperState.OFF
	_paper_room = null
	RunState.tablet_broken = false
	# the door transition and the death screen raise the tablet themselves
	var raised := _room_loading or _death_screen_active or _is_tablet_fullscreen
	if _paper != null and is_instance_valid(_paper):
		_paper.close(raised or _startup_phase != StartupPhase.NONE)
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("repair_tablet"):
		tab.repair_tablet(not raised)
	_sync_tablet_tape()
	_queue_redraw()

func _sync_tablet_tape() -> void:
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("set_taped"):
		tab.set_taped(RunState.is_tablet_taped())

func zoom_paper(dir: int) -> void:
	if _paper_state == PaperState.WRITING:
		_paper.zoom(dir)

## Verbs that throw the sheet; the rare ones of a run count too, except the purely defensive ones.
const PAPER_ATTACKS: Array[String] = ["a", "atk", "attack", "hit", "swp", "sweep", "aoe", "brk", "break", "stun", "drn", "drain", "hex", "dot", "bld", "bleed", "sac"]
const PAPER_DEFENSIVE_UNIQUES: Array[String] = ["mirror", "mend", "ward"]
const PAPER_FOCUS: Array[String] = ["f", "foc", "focus"]
enum PaperThrow { NONE, BALL, PLANE }

## Enter on paper. The sheet is thrown at the enemy with an attack (it lands, then the attack
## takes effect), at the end of the turn and when the chars run out. An attack with a focus in
## the same command flies as a paper plane. Everything else is just written down and the next
## command goes on the same sheet.
func _submit_from_paper() -> void:
	if _paper.is_throwing():
		return
	var raw := _input_buf
	var kind := _paper_throw_kind(raw)
	if kind == PaperThrow.NONE:
		var had_chars := RunState.turn_chars_remaining > 0
		_submit_current()
		if _paper_state != PaperState.WRITING or not _input_buf.is_empty():
			return
		if had_chars and RunState.turn_chars_remaining <= 0 and not _paper_room.completed:
			_paper.throw_sheet()
		else:
			_paper.next_line()
		return
	_input_buf = ""
	_cursor_pos = 0
	_paper.throw_sheet(_on_paper_landed.bind(raw), kind == PaperThrow.PLANE)

func _paper_throw_kind(raw: String) -> PaperThrow:
	if _confirm_quit or GameplayLoop.is_free_time_zone(RunState.get_current_room()):
		return PaperThrow.NONE
	var parsed := CommandParser.parse_command(_expand_alias(raw), RunState.turn_chars_remaining, RunState.end_turn_keyword)
	if not bool(parsed["ok"]):
		return PaperThrow.NONE
	if parsed["type"] == "end_turn":
		return PaperThrow.BALL
	var ends_turn := bool(parsed.get("auto_end_turn", false))
	if parsed["type"] != "action":
		return PaperThrow.BALL if ends_turn else PaperThrow.NONE
	# a command that will be refused stays on the sheet
	var segs: Array = parsed["segments"]
	if RunState.turn_chars_remaining <= 0 or RunState.get_command_char_cost(segs, int(parsed.get("char_count", 0))) > RunState.turn_chars_remaining:
		return PaperThrow.NONE
	var attacks := false
	var focused := false
	for seg in segs:
		var verb := str(seg.get("verb", "")).to_lower().trim_prefix("$").trim_prefix("*").trim_prefix("#").trim_prefix("@")
		if RunState.turn_locked_verbs.has(verb):
			return PaperThrow.NONE
		if verb in PAPER_ATTACKS or (RunState.has_run_unique_command(verb) and not (verb in PAPER_DEFENSIVE_UNIQUES)):
			attacks = true
		elif verb in PAPER_FOCUS:
			focused = true
	if attacks and focused:
		return PaperThrow.PLANE
	return PaperThrow.BALL if attacks or ends_turn else PaperThrow.NONE

func _on_paper_landed(raw: String) -> void:
	if _paper_state != PaperState.WRITING or _ep_active or _death_screen_active:
		return
	# whatever was typed while the ball was flying stays on the new sheet
	var typed := _input_buf
	var cursor := _cursor_pos
	_input_buf = raw
	_cursor_pos = raw.length()
	_submit_current()
	if _input_buf.is_empty():
		_input_buf = typed
		_cursor_pos = cursor
	_queue_redraw()

func _plain_text(bbcode: String) -> String:
	if _bbcode_re == null:
		_bbcode_re = RegEx.create_from_string("\\[/?(?:color|b|i|u|s|left|center|right|font_size|url)(?:=[^\\]]*)?\\]")
	return _bbcode_re.sub(bbcode, "", true).replace("[lb]", "[")

func _sync_paper(rem_chars: int, over: bool) -> void:
	var foe := ""
	for ce in RunState.combat_enemies:
		foe = "%s %d/%d" % [str(ce.get("name", "")), int(ce.get("hp", 0)), int(ce.get("max_hp", 0))]
	var log_lines: Array[String] = []
	for l in _lines.slice(-24):
		log_lines.append(_plain_text(str(l)))
	_paper.show_state({
		"text": _input_buf, "cursor": _cursor_pos, "chars": rem_chars, "over": over, "busy": _ep_active,
		"header": [foe, "me %d/%d" % [RunState.hp, RunState.max_hp]], "log": log_lines,
	})

func _living_enemy_count() -> int:
	if RunState.combat_enemies.is_empty():
		return 1 if RunState.enemy_hp > 0 else 0
	return RunState.combat_enemies.filter(func(ce: Dictionary) -> bool: return int(ce.get("hp", 0)) > 0).size()

## The scale lives over the room view and the raised tablet, not on the tablet screen.
func _build_turn_scale() -> void:
	if not is_inside_tree():
		return
	var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	if tab_cont == null or tab_cont.get_parent().has_node("EnemyTurnScale"):
		return
	var turn_scale := EnemyTurnScaleScript.new()
	turn_scale.source = self
	tab_cont.add_sibling(turn_scale)

func _turn_scale_item(idx: int, t: float) -> Dictionary:
	var id := _ep_enemy_id(idx)
	var item := {"n": maxi(idx, 0) + 1, "id": id, "t": t, "name": id.replace("_", " "), "atk": 0}
	if idx >= 0 and idx < RunState.combat_enemies.size():
		item["name"] = str(RunState.combat_enemies[idx].get("name", item["name"]))
		item["atk"] = int(RunState.combat_enemies[idx].get("atk", 0))
	elif idx == TUT_ATTACKER:
		item["atk"] = _tut_meow_atk
	return item

## What EnemyTurnScale draws; {} = hide it. During the player's turn it is a preview of the
## next enemy turn (average wind-ups), during the enemy turn the real times count down.
## "items" = attacks to come ("t" = seconds to the impact), "done" = attacks already over.
func get_turn_scale() -> Dictionary:
	if _startup_phase != StartupPhase.NONE or _bios_open or _room_loading or not (_tut_phase in [TutPhase.OFF, TutPhase.FIGHT]):
		return {}
	if _bsod_desktop_app != null and is_instance_valid(_bsod_desktop_app) and _bsod_desktop_app.has_method("is_boss_active") and bool(_bsod_desktop_app.is_boss_active()):
		if _bsod_desktop_app.has_method("get_turn_scale_override"):
			return _bsod_desktop_app.get_turn_scale_override()
		return {}
	if _is_any_modal_active():
		return {}
	var items: Array[Dictionary] = []
	if _ep_active:
		var out := {"live": true, "items": items, "window": ParryTiming.window(_ep_wide()), "all_parried": _ep_all_parried, "smash": -1.0, "swing": false}
		var done: Array[Dictionary] = []
		for r in _ep_results:
			var d := _turn_scale_item(int(r["idx"]), 0.0)
			d["parried"] = bool(r["parried"])
			done.append(d)
		out["done"] = done
		var lead := 0.0
		match _ep_stage:
			EnemyPhaseStage.ATTACK:
				items.append(_turn_scale_item(_ep_attacker, _ep_impact_t - _ep_t))
				lead = _ep_impact_t - _ep_t + ParryTiming.gap(_ep_wide())
			EnemyPhaseStage.RECOVER:
				lead = _ep_recover_len - _ep_t
			EnemyPhaseStage.COUNTER_WAIT:
				out["smash"] = clampf(1.0 - _ep_t / ParryTiming.COUNTER_WINDOW, 0.0, 1.0)
			EnemyPhaseStage.COUNTER_SWING:
				out["swing"] = true
		var next := _ep_queue.filter(_ep_can_attack)
		var times := ParryTiming.schedule(next.map(func(i: int) -> float: return float(_ep_impacts.get(i, 1.0))), _ep_wide(), lead)
		for i in range(next.size()):
			items.append(_turn_scale_item(int(next[i]), times[i]))
		return out
	if _tut_phase == TutPhase.FIGHT:
		items.append(_turn_scale_item(TUT_ATTACKER, ParryTiming.impact_time(_ep_enemy_id(TUT_ATTACKER), 0.5)))
		return {"live": false, "items": items, "done": [], "window": ParryTiming.window(true), "stunned": []}
	var room := RunState.get_current_room()
	if current_mode != "attack" or room == null or room.completed or not GameplayLoop._is_fight_room(room) or _living_enemy_count() == 0:
		return {}
	var order: Array[int] = []
	var stunned: Array[int] = []
	if RunState.combat_enemies.is_empty():
		order.append(-1)
	for i in range(RunState.combat_enemies.size()):
		var ce: Dictionary = RunState.combat_enemies[i]
		if int(ce.get("hp", 0)) > 0:
			if int(ce.get("stun_turns", 0)) > 0:
				stunned.append(i + 1)
			else:
				order.append(i)
	var wide: bool = RunState.player_parry_active
	var plan := ParryTiming.schedule(order.map(func(i: int) -> float: return ParryTiming.impact_time(GameplayLoop.attacker_enemy_id(RunState, i), 0.5)), wide)
	for i in range(order.size()):
		items.append(_turn_scale_item(order[i], plan[i]))
	return {"live": false, "items": items, "done": [], "window": ParryTiming.window(wide), "stunned": stunned}

func _finish_enemy_turn(phase: Dictionary, music_if_done: bool) -> bool:
	for l in GameplayLoop.finish_enemy_turn(RunState, phase):
		_append_log(l)
	_sync_dead_enemies_3d()
	var room := RunState.get_current_room()
	if room != null and room.completed and (music_if_done or str(phase.get("mode", "")) == "combat"):
		AudioManager.play_music(AudioManager.pick_explore_track(), 0.85, true)
	if RunState.hp <= 0:
		_trigger_player_death()
		_redraw()
		return true
	return false
