extends Control

## Full-screen VHS Pause overlay toggled with ESC.
## Freezes the SceneTree and AudioManager music while animating VHS static + blinking PAUSE OSD.
## F10 opens the settings: from the pause screen, or straight from the game (which it pauses,
## so it is safe even in the middle of an enemy attack). It is the terminal's own BIOS screen,
## shown on the tablet like in the main menu; where the tablet is covered (flat, minigames)
## the same screen is mirrored in a window over the game.

var _is_paused: bool = false
var _restore_captured_mouse: bool = false
var _time_sec: float = 0.0
var _static_rect: ColorRect = null
var _static_mat: ShaderMaterial = null
var _pause_lbl: Label = null
var _hint_lbl: Label = null
var _pause_sfx_player: AudioStreamPlayer = null
var _pause_hum_player: AudioStreamPlayer = null

var _settings_open: bool = false
var _settings_term: Node = null ## TerminalUI whose BIOS is open
var _mirror: Control = null
var _mirror_lbl: RichTextLabel = null
var _settings_from_game: bool = false # opened without the pause screen: closing goes back to the game

const TERMINAL_SIZE := Vector2(560.0, 280.0) ## docked terminal viewport, for the mirror window
const PAUSE_SHUTDOWN_PATH := "res://assets/audio/sfx/turningoffthepc.ogg"
const PAUSE_STARTUP_HUM_PATH := "res://assets/audio/sfx/startup.ogg"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

	_static_rect = ColorRect.new()
	_static_rect.name = "VhsStaticRect"
	_static_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_static_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_static_rect.color = Color(0.08, 0.08, 0.08, 0.45)
	var sh := load("res://assets/shaders/vhs_pause_static.gdshader") as Shader
	if sh != null:
		_static_mat = ShaderMaterial.new()
		_static_mat.shader = sh
		_static_mat.set_shader_parameter("time_sec", 0.0)
		_static_mat.set_shader_parameter("static_intensity", 0.30)
		_static_mat.set_shader_parameter("scanline_strength", 0.38)
		_static_rect.material = _static_mat
	add_child(_static_rect)

	var font := load("res://assets/fonts/consolab.ttf") as Font

	_pause_lbl = Label.new()
	_pause_lbl.name = "VhsPauseText"
	_pause_lbl.text = "|| PAUSE"
	_pause_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pause_lbl.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_pause_lbl.offset_left = 36.0
	_pause_lbl.offset_top = 30.0
	_pause_lbl.offset_right = 340.0
	_pause_lbl.offset_bottom = 86.0
	if font != null:
		_pause_lbl.add_theme_font_override("font", font)
	_pause_lbl.add_theme_font_size_override("font_size", 34)
	_pause_lbl.add_theme_color_override("font_color", Color(0.92, 0.98, 0.94, 0.96))
	_pause_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
	_pause_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_pause_lbl.add_theme_constant_override("shadow_offset_y", 2)
	add_child(_pause_lbl)

	_hint_lbl = Label.new()
	_hint_lbl.name = "VhsPauseHint"
	_hint_lbl.text = "SP   00:00   [ESC TO RESUME]   [F10 SETTINGS]"
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint_lbl.offset_left = 36.0
	_hint_lbl.offset_top = -54.0
	_hint_lbl.offset_right = 640.0
	_hint_lbl.offset_bottom = -22.0
	if font != null:
		_hint_lbl.add_theme_font_override("font", font)
	_hint_lbl.add_theme_font_size_override("font_size", 16)
	_hint_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.86, 0.82))
	_hint_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	_hint_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_hint_lbl.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_hint_lbl)

	var sfx_bus := "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_pause_sfx_player = AudioStreamPlayer.new()
	_pause_sfx_player.name = "PauseShutdownSfx"
	_pause_sfx_player.bus = sfx_bus
	_pause_sfx_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_sfx_player)

	_pause_hum_player = AudioStreamPlayer.new()
	_pause_hum_player.name = "PauseStartupHum"
	_pause_hum_player.bus = sfx_bus
	_pause_hum_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_hum_player)

func _load_ogg(path: String, loop_audio: bool) -> AudioStream:
	var stream: AudioStream = null
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		stream = AudioStreamOggVorbis.load_from_file(abs_path)
	if stream == null and ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	if stream != null:
		stream = stream.duplicate() as AudioStream
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = loop_audio
	return stream

func _input(event: InputEvent) -> void:
	if _settings_open and event is InputEventMouse:
		if _mirror == null or not _mirror.visible:
			var tab := get_tree().root.find_child("Tablet3D", true, false)
			if tab != null and tab.has_method("handle_root_mouse_event"):
				tab.handle_root_mouse_event(event as InputEventMouse)
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if _is_paused and k.pressed and not k.echo and k.ctrl_pressed and k.shift_pressed and k.alt_pressed and (k.keycode == KEY_E or k.physical_keycode == KEY_E):
		_trigger_secret_freeroam()
		get_viewport().set_input_as_handled()
		return
	if _settings_open:
		get_viewport().set_input_as_handled()
		if k.pressed:
			if bool(_settings_term.run_bios_key(k)):
				_refresh_mirror()
			else:
				close_settings()
		return
	if not k.pressed or k.echo or not (k.keycode in [KEY_ESCAPE, KEY_F10]):
		return

	# Let BIOS close on ESC / F10 if BIOS is currently open
	if not _is_paused:
		var term := get_tree().root.find_child("TerminalUI", true, false)
		if term != null and bool(term.get("_bios_open")):
			return

	if k.keycode == KEY_F10:
		open_settings()
	else:
		set_paused(not _is_paused)
	get_viewport().set_input_as_handled()

