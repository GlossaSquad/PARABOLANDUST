extends Node3D

## Live 3D liminal room renderer in Godot:
## - Slow damped head-turning camera (no walking)
## - Recursive TEXTURE_FILTER_NEAREST on every .glb material
## - Procedural glossy water & oil puddles from causal rules
## - Drives low-memory pixelation shader intensity based on room memory_load

const PROPS_DIR := "res://assets/models/props/"
const WALL_DECALS_DIR := "res://assets/decals/walls/"
const DOORS_DIR := "res://assets/doors/"
const PNGS_DIR := "res://assets/pngs/"
const PNGS_CHAFA_DIR := "res://assets/pngs_chafa/"
const SlotLayout = preload("res://scripts/rooms/slot_system/SlotLayout.gd")
const SlotDebugVisualizer = preload("res://scripts/rooms/slot_system/SlotDebugVisualizer.gd")
const ItemPool = preload("res://scripts/rooms/slot_system/ItemPool.gd")
const RoomSlotFiller = preload("res://scripts/rooms/slot_system/RoomSlotFiller.gd")
const EnemySlotSolver = preload("res://scripts/rooms/slot_system/EnemySlotSolver.gd")
const RoomValidator = preload("res://scripts/rooms/slot_system/RoomValidator.gd")

const DOOR_PNG_MAP: Dictionary = {
	"office_wood": "pngfind.com-wooden-door-png-5930671.png",
	"steel_bulkhead": "pngfind.com-door-png-581730.png",
	"shop_shutter": "pngfind.com-old-door-png-5201518.png",
	"locked_vault": "pngfind.com-old-door-png-5201625.png",
	"glitch_door": "pngfind.com-old-door-png-5201917.png",
}

const WALL_DECAL_PNG_MAP: Dictionary = {
	"claw_scratch": "pngfind.com-claw-scratch-png-6694.png",
	"floral_vine": "pngfind.com-floral-art-png-5840202.png",
	"grunge_stain": "pngfind.com-grunge-overlay-png-31764.png",
}

@onready var cam: Camera3D = %RoomCamera
@onready var key_light: SpotLight3D = %KeyLight
@onready var fill_light: OmniLight3D = %FillLight
@onready var world_env: WorldEnvironment = %WorldEnvironment
@onready var floor_mesh: MeshInstance3D = %FloorMesh
@onready var back_wall: MeshInstance3D = %BackWallMesh
@onready var left_wall: MeshInstance3D = %LeftWallMesh
@onready var right_wall: MeshInstance3D = %RightWallMesh
@onready var props_root: Node3D = %PropsRoot

var _current_yaw: float = 0.0
var _current_pitch: float = -8.0
var camera_locked: bool = false
var _tablet_cont_cache: Control = null
var _oscillate_light: bool = false
var _light_time: float = 0.0
var _base_key_light_pos: Vector3 = Vector3.ZERO
var _base_key_light_rot: Vector3 = Vector3.ZERO
var _base_key_light_energy: float = 1.0
var _light_captured: bool = false
var _room_fog_density: float = 0.0
var _room_blur: float = 0.0
var debug_draw_slots: bool = false
@export_range(0.1, 1.0, 0.05) var wall_density: float = 0.75
@export_range(0.1, 1.0, 0.05) var floor_density: float = 0.65
@export_range(0.1, 1.0, 0.05) var surface_density: float = 0.70
@export_range(0.1, 1.0, 0.05) var clutter_density: float = 0.70
@export_range(0.1, 1.0, 0.05) var enemy_slot_density: float = 0.65
var _slot_viz: SlotDebugVisualizer
var _loaded_layout: Dictionary = {}
var _last_validation: Dictionary = {}
var _last_filled_ids: Dictionary = {}
var _last_sight_rays: Array = []
var _last_all_slots: Array = []
const MAX_YAW_DEG: float = 28.0
const BASE_PITCH_DEG: float = -8.0
const MAX_PITCH_OFFSET: float = 5.0
const HEAD_TURN_DAMPING: float = 2.2

