extends Node3D

## Holds the 3D tablet mesh at bottom-center.
## Press Alt (or @flip) to instantly flip 180 degrees (no animation) to read
## all commands carved onto the back surface.

const TabletBackCanvasScript = preload("res://scripts/ui/TabletBackCanvas.gd")

@onready var tablet_cam: Camera3D = get_node_or_null("TabletCam")
@onready var tablet_pivot: Node3D = %TabletPivot
@onready var terminal_viewport: SubViewport = %TerminalViewport
@onready var back_viewport: SubViewport = %BackViewport
@onready var casing_mesh: MeshInstance3D = %CasingMesh
@onready var screen_mesh: MeshInstance3D = %ScreenMesh
@onready var back_mesh: MeshInstance3D = %BackMesh
@onready var carved_commands: RichTextLabel = get_node_or_null("BackViewport/BackMargin/CarvedCommands")

var _time: float = 0.0
var _is_flipped: bool = false
var _alt_down: bool = false
var _alt_chord_used: bool = false
var _base_z: float = 0.0
var _base_rot_x: float = 0.0
var _zoom_offset: float = 0.0
var _lower_progress: float = 0.0
var _lower_tween: Tween = null
var _back_canvas: Control = null
var _scratching_back: bool = false

const ZOOM_MIN: float = -0.24
const ZOOM_MAX: float = 0.18
const ZOOM_STEP: float = 0.06
const FNAF_STEPS: float = 7.0 # Discrete flip frames for snappy FNAF-style raise/lower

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
		_back_canvas = TabletBackCanvasScript.new()
		_back_canvas.name = "TabletBackCanvas"
		back_viewport.add_child(_back_canvas)
	var rs := get_node_or_null("/root/RunState")
	if rs and rs.has_signal("tablet_back_changed"):
		rs.tablet_back_changed.connect(_refresh_tablet_back)
	_refresh_tablet_back()

func is_flipped() -> bool:
	return _is_flipped

func _refresh_tablet_back() -> void:
	if _back_canvas != null:
		_back_canvas.queue_redraw()
	if carved_commands == null:
		return
	var rs := get_node_or_null("/root/RunState")
	var out: Array[String] = []
	if rs != null:
		var cmds: Array = rs.get("discovered_commands")
		if not cmds.is_empty():
			var colored: Array[String] = []
			for c in cmds:
				var cs := str(c)
				var col: String = rs.get_command_color(cs, false)
				colored.append("[color=%s][b]%s[/b][/color]" % [col, cs])
			out.append("  ".join(colored))
		var notes: Array = rs.get("tablet_back_notes")
		var note_text := "\n".join(notes).strip_edges()
		if not note_text.is_empty():
			out.append("[color=#16181d]%s[/color]" % note_text)
	carved_commands.text = "\n".join(out)

func _get_tablet_vp_mouse_pos() -> Vector2:
	var my_vp := get_viewport()
	if my_vp == null:
		return Vector2(-1.0, -1.0)
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	if cont != null and cont.visible and cont.get_viewport() != null:
		var root_mouse := cont.get_viewport().get_mouse_position()
		var crect := cont.get_global_rect()
		if crect.size.x > 1.0 and crect.size.y > 1.0:
			var rel := (root_mouse - crect.position) / crect.size
			return Vector2(rel.x * float(my_vp.size.x), rel.y * float(my_vp.size.y))
	return my_vp.get_mouse_position()

func _raycast_quad_to_vp(mesh_inst: MeshInstance3D, vp: SubViewport, _screen_pos: Vector2) -> Vector2:
	if mesh_inst == null or vp == null or tablet_cam == null:
		return Vector2(-1.0, -1.0)
	var qm := mesh_inst.mesh as QuadMesh
	if qm == null:
		return Vector2(-1.0, -1.0)
	var local_mouse := _get_tablet_vp_mouse_pos()
	var ray_orig := tablet_cam.project_ray_origin(local_mouse)
	var ray_dir := tablet_cam.project_ray_normal(local_mouse)
	var inv := mesh_inst.global_transform.affine_inverse()
	var local_orig := inv * ray_orig
	var local_dir := (inv.basis * ray_dir).normalized()
	if absf(local_dir.z) < 0.0001:
		return Vector2(-1.0, -1.0)
	var t := -local_orig.z / local_dir.z
	if t <= 0.0:
		return Vector2(-1.0, -1.0)
	var hit := local_orig + local_dir * t
	var u := hit.x / maxf(qm.size.x, 0.001) + 0.5
	var v := 0.5 - hit.y / maxf(qm.size.y, 0.001)
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return Vector2(-1.0, -1.0)
	return Vector2(u * float(vp.size.x), v * float(vp.size.y))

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
	_refresh_tablet_back()

