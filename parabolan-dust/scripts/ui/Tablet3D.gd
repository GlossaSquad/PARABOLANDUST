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
@onready var archived_commands: RichTextLabel = get_node_or_null("%ArchivedCommands")
@onready var carved_commands: RichTextLabel = get_node_or_null("%CarvedCommands")

var _time: float = 0.0
var _is_flipped: bool = false
var _alt_down: bool = false
var _alt_chord_used: bool = false
var _base_z: float = -0.26
var _base_y: float = -0.38
var _base_rot_x: float = -10.0
var _zoom_offset: float = 0.0
var _pose_t: float = 0.0 # -1.0 = stowed off bottom, 0.0 = docked, +1.0 = raised fullscreen
var _pose_tween: Tween = null
var _back_canvas: Control = null
var _scratching_back: bool = false
var _prev_lmb_down: bool = false
var _prev_rmb_down: bool = false
var _back_dirty: bool = false
var _paw_handoff_t: float = 0.0 # 1.0 = sitting on Meowbert's paw, 0.0 = normal pose

const ZOOM_MIN: float = -0.24
const ZOOM_MAX: float = 0.18
const ZOOM_STEP: float = 0.06

func _ready() -> void:
	set_process_input(true)
	if tablet_pivot:
		_base_y = -0.38
		_base_z = -0.26
		_base_rot_x = -10.0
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

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func is_flipped() -> bool:
	return _is_flipped

func _refresh_tablet_back() -> void:
	if back_viewport != null:
		back_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _is_flipped else SubViewport.UPDATE_ONCE
	if _back_canvas != null:
		_back_canvas.queue_redraw()
	var rs := get_node_or_null("/root/RunState")
	if archived_commands != null:
		var archived_text := ""
		if rs != null:
			var archived_notes: Variant = rs.get("tablet_back_archived_notes")
			if archived_notes is Array and not (archived_notes as Array).is_empty():
				archived_text = "\n".join(archived_notes as Array)
		if archived_text.strip_edges().is_empty():
			archived_commands.visible = false
			archived_commands.text = ""
		else:
			archived_commands.visible = true
			archived_commands.modulate = Color(1.0, 1.0, 1.0, 0.20)
			archived_commands.text = "[color=#16181d]%s[/color]" % archived_text
	if carved_commands == null:
		return
	const NYANBERT_CARVED_HEADER := "-- carved by Nyanbert --\nlook | inspect <x> | talk | enter <dir>\n$atk | $def | $foc | ; (end turn)\ninv | st -i | help (more info)"
	var note_text := ""
	if rs != null:
		var notes: Array = rs.get("tablet_back_notes")
		note_text = "\n".join(notes)
	if note_text.strip_edges().is_empty():
		carved_commands.text = "[color=#16181d]%s[/color]" % NYANBERT_CARVED_HEADER
	else:
		carved_commands.text = "[color=#16181d]%s\n\n%s[/color]" % [NYANBERT_CARVED_HEADER, note_text]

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

func _root_pos_to_tablet_vp(root_pos: Vector2) -> Vector2:
	var my_vp := get_viewport()
	if my_vp == null or not is_inside_tree():
		return Vector2(-1.0, -1.0)
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	if cont == null or not cont.visible:
		return Vector2(-1.0, -1.0)
	var crect := cont.get_global_rect()
	if crect.size.x <= 1.0 or crect.size.y <= 1.0:
		return Vector2(-1.0, -1.0)
	var rel := (root_pos - crect.position) / crect.size
	if rel.x < 0.0 or rel.x > 1.0 or rel.y < 0.0 or rel.y > 1.0:
		return Vector2(-1.0, -1.0)
	return Vector2(rel.x * float(my_vp.size.x), rel.y * float(my_vp.size.y))

func _raycast_quad_to_vp(mesh_inst: MeshInstance3D, vp: SubViewport, vp_pos: Vector2 = Vector2(-1.0, -1.0)) -> Vector2:
	if mesh_inst == null or vp == null or tablet_cam == null:
		return Vector2(-1.0, -1.0)
	var qm := mesh_inst.mesh as QuadMesh
	if qm == null:
		return Vector2(-1.0, -1.0)
	var local_mouse := vp_pos if vp_pos.x >= 0.0 else _get_tablet_vp_mouse_pos()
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
	if back_viewport != null:
		back_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED

func toggle_flip() -> void:
	_is_flipped = not _is_flipped
	if tablet_pivot:
		tablet_pivot.rotation_degrees.y = 180.0 if _is_flipped else 0.0
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")
	if not _is_flipped and _back_dirty:
		_back_dirty = false
		var rs := get_node_or_null("/root/RunState")
		if rs != null and rs.has_method("has_save_profile") and rs.has_save_profile():
			rs.save_profile()
	_refresh_tablet_back()

func is_stowed() -> bool:
	return _pose_t < -0.5

func is_mouse_over_tablet() -> bool:
	if is_stowed() or tablet_cam == null or tablet_pivot == null:
		return false
	var cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control if is_inside_tree() else null
	if cont == null or not cont.visible:
		return false
	var local_mouse := _get_tablet_vp_mouse_pos()
	if local_mouse.x < 0.0:
		return false
	var ray_orig := tablet_cam.project_ray_origin(local_mouse)
	var ray_dir := tablet_cam.project_ray_normal(local_mouse)
	var inv := tablet_pivot.global_transform.affine_inverse()
	var lo := inv * ray_orig
	var ld := (inv.basis * ray_dir).normalized()
	if absf(ld.z) < 0.0001:
		return false
	var t := -lo.z / ld.z
	if t <= 0.0:
		return false
	var hit := lo + ld * t
	return absf(hit.x) <= 0.88 and absf(hit.y) <= 0.50

func _process(delta: float) -> void:
	var svp := get_viewport() as SubViewport
	if svp != null and svp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	_time += delta
	if not tablet_pivot:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var norm_x := clampf(get_viewport().get_mouse_position().x / maxf(vp_size.x, 1.0), 0.0, 1.0)
	var base_yaw := 180.0 if _is_flipped else 0.0
	var p := _pose_t
	var sway_scale := 0.0 if _is_bsod_active() else clampf(1.0 - absf(p), 0.0, 1.0)
	var tilt := lerpf(3.5, -3.5, norm_x) * sway_scale
	tablet_pivot.rotation_degrees.y = base_yaw + tilt
	var idle_bob := sin(_time * 1.7) * 0.007 * sway_scale
	var docked_y := _base_y + idle_bob + _zoom_offset * 0.05
	var docked_z := _base_z + _zoom_offset
	if _paw_handoff_t > 0.001:
		var t := _paw_handoff_t
		tablet_pivot.position = Vector3(0.0, lerpf(docked_y, -0.06, t), lerpf(docked_z, -0.55, t))
		tablet_pivot.rotation_degrees = Vector3(lerpf(_base_rot_x, -36.0, t), base_yaw, lerpf(0.0, 4.0, t))
		var sc := lerpf(1.0, 0.52, t)
		tablet_pivot.scale = Vector3(sc, sc, sc)
		return
	tablet_pivot.scale = Vector3.ONE
	if p >= 0.0:
		# Docked (0.0) -> Full-face cover (+1.0): z=1.38 hides all edges on 4:3 & 16:9 while centered loading sign stays fully visible
		tablet_pivot.position.y = lerpf(docked_y, 0.0, p)
		tablet_pivot.position.z = lerpf(docked_z, 1.38, p)
		tablet_pivot.rotation_degrees.x = lerpf(_base_rot_x, 0.0, p)
		if p >= 0.98:
			tablet_pivot.position = Vector3(0.0, 0.0, 1.38)
			tablet_pivot.rotation_degrees = Vector3(0.0, base_yaw, 0.0)
	else:
		# Docked (0.0) -> Stowed cleanly below screen (-1.0)
		var s := -p
		tablet_pivot.position.y = lerpf(docked_y, -1.68, s)
		tablet_pivot.position.z = lerpf(docked_z, -0.18, s)
		tablet_pivot.rotation_degrees.x = lerpf(_base_rot_x, -62.0, s)

	_poll_back_mouse_drawing()

func _poll_back_mouse_drawing() -> void:
	if not _is_flipped or is_stowed() or _is_startup_active() or not _is_tablet_shown():
		_scratching_back = false
		_prev_lmb_down = false
		_prev_rmb_down = false
		return
	var rs := get_node_or_null("/root/RunState")
	if rs == null:
		return
	var lmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
	if lmb:
		var pt := _raycast_quad_to_vp(back_mesh, back_viewport, Vector2(-1.0, -1.0))
		if pt.x >= 0.0:
			if not _scratching_back or not _prev_lmb_down or rs.tablet_back_strokes.is_empty():
				_scratching_back = true
				rs.tablet_back_strokes.append([pt])
				_back_dirty = true
				rs.tablet_back_changed.emit()
			else:
				var cur_stroke: Array = rs.tablet_back_strokes[rs.tablet_back_strokes.size() - 1]
				if cur_stroke.is_empty() or (cur_stroke[cur_stroke.size() - 1] as Vector2).distance_to(pt) >= 1.2:
					cur_stroke.append(pt)
					_back_dirty = true
					rs.tablet_back_changed.emit()
		else:
			_scratching_back = false
	else:
		_scratching_back = false
	_prev_lmb_down = lmb
	_prev_rmb_down = rmb