func _ready() -> void:
	_ensure_slot_viz()

func _ensure_slot_viz() -> void:
	if _slot_viz == null:
		_slot_viz = SlotDebugVisualizer.new()
		_slot_viz.name = "SlotDebugVisualizer"
		add_child(_slot_viz)
	if _loaded_layout.is_empty():
		_loaded_layout = SlotLayout.load_slots()
	_slot_viz.visible = debug_draw_slots

func toggle_debug_slots() -> Dictionary:
	debug_draw_slots = not debug_draw_slots
	_ensure_slot_viz()
	var slots: Array = _last_all_slots if not _last_all_slots.is_empty() else _loaded_layout.get("slots", [])
	_slot_viz.visible = debug_draw_slots
	if debug_draw_slots:
		_slot_viz.render_slots(slots, _last_filled_ids)
		_slot_viz.render_sight_rays(_last_sight_rays)
	else:
		_slot_viz.clear()
	return {"visible": debug_draw_slots, "count": slots.size()}

func regenerate_slots(seed_val: int = -1) -> Dictionary:
	var density := {
		"wall_density": wall_density,
		"floor_density": floor_density,
		"surface_density": surface_density,
		"clutter_density": clutter_density,
		"enemy_slot_density": enemy_slot_density,
	}
	_loaded_layout = SlotLayout.regenerate_slots(density, seed_val)
	_last_all_slots = _loaded_layout.get("slots", [])
	_last_filled_ids = {}
	_last_sight_rays = []
	_ensure_slot_viz()
	if debug_draw_slots:
		_slot_viz.render_slots(_last_all_slots, {})
	var manual_count := 0
	var auto_count := 0
	for s in _last_all_slots:
		if s is Dictionary and bool(s.get("auto", false)):
			auto_count += 1
		else:
			manual_count += 1
	return {"manual": manual_count, "auto": auto_count, "total": _last_all_slots.size()}

func regenerate_fill(seed_val: int = -1) -> Dictionary:
	return generate_slot_room(seed_val)