func _process(delta: float) -> void:
	_time += delta
	if not tablet_pivot:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var norm_x := clampf(get_viewport().get_mouse_position().x / maxf(vp_size.x, 1.0), 0.0, 1.0)
	var base_yaw := 180.0 if _is_flipped else 0.0
	var p := _lower_progress
	var tilt := lerpf(4.0, -4.0, norm_x) * (1.0 - p)
	tablet_pivot.rotation_degrees.y = base_yaw + tilt
	# Smooth 60fps hinged lowering arc (no choppy quantization)
	var swing_kick := sin(p * PI) * 10.0
	tablet_pivot.rotation_degrees.x = lerpf(_base_rot_x, -4.0, p) + swing_kick
	var rest_y := sin(_time * 1.8) * 0.008 + _zoom_offset * 0.04
	tablet_pivot.position.y = lerpf(rest_y, 0.22, p) - sin(p * PI) * 0.03
	tablet_pivot.position.z = lerpf(_base_z + _zoom_offset, _base_z + 0.34, p)

func play_fnaf_raise(duration: float = 0.24) -> void:
	if _lower_tween and _lower_tween.is_valid():
		_lower_tween.kill()
	_lower_tween = create_tween().set_trans(Tween.TRANS_LINEAR)
	_lower_tween.tween_property(self, "_lower_progress", 1.0, duration)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func play_fnaf_lower(duration: float = 0.26) -> void:
	if _lower_tween and _lower_tween.is_valid():
		_lower_tween.kill()
	_lower_tween = create_tween().set_trans(Tween.TRANS_LINEAR)
	_lower_tween.tween_property(self, "_lower_progress", 0.0, duration)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func play_lower_from_fullscreen(duration: float = 2.6) -> void:
	if _lower_tween and _lower_tween.is_valid():
		_lower_tween.kill()
	_lower_progress = 1.0
	_lower_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_lower_tween.tween_property(self, "_lower_progress", 0.0, maxf(duration, 0.4))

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
		_refresh_tablet_back()
	if _is_flipped and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var rs := get_node_or_null("/root/RunState")
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and rs != null:
				var pt := _raycast_quad_to_vp(back_mesh, back_viewport, mb.position)
				if pt.x >= 0.0:
					_scratching_back = true
					rs.tablet_back_strokes.append([pt])
					rs.tablet_back_changed.emit()
					get_viewport().set_input_as_handled()
					return
			else:
				_scratching_back = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and rs != null:
			rs.tablet_back_strokes.clear()
			rs.tablet_back_changed.emit()
			get_viewport().set_input_as_handled()
			return
	if _is_flipped and _scratching_back and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var rs := get_node_or_null("/root/RunState")
		if rs != null and not rs.tablet_back_strokes.is_empty():
			var pt := _raycast_quad_to_vp(back_mesh, back_viewport, mm.position)
			if pt.x >= 0.0:
				(rs.tablet_back_strokes[rs.tablet_back_strokes.size() - 1] as Array).append(pt)
				rs.tablet_back_changed.emit()
				get_viewport().set_input_as_handled()
				return
	if not _is_flipped and terminal_viewport:
		if event is InputEventKey:
			terminal_viewport.push_input(event)
			if terminal_viewport.is_input_handled():
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton or event is InputEventMouseMotion:
			var mpos: Vector2 = event.position
			var hit_vp := _raycast_quad_to_vp(screen_mesh, terminal_viewport, mpos)
			if hit_vp.x >= 0.0:
				var ev_copy := event.duplicate() as InputEventMouse
				if ev_copy != null:
					ev_copy.position = hit_vp
					ev_copy.global_position = hit_vp
					terminal_viewport.push_input(ev_copy)
					if terminal_viewport.is_input_handled():
						get_viewport().set_input_as_handled()
