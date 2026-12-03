extends Control

## Post-Loop 3D Free-Roam Small Flat (Apartment Hub).
## First-person WASD + mouse look + E/Click to interact with optional buff tasks,
## read reactive Ouroboros messages, and exit via the Front Door to start the next loop.

signal flat_exited()

var _active: bool = false
var _vp_cont: SubViewportContainer = null
var _vp: SubViewport = null
var _world_root: Node3D = null
var _cam: Camera3D = null
var _hud_lbl: Label = null
var _msg_lbl: Label = null

var _player_pos: Vector3 = Vector3(0.0, 1.55, 1.4)
var _yaw: float = 0.0
var _pitch: float = -4.0
var _done_tasks: Dictionary = {}
var _interactables: Array[Dictionary] = [] # { id, label, pos, color }

const ROOM_HALF_W := 2.6
const ROOM_HALF_D := 2.3
const MOVE_SPEED := 2.8

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build_flat_scene()

func is_flat_active() -> bool:
	return _active

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func _get_rs() -> Node:
	return get_node_or_null("/root/RunState") if is_inside_tree() else null

func _build_flat_scene() -> void:
	_vp_cont = SubViewportContainer.new()
	_vp_cont.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vp_cont.stretch = true
	_vp_cont.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_vp_cont)

	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(640, 360)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp_cont.add_child(_vp)

	_world_root = Node3D.new()
	_vp.add_child(_world_root)

	# Warm apartment lighting
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.07, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.50, 0.45)
	env.ambient_light_energy = 0.75
	env_node.environment = env
	_world_root.add_child(env_node)

	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0.0, 2.55, 0.0)
	lamp.light_color = Color(1.0, 0.88, 0.72)
	lamp.light_energy = 1.6
	lamp.omni_range = 8.5
	_world_root.add_child(lamp)

	# Floor, ceiling, and 4 cozy walls
	_add_box(Vector3(0, -0.05, 0), Vector3(6.0, 0.1, 5.4), Color(0.32, 0.24, 0.18)) # Wood floor
	_add_box(Vector3(0, 2.85, 0), Vector3(6.0, 0.1, 5.4), Color(0.75, 0.73, 0.68))  # Ceiling
	_add_box(Vector3(0, 1.4, -2.65), Vector3(6.0, 2.9, 0.12), Color(0.62, 0.59, 0.52)) # North wall
	_add_box(Vector3(0, 1.4, 2.65), Vector3(6.0, 2.9, 0.12), Color(0.60, 0.57, 0.50))  # South wall
	_add_box(Vector3(-2.95, 1.4, 0), Vector3(0.12, 2.9, 5.4), Color(0.58, 0.55, 0.49)) # West wall
	_add_box(Vector3(2.95, 1.4, 0), Vector3(0.12, 2.9, 5.4), Color(0.58, 0.55, 0.49))  # East wall

	# Interactive apartment furniture & tasks
	_interactables = [
		{"id": "fridge", "label": "Fridge (Eat & Drink: 100% Needs, +10 Max HP)", "pos": Vector3(-2.3, 0.9, -1.8), "size": Vector3(0.8, 1.8, 0.75), "color": Color(0.88, 0.90, 0.92)},
		{"id": "plant", "label": "Window Plant (Water: +2 ATK next loop)", "pos": Vector3(2.2, 0.55, -2.0), "size": Vector3(0.5, 1.1, 0.5), "color": Color(0.24, 0.58, 0.28)},
		{"id": "phone", "label": "Desk Phone (Read Ouroboros Messages)", "pos": Vector3(-2.2, 0.75, 0.7), "size": Vector3(0.9, 0.75, 1.2), "color": Color(0.42, 0.30, 0.20)},
		{"id": "charger", "label": "Tablet Charger (Charge: +4 Char Limit)", "pos": Vector3(2.3, 0.65, 0.8), "size": Vector3(0.7, 0.7, 0.7), "color": Color(0.25, 0.35, 0.55)},
		{"id": "front_door", "label": "Front Door (Step Out -> Next Ouroboros Loop)", "pos": Vector3(0.0, 1.1, -2.55), "size": Vector3(1.15, 2.2, 0.16), "color": Color(0.36, 0.22, 0.14)},
	]
	for item in _interactables:
		_add_box(item["pos"], item["size"], item["color"])

	_cam = Camera3D.new()
	_cam.fov = 68.0
	_cam.position = _player_pos
	_world_root.add_child(_cam)

	var font := load("res://assets/fonts/consolab.ttf") as Font
	_hud_lbl = Label.new()
	_hud_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_hud_lbl.offset_left = 16.0
	_hud_lbl.offset_top = 12.0
	_hud_lbl.offset_right = -16.0
	_hud_lbl.offset_bottom = 44.0
	if font: _hud_lbl.add_theme_font_override("font", font)
	_hud_lbl.add_theme_font_size_override("font_size", 14)
	_hud_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.90))
	_hud_lbl.text = "SMALL FLAT (LOOP HUB) | WASD: Move | Mouse: Look | E/Click: Interact | ESC: Pause"
	add_child(_hud_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_msg_lbl.offset_left = 18.0
	_msg_lbl.offset_top = -72.0
	_msg_lbl.offset_right = -18.0
	_msg_lbl.offset_bottom = -14.0
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	if font: _msg_lbl.add_theme_font_override("font", font)
	_msg_lbl.add_theme_font_size_override("font_size", 15)
	_msg_lbl.add_theme_color_override("font_color", Color(0.85, 1.0, 0.88))
	add_child(_msg_lbl)

func _add_box(pos: Vector3, sz: Vector3, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.88
	mi.material_override = mat
	mi.position = pos
	_world_root.add_child(mi)

func _set_tablet_visible(v: bool) -> void:
	if not is_inside_tree():
		return
	var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	if tab_cont:
		tab_cont.visible = v

func enter_flat() -> void:
	_active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_player_pos = Vector3(0.0, 1.55, 1.4)
	_yaw = 0.0
	_pitch = -4.0
	_done_tasks.clear()
	_set_tablet_visible(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	var rs := _get_rs()
	var loop_n := int(rs.loop_count) if rs else 1
	_msg_lbl.text = "Welcome back to your flat (Loop #%d). Walk up to objects & press E/Click, or use the Front Door to go out." % loop_n
	var am := _get_am()
	if am and am.has_method("play_music"):
		am.play_music("flat_ambient", 0.5, true)

func exit_flat() -> void:
	if not _active:
		return
	_active = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_set_tablet_visible(true)
	var rs := _get_rs()
	if rs:
		rs.loop_count = int(rs.loop_count) + 1
	flat_exited.emit()

func _nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 2.15
	for it in _interactables:
		var p: Vector3 = it["pos"]
		var d := Vector2(_player_pos.x - p.x, _player_pos.z - p.z).length()
		if d < best_d:
			best_d = d
			best = it
	return best

func _interact_with(it: Dictionary) -> void:
	if it.is_empty():
		return
	var id := str(it["id"])
	var rs := _get_rs()
	var am := _get_am()
	if id == "front_door":
		if am: am.play_sfx("door_open", 0.04)
		exit_flat()
		return
	if id == "phone":
		if am: am.play_sfx("info_attained", 0.04)
		var outcome := str(rs.last_loop_outcome) if rs else "first_boot"
		var loop_n := int(rs.loop_count) if rs else 1
		if outcome == "defeat":
			_msg_lbl.text = "[PHONE - EMMA]: 'You collapsed again in Loop #%d... please stay home.'  |  [ARP]: 'Don't listen. We're close to the dust.'" % loop_n
		elif outcome == "victory":
			_msg_lbl.text = "[PHONE - MEOWBERT]: 'Nice clear on Loop #%d! The halls remember you.'" % loop_n
		else:
			_msg_lbl.text = "[PHONE - ARP]: 'Check the fridge & charger before going out. The door is always unlocked.'"
		return

	if _done_tasks.has(id):
		_msg_lbl.text = "Already completed '%s' before this loop." % id
		return
	_done_tasks[id] = true
	if am: am.play_sfx("item_attained", 0.04)
	match id:
		"fridge":
			if rs:
				rs.max_hp = int(rs.max_hp) + 10
				rs.hp = int(rs.max_hp)
				rs.feed_and_hydrate(100, 100)
			_msg_lbl.text = "Ate & drank from the fridge! Hunger/Thirst 100%, +10 Max HP for next loop."
		"plant":
			if rs:
				rs.base_atk = int(rs.base_atk) + 2
			_msg_lbl.text = "Watered the window plant. Feeling steady (+2 ATK for next loop)."
		"charger":
			if rs:
				rs.char_limit = int(rs.char_limit) + 4
			_msg_lbl.text = "Charged the 3D tablet! (+4 Char Limit for next loop)."

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		_yaw -= mm.relative.x * 0.22
		_pitch = clampf(_pitch - mm.relative.y * 0.20, -65.0, 65.0)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		else:
			_interact_with(_nearest_interactable())
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.keycode == KEY_E:
			_interact_with(_nearest_interactable())
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _active or _cam == null:
		return
	var fwd := Vector3(-sin(deg_to_rad(_yaw)), 0.0, -cos(deg_to_rad(_yaw)))
	var right := Vector3(cos(deg_to_rad(_yaw)), 0.0, -sin(deg_to_rad(_yaw)))
	var move := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): move += fwd
	if Input.is_key_pressed(KEY_S): move -= fwd
	if Input.is_key_pressed(KEY_D): move += right
	if Input.is_key_pressed(KEY_A): move -= right
	if move.length_squared() > 0.001:
		_player_pos += move.normalized() * MOVE_SPEED * delta
		_player_pos.x = clampf(_player_pos.x, -ROOM_HALF_W, ROOM_HALF_W)
		_player_pos.z = clampf(_player_pos.z, -ROOM_HALF_D, ROOM_HALF_D)
	_cam.position = _player_pos
	_cam.rotation_degrees = Vector3(_pitch, _yaw, 0.0)

	var near := _nearest_interactable()
	if not near.is_empty():
		_hud_lbl.text = "[E / Click] %s" % str(near["label"])
	else:
		_hud_lbl.text = "SMALL FLAT (LOOP HUB) | WASD: Move | Mouse: Look | E/Click: Interact | Front Door: Leave"