func generate_slot_room(seed_val: int = -1, theme_spec: Dictionary = {}) -> Dictionary:
	_ensure_slot_viz()
	_loaded_layout = SlotLayout.load_slots()
	var base_slots: Array = _loaded_layout.get("slots", [])
	var bounds: Dictionary = _loaded_layout.get("bounds", {"w": 11.0, "d": 7.0, "h": 4.5, "back_z": -2.5})
	var items := ItemPool.load_items()

	var rng := RandomNumberGenerator.new()
	var used_seed := seed_val
	if used_seed < 0:
		rng.randomize()
		used_seed = int(rng.seed)
	else:
		rng.seed = used_seed

	# Apply theme surfaces, lighting, fog, and oscillating light if provided
	if not theme_spec.is_empty():
		_apply_room_atmosphere(theme_spec)

	# Stages 3 & 4: Furniture fill + recursive surface/stacked props
	var fill_res := RoomSlotFiller.fill_room(base_slots, items, rng, surface_density, 2)
	# Stage 5: Enemy slots, ambush spots, loot points, sight rays
	var enemy_res := EnemySlotSolver.solve_enemy_slots(base_slots, fill_res["placements"], bounds)
	# Stage 6: Validation
	var val_res := RoomValidator.validate(base_slots, fill_res, enemy_res, bounds)
	_last_validation = val_res
	_last_filled_ids = fill_res["filled_ids"]
	_last_sight_rays = enemy_res["sight_rays"]

	var all_slots: Array = []
	all_slots.append_array(base_slots)
	all_slots.append_array(fill_res["child_slots"])
	all_slots.append_array(enemy_res["ambush_spots"])
	all_slots.append_array(enemy_res["loot_points"])
	_last_all_slots = all_slots

	# Spawn doors, decals, and placed 3D models into props_root
	if props_root != null:
		for ch in props_root.get_children():
			ch.queue_free()
		for d in theme_spec.get("decals", []):
			_spawn_puddle_decal(d)
		for door in theme_spec.get("doors", []):
			_spawn_door(door)
		for wd in theme_spec.get("wall_decals", []):
			_spawn_wall_decal(wd)

		for p in fill_res["placements"]:
			var prop_id := str(p.get("prop_id", ""))
			var model_path := PROPS_DIR + prop_id + ".glb"
			if not ResourceLoader.exists(model_path):
				model_path = PROPS_DIR + prop_id + ".gltf"
			if not ResourceLoader.exists(model_path):
				continue
			var packed := load(model_path) as PackedScene
			if packed == null:
				continue
			var inst := packed.instantiate() as Node3D
			if inst == null:
				continue
			inst.name = str(p.get("slot_id", prop_id)).replace("/", "_")
			inst.position = Vector3(float(p["x"]), float(p["y"]), float(p["z"]))
			inst.rotation.y = float(p["rot_y"])
			var s := float(p.get("scale", 1.0))
			inst.scale = Vector3(s, s, s)
			_force_pixelated_materials(inst)
			props_root.add_child(inst)
			var mount := str(p.get("mount", "floor"))
			if mount in ["floor", "corner", "surface"]:
				_ground_instance_to_y(inst, float(p["y"]))

	if debug_draw_slots:
		_slot_viz.render_slots(_last_all_slots, _last_filled_ids)
		_slot_viz.render_sight_rays(_last_sight_rays)

	return {
		"seed": used_seed,
		"placed": fill_res["placements"].size(),
		"child_slots": fill_res["child_slots"].size(),
		"validation": val_res,
		"warnings": fill_res["warnings"],
	}


func _apply_room_atmosphere(spec: Dictionary) -> void:
	_current_yaw = 0.0
	_current_pitch = BASE_PITCH_DEG
	if cam:
		cam.position = Vector3(0.0, 1.52, 4.1)
		cam.rotation_degrees = Vector3(_current_pitch, 0.0, 0.0)
	var wall_mat := _make_surface_mat(str(spec.get("wall_tex", "")), spec.get("wall_color", Color.GRAY), Vector3(4.0, 2.0, 1.0))
	var floor_mat := _make_surface_mat(str(spec.get("floor_tex", "")), spec.get("floor_color", Color.DARK_GRAY), Vector3(4.0, 3.0, 1.0))
	if floor_mesh:
		floor_mesh.material_override = floor_mat
	for w in [back_wall, left_wall, right_wall]:
		if w:
			w.material_override = wall_mat
	var light_col: Color = spec.get("light_color", Color.WHITE)
	var amb_col: Color = spec.get("ambient_color", Color(0.08, 0.08, 0.08))
	_oscillate_light = bool(spec.get("oscillate_light", false))
	_light_time = 0.0
	if key_light:
		if not _light_captured:
			_base_key_light_pos = key_light.position
			_base_key_light_rot = key_light.rotation_degrees
			_base_key_light_energy = key_light.light_energy
			_light_captured = true
		key_light.position = _base_key_light_pos
		key_light.rotation_degrees = _base_key_light_rot
		key_light.light_energy = _base_key_light_energy
		key_light.light_color = light_col
	if fill_light:
		fill_light.light_color = light_col.lerp(Color.WHITE, 0.35)
	if world_env and world_env.environment:
		world_env.environment.ambient_light_color = amb_col
		_room_fog_density = float(spec.get("fog_density", 0.0))
		world_env.environment.fog_light_color = amb_col.lerp(light_col, 0.25)
	_room_blur = float(spec.get("random_blur", 0.0))
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as CanvasItem
	if r3d_cont and r3d_cont.material is ShaderMaterial:
		(r3d_cont.material as ShaderMaterial).set_shader_parameter("memory_load", float(spec.get("memory_load", 0.4)))
	_update_low_hp_render_effects()


