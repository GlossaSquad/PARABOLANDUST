extends Node3D

## Live 3D liminal room renderer in Godot:
## - Slow damped head-turning camera (no walking)
## - Recursive TEXTURE_FILTER_NEAREST on every .glb material
## - Procedural glossy water & oil puddles from causal rules
## - Drives low-memory pixelation shader intensity based on room memory_load

const PROPS_DIR := "res://assets/models/props/"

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
const MAX_YAW_DEG: float = 28.0
const BASE_PITCH_DEG: float = -8.0
const MAX_PITCH_OFFSET: float = 5.0
const HEAD_TURN_DAMPING: float = 2.2

func _process(delta: float) -> void:
	if not visible or cam == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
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
	if key_light:
		key_light.light_color = light_col
	if fill_light:
		fill_light.light_color = light_col.lerp(Color.WHITE, 0.35)
	if world_env and world_env.environment:
		world_env.environment.ambient_light_color = amb_col

	# Update low-memory pixelation shader on Room3DContainer if present
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as CanvasItem
	if r3d_cont and r3d_cont.material is ShaderMaterial:
		(r3d_cont.material as ShaderMaterial).set_shader_parameter("memory_load", float(spec.get("memory_load", 0.4)))

	if props_root == null:
		return
	for ch in props_root.get_children():
		ch.queue_free()

	# Spawn causal puddles (water / oil)
	for d in spec.get("decals", []):
		_spawn_puddle_decal(d)

	# Spawn all 3D .glb props and force pixelated nearest-neighbor textures
	for p in spec.get("placements", []):
		var prop_id := str(p.get("prop_id", ""))
		var glb_path := PROPS_DIR + prop_id + ".glb"
		if not ResourceLoader.exists(glb_path):
			continue
		var packed := load(glb_path) as PackedScene
		if packed == null:
			continue
		var inst := packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = prop_id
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
