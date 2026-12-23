extends Node3D

## Live 3D liminal room renderer in Godot:
## - Slow damped head-turning camera (no walking)
## - Recursive TEXTURE_FILTER_NEAREST on every .glb material
## - Procedural glossy water & oil puddles from causal rules
## - Drives low-memory pixelation shader intensity based on room memory_load

const PROPS_DIR := "res://assets/models/props/"
const ENEMIES_DIR := "res://assets/models/enemies/"
const ENEMY_TEX_DIR := "res://assets/textures/enemies/"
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
const RoomBillboard2D = preload("res://scripts/rooms/RoomBillboard2D.gd")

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
var _room_fog_density: float = 0.04
var _room_blur: float = 0.0
var _arch_root: Node3D = null
var _hanging_lamp: Node3D = null
var _sconce_lights: Array[OmniLight3D] = []
var _room_grade_tint: Color = Color(0.85, 0.84, 0.80)
var _enemy_root: Node3D = null
var _enemy_mesh_pivot: Node3D = null
var _enemy_base_y: float = 0.0
var _enemy_hover: bool = false
var _enemy_time: float = 0.0
var _enemy_hit_flash: float = 0.0
var _enemy_mat: StandardMaterial3D = null
var _enemy_base_emit: float = 2.0
var _enemy_billboard: RoomBillboard2D = null
var _enemy_attack_frames: Array[String] = []
var _enemy_hurt_frames: Array[String] = []
var _enemy_pixel_h: int = 128
var _enemy_attack_lunge: float = 0.0
# Enemy-turn attack animation for the tablet parry QTE (driven by TerminalUI via tweens)
var _atk_pivot: Node3D = null
var _atk_bb: RoomBillboard2D = null
var _atk_base_x: float = 0.0
var _atk_base_z: float = ENEMY_BASE_Z
var _atk_reach: float = 1.0 ## Meowbert stands closer to the camera, so he lunges less
var _atk_time: float = 0.0
var _atk_windup: float = 0.0 ## 0..1 pull-back + tremble before the strike
var _atk_lunge: float = 0.0 ## 0..1 strike toward the player
var _atk_recoil: float = 0.0 ## 0..1+ knocked back by a parry or a tablet smash
var _atk_tween: Tween = null
var _atk_cue: Label3D = null
var _npc_root: Node3D = null
var _chest_root: Node3D = null
var _npc_billboard: RoomBillboard2D = null
var _npc_id: String = ""
var _npc_talk_frames: Array[String] = []
var _npc_idle_path: String = ""
var _npc_talk_sfx_left: float = 0.0
var _npc_talk_sfx_cd: float = 0.0
var _npc_pixel_h: int = 128
var _npc_rim_light: OmniLight3D = null
var _npc_last_stage: int = -1
var _meow_obj: RoomBillboard2D = null
var _meow_paw_obj: RoomBillboard2D = null
var _world_2d_root: Node3D = null
var _shop_items_root: Node3D = null
var _shop_time: float = 0.0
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
var _pending_prop_spawns: Array[Dictionary] = []
var _prop_clear_zones: Array[Dictionary] = []
static var _prop_scene_cache: Dictionary = {}
static var _threaded_requests: Dictionary = {}
const PROP_SPAWN_BUDGET_MS: int = 8
const MAX_PROPS_PER_FRAME: int = 3
const MAX_YAW_DEG: float = 36.0
const BASE_PITCH_DEG: float = -8.0
const MAX_PITCH_OFFSET: float = 5.0
const HEAD_TURN_DAMPING: float = 2.2
const ENEMY_BASE_Z: float = 0.95
const MEOWBERT_Z := 1.35

func _ready() -> void:
	_connect_fov_setting()
	_ensure_slot_viz()
	_ensure_arch_root()
	_build_room_architecture({})

func _connect_fov_setting() -> void:
	var st := get_node_or_null("/root/Settings")
	if st == null:
		return
	st.settings_changed.connect(_apply_fov_setting)
	_apply_fov_setting()

func _apply_fov_setting() -> void:
	var st := get_node_or_null("/root/Settings")
	if cam != null and st != null:
		cam.fov = float(st.fov)

func _ensure_arch_root() -> void:
	if _arch_root == null:
		_arch_root = Node3D.new()
		_arch_root.name = "ArchRoot"
		add_child(_arch_root)

