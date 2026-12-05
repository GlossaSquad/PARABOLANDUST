class_name RoomBillboard2D
extends Node3D

## Unified DOOM-style 2D-in-3D World Object.
## Renders any 2D PNG texture as a physical object inside RoomStage3D:
## - Casts real silhouette shadows via QuadMesh + ALPHA_SCISSOR + SHADOW_CASTING_SETTING_ON
## - Reacts to 3D lights, sconces, and room fog (per-pixel shading)
## - Automatic crunchy nearest-neighbor pixel downsampling
## - Grounded cleanly to y = 0 with a soft contact shadow disc underneath

var _mesh_inst: MeshInstance3D = null
var _mat: StandardMaterial3D = null
var _contact_shadow: MeshInstance3D = null
var _world_height: float = 1.65
var _billboard: bool = true
var _tex_cache: Dictionary = {}

func setup(tex_path: String, world_height: float = 1.65, pixel_h: int = 56, billboard: bool = true, contact_radius: float = 0.48) -> void:
	_world_height = maxf(world_height, 0.1)
	_billboard = billboard
	_ensure_nodes(contact_radius)
	set_texture_from_path(tex_path, pixel_h)

func _ensure_nodes(contact_radius: float) -> void:
	if _mesh_inst == null:
		_mat = StandardMaterial3D.new()
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_mat.alpha_scissor_threshold = 0.45
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mat.roughness = 0.90
		_mat.metallic = 0.0
		_mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y if _billboard else BaseMaterial3D.BILLBOARD_DISABLED
		_mat.billboard_keep_scale = true

		_mesh_inst = MeshInstance3D.new()
		_mesh_inst.name = "SpriteQuad"
		_mesh_inst.mesh = QuadMesh.new()
		_mesh_inst.material_override = _mat
		_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(_mesh_inst)

	if _contact_shadow == null and contact_radius > 0.01:
		_contact_shadow = MeshInstance3D.new()
		_contact_shadow.name = "ContactShadow"
		var cyl := CylinderMesh.new()
		cyl.top_radius = contact_radius
		cyl.bottom_radius = contact_radius
		cyl.height = 0.006
		cyl.radial_segments = 14
		_contact_shadow.mesh = cyl
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.0, 0.0, 0.0, 0.48)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.roughness = 1.0
		_contact_shadow.material_override = smat
		_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_contact_shadow.position = Vector3(0.0, 0.008, 0.0)
		add_child(_contact_shadow)

func _load_pixelated_tex(res_path: String, pixel_h: int) -> Texture2D:
	var cache_key := "%s@%d" % [res_path, pixel_h]
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key]
	var img: Image = null
	if ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			img = t.get_image()
	if img == null:
		var abs_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			img = Image.load_from_file(abs_p)
	if img == null:
		return null
	if pixel_h > 0 and img.get_height() > pixel_h:
		var aspect := float(img.get_width()) / maxf(float(img.get_height()), 1.0)
		var pw := maxi(8, int(round(float(pixel_h) * aspect)))
		var low := img.duplicate() as Image
		low.resize(pw, pixel_h, Image.INTERPOLATE_NEAREST)
		img = low
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[cache_key] = tex
	return tex

func set_texture_from_path(res_path: String, pixel_h: int = 56) -> void:
	if _mesh_inst == null or _mat == null:
		_ensure_nodes(0.48)
	var tex := _load_pixelated_tex(res_path, pixel_h)
	if tex == null:
		return
	_mat.albedo_texture = tex
	var aspect := float(tex.get_width()) / maxf(float(tex.get_height()), 1.0)
	var w := _world_height * aspect
	var qm := _mesh_inst.mesh as QuadMesh
	if qm != null:
		qm.size = Vector2(w, _world_height)
	# Ground bottom of 2D cutout flush to y = 0
	_mesh_inst.position = Vector3(0.0, _world_height * 0.5, 0.0)

func set_tint(col: Color) -> void:
	if _mat != null:
		_mat.albedo_color = col