func _tween_pose(target_t: float, duration: float, trans: Tween.TransitionType, ease_t: Tween.EaseType, on_done: Callable = Callable()) -> void:
	if _pose_tween and _pose_tween.is_valid():
		_pose_tween.kill()
	if duration <= 0.001 or not is_inside_tree():
		_pose_t = target_t
		if on_done.is_valid():
			on_done.call()
		return
	_pose_tween = create_tween().set_trans(trans).set_ease(ease_t)
	_pose_tween.tween_property(self, "_pose_t", target_t, duration)
	if on_done.is_valid():
		_pose_tween.tween_callback(on_done)

func play_fnaf_raise(duration: float = 0.28) -> void:
	_tween_pose(1.0, duration, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func play_fnaf_lower(duration: float = 0.30) -> void:
	_tween_pose(0.0, duration, Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func play_lower_from_fullscreen(duration: float = 1.45) -> void:
	_pose_t = 1.0
	_tween_pose(0.0, maxf(duration, 0.35), Tween.TRANS_CUBIC, Tween.EASE_IN_OUT)

func put_down_tablet(duration: float = 0.32, on_done: Callable = Callable()) -> void:
	_is_flipped = false
	_tween_pose(-1.0, maxf(duration, 0.05), Tween.TRANS_CUBIC, Tween.EASE_IN_OUT, on_done)
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func pick_up_tablet(duration: float = 0.34, on_done: Callable = Callable()) -> void:
	_tween_pose(0.0, maxf(duration, 0.05), Tween.TRANS_CUBIC, Tween.EASE_IN_OUT, on_done)
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_flip")

func play_put_away(duration: float = 0.32, on_done: Callable = Callable()) -> void:
	put_down_tablet(duration, on_done)

func play_bring_back(duration: float = 0.34, on_done: Callable = Callable()) -> void:
	pick_up_tablet(duration, on_done)

func play_receive_from_paw(duration: float = 1.15) -> void:
	if _pose_tween and _pose_tween.is_valid():
		_pose_tween.kill()
	_is_flipped = false
	_pose_t = 0.0
	_paw_handoff_t = 1.0
	if not is_inside_tree():
		_paw_handoff_t = 0.0
		return
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("item_attained")
	_pose_tween = create_tween()
	_pose_tween.tween_interval(0.38)
	_pose_tween.tween_property(self, "_paw_handoff_t", 0.0, maxf(duration - 0.38, 0.35)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func adjust_zoom(delta: float) -> void:
	_zoom_offset = clampf(_zoom_offset + delta, ZOOM_MIN, ZOOM_MAX)
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("tablet_zoom")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_alt_down = false
		_alt_chord_used = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_alt_down = false
		_alt_chord_used = false

var _cached_tablet_cont: Control = null
var _cached_terminal_ui: Node = null

func _get_terminal_ui() -> Node:
	if _cached_terminal_ui == null or not is_instance_valid(_cached_terminal_ui):
		_cached_terminal_ui = terminal_viewport.get_node_or_null("TerminalUI") if terminal_viewport else null
	return _cached_terminal_ui

func _is_tablet_shown() -> bool:
	if _cached_tablet_cont == null or not is_instance_valid(_cached_tablet_cont):
		if is_inside_tree():
			_cached_tablet_cont = get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	return _cached_tablet_cont != null and _cached_tablet_cont.visible

func _is_startup_active() -> bool:
	var term := _get_terminal_ui()
	return term != null and term.has_method("is_startup_active") and bool(term.is_startup_active())

func _is_death_active() -> bool:
	var term := _get_terminal_ui()
	return term != null and term.has_method("is_death_active") and bool(term.is_death_active())

func _is_bsod_active() -> bool:
	var term := _get_terminal_ui()
	if term == null:
		return false
	var bsod := term.get("_bsod_desktop_app") as Control
	return bsod != null and is_instance_valid(bsod) and bsod.has_method("is_boss_active") and bool(bsod.is_boss_active())

func handle_root_mouse_event(event: InputEventMouse) -> bool:
	if _is_flipped or is_stowed() or not _is_tablet_shown() or terminal_viewport == null:
		return false
	var tab_vp_pos := _root_pos_to_tablet_vp(event.position)
	if tab_vp_pos.x < 0.0:
		return false
	var hit_vp := _raycast_quad_to_vp(screen_mesh, terminal_viewport, tab_vp_pos)
	if hit_vp.x < 0.0:
		return false
	var ev_copy := event.duplicate() as InputEventMouse
	if ev_copy == null:
		return false
	ev_copy.position = hit_vp
	ev_copy.global_position = hit_vp
	terminal_viewport.push_input(ev_copy)
	return terminal_viewport.is_input_handled()

func _input(event: InputEvent) -> void:
	var in_startup := _is_startup_active() or _is_death_active()
	if event is InputEventKey:
		var k_tilde := event as InputEventKey
		if not in_startup and k_tilde.pressed and not k_tilde.echo and (k_tilde.keycode == KEY_QUOTELEFT or k_tilde.physical_keycode == KEY_QUOTELEFT):
			if _is_tablet_shown():
				if is_stowed():
					pick_up_tablet(0.28)
				else:
					put_down_tablet(0.28)
				get_viewport().set_input_as_handled()
				return
		if (is_stowed() or _is_startup_active()) and k_tilde.pressed and not k_tilde.echo and not k_tilde.ctrl_pressed and not k_tilde.alt_pressed and (k_tilde.keycode == KEY_M or k_tilde.physical_keycode == KEY_M):
			var am := _get_am()
			if am != null and am.has_method("toggle_mute"):
				am.toggle_mute()
			get_viewport().set_input_as_handled()
			return
	if is_stowed():
		return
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
	if _is_flipped and event is InputEventKey:
		var bk := event as InputEventKey
		if bk.pressed:
			var rs_k := get_node_or_null("/root/RunState")
			if rs_k != null:
				if bk.keycode == KEY_BACKSPACE:
					# Back-of-tablet carvings are permanent and cannot be erased.
					get_viewport().set_input_as_handled()
					return
				elif bk.keycode == KEY_ENTER or bk.keycode == KEY_KP_ENTER:
					rs_k.append_tablet_back_text("\n")
					_back_dirty = true
					get_viewport().set_input_as_handled()
					return
				elif bk.unicode >= 32 and not bk.ctrl_pressed and not bk.alt_pressed:
					rs_k.append_tablet_back_text(char(bk.unicode))
					_back_dirty = true
					get_viewport().set_input_as_handled()
					return
	if _is_flipped and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var rs := get_node_or_null("/root/RunState")
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and rs != null:
				var pt := _raycast_quad_to_vp(back_mesh, back_viewport, Vector2(-1.0, -1.0))
				if pt.x >= 0.0:
					_scratching_back = true
					rs.tablet_back_strokes.append([pt])
					_back_dirty = true
					rs.tablet_back_changed.emit()
					get_viewport().set_input_as_handled()
					return
			else:
				_scratching_back = false
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and rs != null:
			# Back-of-tablet drawings are permanent and cannot be cleared.
			get_viewport().set_input_as_handled()
			return
	if _is_flipped and _scratching_back and event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		var rs := get_node_or_null("/root/RunState")
		if rs != null and not rs.tablet_back_strokes.is_empty():
			var pt := _raycast_quad_to_vp(back_mesh, back_viewport, Vector2(-1.0, -1.0))
			if pt.x >= 0.0:
				(rs.tablet_back_strokes[rs.tablet_back_strokes.size() - 1] as Array).append(pt)
				_back_dirty = true
				rs.tablet_back_changed.emit()
				get_viewport().set_input_as_handled()
				return
	if not _is_flipped and terminal_viewport:
		if event is InputEventKey:
			terminal_viewport.push_input(event)
			if terminal_viewport.is_input_handled():
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton or event is InputEventMouseMotion:
			var hit_vp := _raycast_quad_to_vp(screen_mesh, terminal_viewport, Vector2(-1.0, -1.0))
			if hit_vp.x >= 0.0:
				var ev_copy := event.duplicate() as InputEventMouse
				if ev_copy != null:
					ev_copy.position = hit_vp
					ev_copy.global_position = hit_vp
					terminal_viewport.push_input(ev_copy)
					if terminal_viewport.is_input_handled():
						get_viewport().set_input_as_handled()