func _ground_instance_to_y(inst: Node3D, target_y: float) -> void:
	var min_y := INF
	var stack: Array[Node] = [inst]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh:
				var aabb := mi.mesh.get_aabb()
				var xf := inst.global_transform.affine_inverse() * mi.global_transform
				var b_min_y := (xf * aabb.position).y
				var b_max_y := (xf * (aabb.position + aabb.size)).y
				min_y = minf(min_y, minf(b_min_y, b_max_y))
		for ch in n.get_children():
			stack.append(ch)
	if min_y < INF and absf(min_y) > 0.005:
		inst.position.y = target_y - min_y * inst.scale.y

func get_last_validation() -> Dictionary:
	return _last_validation

func set_camera_locked(locked: bool) -> void:
	camera_locked = locked
	if camera_locked:
		_current_yaw = 0.0
		_current_pitch = BASE_PITCH_DEG
		if cam:
			cam.rotation_degrees = Vector3(_current_pitch, 0.0, 0.0)

func _is_mouse_over_tablet() -> bool:
	if _tablet_cont_cache == null or not is_instance_valid(_tablet_cont_cache):
		_tablet_cont_cache = get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	if _tablet_cont_cache == null or not _tablet_cont_cache.visible:
		return false
	var r_vp := _tablet_cont_cache.get_viewport()
	if r_vp == null:
		return false
	return _tablet_cont_cache.get_global_rect().has_point(r_vp.get_mouse_position())

func _process(delta: float) -> void:
	if not visible or cam == null:
		return
	if not camera_locked and not _is_mouse_over_tablet():
		var vp := get_viewport()
		if vp != null:
			var vp_size := vp.get_visible_rect().size
			var mpos := vp.get_mouse_position()
			var nx := clampf(mpos.x / maxf(vp_size.x, 1.0), 0.0, 1.0) * 2.0 - 1.0
			var ny := clampf(mpos.y / maxf(vp_size.y, 1.0), 0.0, 1.0) * 2.0 - 1.0

			# Slow natural head turning (camera stays rooted in place)
			var target_yaw := -nx * MAX_YAW_DEG
			var target_pitch := BASE_PITCH_DEG - ny * MAX_PITCH_OFFSET
			_current_yaw = lerpf(_current_yaw, target_yaw, clampf(delta * HEAD_TURN_DAMPING, 0.0, 1.0))
			_current_pitch = lerpf(_current_pitch, target_pitch, clampf(delta * HEAD_TURN_DAMPING, 0.0, 1.0))
			cam.rotation_degrees = Vector3(_current_pitch, _current_yaw, 0.0)

	if _oscillate_light and key_light and _light_captured:
		_light_time += delta
		var sway := sin(_light_time * 1.45)
		key_light.position.x = _base_key_light_pos.x + sway * 1.15
		key_light.rotation_degrees.z = _base_key_light_rot.z + sway * 12.0
		key_light.light_energy = _base_key_light_energy * (0.88 + 0.12 * sin(_light_time * 7.3))

	_update_low_hp_render_effects()

