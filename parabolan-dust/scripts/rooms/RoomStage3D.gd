extends Node3D

## Live 3D procedural room renderer in Godot.
## Builds floor/wall textures, theme lighting, and connected 3D .glb props from RoomConnectivityGraph.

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

var _pan_x: float = 0.0
const MAX_PAN_X: float = 1.6
const PAN_SPEED: float = 1.8

func _process(delta: float) -> void:
	if not visible or cam == null:
		return
	var vp := get_viewport()
	if vp == null:
		return
	var vp_size := vp.get_visible_rect().size
	var norm_x := clampf(vp.get_mouse_position().x / maxf(vp_size.x, 1.0), 0.0, 1.0)
	var dir := 0.0
	if norm_x < 0.20:
		dir = -(1.0 - norm_x / 0.20)
	elif norm_x > 0.80:
		dir = (norm_x - 0.80) / 0.20
	if absf(dir) > 0.01:
		_pan_x = clampf(_pan_x + dir * PAN_SPEED * delta, -MAX_PAN_X, MAX_PAN_X)
		cam.position.x = _pan_x

func apply_room_spec(spec: Dictionary) -> void:
	_pan_x = 0.0
	if cam:
		cam.position.x = 0.0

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

	if props_root == null:
		return
	for ch in props_root.get_children():
		ch.queue_free()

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
		props_root.add_child(inst)

func _make_surface_mat(tex_path: String, tint: Color, uv_scale: Vector3) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.88
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = uv_scale
	if not tex_path.is_empty() and ResourceLoader.exists(tex_path):
		mat.albedo_texture = load(tex_path) as Texture2D
	return mat
