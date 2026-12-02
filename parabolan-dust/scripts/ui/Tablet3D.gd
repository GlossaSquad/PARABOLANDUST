extends Node3D

## Holds the 3D tablet mesh at bottom-center.
## Press Alt (or @flip) to instantly flip 180 degrees (no animation) to read
## all commands carved onto the back surface.

@onready var tablet_pivot: Node3D = %TabletPivot
@onready var terminal_viewport: SubViewport = %TerminalViewport
@onready var back_viewport: SubViewport = %BackViewport
@onready var casing_mesh: MeshInstance3D = %CasingMesh
@onready var screen_mesh: MeshInstance3D = %ScreenMesh
@onready var back_mesh: MeshInstance3D = %BackMesh

var _time: float = 0.0
var _is_flipped: bool = false
var _alt_down: bool = false
var _alt_chord_used: bool = false
var _base_z: float = 0.0
var _base_rot_x: float = 0.0
var _zoom_offset: float = 0.0
var _lower_progress: float = 0.0
var _lower_tween: Tween = null

const ZOOM_MIN: float = -0.24
const ZOOM_MAX: float = 0.18
const ZOOM_STEP: float = 0.06

func _ready() -> void:
	set_process_input(true)
	if tablet_pivot:
		_base_z = tablet_pivot.position.z
		_base_rot_x = tablet_pivot.rotation_degrees.x
	if casing_mesh:
		var c_mat := casing_mesh.get_surface_override_material(0) as StandardMaterial3D
		if c_mat:
			c_mat.albedo_texture = load("res://assets/ui/tablet_casing_pixel.png")
	if screen_mesh and terminal_viewport:
		var s_mat := screen_mesh.get_surface_override_material(0) as StandardMaterial3D
		if s_mat:
			s_mat.albedo_texture = terminal_viewport.get_texture()
	if back_mesh and back_viewport:
		var b_mat := back_mesh.get_surface_override_material(0) as StandardMaterial3D
		if b_mat:
			b_mat.albedo_texture = back_viewport.get_texture()

func reset_tablet_state() -> void:
	_is_flipped = false
	_alt_down = false
	_alt_chord_used = false
	_zoom_offset = 0.0
	if tablet_pivot:
		tablet_pivot.rotation_degrees.y = 0.0
		tablet_pivot.position.z = _base_z

func toggle_flip() -> void:
	_is_flipped = not _is_flipped
	if tablet_pivot:
		tablet_pivot.rotation_degrees.y = 180.0 if _is_flipped else 0.0
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func _process(delta: float) -> void:
	_time += delta
	if not tablet_pivot:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var norm_x := clampf(get_viewport().get_mouse_position().x / maxf(vp_size.x, 1.0), 0.0, 1.0)
	var base_yaw := 180.0 if _is_flipped else 0.0
	var tilt := lerpf(4.0, -4.0, norm_x) * (1.0 - _lower_progress)
	tablet_pivot.rotation_degrees.y = base_yaw + tilt
	tablet_pivot.rotation_degrees.x = lerpf(_base_rot_x, -10.0, _lower_progress)
	var rest_y := sin(_time * 1.8) * 0.008 + _zoom_offset * 0.04
	tablet_pivot.position.y = lerpf(rest_y, 0.24, _lower_progress)
	tablet_pivot.position.z = lerpf(_base_z + _zoom_offset, _base_z + 0.32, _lower_progress)

func play_lower_from_fullscreen(duration: float = 2.6) -> void:
	if _lower_tween and _lower_tween.is_valid():
		_lower_tween.kill()
	_lower_progress = 1.0
	_lower_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_lower_tween.tween_property(self, "_lower_progress", 0.0, duration)

func adjust_zoom(delta: float) -> void:
	_zoom_offset = clampf(_zoom_offset + delta, ZOOM_MIN, ZOOM_MAX)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_zoom")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_alt_down = false
		_alt_chord_used = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_alt_down = false
		_alt_chord_used = false

func _is_tablet_shown() -> bool:
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	return cont != null and cont.visible

func _is_startup_active() -> bool:
	var term := terminal_viewport.get_node_or_null("TerminalUI") if terminal_viewport else null
	return term != null and term.has_method("is_startup_active") and bool(term.is_startup_active())

func _input(event: InputEvent) -> void:
	var in_startup := _is_startup_active()
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.keycode == KEY_ALT:
			if k.pressed and not k.echo:
				_alt_down = true
				_alt_chord_used = false
			elif not k.pressed:
				var should_flip := not in_startup and _alt_down and not _alt_chord_used and _is_tablet_shown()
				_alt_down = false
				_alt_chord_used = false
				if should_flip:
					toggle_flip()
					get_viewport().set_input_as_handled()
					return
			return
		elif k.pressed and (k.alt_pressed or _alt_down):
			_alt_chord_used = true
		if not in_startup and k.pressed and k.ctrl_pressed and not k.shift_pressed:
			if k.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD]:
				adjust_zoom(ZOOM_STEP)
				get_viewport().set_input_as_handled()
				return
			elif k.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
				adjust_zoom(-ZOOM_STEP)
				get_viewport().set_input_as_handled()
				return
	if _is_flipped and (in_startup or not _is_tablet_shown()):
		_is_flipped = false
		if tablet_pivot:
			tablet_pivot.rotation_degrees.y = 0.0
	if not _is_flipped and terminal_viewport and (event is InputEventKey or event is InputEventMouseButton):
		terminal_viewport.push_input(event)
		if terminal_viewport.is_input_handled():
			get_viewport().set_input_as_handled()