func apply_room_spec(spec: Dictionary) -> void:
	_current_yaw = 0.0
	_current_pitch = BASE_PITCH_DEG
	if cam:
		cam.position = Vector3(0.0, 1.52, 4.1)
		cam.rotation_degrees = Vector3(_current_pitch, 0.0, 0.0)

	var wall_mat := _make_surface_mat(str(spec.get("wall_tex", "")), spec.get("wall_color", Color.GRAY), Vector3(4.0, 2.0, 1.0))
	var floor_mat := _make_surface_mat(str(spec.get("floor_tex", "")), spec.get("floor_color", Color.DARK_GRAY), Vector3(4.0, 3.0, 1.0))

	if floor_mesh:
		floor_mesh.material_override = floor_mat
	for w in [back_wall, left_wall, right_wall]:
		if w:
			w.material_override = wall_mat

	var light_col: Color = spec.get("light_color", Color.WHITE)
	var amb_col: Color = spec.get("ambient_color", Color(0.08, 0.08, 0.08))
	_oscillate_light = bool(spec.get("oscillate_light", false))
	_light_time = 0.0
	if key_light:
		if not _light_captured:
			_base_key_light_pos = key_light.position
			_base_key_light_rot = key_light.rotation_degrees
			_base_key_light_energy = key_light.light_energy
			_light_captured = true
		key_light.position = _base_key_light_pos
		key_light.rotation_degrees = _base_key_light_rot
		key_light.light_energy = _base_key_light_energy
		key_light.light_color = light_col
	if fill_light:
		fill_light.light_color = light_col.lerp(Color.WHITE, 0.35)
	if world_env and world_env.environment:
		world_env.environment.ambient_light_color = amb_col
		_room_fog_density = float(spec.get("fog_density", 0.0))
		world_env.environment.fog_light_color = amb_col.lerp(light_col, 0.25)

	_room_blur = float(spec.get("random_blur", 0.0))

	# Update low-memory pixelation shader on Room3DContainer if present
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as CanvasItem
	if r3d_cont and r3d_cont.material is ShaderMaterial:
		(r3d_cont.material as ShaderMaterial).set_shader_parameter("memory_load", float(spec.get("memory_load", 0.4)))
	_update_low_hp_render_effects()

	_ensure_slot_viz()
	if debug_draw_slots:
		_slot_viz.render_slots(_loaded_layout.get("slots", []), {})
	else:
		_slot_viz.clear()

	if props_root == null:
		return
	for ch in props_root.get_children():
		ch.queue_free()

	# Spawn causal puddles (water / oil)
	for d in spec.get("decals", []):
		_spawn_puddle_decal(d)

	# Spawn visible doors with name stickers
	for door in spec.get("doors", []):
		_spawn_door(door)

	# Spawn wall decal quads (lians, paintings, blood, water stains)
	for wd in spec.get("wall_decals", []):
		_spawn_wall_decal(wd)

	# Spawn all 3D .glb/.gltf props and force pixelated nearest-neighbor textures
	for p in spec.get("placements", []):
		var prop_id := str(p.get("prop_id", ""))
		var model_path := PROPS_DIR + prop_id + ".glb"
		if not ResourceLoader.exists(model_path):
			model_path = PROPS_DIR + prop_id + ".gltf"
		if not ResourceLoader.exists(model_path):
			continue
		var packed := load(model_path) as PackedScene
		if packed == null:
			continue
		var inst := packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = prop_id.replace("/", "_")
		inst.position = Vector3(float(p.get("x", 0.0)), float(p.get("y", 0.0)), float(p.get("z", 0.0)))
		inst.rotation.y = float(p.get("rot_y", 0.0))
		var s := float(p.get("scale", 1.0))
		inst.scale = Vector3(s, s, s)
		_force_pixelated_materials(inst)
		props_root.add_child(inst)

func _spawn_puddle_decal(d: Dictionary) -> void:
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var r := float(d.get("radius", 0.8))
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = 0.008
	cyl.radial_segments = 14
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.08
	mat.metallic = 0.35
	if str(d.get("type", "")) == "decal_oil":
		mat.albedo_color = Color(0.05, 0.04, 0.08, 0.88)
		mat.metallic = 0.72
		m.name = "OilPuddle"
	else:
		mat.albedo_color = Color(0.22, 0.34, 0.42, 0.65)
		m.name = "WaterPuddle"
	m.material_override = mat
	m.position = Vector3(float(d.get("x", 0.0)), 0.006, float(d.get("z", 0.0)))
	m.scale = Vector3(1.15, 1.0, 0.85)
	props_root.add_child(m)