func _add_arch_box(parent: Node3D, pos: Vector3, sz: Vector3, mat: Material, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_room_architecture(spec: Dictionary) -> void:
	_ensure_arch_root()
	for ch in _arch_root.get_children():
		ch.queue_free()
	_hanging_lamp = null
	_sconce_lights.clear()

	var theme_id := str(spec.get("theme", spec.get("theme_id", "office"))).to_lower()
	var wall_col: Color = spec.get("wall_color", Color(0.55, 0.54, 0.50))
	var light_col: Color = spec.get("light_color", Color(1.0, 0.92, 0.78))
	var trim_col := wall_col.darkened(0.45)
	var beam_col := wall_col.darkened(0.55)
	var ceil_col := wall_col.darkened(0.32)

	var ceil_mat := _make_surface_mat(str(spec.get("wall_tex", "")), ceil_col, Vector3(4.0, 3.0, 1.0))
	ceil_mat.roughness = 0.94
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = trim_col
	trim_mat.roughness = 0.84
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = beam_col
	beam_mat.roughness = 0.88
	var metal_mat := StandardMaterial3D.new()
	metal_mat.albedo_color = Color(0.22, 0.23, 0.25)
	metal_mat.roughness = 0.45
	metal_mat.metallic = 0.65

	# 1. Enclosed Ceiling slab (eliminates open-top box look)
	_add_arch_box(_arch_root, Vector3(0.0, 4.54, 0.0), Vector3(11.2, 0.12, 7.2), ceil_mat, false)

	# 2. Baseboards & Crown Molding along back, left, right walls
	_add_arch_box(_arch_root, Vector3(0.0, 0.08, -2.46), Vector3(11.0, 0.16, 0.08), trim_mat, false)
	_add_arch_box(_arch_root, Vector3(-5.46, 0.08, 0.0), Vector3(0.08, 0.16, 7.0), trim_mat, false)
	_add_arch_box(_arch_root, Vector3(5.46, 0.08, 0.0), Vector3(0.08, 0.16, 7.0), trim_mat, false)

	_add_arch_box(_arch_root, Vector3(0.0, 4.42, -2.45), Vector3(11.0, 0.14, 0.10), trim_mat, false)
	_add_arch_box(_arch_root, Vector3(-5.45, 4.42, 0.0), Vector3(0.10, 0.14, 7.0), trim_mat, false)
	_add_arch_box(_arch_root, Vector3(5.45, 4.42, 0.0), Vector3(0.10, 0.14, 7.0), trim_mat, false)

	# 3. Corner Pillars & Theme-Driven Silhouette Architecture
	var pillar_w := 0.46 if (theme_id.find("bunker") >= 0 or theme_id.find("boss") >= 0) else 0.32
	for px in [-5.36, 5.36]:
		_add_arch_box(_arch_root, Vector3(px, 2.25, -2.36), Vector3(pillar_w, 4.5, pillar_w), beam_mat, true)
		_add_arch_box(_arch_root, Vector3(px, 2.25, 2.8), Vector3(pillar_w, 4.5, pillar_w), beam_mat, false)

	# Overhead ceiling crossbeams
	for bz in [-1.8, 0.2, 2.2]:
		_add_arch_box(_arch_root, Vector3(0.0, 4.34, bz), Vector3(11.0, 0.24, 0.28), beam_mat, false)

	if theme_id.find("bunker") >= 0 or theme_id.find("boss") >= 0:
		# Thick side buttresses + industrial ceiling conduit pipes
		for rz in [-1.2, 1.0]:
			_add_arch_box(_arch_root, Vector3(-5.32, 2.25, rz), Vector3(0.36, 4.5, 0.42), beam_mat, true)
			_add_arch_box(_arch_root, Vector3(5.32, 2.25, rz), Vector3(0.36, 4.5, 0.42), beam_mat, true)
		_add_arch_box(_arch_root, Vector3(-2.6, 4.18, 0.0), Vector3(0.10, 0.10, 7.0), metal_mat, false)
		_add_arch_box(_arch_root, Vector3(2.6, 4.18, 0.0), Vector3(0.10, 0.10, 7.0), metal_mat, false)
	elif theme_id.find("corridor") >= 0:
		# Rhythmic archway ribs framing the depth perspective
		for rz in [-1.4, 0.4, 2.0]:
			_add_arch_box(_arch_root, Vector3(-5.34, 2.25, rz), Vector3(0.30, 4.5, 0.26), trim_mat, true)
			_add_arch_box(_arch_root, Vector3(5.34, 2.25, rz), Vector3(0.30, 4.5, 0.26), trim_mat, true)
			_add_arch_box(_arch_root, Vector3(0.0, 4.24, rz), Vector3(10.8, 0.34, 0.26), trim_mat, false)
	else:
		# Office / Shop wainscoting chair rail & subtle vertical wall pilasters
		_add_arch_box(_arch_root, Vector3(0.0, 1.05, -2.47), Vector3(11.0, 0.07, 0.05), trim_mat, false)
		_add_arch_box(_arch_root, Vector3(-5.47, 1.05, 0.0), Vector3(0.05, 0.07, 7.0), trim_mat, false)
		_add_arch_box(_arch_root, Vector3(5.47, 1.05, 0.0), Vector3(0.05, 0.07, 7.0), trim_mat, false)
		for wx in [-2.75, 2.75]:
			_add_arch_box(_arch_root, Vector3(wx, 2.25, -2.44), Vector3(0.22, 4.5, 0.12), trim_mat, false)

	# 4. Motivated Hanging Overhead Lamp Fixture (visual source for KeyLight)
	_hanging_lamp = Node3D.new()
	_hanging_lamp.name = "HangingLampFixture"
	var lpos := _base_key_light_pos if _light_captured else (key_light.position if key_light else Vector3(0.0, 3.6, 1.2))
	_hanging_lamp.position = Vector3(lpos.x, 4.48, lpos.z)
	_arch_root.add_child(_hanging_lamp)

	var cord_len := maxf(0.3, 4.48 - lpos.y)
	_add_arch_box(_hanging_lamp, Vector3(0.0, -cord_len * 0.5, 0.0), Vector3(0.03, cord_len, 0.03), metal_mat, false)
	var shade_mi := MeshInstance3D.new()
	var shade_cyl := CylinderMesh.new()
	shade_cyl.top_radius = 0.12
	shade_cyl.bottom_radius = 0.36
	shade_cyl.height = 0.22
	shade_cyl.radial_segments = 12
	shade_mi.mesh = shade_cyl
	shade_mi.material_override = metal_mat
	shade_mi.position = Vector3(0.0, -cord_len, 0.0)
	shade_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hanging_lamp.add_child(shade_mi)

	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = light_col
	bulb_mat.emission_enabled = true
	bulb_mat.emission = light_col
	bulb_mat.emission_energy_multiplier = 2.4
	var bulb_mi := MeshInstance3D.new()
	var bulb_sph := SphereMesh.new()
	bulb_sph.radius = 0.09
	bulb_sph.height = 0.18
	bulb_mi.mesh = bulb_sph
	bulb_mi.material_override = bulb_mat
	bulb_mi.position = Vector3(0.0, -cord_len - 0.09, 0.0)
	bulb_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hanging_lamp.add_child(bulb_mi)

	# 5. Two Localized Wall Sconce Fixtures (left & right walls) for motivated depth lighting
	var sconce_col := light_col.lerp(Color(1.0, 0.78, 0.48), 0.35)
	var sconce_bulb_mat := StandardMaterial3D.new()
	sconce_bulb_mat.albedo_color = sconce_col
	sconce_bulb_mat.emission_enabled = true
	sconce_bulb_mat.emission = sconce_col
	sconce_bulb_mat.emission_energy_multiplier = 1.9
	for side_x in [-5.38, 5.38]:
		var inward := 0.16 if side_x < 0.0 else -0.16
		_add_arch_box(_arch_root, Vector3(side_x, 2.35, -0.75), Vector3(0.10, 0.30, 0.16), metal_mat, false)
		_add_arch_box(_arch_root, Vector3(side_x + inward * 0.6, 2.40, -0.75), Vector3(0.10, 0.14, 0.10), sconce_bulb_mat, false)
		var sl := OmniLight3D.new()
		sl.position = Vector3(side_x + inward * 2.2, 2.35, -0.75)
		sl.light_color = sconce_col
		sl.light_energy = 1.15
		sl.omni_range = 5.2
		sl.omni_attenuation = 1.4
		sl.shadow_enabled = false
		_arch_root.add_child(sl)
		_sconce_lights.append(sl)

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

	# Spawn doors, decals immediately; queue 3D .glb props across frames so low-end PCs never freeze
	clear_2d_objects()
	_pending_prop_spawns.clear()
	_prop_clear_zones.clear()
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
			if p is Dictionary:
				var pid := str(p.get("prop_id", ""))
				var mp := _resolve_prop_model_path(pid)
				if mp.is_empty():
					continue
				p["_resolved_path"] = mp
				_request_prop_threaded(mp)
				_pending_prop_spawns.append(p)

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
	_room_grade_tint = spec.get("wall_color", Color(0.85, 0.84, 0.80)).lerp(light_col, 0.35)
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
		_room_fog_density = maxf(float(spec.get("fog_density", 0.0)), 0.038)
		world_env.environment.fog_light_color = amb_col.lerp(light_col, 0.25)
	_room_blur = float(spec.get("random_blur", 0.0))
	_build_room_architecture(spec)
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

func play_wakeup_from_floor(duration: float = 2.2) -> void:
	if cam == null:
		return
	camera_locked = true
	cam.position = Vector3(0.0, 0.25, 4.1)
	cam.rotation_degrees = Vector3(22.0, 0.0, 12.0)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "position:y", 1.52, maxf(duration, 0.4))
	tw.tween_property(cam, "rotation_degrees:x", BASE_PITCH_DEG, maxf(duration, 0.4))
	tw.tween_property(cam, "rotation_degrees:z", 0.0, maxf(duration, 0.4))
	tw.chain().tween_callback(func() -> void:
		_current_yaw = 0.0
		_current_pitch = BASE_PITCH_DEG
		camera_locked = false
	)

var _cached_tablet3d: Node = null

func _is_mouse_over_tablet() -> bool:
	if _cached_tablet3d == null or not is_instance_valid(_cached_tablet3d):
		if is_inside_tree():
			_cached_tablet3d = get_tree().root.find_child("Tablet3D", true, false)
	if _cached_tablet3d != null and _cached_tablet3d.has_method("is_mouse_over_tablet"):
		return bool(_cached_tablet3d.is_mouse_over_tablet())
	return false

static func _resolve_prop_model_path(prop_id: String) -> String:
	if prop_id.is_empty():
		return ""
	var glb := PROPS_DIR + prop_id + ".glb"
	if ResourceLoader.exists(glb):
		return glb
	var gltf := PROPS_DIR + prop_id + ".gltf"
	if ResourceLoader.exists(gltf):
		return gltf
	return ""

static func _request_prop_threaded(model_path: String) -> void:
	if model_path.is_empty() or _prop_scene_cache.has(model_path) or _threaded_requests.has(model_path):
		return
	var err := ResourceLoader.load_threaded_request(model_path, "PackedScene")
	if err == OK:
		_threaded_requests[model_path] = true

func preload_common_props_async(max_count: int = 12) -> void:
	var items := ItemPool.load_items()
	var queued := 0
	for it in items:
		if queued >= max_count:
			break
		var pid := str(it.get("model", ""))
		var mp := _resolve_prop_model_path(pid)
		if mp.is_empty() or _prop_scene_cache.has(mp) or _threaded_requests.has(mp):
			continue
		_request_prop_threaded(mp)
		queued += 1

