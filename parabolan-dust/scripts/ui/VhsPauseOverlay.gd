extends Control

## Full-screen VHS Pause overlay toggled with ESC.
## Freezes the SceneTree and AudioManager music while animating VHS static + blinking PAUSE OSD.

var _is_paused: bool = false
var _restore_captured_mouse: bool = false
var _time_sec: float = 0.0
var _static_rect: ColorRect = null
var _static_mat: ShaderMaterial = null
var _pause_lbl: Label = null
var _hint_lbl: Label = null
var _pause_sfx_player: AudioStreamPlayer = null
var _pause_hum_player: AudioStreamPlayer = null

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
	_hint_lbl.text = "SP   00:00   [ESC TO RESUME]"
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_hint_lbl.offset_left = 36.0
	_hint_lbl.offset_top = -54.0
	_hint_lbl.offset_right = 420.0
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
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if _is_paused and k.pressed and not k.echo and k.ctrl_pressed and k.shift_pressed and k.alt_pressed and (k.keycode == KEY_E or k.physical_keycode == KEY_E):
		_trigger_secret_freeroam()
		get_viewport().set_input_as_handled()
		return
	if not k.pressed or k.echo or k.keycode != KEY_ESCAPE:
		return

	# Let BIOS close on ESC if BIOS is currently open
	if not _is_paused:
		var term := get_tree().root.find_child("TerminalUI", true, false)
		if term != null and bool(term.get("_bios_open")):
			return

	set_paused(not _is_paused)
	get_viewport().set_input_as_handled()

func _trigger_secret_freeroam() -> void:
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
			_hint_lbl.text = "SP   %02d:%02d   [ESC TO RESUME]" % [secs / 60, secs % 60]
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
	if _pause_lbl != null:
		_pause_lbl.visible = fmod(_time_sec, 0.95) < 0.58