func _spawn_door(door: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Door_" + str(door.get("wall", "back"))
	root.position = Vector3(float(door.get("x", 0.0)), 0.0, float(door.get("z", -2.42)))
	root.rotation.y = float(door.get("rot_y", 0.0))

	var style := str(door.get("style", "office_wood"))
	var is_locked := bool(door.get("locked", false))
	var door_png := DOORS_DIR + style + ".png"
	if not ResourceLoader.exists(door_png) and DOOR_PNG_MAP.has(style):
		door_png = PNGS_DIR + str(DOOR_PNG_MAP[style])

	if ResourceLoader.exists(door_png):
		var dtex := load(door_png) as Texture2D
		if dtex:
			var qm := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.22, 2.25)
			qm.mesh = q
			var qmat := StandardMaterial3D.new()
			qmat.albedo_texture = dtex
			qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			qmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			qmat.roughness = 0.85
			qm.material_override = qmat
			qm.position = Vector3(0.0, 1.125, 0.03)
			root.add_child(qm)
	else:
		var door_col: Color = door.get("color", Color(0.4, 0.28, 0.18))
		var frame_col: Color = door.get("frame_color", Color(0.18, 0.16, 0.14))

		# Outer doorframe
		var frame_mat := StandardMaterial3D.new()
		frame_mat.albedo_color = frame_col
		frame_mat.roughness = 0.85
		var frame_mesh := BoxMesh.new()
		frame_mesh.size = Vector3(1.18, 2.22, 0.12)
		var frame := MeshInstance3D.new()
		frame.mesh = frame_mesh
		frame.material_override = frame_mat
		frame.position = Vector3(0.0, 1.11, 0.0)
		root.add_child(frame)

		# Door leaf
		var leaf_mat := StandardMaterial3D.new()
		leaf_mat.albedo_color = door_col
		leaf_mat.roughness = 0.45 if style == "steel_bulkhead" or style == "locked_vault" else 0.82
		leaf_mat.metallic = 0.55 if style == "steel_bulkhead" or style == "locked_vault" else 0.05
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(1.02, 2.08, 0.08)
		var leaf := MeshInstance3D.new()
		leaf.mesh = leaf_mesh
		leaf.material_override = leaf_mat
		leaf.position = Vector3(0.0, 1.04, 0.04)
		root.add_child(leaf)

		# Style detail: handle or shutter bar
		var detail_mat := StandardMaterial3D.new()
		detail_mat.albedo_color = Color(0.78, 0.72, 0.32) if not is_locked else Color(0.75, 0.18, 0.18)
		detail_mat.metallic = 0.8
		detail_mat.roughness = 0.35
		var detail := MeshInstance3D.new()
		var detail_mesh := BoxMesh.new()
		if style == "shop_shutter":
			detail_mesh.size = Vector3(0.96, 0.06, 0.05)
			detail.position = Vector3(0.0, 0.25, 0.10)
		else:
			detail_mesh.size = Vector3(0.14, 0.05, 0.06)
			detail.position = Vector3(0.36, 1.0, 0.10)
		detail.mesh = detail_mesh
		detail.material_override = detail_mat
		root.add_child(detail)

	# Locked overlay: PNG chains/planks if provided, else crossed 3D planks
	if is_locked:
		var lock_png := DOORS_DIR + "lock_chains.png"
		if not ResourceLoader.exists(lock_png):
			lock_png = DOORS_DIR + "lock_planks.png"
		if not ResourceLoader.exists(lock_png):
			lock_png = PNGS_DIR + "pngfind.com-chain-png-592475.png"
		if ResourceLoader.exists(lock_png):
			var ltex := load(lock_png) as Texture2D
			if ltex:
				var lm := MeshInstance3D.new()
				var lq := QuadMesh.new()
				lq.size = Vector2(1.22, 2.25)
				lm.mesh = lq
				var lmat := StandardMaterial3D.new()
				lmat.albedo_texture = ltex
				lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				lmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
				lm.material_override = lmat
				lm.position = Vector3(0.0, 1.125, 0.07)
				root.add_child(lm)
		else:
			var plank_mat := StandardMaterial3D.new()
			plank_mat.albedo_color = Color(0.28, 0.20, 0.13)
			plank_mat.roughness = 0.92
			for rot_z in [0.35, -0.35]:
				var plank := MeshInstance3D.new()
				var pm := BoxMesh.new()
				pm.size = Vector3(1.16, 0.13, 0.04)
				plank.mesh = pm
				plank.material_override = plank_mat
				plank.position = Vector3(0.0, 0.98, 0.09)
				plank.rotation.z = rot_z
				root.add_child(plank)

	props_root.add_child(root)


