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

var _idle_frames: Array[String] = []
var _idle_fps: float = 3.0
var _idle_pixel_h: int = 128
var _oneshot_frames: Array[String] = []
var _oneshot_fps: float = 8.0
var _oneshot_pixel_h: int = 128
var _oneshot_hold: float = 0.0
var _oneshot_active: bool = false
var _frame_idx: int = 0
var _frame_timer: float = 0.0
var _jitter_amount: float = 0.0
var _jitter_time: float = 0.0
var _flash_timer: float = 0.0
var _flash_duration: float = 0.25
var _base_tint: Color = Color.WHITE
var _flash_tint: Color = Color(2.2, 0.45, 0.45)

func setup(tex_path: String, world_height: float = 1.65, pixel_h: int = 56, billboard: bool = true, contact_radius: float = 0.48) -> void:
	_world_height = maxf(world_height, 0.1)
	_billboard = billboard
	_idle_pixel_h = pixel_h
	_ensure_nodes(contact_radius)
	if not tex_path.is_empty():
		_idle_frames = [tex_path]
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
	_base_tint = col
	if _mat != null and _flash_timer <= 0.0:
		_mat.albedo_color = col

func set_idle_frames(paths: Array[String], fps: float = 3.0, pixel_h: int = 128) -> void:
	_idle_frames.clear()
	for p in paths:
		if not str(p).is_empty():
			_idle_frames.append(str(p))
	_idle_fps = maxf(fps, 0.2)
	_idle_pixel_h = pixel_h
	if not _oneshot_active and not _idle_frames.is_empty():
		_frame_idx = 0
		_frame_timer = 0.0
		set_texture_from_path(_idle_frames[0], _idle_pixel_h)

func play_oneshot(paths: Array[String], fps: float = 8.0, pixel_h: int = 128, hold_sec: float = 0.08) -> void:
	var valid: Array[String] = []
	for p in paths:
		if not str(p).is_empty():
			valid.append(str(p))
	if valid.is_empty():
		return
	_oneshot_frames = valid
	_oneshot_fps = maxf(fps, 0.5)
	_oneshot_pixel_h = pixel_h
	_oneshot_hold = maxf(hold_sec, 0.0)
	_oneshot_active = true
	_frame_idx = 0
	_frame_timer = 0.0
	set_texture_from_path(_oneshot_frames[0], _oneshot_pixel_h)

func clear_oneshot() -> void:
	_oneshot_active = false
	_oneshot_frames.clear()
	_frame_idx = 0
	_frame_timer = 0.0

func set_jitter(amount: float) -> void:
	_jitter_amount = clampf(amount, 0.0, 1.5)
	if _jitter_amount <= 0.001 and _mesh_inst != null:
		_mesh_inst.position.x = 0.0
		_mesh_inst.rotation.z = 0.0

func trigger_flash(col: Color = Color(2.2, 0.45, 0.45), duration: float = 0.25) -> void:
	_flash_tint = col
	_flash_duration = maxf(duration, 0.05)
	_flash_timer = _flash_duration
	if _mat != null:
		_mat.albedo_color = col
		_mat.emission_enabled = true
		_mat.emission = Color(col.r, col.g, col.b)
		_mat.emission_energy_multiplier = 0.85

func _process(delta: float) -> void:
	if _oneshot_active and not _oneshot_frames.is_empty():
		_frame_timer += delta
		var step_dur := 1.0 / maxf(_oneshot_fps, 0.5)
		if _frame_idx < _oneshot_frames.size() - 1:
			if _frame_timer >= step_dur:
				_frame_timer -= step_dur
				_frame_idx += 1
				set_texture_from_path(_oneshot_frames[_frame_idx], _oneshot_pixel_h)
		elif _frame_timer >= step_dur + _oneshot_hold:
			_oneshot_active = false
			_frame_idx = 0
			_frame_timer = 0.0
			if not _idle_frames.is_empty():
				set_texture_from_path(_idle_frames[0], _idle_pixel_h)
	elif _idle_frames.size() > 1:
		_frame_timer += delta
		var idle_step := 1.0 / maxf(_idle_fps, 0.2)
		if _frame_timer >= idle_step:
			_frame_timer -= idle_step
			_frame_idx = (_frame_idx + 1) % _idle_frames.size()
			set_texture_from_path(_idle_frames[_frame_idx], _idle_pixel_h)

	if _mesh_inst != null:
		if _jitter_amount > 0.001:
			_jitter_time += delta
			var tick := int(floor(_jitter_time * (7.0 + _jitter_amount * 11.0)))
			var pulse := fmod(sin(float(tick) * 12.9898) * 43758.5453, 1.0)
			if absf(pulse) > (0.68 - _jitter_amount * 0.35):
				var dir := 1.0 if pulse >= 0.0 else -1.0
				_mesh_inst.position.x = dir * (0.015 + _jitter_amount * 0.032)
				_mesh_inst.rotation.z = dir * deg_to_rad(1.2 + _jitter_amount * 4.5)
			else:
				_mesh_inst.position.x = 0.0
				_mesh_inst.rotation.z = 0.0
		else:
			_mesh_inst.position.x = 0.0
			_mesh_inst.rotation.z = 0.0

	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		if _mat != null:
			var t := _flash_timer / maxf(_flash_duration, 0.05)
			_mat.albedo_color = _base_tint.lerp(_flash_tint, t)
			_mat.emission_energy_multiplier = t * 0.85
			if _flash_timer <= 0.0:
				_mat.albedo_color = _base_tint
				_mat.emission_enabled = false