func _try_get_cached_prop_scene(model_path: String) -> PackedScene:
	if _prop_scene_cache.has(model_path):
		return _prop_scene_cache[model_path] as PackedScene
	if _threaded_requests.has(model_path):
		var st := ResourceLoader.load_threaded_get_status(model_path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return null
		_threaded_requests.erase(model_path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var res := ResourceLoader.load_threaded_get(model_path) as PackedScene
			if res != null:
				_prop_scene_cache[model_path] = res
				return res
	var packed := load(model_path) as PackedScene
	if packed != null:
		_prop_scene_cache[model_path] = packed
	return packed

func _pump_pending_prop_spawns() -> void:
	if _pending_prop_spawns.is_empty() or props_root == null:
		return
	var start_ms := Time.get_ticks_msec()
	var spawned := 0
	var idx := 0
	while idx < _pending_prop_spawns.size() and spawned < MAX_PROPS_PER_FRAME:
		var p: Dictionary = _pending_prop_spawns[idx]
		var px := float(p.get("x", 0.0))
		var pz := float(p.get("z", 0.0))
		var blocked := false
		for z in _prop_clear_zones:
			var center: Vector2 = z["xz"]
			if Vector2(px, pz).distance_to(center) < float(z["r"]):
				blocked = true
				break
		if blocked:
			_pending_prop_spawns.remove_at(idx)
			continue
		var prop_id := str(p.get("prop_id", ""))
		var model_path := str(p.get("_resolved_path", ""))
		if model_path.is_empty():
			model_path = _resolve_prop_model_path(prop_id)
		if model_path.is_empty():
			_pending_prop_spawns.remove_at(idx)
			continue
		var packed := _try_get_cached_prop_scene(model_path)
		if packed == null:
			if _threaded_requests.has(model_path):
				idx += 1
				continue
			_pending_prop_spawns.remove_at(idx)
			continue
		_pending_prop_spawns.remove_at(idx)
		var inst := packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = str(p.get("slot_id", prop_id)).replace("/", "_")
		inst.position = Vector3(px, float(p.get("y", 0.0)), pz)
		inst.rotation.y = float(p.get("rot_y", 0.0))
		var s := float(p.get("scale", 1.0))
		inst.scale = Vector3(s, s, s)
		_force_pixelated_materials(inst)
		props_root.add_child(inst)
		var mount := str(p.get("mount", "floor"))
		if mount in ["floor", "corner", "surface"]:
			_ground_instance_to_y(inst, float(p.get("y", 0.0)))
		spawned += 1
		if Time.get_ticks_msec() - start_ms >= PROP_SPAWN_BUDGET_MS:
			break

func _process(delta: float) -> void:
	if not visible or cam == null:
		return
	var svp := get_viewport() as SubViewport
	if svp != null and svp.render_target_update_mode == SubViewport.UPDATE_DISABLED:
		return
	_pump_pending_prop_spawns()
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
		if _hanging_lamp != null:
			_hanging_lamp.rotation_degrees.z = sway * 10.0

	if _enemy_mesh_pivot != null and is_instance_valid(_enemy_mesh_pivot):
		_enemy_time += delta
		var bob := sin(_enemy_time * (2.6 if _enemy_hover else 2.0)) * (0.10 if _enemy_hover else 0.025)
		_enemy_mesh_pivot.position.y = _enemy_base_y + bob
		if _enemy_billboard == null:
			_enemy_mesh_pivot.rotation_degrees.y = sin(_enemy_time * 0.9) * 10.0
		else:
			_enemy_mesh_pivot.rotation_degrees.y = 0.0
		if _enemy_attack_lunge > 0.0:
			_enemy_attack_lunge = maxf(0.0, _enemy_attack_lunge - delta * 3.8)
			_enemy_mesh_pivot.position.z = ENEMY_BASE_Z + _enemy_attack_lunge * 0.65
			var s_lunge := 1.0 + _enemy_attack_lunge * 0.14
			_enemy_mesh_pivot.scale = Vector3(s_lunge, s_lunge, s_lunge)
		elif _enemy_hit_flash > 0.0:
			_enemy_hit_flash = maxf(0.0, _enemy_hit_flash - delta * 4.5)
			_enemy_mesh_pivot.position.z = ENEMY_BASE_Z - _enemy_hit_flash * 0.25
			_enemy_mesh_pivot.scale = Vector3.ONE
			if _enemy_mat != null:
				_enemy_mat.emission_energy_multiplier = _enemy_base_emit + _enemy_hit_flash * 5.0
		else:
			_enemy_mesh_pivot.position.z = ENEMY_BASE_Z
			_enemy_mesh_pivot.scale = Vector3.ONE
			if _enemy_mat != null:
				_enemy_mat.emission_energy_multiplier = _enemy_base_emit + sin(_enemy_time * 3.5) * 0.35

	if _atk_pivot != null:
		if not is_instance_valid(_atk_pivot) or bool(_atk_pivot.get_meta("dead", false)):
			_atk_pivot = null
		else:
			_atk_time += delta
			var tremble := sin(_atk_time * 57.0) * 0.05 * _atk_windup * _atk_windup
			_atk_pivot.position.x = _atk_base_x + tremble
			_atk_pivot.position.z = _atk_base_z + (_atk_lunge * 0.95 - _atk_windup * 0.32 - _atk_recoil * 0.55) * _atk_reach
			var s_atk := 1.0 + _atk_windup * 0.07 + _atk_lunge * 0.18 - _atk_recoil * 0.05
			_atk_pivot.scale = Vector3(s_atk, s_atk, s_atk)

	if _npc_talk_sfx_left > 0.0:
		_npc_talk_sfx_left = maxf(0.0, _npc_talk_sfx_left - delta)
		_npc_talk_sfx_cd -= delta
		if _npc_talk_sfx_left > 0.0 and _npc_talk_sfx_cd <= 0.0:
			_play_npc_voice_blip()
			_npc_talk_sfx_cd = 0.15

	if _shop_items_root != null and _shop_items_root.get_child_count() > 0:
		_shop_time += delta
		for ch in _shop_items_root.get_children():
			if ch is Node3D:
				var by := float(ch.get_meta("base_y", 0.92))
				var ph := float(ch.get_meta("phase", 0.0))
				(ch as Node3D).position.y = by + sin(_shop_time * 2.4 + ph) * 0.055

	if _shop_items_root != null and _shop_items_root.get_child_count() > 0:
		_shop_time += delta
		for ch in _shop_items_root.get_children():
			if ch is Node3D:
				var by := float(ch.get_meta("base_y", 0.92))
				var ph := float(ch.get_meta("phase", 0.0))
				(ch as Node3D).position.y = by + sin(_shop_time * 2.4 + ph) * 0.055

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
	_room_grade_tint = spec.get("wall_color", Color(0.85, 0.84, 0.80)).lerp(light_col, 0.35)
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
		_room_fog_density = maxf(float(spec.get("fog_density", 0.0)), 0.038)
		world_env.environment.fog_light_color = amb_col.lerp(light_col, 0.25)

	_room_blur = float(spec.get("random_blur", 0.0))
	_build_room_architecture(spec)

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

	clear_2d_objects()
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


static func get_door_png_path(style: String) -> String:
	var fname := str(DOOR_PNG_MAP.get(style, DOOR_PNG_MAP["office_wood"]))
	return PNGS_DIR + fname

func _spawn_door(door: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Door_" + str(door.get("wall", "back"))
	root.position = Vector3(float(door.get("x", 0.0)), 0.0, float(door.get("z", -2.42)))
	root.rotation.y = float(door.get("rot_y", 0.0))

	var style := str(door.get("style", "office_wood"))
	var is_locked := bool(door.get("locked", false))
	var door_col: Color = door.get("color", Color(0.36, 0.25, 0.16))
	var frame_col: Color = door.get("frame_color", Color(0.16, 0.13, 0.11))
	var is_metal := (style == "steel_bulkhead" or style == "locked_vault" or style == "shop_shutter")
	if style == "steel_bulkhead":
		door_col = Color(0.28, 0.31, 0.33)
		frame_col = Color(0.14, 0.16, 0.18)
	elif style == "locked_vault":
		door_col = Color(0.24, 0.22, 0.25)
		frame_col = Color(0.12, 0.11, 0.14)
	elif style == "glitch_door":
		door_col = Color(0.20, 0.16, 0.28)
		frame_col = Color(0.10, 0.08, 0.16)

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = frame_col
	frame_mat.roughness = 0.78
	frame_mat.metallic = 0.35 if is_metal else 0.05

	var recess_mat := StandardMaterial3D.new()
	recess_mat.albedo_color = Color(0.03, 0.03, 0.035)
	recess_mat.roughness = 0.98

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = door_col
	leaf_mat.roughness = 0.48 if is_metal else 0.80
	leaf_mat.metallic = 0.55 if is_metal else 0.05

	var panel_mat := StandardMaterial3D.new()
	panel_mat.albedo_color = door_col.darkened(0.22)
	panel_mat.roughness = 0.55 if is_metal else 0.86
	panel_mat.metallic = 0.45 if is_metal else 0.05

	# Recessed 3D architectural doorframe (jambs, header lintel, threshold, dark shadow cavity)
	_add_arch_box(root, Vector3(-0.62, 1.15, 0.06), Vector3(0.12, 2.30, 0.20), frame_mat, true)
	_add_arch_box(root, Vector3(0.62, 1.15, 0.06), Vector3(0.12, 2.30, 0.20), frame_mat, true)
	_add_arch_box(root, Vector3(0.0, 2.26, 0.07), Vector3(1.38, 0.14, 0.22), frame_mat, true)
	_add_arch_box(root, Vector3(0.0, 0.015, 0.07), Vector3(1.34, 0.03, 0.22), frame_mat, false)
	_add_arch_box(root, Vector3(0.0, 1.10, -0.02), Vector3(1.12, 2.18, 0.04), recess_mat, false)

	# Hinged 3D door leaf + paneled relief + matching door PNG face (swings open on enter)
	var hinge := Node3D.new()
	hinge.name = "DoorHinge"
	hinge.position = Vector3(-0.53, 0.0, 0.03)
	root.add_child(hinge)

	_add_arch_box(hinge, Vector3(0.53, 1.09, 0.0), Vector3(1.06, 2.12, 0.08), leaf_mat, true)
	_add_arch_box(hinge, Vector3(0.53, 1.56, 0.045), Vector3(0.72, 0.72, 0.025), panel_mat, false)
	_add_arch_box(hinge, Vector3(0.53, 0.62, 0.045), Vector3(0.72, 0.68, 0.025), panel_mat, false)
	var door_tex_path := get_door_png_path(style)
	if _path_exists(door_tex_path):
		var dtex := _load_enemy_tex_safe(door_tex_path)
		if dtex != null:
			var dquad := MeshInstance3D.new()
			dquad.name = "DoorPngFace"
			var qm := QuadMesh.new()
			qm.size = Vector2(1.06, 2.12)
			dquad.mesh = qm
			var dmat := StandardMaterial3D.new()
			dmat.albedo_texture = dtex
			dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			dmat.alpha_scissor_threshold = 0.45
			dmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			dmat.roughness = 0.78
			dquad.material_override = dmat
			dquad.position = Vector3(0.53, 1.09, 0.058)
			dquad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hinge.add_child(dquad)

	# Hardware: handle / shutter bar
	var detail_mat := StandardMaterial3D.new()
	detail_mat.albedo_color = Color(0.78, 0.68, 0.30) if not is_locked else Color(0.78, 0.20, 0.20)
	detail_mat.metallic = 0.82
	detail_mat.roughness = 0.30
	if style == "shop_shutter":
		_add_arch_box(hinge, Vector3(0.53, 0.28, 0.07), Vector3(0.96, 0.06, 0.05), detail_mat, false)
	else:
		_add_arch_box(hinge, Vector3(0.91, 1.02, 0.07), Vector3(0.14, 0.05, 0.06), detail_mat, false)

	# Status indicator light mounted above doorframe lintel
	var bulb_col := Color(0.95, 0.22, 0.20) if is_locked else Color(0.28, 0.92, 0.56)
	var ind_mat := StandardMaterial3D.new()
	ind_mat.albedo_color = bulb_col
	ind_mat.emission_enabled = true
	ind_mat.emission = bulb_col
	ind_mat.emission_energy_multiplier = 2.0
	_add_arch_box(root, Vector3(0.0, 2.40, 0.10), Vector3(0.18, 0.06, 0.06), ind_mat, false)

	# Locked overlay: physical 3D crossed barricade planks (no flat PNG sticker)
	if is_locked:
		var plank_mat := StandardMaterial3D.new()
		plank_mat.albedo_color = Color(0.28, 0.20, 0.13)
		plank_mat.roughness = 0.92
		for rot_z in [0.35, -0.35]:
			var plank := _add_arch_box(root, Vector3(0.0, 1.02, 0.14), Vector3(1.26, 0.13, 0.045), plank_mat, true)
			plank.rotation.z = rot_z

	props_root.add_child(root)


func play_door_open_anim(wall: String, duration: float = 0.45) -> void:
	var w := wall.strip_edges().to_lower()
	if w == "back" or w == "front" or w == "next":
		w = "forward"
	var target_yaw := 0.0
	if w == "left":
		target_yaw = 54.0
	elif w == "right":
		target_yaw = -54.0
	var door_node: Node3D = null
	if props_root != null:
		door_node = props_root.get_node_or_null("Door_" + w) as Node3D
		if door_node == null and w == "forward":
			door_node = props_root.get_node_or_null("Door_back") as Node3D
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if cam != null:
		tw.tween_property(cam, "rotation_degrees:y", target_yaw, duration * 0.75)
	if door_node != null:
		var hinge := door_node.get_node_or_null("DoorHinge") as Node3D
		if hinge != null:
			tw.tween_property(hinge, "rotation_degrees:y", -78.0, duration)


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
					# Harmonize mixed KayKit & PolyHaven assets into one cohesive retro-liminal grade
					dup.roughness = clampf(dup.roughness, 0.58, 0.94)
					dup.albedo_color = dup.albedo_color.lerp(_room_grade_tint, 0.22)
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
	var rs: Node = get_tree().root.get_node_or_null("RunState") if is_inside_tree() else null
	var hp_val: float = float(rs.get("hp")) if rs != null else 100.0
	var max_hp_val: float = float(rs.get("max_hp")) if rs != null else 100.0
	var hp_ratio := clampf(hp_val / maxf(max_hp_val, 1.0), 0.0, 1.0)
	var low_hp := clampf((0.65 - hp_ratio) / 0.65, 0.0, 1.0) if hp_ratio < 0.65 else 0.0

	if world_env and world_env.environment:
		var total_fog := _room_fog_density + low_hp * 0.20
		world_env.environment.fog_enabled = (total_fog > 0.01)
		world_env.environment.fog_density = total_fog
		if low_hp > 0.15:
			world_env.environment.fog_light_color = world_env.environment.fog_light_color.lerp(Color(0.72, 0.03, 0.03), low_hp * 0.88)

	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as CanvasItem
	if r3d_cont and r3d_cont.material is ShaderMaterial:
		var sm := r3d_cont.material as ShaderMaterial
		sm.set_shader_parameter("blur_amount", clampf(_room_blur + low_hp * 0.65, 0.0, 1.0))
		sm.set_shader_parameter("red_tint", low_hp)

static func get_emma_stage_for_attitude(attitude: int) -> int:
	if attitude >= 1:
		return 0
	elif attitude == 0:
		return 1
	elif attitude == -1:
		return 2
	return 3

static func get_npc_voice_sfx(npc_id: String) -> String:
	match npc_id.to_lower():
		"gio":
			return "voice_duo_1"
		"arp":
			return "voice_duo_2"
		"meowbert", "nyanbert":
			return "voice_nyanbert"
		_:
			return ""

func _play_npc_voice_blip() -> void:
	var sfx_id := get_npc_voice_sfx(_npc_id)
	if sfx_id.is_empty() or not is_inside_tree():
		return
	var am: Node = get_tree().root.get_node_or_null("AudioManager")
	if am != null and am.has_method("play_sfx"):
		am.play_sfx(sfx_id, 0.08)

func _path_exists(res_path: String) -> bool:
	if res_path.is_empty():
		return false
	if ResourceLoader.exists(res_path):
		return true
	return FileAccess.file_exists(ProjectSettings.globalize_path(res_path))

func _existing_paths(candidates: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for p in candidates:
		if _path_exists(p):
			out.append(p)
	return out

func _enemy_jitter_amount(enemy_id: String) -> float:
	match enemy_id:
		"fluffy_rabbit": return 0.15
		"static_hound": return 0.28
		"syntax_leech": return 0.40
		"flag_jammer": return 0.52
		"rust_warden": return 0.68
		"null_auditor": return 0.85
		"motherly_figure": return 0.90
		"door_boss": return 0.72
		"win95_bsod": return 0.65
		"pencil_boss": return 0.58
		"rhythm_phantom": return 0.50
		_: return 0.25

func _ensure_enemy_root() -> void:
	if _enemy_root == null:
		_enemy_root = Node3D.new()
		_enemy_root.name = "EnemyRoot"
		add_child(_enemy_root)

func clear_enemy() -> void:
	end_enemy_attack(true)
	if _enemy_root != null:
		for ch in _enemy_root.get_children():
			ch.queue_free()
	_enemy_mesh_pivot = null
	_enemy_mat = null
	_enemy_billboard = null
	_enemy_attack_frames.clear()
	_enemy_hurt_frames.clear()
	_enemy_hit_flash = 0.0
	_enemy_attack_lunge = 0.0

func show_enemy_dead(fallback_enemy_id: String = "", slot_idx: int = -1) -> void:
	if slot_idx < 0:
		_enemy_hover = false
		_enemy_base_y = 0.0
		_enemy_hit_flash = 0.0
		_enemy_attack_lunge = 0.0
		_enemy_attack_frames.clear()
		_enemy_hurt_frames.clear()
	if _enemy_root == null:
		return
	var slot_prefix := "EnemyPivot_%d_" % slot_idx if slot_idx >= 0 else ""
	var need_retarget := (slot_idx < 0)
	for ch in _enemy_root.get_children():
		if not (ch is Node3D):
			continue
		var pivot := ch as Node3D
		if not slot_prefix.is_empty() and not pivot.name.begins_with(slot_prefix):
			continue
		pivot.set_meta("dead", true)
		pivot.position.y = 0.0
		pivot.position.z = ENEMY_BASE_Z
		pivot.scale = Vector3.ONE
		if pivot == _enemy_mesh_pivot:
			need_retarget = true
		for sub in pivot.get_children():
			if sub is RoomBillboard2D:
				var bb := sub as RoomBillboard2D
				var eid := fallback_enemy_id
				if bb.name.begins_with("EnemyBillboard_"):
					eid = bb.name.substr("EnemyBillboard_".length())
				var folder := "emma" if eid == "motherly_figure" else eid
				var dead_path := PNGS_DIR + folder + "/dead.png"
				if ResourceLoader.exists(dead_path) or FileAccess.file_exists(ProjectSettings.globalize_path(dead_path)):
					if bb.has_method("clear_oneshot"):
						bb.clear_oneshot()
					bb.set_jitter(0.0)
					bb.set_idle_frames([dead_path], 1.0, _enemy_pixel_h)
					bb._world_height = minf(bb._world_height, 1.05)
					bb.set_texture_from_path(dead_path, _enemy_pixel_h)
			elif sub is OmniLight3D:
				(sub as OmniLight3D).light_energy = 0.35
	if need_retarget:
		_enemy_mesh_pivot = null
		_enemy_billboard = null
		if slot_idx >= 0:
			for ch in _enemy_root.get_children():
				if ch is Node3D and not bool(ch.get_meta("dead", false)):
					_enemy_mesh_pivot = ch as Node3D
					for sub in ch.get_children():
						if sub is RoomBillboard2D:
							_enemy_billboard = sub as RoomBillboard2D
							break
					break

func play_enemy_hit_flash() -> void:
	_enemy_hit_flash = 1.0
	if _enemy_billboard != null and is_instance_valid(_enemy_billboard):
		if not _enemy_hurt_frames.is_empty():
			_enemy_billboard.play_oneshot(_enemy_hurt_frames, 8.0, _enemy_pixel_h, 0.14)
		_enemy_billboard.trigger_flash(Color(2.4, 0.4, 0.4), 0.25)

func play_enemy_attack() -> void:
	_enemy_attack_lunge = 1.0
	if _enemy_billboard != null and is_instance_valid(_enemy_billboard):
		if not _enemy_attack_frames.is_empty():
			_enemy_billboard.play_oneshot(_enemy_attack_frames, 9.0, _enemy_pixel_h, 0.14)
		_enemy_billboard.trigger_flash(Color(1.8, 0.75, 0.65), 0.18)

# --- Enemy turn: attack animation for the tablet parry QTE ---------------------
# TerminalUI drives the timing: begin_enemy_attack (wind-up) -> show_parry_cue ("!")
# -> play_enemy_strike (lunge) -> play_enemy_hit_landed | play_enemy_parried
# -> end_enemy_attack. Every attack parried: play_all_enemies_countered.

const MEOWBERT_SLOT := -2 ## begin_enemy_attack() slot of the tutorial sparring partner

func _find_enemy_pivot(slot_idx: int) -> Node3D:
	if slot_idx == MEOWBERT_SLOT:
		return _meow_obj if _meow_obj != null and _meow_obj.visible else null
	if _enemy_root == null:
		return null
	if slot_idx >= 0:
		var prefix := "EnemyPivot_%d_" % slot_idx
		for ch in _enemy_root.get_children():
			if ch is Node3D and String(ch.name).begins_with(prefix) and not bool(ch.get_meta("dead", false)):
				return ch as Node3D
	if _enemy_mesh_pivot != null and is_instance_valid(_enemy_mesh_pivot):
		return _enemy_mesh_pivot
	return null

func _pivot_billboard(pivot: Node3D) -> RoomBillboard2D:
	if pivot is RoomBillboard2D:
		return pivot as RoomBillboard2D
	for sub in pivot.get_children():
		if sub is RoomBillboard2D:
			return sub as RoomBillboard2D
	return null

func _pivot_sprite_frames(pivot: Node3D, file_names: Array[String]) -> Array[String]:
	var bb := _pivot_billboard(pivot)
	if bb == null or not String(bb.name).begins_with("EnemyBillboard_"):
		return []
	var eid := String(bb.name).substr("EnemyBillboard_".length())
	var folder := "emma" if eid == "motherly_figure" else eid
	var cands: Array[String] = []
	for f in file_names:
		cands.append(PNGS_DIR + folder + "/" + f)
	return _existing_paths(cands)

func _restart_atk_tween() -> Tween:
	if _atk_tween != null and _atk_tween.is_valid():
		_atk_tween.kill()
	_atk_tween = create_tween().set_parallel(true)
	return _atk_tween

## Starts the wind-up of one enemy attack (slot = index in the fight, -1 = main enemy,
## MEOWBERT_SLOT = the tutorial cat).
## Returns false when there is no living enemy to animate.
func begin_enemy_attack(slot_idx: int, windup_sec: float) -> bool:
	end_enemy_attack(true)
	var pivot := _find_enemy_pivot(slot_idx)
	if pivot == null:
		return false
	_atk_pivot = pivot
	_atk_bb = _pivot_billboard(pivot)
	_atk_base_x = pivot.position.x
	_atk_base_z = MEOWBERT_Z if pivot == _meow_obj else ENEMY_BASE_Z
	_atk_reach = 0.55 if pivot == _meow_obj else 1.0
	_atk_time = 0.0
	_atk_windup = 0.0
	_atk_lunge = 0.0
	_atk_recoil = 0.0
	var tw := _restart_atk_tween()
	tw.tween_property(self, "_atk_windup", 1.0, maxf(windup_sec, 0.05)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _atk_bb != null:
		_atk_bb.trigger_flash(Color(1.5, 1.3, 1.0), 0.2)
	return true

## Big "!" above the attacking enemy: the strike is about to land.
func show_parry_cue(text: String = "!", col: Color = Color(1.0, 0.86, 0.2)) -> void:
	if _atk_pivot == null or not is_instance_valid(_atk_pivot):
		return
	if _atk_cue == null or not is_instance_valid(_atk_cue):
		_atk_cue = Label3D.new()
		_atk_cue.name = "ParryCue"
		_atk_cue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_atk_cue.no_depth_test = true
		_atk_cue.render_priority = 10
		_atk_cue.font_size = 72
		_atk_cue.pixel_size = 0.0042
		_atk_cue.outline_size = 16
		_atk_cue.outline_modulate = Color(0.05, 0.02, 0.02, 1.0)
		add_child(_atk_cue)
	_atk_cue.text = text
	_atk_cue.modulate = col
	var h := _atk_bb._world_height if _atk_bb != null else 1.6
	# Level with the enemy's head and a bit in front, so it stays in frame when the enemy is close.
	_atk_cue.global_position = _atk_pivot.global_position + Vector3(0.0, h * 0.72, 0.55)
	_atk_cue.visible = true
	_atk_cue.scale = Vector3.ONE * 1.7
	create_tween().tween_property(_atk_cue, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hide_parry_cue() -> void:
	if _atk_cue != null and is_instance_valid(_atk_cue):
		_atk_cue.visible = false

func play_enemy_strike(strike_sec: float) -> void:
	if _atk_pivot == null or not is_instance_valid(_atk_pivot):
		return
	var tw := _restart_atk_tween()
	var d := maxf(strike_sec, 0.04)
	tw.tween_property(self, "_atk_windup", 0.0, d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_atk_lunge", 1.0, d).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if _atk_pivot == _meow_obj:
		set_meowbert_state("open")
	if _atk_bb != null:
		var frames := _pivot_sprite_frames(_atk_pivot, ["attack_0.png", "attack_1.png"])
		if not frames.is_empty():
			_atk_bb.play_oneshot(frames, 9.0, _enemy_pixel_h, 0.14)
		_atk_bb.trigger_flash(Color(1.8, 0.75, 0.65), 0.18)

## The strike connected (no parry): short follow-through, then back off.
func play_enemy_hit_landed() -> void:
	if _atk_pivot == null or not is_instance_valid(_atk_pivot):
		return
	var tw := _restart_atk_tween()
	tw.tween_property(self, "_atk_windup", 0.0, 0.1)
	tw.tween_property(self, "_atk_lunge", 0.0, 0.38).set_delay(0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## The tablet deflected the strike: the enemy is knocked back and stays staggered.
func play_enemy_parried() -> void:
	if _atk_pivot == null or not is_instance_valid(_atk_pivot):
		return
	hide_parry_cue()
	var tw := _restart_atk_tween()
	tw.tween_property(self, "_atk_windup", 0.0, 0.08)
	tw.tween_property(self, "_atk_lunge", 0.0, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_atk_recoil", 1.0, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(self, "_atk_recoil", 0.45, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _atk_bb != null:
		_atk_bb.trigger_flash(Color(1.6, 1.9, 2.6), 0.24)

## The two-handed tablet smash connected.
func play_enemy_countered() -> void:
	if _atk_pivot == null or not is_instance_valid(_atk_pivot):
		return
	hide_parry_cue()
	var tw := _restart_atk_tween()
	tw.tween_property(self, "_atk_recoil", 1.5, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(self, "_atk_recoil", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if _atk_bb != null:
		var frames := _pivot_sprite_frames(_atk_pivot, ["hurt.png"])
		if not frames.is_empty():
			_atk_bb.play_oneshot(frames, 8.0, _enemy_pixel_h, 0.22)
		_atk_bb.trigger_flash(Color(2.4, 0.4, 0.4), 0.3)

## The smash after a flawless parry round: every living enemy is knocked back at once.
func play_all_enemies_countered() -> void:
	if _enemy_root == null:
		return
	for ch in _enemy_root.get_children():
		var pivot := ch as Node3D
		if pivot == null or bool(pivot.get_meta("dead", false)):
			continue
		if pivot == _atk_pivot:
			play_enemy_countered() # its position is driven by the _atk_* values
		elif pivot == _enemy_mesh_pivot:
			play_enemy_hit_flash() # its position is driven by _enemy_hit_flash
		else:
			var tw := create_tween()
			tw.tween_property(pivot, "position:z", ENEMY_BASE_Z - 0.7, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(pivot, "position:z", ENEMY_BASE_Z, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			var bb := _pivot_billboard(pivot)
			if bb != null:
				var frames := _pivot_sprite_frames(pivot, ["hurt.png"])
				if not frames.is_empty():
					bb.play_oneshot(frames, 8.0, _enemy_pixel_h, 0.22)
				bb.trigger_flash(Color(2.4, 0.4, 0.4), 0.3)

## Ends the attack animation; with instant=false the enemy eases back into place.
func end_enemy_attack(instant: bool = false) -> void:
	hide_parry_cue()
	if _atk_tween != null and _atk_tween.is_valid():
		_atk_tween.kill()
	_atk_tween = null
	var pivot := _atk_pivot
	if instant or pivot == null or not is_instance_valid(pivot) or not is_inside_tree():
		_atk_windup = 0.0
		_atk_lunge = 0.0
		_atk_recoil = 0.0
		if pivot != null and is_instance_valid(pivot) and not bool(pivot.get_meta("dead", false)):
			pivot.position.x = _atk_base_x
			pivot.position.z = _atk_base_z
			pivot.scale = Vector3.ONE
			if pivot == _meow_obj:
				set_meowbert_state("close")
		_atk_pivot = null
		_atk_bb = null
		return
	var tw := _restart_atk_tween()
	tw.tween_property(self, "_atk_windup", 0.0, 0.25)
	tw.tween_property(self, "_atk_lunge", 0.0, 0.25)
	tw.tween_property(self, "_atk_recoil", 0.0, 0.25)
	tw.chain().tween_callback(end_enemy_attack.bind(true))

func _load_enemy_tex_safe(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			return t
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null

func _make_enemy_pbr_mat(enemy_id: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = false
	mat.uv1_triplanar_sharpness = 3.5
	mat.uv1_scale = Vector3(1.6, 1.6, 1.6)
	mat.albedo_color = Color.WHITE
	var alb := _load_enemy_tex_safe(ENEMY_TEX_DIR + enemy_id + "_albedo.png")
	if alb != null:
		mat.albedo_texture = alb
	var emi := _load_enemy_tex_safe(ENEMY_TEX_DIR + enemy_id + "_emission.png")
	if emi != null:
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_texture = emi
		mat.emission_energy_multiplier = 2.2
	match enemy_id:
		"fluffy_rabbit":
			mat.roughness = 0.92
			mat.metallic = 0.0
			_enemy_base_emit = 1.8
		"static_hound":
			mat.roughness = 0.56
			mat.metallic = 0.36
			_enemy_base_emit = 2.4
		"syntax_leech":
			mat.roughness = 0.24
			mat.metallic = 0.18
			_enemy_base_emit = 2.6
		"flag_jammer":
			mat.roughness = 0.36
			mat.metallic = 0.72
			_enemy_base_emit = 2.5
		"rust_warden":
			mat.roughness = 0.70
			mat.metallic = 0.62
			_enemy_base_emit = 2.6
		"null_auditor":
			mat.roughness = 0.34
			mat.metallic = 0.24
			_enemy_base_emit = 2.8
		_:
			mat.roughness = 0.65
			mat.metallic = 0.20
			_enemy_base_emit = 2.0
	mat.emission_energy_multiplier = _enemy_base_emit
	return mat

func _enemy_rim_color(enemy_id: String) -> Color:
	match enemy_id:
		"fluffy_rabbit": return Color(1.0, 0.22, 0.48)
		"static_hound": return Color(0.28, 0.88, 1.0)
		"syntax_leech": return Color(0.38, 1.0, 0.28)
		"flag_jammer": return Color(1.0, 0.32, 0.18)
		"rust_warden": return Color(1.0, 0.48, 0.12)
		"null_auditor": return Color(0.32, 0.54, 1.0)
		"door_boss": return Color(0.95, 0.20, 0.16)
		"win95_bsod": return Color(0.18, 0.45, 1.0)
		"pencil_boss": return Color(1.0, 0.88, 0.52)
		"rhythm_phantom": return Color(0.95, 0.28, 0.85)
		_: return Color(0.95, 0.35, 0.35)

func _apply_enemy_mat_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.material_override = mat
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				mi.set_surface_override_material(s_idx, mat)
	for ch in node.get_children():
		_apply_enemy_mat_recursive(ch, mat)

func _clear_furniture_near_enemy(enemy_xz: Vector2, min_radius: float = 2.15) -> void:
	clear_2d_objects()
	_prop_clear_zones.append({"xz": enemy_xz, "r": min_radius})
	if not _pending_prop_spawns.is_empty():
		var kept: Array[Dictionary] = []
		for p in _pending_prop_spawns:
			if Vector2(float(p.get("x", 0.0)), float(p.get("z", 0.0))).distance_to(enemy_xz) >= min_radius:
				kept.append(p)
		_pending_prop_spawns = kept
	if props_root == null:
		return
	for ch in props_root.get_children():
		if not (ch is Node3D):
			continue
		var n := str(ch.name)
		if n.begins_with("Door_") or n.begins_with("WallDecal_") or n == "WaterPuddle" or n == "OilPuddle":
			continue
		var pos := (ch as Node3D).position
		if Vector2(pos.x, pos.z).distance_to(enemy_xz) < min_radius:
			ch.queue_free()

func _compute_enemy_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var aabb := mi.mesh.get_aabb()
				var cur := mi.get_parent()
				var full_xf := mi.transform
				while cur != null and cur != root and cur is Node3D:
					full_xf = (cur as Node3D).transform * full_xf
					cur = cur.get_parent()
				var wa := full_xf * aabb
				if not has_any:
					combined = wa
					has_any = true
				else:
					combined = combined.merge(wa)
		for ch in n.get_children():
			stack.append(ch)
	return combined

func spawn_enemies(enemy_ids: Array, is_boss: bool = false) -> bool:
	clear_enemy()
	var valid_ids: Array[String] = []
	for eid in enemy_ids:
		var s := str(eid)
		if not s.is_empty():
			valid_ids.append(s)
		if valid_ids.size() >= 3:
			break
	if valid_ids.is_empty():
		return false
	var x_offsets: Array[float] = [0.0]
	if valid_ids.size() == 2:
		x_offsets = [-1.25, 1.25]
	elif valid_ids.size() == 3:
		x_offsets = [-2.05, 0.0, 2.05]
	var any_ok := false
	for i in range(valid_ids.size()):
		if _spawn_single_enemy_at(valid_ids[i], is_boss, x_offsets[i], i):
			any_ok = true
	return any_ok

func spawn_enemy(enemy_id: String, is_boss: bool = false) -> bool:
	return spawn_enemies([enemy_id], is_boss)

func _spawn_single_enemy_at(enemy_id: String, is_boss: bool, x_offset: float, slot_idx: int) -> bool:
	if enemy_id.is_empty():
		return false

	# Primary path: animated 2D pixelated billboard from res://assets/pngs/<enemy_id>/ (or single <enemy_id>.png)
	var sprite_dir := PNGS_DIR + ("emma/" if enemy_id == "motherly_figure" else (enemy_id + "/"))
	var idle_candidates: Array[String]
	if enemy_id == "motherly_figure":
		idle_candidates = [
			sprite_dir + "stage_3_furious.png",
			sprite_dir + "stage_3_furious_talk.png",
			PNGS_DIR + "emma.png",
		]
	else:
		idle_candidates = [
			sprite_dir + "idle_0.png",
			sprite_dir + "idle_1.png",
			sprite_dir + "idle_2.png",
			PNGS_DIR + enemy_id + ".png",
		]
	var idle_frames := _existing_paths(idle_candidates)
	# Avoid appending the raw unpixelated root png if animated frames already exist
	if idle_frames.size() > 1 and idle_frames[idle_frames.size() - 1] == PNGS_DIR + enemy_id + ".png":
		idle_frames.remove_at(idle_frames.size() - 1)
	if enemy_id == "motherly_figure" and idle_frames.size() > 1 and idle_frames[idle_frames.size() - 1] == PNGS_DIR + "emma.png":
		idle_frames.remove_at(idle_frames.size() - 1)

	if not idle_frames.is_empty():
		_ensure_enemy_root()
		var pivot := Node3D.new()
		pivot.name = "EnemyPivot_%d_%s" % [slot_idx, enemy_id]
		_enemy_hover = enemy_id in ["flag_jammer", "null_auditor", "win95_bsod", "pencil_boss", "rhythm_phantom"]
		_enemy_base_y = 0.20 if _enemy_hover else 0.0
		pivot.position = Vector3(x_offset, _enemy_base_y, ENEMY_BASE_Z)
		_enemy_root.add_child(pivot)

		var target_h := 2.65 if is_boss else (1.95 if enemy_id in ["fluffy_rabbit", "syntax_leech"] else 2.30)
		_enemy_pixel_h = 144 if is_boss else 128

		var bb := RoomBillboard2D.new()
		bb.name = "EnemyBillboard_" + enemy_id
		pivot.add_child(bb)
		bb.setup(idle_frames[0], target_h, _enemy_pixel_h, true, 0.0)
		bb.set_idle_frames(idle_frames, 3.2 if is_boss else 2.6, _enemy_pixel_h)
		bb.set_jitter(_enemy_jitter_amount(enemy_id))

		if slot_idx == 0 or _enemy_mesh_pivot == null:
			_enemy_attack_frames = _existing_paths([sprite_dir + "attack_0.png", sprite_dir + "attack_1.png"])
			_enemy_hurt_frames = _existing_paths([sprite_dir + "hurt.png"])
			_enemy_billboard = bb
			_enemy_mesh_pivot = pivot
			_enemy_time = 0.0
			_enemy_hit_flash = 0.0
			_enemy_attack_lunge = 0.0

		var rim := OmniLight3D.new()
		rim.position = Vector3(0.0, target_h * 0.72, 0.95)
		rim.light_color = _enemy_rim_color(enemy_id)
		rim.light_energy = 2.4 if is_boss else 1.65
		rim.omni_range = 4.2
		rim.shadow_enabled = false
		pivot.add_child(rim)

		_clear_furniture_near_enemy(Vector2(x_offset, ENEMY_BASE_Z), 2.35 if is_boss else 2.10)
		return true

	# Legacy .glb fallback if no 2D sprite exists
	var model_path := ENEMIES_DIR + enemy_id + ".glb"
	if not ResourceLoader.exists(model_path):
		return false
	var packed := load(model_path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	_ensure_enemy_root()

	_enemy_mat = _make_enemy_pbr_mat(enemy_id)
	_apply_enemy_mat_recursive(inst, _enemy_mat)

	var pivot := Node3D.new()
	pivot.name = "EnemyPivot_" + enemy_id
	_enemy_hover = enemy_id in ["flag_jammer", "null_auditor", "win95_bsod", "pencil_boss", "rhythm_phantom"]
	_enemy_base_y = 1.25 if _enemy_hover else 0.0
	pivot.position = Vector3(0.0, _enemy_base_y, -0.35)
	_enemy_root.add_child(pivot)
	pivot.add_child(inst)

	var target_h := 2.10 if is_boss else (1.15 if enemy_id in ["fluffy_rabbit", "syntax_leech"] else 1.48)
	var aabb := _compute_enemy_aabb(inst)
	if aabb.size.y > 0.001:
		var s := target_h / aabb.size.y
		var max_w := 2.4 if is_boss else 1.85
		var horiz := maxf(aabb.size.x, aabb.size.z)
		if horiz * s > max_w and horiz > 0.001:
			s = minf(s, max_w / horiz)
		inst.scale = Vector3(s, s, s)
		var center_x := (aabb.position.x + aabb.end.x) * 0.5 * s
		var center_z := (aabb.position.z + aabb.end.z) * 0.5 * s
		inst.position = Vector3(-center_x, -aabb.position.y * s, -center_z)

	# Dedicated rim OmniLight3D so the thick textured silhouette pops in dark rooms
	var rim := OmniLight3D.new()
	rim.position = Vector3(0.0, target_h * 0.72, 0.95)
	rim.light_color = _enemy_rim_color(enemy_id)
	rim.light_energy = 2.6 if is_boss else 1.85
	rim.omni_range = 4.2
	rim.shadow_enabled = false
	pivot.add_child(rim)

	_enemy_mesh_pivot = pivot
	_enemy_time = 0.0
	_enemy_hit_flash = 0.0
	_clear_furniture_near_enemy(Vector2(0.0, -0.35), 2.35 if is_boss else 2.10)
	return true

func _ensure_world_2d_root() -> void:
	if _world_2d_root == null:
		_world_2d_root = Node3D.new()
		_world_2d_root.name = "World2DObjectsRoot"
		add_child(_world_2d_root)

func clear_shop_items() -> void:
	if _shop_items_root != null:
		for ch in _shop_items_root.get_children():
			ch.queue_free()

func spawn_shop_items(shop_stock: Array) -> void:
	if _shop_items_root == null:
		_shop_items_root = Node3D.new()
		_shop_items_root.name = "ShopItemsRoot"
		add_child(_shop_items_root)
	clear_shop_items()
	var n := shop_stock.size()
	if n == 0:
		return
	var spacing := 0.88
	var start_x := -0.5 * float(n - 1) * spacing
	for i in range(n):
		var slot: Dictionary = shop_stock[i]
		var code := str(slot.get("code", "")).to_lower()
		var price := int(slot.get("price", 0))
		var sold := bool(slot.get("sold", false))
		var pivot := Node3D.new()
		pivot.name = "ShopItem_%d_%s" % [i, code]
		var base_y := 0.92
		pivot.position = Vector3(start_x + float(i) * spacing, base_y, ENEMY_BASE_Z + 0.95)
		pivot.set_meta("base_y", base_y)
		pivot.set_meta("phase", float(i) * 0.85)
		_shop_items_root.add_child(pivot)

		var tex_path := "res://assets/pngs/items/%s.png" % code
		var bb := RoomBillboard2D.new()
		bb.name = "ItemSprite_" + code
		pivot.add_child(bb)
		bb.setup(tex_path, 0.48, 32, true, 0.0)
		if sold:
			bb.set_base_tint(Color(0.38, 0.38, 0.42, 0.55))

		var lbl := Label3D.new()
		lbl.name = "PriceLabel"
		lbl.text = "SOLD" if sold else "%s %dc" % [code, price]
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.pixel_size = 0.0042
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = Color(0.55, 0.55, 0.60, 0.85) if sold else Color(1.0, 0.86, 0.32, 1.0)
		lbl.outline_modulate = Color(0.04, 0.05, 0.08, 0.95)
		lbl.position = Vector3(0.0, -0.14, 0.02)
		pivot.add_child(lbl)

func clear_2d_objects() -> void:
	if _world_2d_root != null:
		for ch in _world_2d_root.get_children():
			ch.queue_free()

## Spawns any 2D PNG texture as a real DOOM-style 3D room object (lit, fogged, grounded, shadow-casting).
func spawn_2d_object(obj_id: String, tex_path: String, world_pos: Vector3, world_height: float = 1.65, pixel_h: int = 56, billboard: bool = true, contact_radius: float = 0.45) -> RoomBillboard2D:
	_ensure_world_2d_root()
	var obj := RoomBillboard2D.new()
	obj.name = "Obj2D_" + obj_id
	obj.position = world_pos
	_world_2d_root.add_child(obj)
	obj.setup(tex_path, world_height, pixel_h, billboard, contact_radius)
	return obj

func _ensure_meowbert_billboard() -> void:
	if _meow_obj == null:
		_meow_obj = RoomBillboard2D.new()
		_meow_obj.name = "MeowbertDoomObj"
		_meow_obj.position = Vector3(0.0, 0.0, MEOWBERT_Z)
		_meow_obj.visible = false
		add_child(_meow_obj)
		_meow_obj.setup("res://assets/pngs/nyanbert/close.png", 1.85, 144, true, 0.55)
	if _meow_paw_obj == null:
		_meow_paw_obj = RoomBillboard2D.new()
		_meow_paw_obj.name = "MeowbertPawObj"
		_meow_paw_obj.position = Vector3(0.0, 0.36, 2.05)
		_meow_paw_obj.visible = false
		add_child(_meow_paw_obj)
		_meow_paw_obj.setup("res://assets/pngs/nyanbert/paw.png", 1.05, 112, true, 0.0)

func show_meowbert_in_room(state: String = "close") -> void:
	_ensure_meowbert_billboard()
	_clear_furniture_near_enemy(Vector2(0.0, 1.35), 2.1)
	_meow_obj.visible = true
	set_meowbert_state(state)

func set_meowbert_state(state: String) -> void:
	_ensure_meowbert_billboard()
	if state == "open":
		_meow_obj.set_texture_from_path("res://assets/pngs/nyanbert/open.png", 144)
	else:
		_meow_obj.set_texture_from_path("res://assets/pngs/nyanbert/close.png", 144)
	if state == "paw":
		_meow_paw_obj.set_texture_from_path("res://assets/pngs/nyanbert/paw.png", 112)
		_meow_paw_obj.visible = true
	else:
		_meow_paw_obj.visible = false

func hide_meowbert_in_room() -> void:
	if _meow_obj != null:
		_meow_obj.visible = false
	if _meow_paw_obj != null:
		_meow_paw_obj.visible = false

func get_meowbert_head_uv() -> Vector2:
	if cam == null or _meow_obj == null or not _meow_obj.visible:
		return Vector2(0.5, 0.30)
	var head_world := _meow_obj.global_position + Vector3(0.0, 1.92, 0.0)
	if cam.is_position_behind(head_world):
		return Vector2(0.5, 0.25)
	var vp := get_viewport()
	if vp == null:
		return Vector2(0.5, 0.30)
	var vp_size := vp.get_visible_rect().size
	if vp_size.x < 1.0 or vp_size.y < 1.0:
		return Vector2(0.5, 0.30)
	var screen_pos := cam.unproject_position(head_world)
	return Vector2(clampf(screen_pos.x / vp_size.x, 0.18, 0.82), clampf(screen_pos.y / vp_size.y, 0.14, 0.56))

func play_meowbert_hit() -> void:
	if _meow_obj == null or not _meow_obj.visible:
		return
	_meow_obj.trigger_flash(Color(2.2, 0.45, 0.45), 0.22)
	var tw := create_tween()
	tw.tween_property(_meow_obj, "position:z", 1.10, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_meow_obj, "position:z", 1.35, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

func play_meowbert_attack() -> void:
	if _meow_obj == null or not _meow_obj.visible:
		return
	set_meowbert_state("open")
	_meow_obj.trigger_flash(Color(1.7, 0.85, 0.70), 0.16)
	var tw := create_tween()
	tw.tween_property(_meow_obj, "position:z", 1.88, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_meow_obj, "position:z", 1.35, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		if _meow_obj != null and _meow_obj.visible:
			set_meowbert_state("close")
	)

func _ensure_npc_root() -> void:
	if _npc_root == null:
		_npc_root = Node3D.new()
		_npc_root.name = "NpcRoot"
		add_child(_npc_root)

func clear_npc() -> void:
	if _npc_root != null:
		for ch in _npc_root.get_children():
			ch.queue_free()
	_npc_billboard = null
	_npc_id = ""
	_npc_talk_frames.clear()
	_npc_idle_path = ""
	_npc_talk_sfx_left = 0.0
	_npc_talk_sfx_cd = 0.0
	_npc_rim_light = null
	_npc_last_stage = -1

func _apply_npc_visual_state(npc_id: String, attitude: int) -> void:
	if _npc_billboard == null or not is_instance_valid(_npc_billboard):
		return
	var nid := npc_id.to_lower()
	if nid == "meowbert" or nid == "nyanbert":
		var idle_p := PNGS_DIR + "nyanbert/close.png"
		var talk_p := PNGS_DIR + "nyanbert/open.png"
		_npc_idle_path = idle_p
		_npc_billboard.set_idle_frames([idle_p], 2.0, _npc_pixel_h)
		_npc_talk_frames = _existing_paths([talk_p])
		_npc_billboard.set_jitter(0.0)
		if _npc_rim_light != null:
			_npc_rim_light.light_color = Color(1.0, 0.92, 0.78)
			_npc_rim_light.light_energy = 1.0
		return

	if nid == "emma":
		var stage := get_emma_stage_for_attitude(attitude)
		var stage_names := ["stage_0_calm", "stage_1_tense", "stage_2_angry", "stage_3_furious"]
		var sname: String = stage_names[stage]
		var emma_dir := PNGS_DIR + "emma/"
		var idle_frames := _existing_paths([emma_dir + sname + ".png", PNGS_DIR + "emma.png"])
		if idle_frames.size() > 1 and idle_frames[idle_frames.size() - 1] == PNGS_DIR + "emma.png":
			idle_frames.remove_at(idle_frames.size() - 1)
		var talk_frames := _existing_paths([emma_dir + sname + "_talk.png"])
		_npc_idle_path = idle_frames[0] if not idle_frames.is_empty() else ""
		if not idle_frames.is_empty():
			_npc_billboard.set_idle_frames(idle_frames, 2.2 + float(stage) * 0.5, _npc_pixel_h)
		_npc_talk_frames = talk_frames
		var jitters := [0.0, 0.15, 0.45, 0.85]
		_npc_billboard.set_jitter(jitters[stage])
		if _npc_rim_light != null:
			var rim_cols := [
				Color(1.0, 0.92, 0.78),
				Color(1.0, 0.80, 0.62),
				Color(1.0, 0.46, 0.34),
				Color(1.0, 0.18, 0.16),
			]
			var rim_energies := [0.9, 1.3, 1.9, 2.6]
			_npc_rim_light.light_color = rim_cols[stage]
			_npc_rim_light.light_energy = rim_energies[stage]
		if _npc_last_stage >= 0 and stage > _npc_last_stage:
			_npc_billboard.trigger_flash(Color(1.9, 0.45, 0.45), 0.25)
		_npc_last_stage = stage
		return

	var char_dir := PNGS_DIR + nid + "/"
	var c_idle := _existing_paths([char_dir + "idle_0.png", PNGS_DIR + nid + ".png"])
	if c_idle.size() > 1:
		c_idle = [c_idle[0]]
	_npc_idle_path = c_idle[0] if not c_idle.is_empty() else ""
	if not c_idle.is_empty():
		_npc_billboard.set_idle_frames(c_idle, 2.0, _npc_pixel_h)
	_npc_talk_frames = _existing_paths([char_dir + "talk.png"])
	_npc_billboard.set_jitter(0.0)
	if _npc_rim_light != null:
		_npc_rim_light.light_color = Color(1.0, 0.92, 0.80)
		_npc_rim_light.light_energy = 1.0

func clear_chest() -> void:
	if _chest_root != null:
		for ch in _chest_root.get_children():
			ch.queue_free()

func spawn_chest(opened: bool = false) -> bool:
	clear_chest()
	var chest_path := "res://assets/objects/catalog/treasure_chest.png"
	if not ResourceLoader.exists(chest_path):
		return false
	if _chest_root == null:
		_chest_root = Node3D.new()
		_chest_root.name = "ChestRoot"
		add_child(_chest_root)
	var holder := Node3D.new()
	holder.name = "ChestHolder"
	holder.position = Vector3(0.0, 0.0, ENEMY_BASE_Z)
	_chest_root.add_child(holder)
	var bb := RoomBillboard2D.new()
	bb.name = "ChestBillboard"
	holder.add_child(bb)
	bb.setup(chest_path, 1.35, 96, true, 0.52)
	if opened:
		bb.set_tint(Color(0.55, 0.55, 0.55))
	return true

func spawn_npc(npc_id: String, attitude: int = 0) -> bool:
	clear_npc()
	if npc_id.is_empty():
		return false
	var nid := npc_id.to_lower()
	var seed_path := ""
	if nid == "meowbert" or nid == "nyanbert":
		seed_path = PNGS_DIR + "nyanbert/close.png"
	elif nid == "emma":
		var stage := get_emma_stage_for_attitude(attitude)
		var stage_names := ["stage_0_calm", "stage_1_tense", "stage_2_angry", "stage_3_furious"]
		var cands := _existing_paths([PNGS_DIR + "emma/" + stage_names[stage] + ".png", PNGS_DIR + "emma.png"])
		if not cands.is_empty():
			seed_path = cands[0]
	else:
		var cands := _existing_paths([PNGS_DIR + nid + "/idle_0.png", PNGS_DIR + nid + ".png"])
		if not cands.is_empty():
			seed_path = cands[0]

	if seed_path.is_empty() or not _path_exists(seed_path):
		return false

	_ensure_npc_root()
	_npc_id = nid
	_npc_pixel_h = 144 if (nid == "meowbert" or nid == "nyanbert" or nid == "arp" or nid == "gio") else 128
	var world_h := 1.85

	var holder := Node3D.new()
	holder.name = "NpcPivot_" + nid
	holder.position = Vector3(0.0, 0.0, 0.95)
	_npc_root.add_child(holder)

	_npc_billboard = RoomBillboard2D.new()
	_npc_billboard.name = "NpcBillboard_" + nid
	holder.add_child(_npc_billboard)
	_npc_billboard.setup(seed_path, world_h, _npc_pixel_h, true, 0.0)

	_npc_rim_light = OmniLight3D.new()
	_npc_rim_light.position = Vector3(0.0, world_h * 0.72, 1.0)
	_npc_rim_light.omni_range = 4.0
	_npc_rim_light.shadow_enabled = false
	holder.add_child(_npc_rim_light)

	_apply_npc_visual_state(nid, attitude)
	_clear_furniture_near_enemy(Vector2(0.0, 0.95), 1.95)
	return true

func update_npc_attitude(npc_id: String, attitude: int) -> void:
	if _npc_id == npc_id.to_lower() and _npc_billboard != null and is_instance_valid(_npc_billboard):
		_apply_npc_visual_state(npc_id, attitude)

func play_npc_talk(duration: float = 0.45) -> void:
	if _npc_billboard != null and is_instance_valid(_npc_billboard) and not _npc_talk_frames.is_empty():
		var talk_dur := clampf(duration, 0.20, 0.45)
		var talk_p := _npc_talk_frames[0]
		var idle_p := _npc_idle_path if not _npc_idle_path.is_empty() else talk_p
		var count := maxi(2, int(round(talk_dur / 0.10)))
		var flap_seq: Array[String] = []
		for fi in range(count):
			flap_seq.append(talk_p if (fi % 2 == 0) else idle_p)
		flap_seq.append(idle_p)
		_npc_billboard.play_oneshot(flap_seq, 11.8, _npc_pixel_h, 0.0)
		_npc_talk_sfx_left = 0.0
		_play_npc_voice_blip()