func _spawn_wall_decal(wd: Dictionary) -> void:
	var decal_id := str(wd.get("decal_id", ""))
	if decal_id.is_empty() or decal_id.to_lower().find("door") >= 0:
		return
	var tex_path := WALL_DECALS_DIR + decal_id + ".png"
	if not ResourceLoader.exists(tex_path) and WALL_DECAL_PNG_MAP.has(decal_id):
		var base_png := str(WALL_DECAL_PNG_MAP[decal_id])
		var chafa_png := PNGS_CHAFA_DIR + base_png.get_basename() + "_chafa.png"
		tex_path = chafa_png if ResourceLoader.exists(chafa_png) else (PNGS_DIR + base_png)
	if tex_path.to_lower().find("door") >= 0 or DOOR_PNG_MAP.values().has(tex_path.get_file()):
		return
	if not ResourceLoader.exists(tex_path):
		return
	var tex := load(tex_path) as Texture2D
	if tex == null:
		return
	var m := MeshInstance3D.new()
	m.name = "WallDecal_" + decal_id
	var quad := QuadMesh.new()
	quad.size = Vector2(float(wd.get("w", 1.1)), float(wd.get("h", 1.1)))
	m.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.9
	m.material_override = mat
	m.position = Vector3(float(wd.get("x", 0.0)), float(wd.get("y", 1.6)), float(wd.get("z", -2.44)))
	m.rotation.y = float(wd.get("rot_y", 0.0))
	props_root.add_child(m)

func _force_pixelated_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s_idx in range(mi.mesh.get_surface_count()):
				var src_mat := mi.get_active_material(s_idx)
				if src_mat is BaseMaterial3D:
					var dup := src_mat.duplicate() as BaseMaterial3D
					dup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					mi.set_surface_override_material(s_idx, dup)
	for ch in node.get_children():
		_force_pixelated_materials(ch)

func _make_surface_mat(tex_path: String, tint: Color, uv_scale: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.88
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = uv_scale
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		mat.albedo_texture = load(tex_path) as Texture2D
	return mat


func _update_low_hp_render_effects() -> void:
	var hp_ratio := clampf(float(RunState.hp) / maxf(float(RunState.max_hp), 1.0), 0.0, 1.0)
	var low_hp := clampf((0.55 - hp_ratio) / 0.55, 0.0, 1.0) if hp_ratio < 0.55 else 0.0

	if world_env and world_env.environment:
		var total_fog := _room_fog_density + low_hp * 0.16
		world_env.environment.fog_enabled = (total_fog > 0.01)
		world_env.environment.fog_density = total_fog
		if low_hp > 0.25:
			world_env.environment.fog_light_color = world_env.environment.fog_light_color.lerp(Color(0.55, 0.06, 0.06), low_hp * 0.65)

	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as CanvasItem
	if r3d_cont and r3d_cont.material is ShaderMaterial:
		var sm := r3d_cont.material as ShaderMaterial
		sm.set_shader_parameter("blur_amount", clampf(_room_blur + low_hp * 0.65, 0.0, 1.0))
		sm.set_shader_parameter("red_tint", low_hp)