func is_settings_open() -> bool:
	return _settings_open

func open_settings() -> void:
	if _settings_open:
		return
	_settings_term = get_tree().root.find_child("TerminalUI", true, false)
	if _settings_term == null or not bool(_settings_term.can_open_run_bios()):
		return
	_settings_open = true
	_settings_from_game = not _is_paused
	if not _is_paused:
		set_paused(true)
	_pause_sfx_player.stop()
	_pause_hum_player.stop()
	_set_pause_screen_visible(false)
	_set_audio_preview(true)
	mouse_filter = Control.MOUSE_FILTER_STOP # no clicks through to the paused game
	var on_tablet := bool(_settings_term.open_run_bios())
	if not on_tablet:
		_show_mirror()

func close_settings() -> void:
	if not _settings_open:
		return
	_settings_open = false
	_settings_term.close_run_bios()
	if _mirror != null:
		_mirror.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_audio_preview(false)
	_set_pause_screen_visible(true)
	if _settings_from_game:
		set_paused(false)

## The BIOS screen in a window, for places where the tablet itself is out of sight.
func _show_mirror() -> void:
	var src := _settings_term.get("log_output") as RichTextLabel
	if _mirror == null:
		_mirror = ColorRect.new()
		_mirror.name = "BiosMirror"
		(_mirror as ColorRect).color = Color(0.18, 0.55, 0.26) # frame
		add_child(_mirror)
		var bg := ColorRect.new()
		bg.color = (_settings_term.get("screen_bg") as ColorRect).color
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 2)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mirror.add_child(bg)
		_mirror_lbl = RichTextLabel.new()
		_mirror_lbl.bbcode_enabled = true
		_mirror_lbl.add_theme_color_override("default_color", src.get_theme_color("default_color"))
		for f: String in ["normal_font", "bold_font"]:
			_mirror_lbl.add_theme_font_override(f, src.get_theme_font(f))
		_mirror_lbl.meta_clicked.connect(_settings_term._on_log_meta_clicked)
		_mirror.add_child(_mirror_lbl)
	var sc := minf(size.x * 0.62 / TERMINAL_SIZE.x, size.y * 0.62 / TERMINAL_SIZE.y)
	_mirror.size = TERMINAL_SIZE * sc
	_mirror.position = (size - _mirror.size) * 0.5
	_mirror_lbl.position = Vector2(14.0, 12.0) * sc
	_mirror_lbl.size = _mirror.size - _mirror_lbl.position * 2.0
	for f: String in ["normal_font_size", "bold_font_size"]:
		_mirror_lbl.add_theme_font_size_override(f, int(18.0 * sc))
	_mirror.visible = true
	_refresh_mirror()

func _refresh_mirror() -> void:
	if _mirror != null and _mirror.visible:
		_mirror_lbl.text = (_settings_term.get("log_output") as RichTextLabel).text

func _set_pause_screen_visible(on: bool) -> void:
	_static_rect.visible = on
	_pause_lbl.visible = on
	_hint_lbl.visible = on

## Music and sounds stay audible while the volume sliders are open, though the game is paused.
func _set_audio_preview(on: bool) -> void:
	var am := get_node_or_null("/root/AudioManager")
	if am == null:
		return
	am.process_mode = Node.PROCESS_MODE_ALWAYS if on else Node.PROCESS_MODE_INHERIT
	am.set_music_paused(not on)

func _trigger_secret_freeroam() -> void:
	if _settings_open:
		_settings_from_game = false
		close_settings()
	_restore_captured_mouse = false
	set_paused(false)
	var term := get_tree().root.find_child("TerminalUI", true, false) if is_inside_tree() else null
	if term != null and term.has_method("enter_secret_freeroam"):
		term.enter_secret_freeroam()

func set_paused(paused_state: bool) -> void:
	_is_paused = paused_state
	visible = _is_paused
	get_tree().paused = _is_paused
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("set_music_paused"):
		am.set_music_paused(_is_paused)
	if _is_paused:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			_restore_captured_mouse = true
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_time_sec = 0.0
		if _pause_lbl:
			_pause_lbl.visible = true
		var secs := int(floor(am.get_music_position())) if am != null else 0
		if _hint_lbl:
			_hint_lbl.text = "SP   %02d:%02d   [ESC TO RESUME]   [F10 SETTINGS]" % [secs / 60, secs % 60]
		if _pause_sfx_player:
			if _pause_sfx_player.stream == null:
				_pause_sfx_player.stream = _load_ogg(PAUSE_SHUTDOWN_PATH, false)
			if _pause_sfx_player.stream != null:
				_pause_sfx_player.volume_db = linear_to_db(0.85)
				_pause_sfx_player.play()
		if _pause_hum_player:
			if _pause_hum_player.stream == null:
				_pause_hum_player.stream = _load_ogg(PAUSE_STARTUP_HUM_PATH, true)
			if _pause_hum_player.stream != null:
				_pause_hum_player.volume_db = linear_to_db(0.22)
				_pause_hum_player.play()
	else:
		if _restore_captured_mouse:
			_restore_captured_mouse = false
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		if _pause_sfx_player and _pause_sfx_player.playing:
			_pause_sfx_player.stop()
		if _pause_hum_player and _pause_hum_player.playing:
			_pause_hum_player.stop()

func _process(delta: float) -> void:
	if not _is_paused:
		return
	_time_sec += delta
	if _static_mat != null:
		_static_mat.set_shader_parameter("time_sec", _time_sec)
	if _pause_lbl != null and not is_settings_open():
		_pause_lbl.visible = fmod(_time_sec, 0.95) < 0.58
