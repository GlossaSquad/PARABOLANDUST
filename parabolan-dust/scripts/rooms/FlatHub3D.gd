extends Control

## Post-Loop 3D Free-Roam Small Flat (Realistic Liminal Apartment Hub).
## First-person Node3D + 2D-XZ sliding collision walking (WASD / Arrow keys, layout-independent)
## + mouse look + E / Left-Click to interact with realistic PolyHaven apartment props,
## read reactive Ouroboros messages, and exit via the Front Door (or Backspace fallback) to start the next loop.

signal flat_exited()

var _active: bool = false
var _built: bool = false
var _vp_cont: SubViewportContainer = null
var _vp: SubViewport = null
var _world_root: Node3D = null
var _player: Node3D = null
const FLAT_BASE_FOV := 68.0 ## at the default FOV setting; the setting shifts it
var _cam: Camera3D = null
var _hud_lbl: Label = null
var _msg_lbl: Label = null
var _tasks_lbl: Label = null
var _crosshair_lbl: Label = null

var _yaw: float = 0.0
var _pitch: float = -4.0
var _bob_time: float = 0.0
var _step_cooldown: float = 0.0
var _flicker_t: float = 0.0
var _last_prop_top_y: float = 0.0
var _last_prop_world_aabb: AABB = AABB()
var _last_spawned_node: Node3D = null
var _laptop_screen_mat: StandardMaterial3D = null
var _hover_outline_mat: StandardMaterial3D = null
var _outlined_node: Node3D = null
var _last_outline_id: String = ""
var _done_tasks: Dictionary = {}
var _interactables: Array[Dictionary] = [] # { id, label, pos, radius }
var _colliders: Array[Rect2] = [] # XZ footprints (x, z, w, d)
var _kitchen_spot: SpotLight3D = null
var _tv_glow: OmniLight3D = null
var _charger_glow: OmniLight3D = null
var _prev_vis: Dictionary = {}
var _standing_up: bool = false
var _standup_tween: Tween = null
var _front_door_node: Node3D = null
var _front_door_base_pos: Vector3 = Vector3.ZERO
var _call_active: bool = false
var _current_caller: Dictionary = {}
var _ending_active: bool = false
var _ending_overlay: ColorRect = null
static var _flat_scene_cache: Dictionary = {}
static var _flat_tex_cache: Dictionary = {}

const FLAT_CALLERS: Array[Dictionary] = [
	{"id": "mom", "name": "Mom", "ring": "Incoming call: Mom  ([1] Answer  |  [2] Decline)", "answer": "Mom: 'Hey, are you awake? I left soup by the door twenty minutes ago. Don't just stare at your screen all night.'", "decline": "Sent to voicemail. (Mom)"},
	{"id": "dad", "name": "Dad", "ring": "Incoming call: Dad  ([1] Answer  |  [2] Decline)", "answer": "Dad: 'Hey kid. Found my old winter coat in the hall closet—thought I lost it years ago. Call me back when you get some air.'", "decline": "Sent to voicemail. (Dad)"},
	{"id": "friend", "name": "Sam", "ring": "Incoming call: Sam  ([1] Answer  |  [2] Decline)", "answer": "Sam: 'Yo, still testing that weird DOS game? You've been online 19 hours straight. Come grab coffee, the sun actually came out.'", "decline": "Sent to voicemail. (Sam)"},
]

const ROOM_W := 7.6
const ROOM_D := 6.6
const ROOM_H := 2.95
const EYE_HEIGHT := 1.54
const MOVE_SPEED := 2.95
const PLAYER_RADIUS := 0.30

const FLAT_MODELS := "res://assets/models/props/flat/"
const SHARED_MODELS := "res://assets/models/props/"
const FLAT_TEX := "res://assets/textures/flat/"

func _ready() -> void:
	_apply_full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_ALL
	visible = false

func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_build_flat_scene()

func _apply_full_rect(ctrl: Control) -> void:
	ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ctrl.anchor_left = 0.0
	ctrl.anchor_top = 0.0
	ctrl.anchor_right = 1.0
	ctrl.anchor_bottom = 1.0
	ctrl.offset_left = 0.0
	ctrl.offset_top = 0.0
	ctrl.offset_right = 0.0
	ctrl.offset_bottom = 0.0
	ctrl.position = Vector2.ZERO

func is_flat_active() -> bool:
	return _active

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func _get_rs() -> Node:
	return get_node_or_null("/root/RunState") if is_inside_tree() else null

func _build_flat_scene() -> void:
	_vp_cont = SubViewportContainer.new()
	_apply_full_rect(_vp_cont)
	_vp_cont.stretch = true
	_vp_cont.stretch_shrink = 2 # Half-res internal 3D render (~4x faster on weak PCs + subtle liminal softness)
	_vp_cont.mouse_filter = Control.MOUSE_FILTER_STOP
	_vp_cont.focus_mode = Control.FOCUS_ALL
	add_child(_vp_cont)

	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.world_3d = World3D.new()
	_vp.handle_input_locally = false
	_vp.size = Vector2i(640, 360)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED # 0% GPU cost while preloaded & hidden
	_vp_cont.add_child(_vp)

	_world_root = Node3D.new()
	_vp.add_child(_world_root)

	# Liminal late-night apartment atmosphere: ACES tonemap, low ambient, soft haze
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.02, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.30, 0.34)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.11, 0.13, 0.17)
	env.fog_light_energy = 0.55
	env.fog_density = 0.028
	env_node.environment = env
	_world_root.add_child(env_node)

	# 1. Warm aged tungsten living-room ceiling lamp: shadow-casting downward SpotLight3D (1 pass) + soft bounce fill
	var main_spot := SpotLight3D.new()
	main_spot.position = Vector3(0.35, 2.52, 0.35)
	main_spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	main_spot.light_color = Color(1.0, 0.82, 0.58)
	main_spot.light_energy = 3.2
	main_spot.spot_range = 7.5
	main_spot.spot_angle = 82.0
	main_spot.spot_attenuation = 1.15
	main_spot.shadow_enabled = true
	main_spot.shadow_bias = 0.04
	_world_root.add_child(main_spot)

	var main_bounce := OmniLight3D.new()
	main_bounce.position = Vector3(0.35, 2.20, 0.35)
	main_bounce.light_color = Color(1.0, 0.80, 0.56)
	main_bounce.light_energy = 0.48
	main_bounce.omni_range = 8.5
	main_bounce.omni_attenuation = 1.45
	main_bounce.shadow_enabled = false
	_world_root.add_child(main_bounce)

	# 2. Cool eerie kitchenette fluorescent overhead (unshadowed for high FPS)
	_kitchen_spot = SpotLight3D.new()
	_kitchen_spot.position = Vector3(-2.55, 2.82, -1.10)
	_kitchen_spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_kitchen_spot.light_color = Color(0.76, 0.94, 0.88)
	_kitchen_spot.light_energy = 2.4
	_kitchen_spot.spot_range = 6.2
	_kitchen_spot.spot_angle = 66.0
	_kitchen_spot.spot_attenuation = 1.15
	_kitchen_spot.shadow_enabled = false
	_world_root.add_child(_kitchen_spot)

	# 3. Single lightweight shadow-casting moonlight beam through the North-East window (1 shadow pass total)
	var win_spot := SpotLight3D.new()
	win_spot.position = Vector3(2.15, 2.05, -3.55)
	win_spot.rotation_degrees = Vector3(-26.0, 180.0, 0.0)
	win_spot.light_color = Color(0.42, 0.62, 0.98)
	win_spot.light_energy = 3.1
	win_spot.spot_range = 8.5
	win_spot.spot_angle = 48.0
	win_spot.shadow_enabled = true
	win_spot.shadow_bias = 0.04
	_world_root.add_child(win_spot)

	# 4. Subtle pale CRT glow off the old TV (unshadowed)
	_tv_glow = OmniLight3D.new()
	_tv_glow.position = Vector3(-2.42, 1.12, 2.40)
	_tv_glow.light_color = Color(0.46, 0.68, 0.82)
	_tv_glow.light_energy = 0.45
	_tv_glow.omni_range = 2.8
	_world_root.add_child(_tv_glow)

	_build_architecture()
	_build_furniture_and_interactables()
	_build_player_controller()
	_build_hud()

func _load_tex_safe(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _flat_tex_cache.has(res_path):
		return _flat_tex_cache[res_path]
	if ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			_flat_tex_cache[res_path] = t
			return t
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null:
			img.generate_mipmaps()
			var itex := ImageTexture.create_from_image(img)
			_flat_tex_cache[res_path] = itex
			return itex
	return null

func _make_pbr_mat(diff_path: String, rough_path: String, tint: Color, uv_scale: Vector3, rough_val: float = 0.86, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = rough_val
	mat.metallic = metallic
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.uv1_scale = uv_scale
	var diff_t := _load_tex_safe(diff_path)
	if diff_t != null:
		mat.albedo_texture = diff_t
	var rough_t := _load_tex_safe(rough_path)
	if rough_t != null:
		mat.roughness_texture = rough_t
		mat.roughness = 1.0
	return mat

func _build_architecture() -> void:
	var hw := ROOM_W * 0.5
	var hd := ROOM_D * 0.5

	var floor_mat := _make_pbr_mat(FLAT_TEX + "wood_floor_worn_diff_1k.jpg", "", Color(0.86, 0.82, 0.78), Vector3(3.6, 3.2, 1.0), 0.78)
	var kitchen_floor_mat := _make_pbr_mat(FLAT_TEX + "tiled_floor_001_diffuse_1k.jpg", FLAT_TEX + "tiled_floor_001_rough_1k.jpg", Color(0.82, 0.85, 0.86), Vector3(2.6, 4.4, 1.0), 0.65)
	var wall_plaster_mat := _make_pbr_mat(FLAT_TEX + "worn_plaster_wall_diff_1k.jpg", "", Color(0.80, 0.78, 0.74), Vector3(3.2, 1.6, 1.0), 0.92)
	var wallpaper_mat := _make_pbr_mat(FLAT_TEX + "decrepit_wallpaper_diff_1k.jpg", "", Color(0.76, 0.74, 0.68), Vector3(3.6, 1.6, 1.0), 0.94)
	var ceil_mat := _make_pbr_mat(FLAT_TEX + "ceiling_interior_diff_1k.jpg", "", Color(0.74, 0.73, 0.70), Vector3(3.5, 3.5, 1.0), 0.95)
	var rug_mat := _make_pbr_mat(FLAT_TEX + "dirty_carpet_diff_1k.jpg", "", Color(0.72, 0.66, 0.60), Vector3(2.2, 1.6, 1.0), 0.96)
	var trim_col := Color(0.18, 0.13, 0.09)

	# Worn hardwood floor, retro kitchenette tile inset, living room worn carpet rug, & plaster ceiling
	_add_mat_box(Vector3(0, -0.08, 0), Vector3(ROOM_W + 0.3, 0.16, ROOM_D + 0.3), floor_mat)
	_add_mat_box(Vector3(-2.60, 0.004, -1.15), Vector3(2.35, 0.008, 4.25), kitchen_floor_mat)
	_add_mat_box(Vector3(-0.65, 0.007, 1.45), Vector3(2.55, 0.014, 1.85), rug_mat)
	_add_mat_box(Vector3(0, ROOM_H + 0.08, 0), Vector3(ROOM_W + 0.3, 0.16, ROOM_D + 0.3), ceil_mat)

	# Four perimeter walls (aged plaster + decrepit wallpaper accent on South/East walls)
	_add_mat_box(Vector3(0, ROOM_H * 0.5, -hd - 0.08), Vector3(ROOM_W + 0.3, ROOM_H, 0.16), wall_plaster_mat)
	_add_mat_box(Vector3(0, ROOM_H * 0.5, hd + 0.08), Vector3(ROOM_W + 0.3, ROOM_H, 0.16), wallpaper_mat)
	_add_mat_box(Vector3(-hw - 0.08, ROOM_H * 0.5, 0), Vector3(0.16, ROOM_H, ROOM_D + 0.3), wall_plaster_mat)
	_add_mat_box(Vector3(hw + 0.08, ROOM_H * 0.5, 0), Vector3(0.16, ROOM_H, ROOM_D + 0.3), wallpaper_mat)

	# Baseboards & ceiling crown molding for realistic architectural framing
	_add_visual_box(Vector3(0, 0.065, -hd + 0.02), Vector3(ROOM_W, 0.13, 0.04), trim_col, 0.72)
	_add_visual_box(Vector3(0, 0.065, hd - 0.02), Vector3(ROOM_W, 0.13, 0.04), trim_col, 0.72)
	_add_visual_box(Vector3(-hw + 0.02, 0.065, 0), Vector3(0.04, 0.13, ROOM_D), trim_col, 0.72)
	_add_visual_box(Vector3(hw - 0.02, 0.065, 0), Vector3(0.04, 0.13, ROOM_D), trim_col, 0.72)

	var crown_col := Color(0.56, 0.54, 0.50)
	_add_visual_box(Vector3(0, ROOM_H - 0.045, -hd + 0.025), Vector3(ROOM_W, 0.09, 0.05), crown_col, 0.88)
	_add_visual_box(Vector3(0, ROOM_H - 0.045, hd - 0.025), Vector3(ROOM_W, 0.09, 0.05), crown_col, 0.88)
	_add_visual_box(Vector3(-hw + 0.025, ROOM_H - 0.045, 0), Vector3(0.05, 0.09, ROOM_D), crown_col, 0.88)
	_add_visual_box(Vector3(hw - 0.025, ROOM_H - 0.045, 0), Vector3(0.05, 0.09, ROOM_D), crown_col, 0.88)

	# Kitchenette partition wall + overhead archway lintel beam (liminal hallway threshold)
	_add_mat_box(Vector3(-1.42, ROOM_H * 0.5, -2.08), Vector3(0.16, ROOM_H, 2.38), wall_plaster_mat)
	_add_visual_box(Vector3(-1.42, 0.065, -2.08), Vector3(0.19, 0.13, 2.40), trim_col, 0.72)
	_add_mat_box(Vector3(-1.42, 2.58, 0.05), Vector3(0.18, 0.74, 1.95), wall_plaster_mat) # Overhead doorway header
	_add_xz_collider(Vector3(-1.42, 0.0, -2.08), Vector2(0.22, 2.42))

	# Front Door assembly on North wall (uses downloaded flat/apartment_door.glb if present, else detailed paneled door)
	if _spawn_fitted_prop(FLAT_MODELS + "apartment_door.glb", Vector3(0.0, 0.0, -hd + 0.06), Vector3(0, 0, 0), 2.22, 1.3):
		_front_door_node = _last_spawned_node
		if _front_door_node != null:
			_front_door_base_pos = _front_door_node.position
	else:
		_build_detailed_front_door(Vector3(0.0, 0.0, -hd + 0.04))

	# Recessed Night Window on North-East wall with wooden mullions + foggy outside void
	_build_liminal_window(Vector3(2.15, 1.62, -hd + 0.04))

func _build_detailed_front_door(pos: Vector3) -> void:
	var frame_col := Color(0.16, 0.11, 0.08)
	var door_col := Color(0.24, 0.16, 0.11)
	var panel_col := Color(0.20, 0.13, 0.09)
	var brass_col := Color(0.72, 0.58, 0.24)
	# Outer frame jambs + header
	_add_visual_box(pos + Vector3(-0.56, 1.12, 0.02), Vector3(0.10, 2.24, 0.10), frame_col, 0.72)
	_add_visual_box(pos + Vector3(0.56, 1.12, 0.02), Vector3(0.10, 2.24, 0.10), frame_col, 0.72)
	_add_visual_box(pos + Vector3(0.0, 2.21, 0.02), Vector3(1.22, 0.10, 0.10), frame_col, 0.72)
	# Door slab + upper/lower recessed trim panels
	var door_slab := _add_visual_box(pos + Vector3(0.0, 1.09, 0.02), Vector3(1.02, 2.16, 0.06), door_col, 0.68)
	_front_door_node = door_slab
	_front_door_base_pos = door_slab.position
	_add_visual_box(pos + Vector3(0.0, 1.56, 0.055), Vector3(0.68, 0.74, 0.02), panel_col, 0.74)
	_add_visual_box(pos + Vector3(0.0, 0.62, 0.055), Vector3(0.68, 0.70, 0.02), panel_col, 0.74)
	# Brass knob, deadbolt, peephole, metal threshold & worn doormat
	_add_visual_box(pos + Vector3(0.39, 1.02, 0.08), Vector3(0.065, 0.055, 0.065), brass_col, 0.28, 0.85)
	_add_visual_box(pos + Vector3(0.39, 1.16, 0.065), Vector3(0.045, 0.045, 0.03), brass_col, 0.30, 0.85)
	_add_visual_box(pos + Vector3(0.0, 1.58, 0.068), Vector3(0.03, 0.03, 0.02), brass_col, 0.25, 0.90)
	_add_visual_box(pos + Vector3(0.0, 0.012, 0.04), Vector3(1.12, 0.024, 0.12), Color(0.32, 0.30, 0.28), 0.4, 0.7)
	_add_visual_box(pos + Vector3(0.0, 0.012, 0.56), Vector3(1.06, 0.022, 0.62), Color(0.22, 0.17, 0.13), 0.96)

func _build_liminal_window(pos: Vector3) -> void:
	var frame_col := Color(0.20, 0.16, 0.13)
	var sill_col := Color(0.30, 0.25, 0.20)
	var drape_col := Color(0.22, 0.24, 0.28)
	var rod_col := Color(0.14, 0.13, 0.12)
	# Outer frame surround + deep wooden window sill
	_add_visual_box(pos + Vector3(0.0, 0.66, 0.04), Vector3(1.68, 0.10, 0.14), frame_col, 0.78)
	_add_visual_box(pos + Vector3(-0.79, 0.0, 0.04), Vector3(0.10, 1.32, 0.14), frame_col, 0.78)
	_add_visual_box(pos + Vector3(0.79, 0.0, 0.04), Vector3(0.10, 1.32, 0.14), frame_col, 0.78)
	_add_visual_box(pos + Vector3(0.0, -0.66, 0.14), Vector3(1.74, 0.08, 0.34), sill_col, 0.76)
	_add_xz_collider(Vector3(pos.x, 0.0, pos.z + 0.14), Vector2(1.74, 0.38))
	# Deep night sky backdrop + distant apartment block silhouettes & warm lit windows (no flat glowing blue slab)
	_add_emissive_box(pos + Vector3(0.0, 0.0, -0.02), Vector3(1.48, 1.24, 0.02), Color(0.02, 0.03, 0.06), Color(0.05, 0.08, 0.15), 0.55)
	_add_visual_box(pos + Vector3(-0.42, -0.22, -0.005), Vector3(0.46, 0.78, 0.015), Color(0.03, 0.035, 0.05), 0.95)
	_add_visual_box(pos + Vector3(0.34, -0.14, -0.005), Vector3(0.56, 0.94, 0.015), Color(0.025, 0.03, 0.045), 0.95)
	_add_emissive_box(pos + Vector3(-0.48, -0.06, 0.005), Vector3(0.08, 0.10, 0.01), Color(0.9, 0.75, 0.4), Color(1.0, 0.82, 0.45), 1.4)
	_add_emissive_box(pos + Vector3(0.28, 0.08, 0.005), Vector3(0.09, 0.11, 0.01), Color(0.75, 0.85, 0.95), Color(0.65, 0.82, 1.0), 1.1)
	_add_emissive_box(pos + Vector3(0.46, -0.24, 0.005), Vector3(0.08, 0.10, 0.01), Color(0.9, 0.70, 0.35), Color(1.0, 0.76, 0.38), 1.3)
	# Wooden cross-mullions
	_add_visual_box(pos + Vector3(0.0, 0.0, 0.045), Vector3(0.055, 1.22, 0.05), frame_col, 0.78)
	_add_visual_box(pos + Vector3(0.0, 0.16, 0.045), Vector3(1.48, 0.045, 0.05), frame_col, 0.78)
	# Curtain rod + side drapes
	_add_visual_box(pos + Vector3(0.0, 0.80, 0.13), Vector3(2.04, 0.035, 0.035), rod_col, 0.45, 0.70)
	_add_visual_box(pos + Vector3(-0.88, -0.04, 0.13), Vector3(0.24, 1.64, 0.07), drape_col, 0.95)
	_add_visual_box(pos + Vector3(0.88, -0.04, 0.13), Vector3(0.24, 1.64, 0.07), drape_col, 0.95)

func _build_detailed_retro_fridge(pos: Vector3) -> void:
	# Multi-part realistic aged enamel refrigerator (auto-replaced if flat/fridge.glb is added later)
	var body_col := Color(0.74, 0.74, 0.69)
	var door_col := Color(0.78, 0.77, 0.72)
	var seam_col := Color(0.16, 0.16, 0.17)
	var chrome_col := Color(0.76, 0.78, 0.80)
	_add_visual_box(pos + Vector3(0.0, 0.94, 0.0), Vector3(0.74, 1.88, 0.76), body_col, 0.42, 0.15)
	# Dark rubber gasket gap
	_add_visual_box(pos + Vector3(0.36, 0.94, 0.0), Vector3(0.04, 1.84, 0.73), seam_col, 0.85)
	# Upper freezer door + lower main door
	_add_visual_box(pos + Vector3(0.40, 1.56, 0.0), Vector3(0.055, 0.56, 0.74), door_col, 0.36, 0.18)
	_add_visual_box(pos + Vector3(0.40, 0.66, 0.0), Vector3(0.055, 1.18, 0.74), door_col, 0.36, 0.18)
	# Chrome handles
	_add_visual_box(pos + Vector3(0.45, 1.48, 0.27), Vector3(0.04, 0.24, 0.03), chrome_col, 0.22, 0.88)
	_add_visual_box(pos + Vector3(0.45, 1.00, 0.27), Vector3(0.04, 0.42, 0.03), chrome_col, 0.22, 0.88)
	# Bottom condenser vent grille
	_add_visual_box(pos + Vector3(0.39, 0.05, 0.0), Vector3(0.04, 0.10, 0.68), Color(0.20, 0.20, 0.21), 0.7)

func _build_furniture_and_interactables() -> void:
	# --- Ceiling Light Fixtures ---
	_spawn_fitted_prop(FLAT_MODELS + "modern_ceiling_lamp_01.glb", Vector3(0.35, 2.52, 0.35), Vector3(0, 0, 0), 0.44, 0.55)
	_spawn_fitted_prop(SHARED_MODELS + "mounted_fluorescent_lights.glb", Vector3(-2.55, 2.86, -1.10), Vector3(0, 90, 0), 0.10, 1.35)

	# --- Entryway Liminal Details ---
	_spawn_fitted_prop(FLAT_MODELS + "power_box_01.glb", Vector3(-0.98, 1.52, -3.22), Vector3(0, 0, 0), 0.46, 0.42)
	_spawn_fitted_prop(SHARED_MODELS + "wall_clock.glb", Vector3(0.0, 2.40, -3.22), Vector3(0, 0, 0), 0.36, 0.40)

	# --- Kitchenette (West alcove, behind partition) ---
	var fridge_node: Node3D = null
	if _spawn_fitted_prop(FLAT_MODELS + "fridge.glb", Vector3(-3.28, 0.0, -2.62), Vector3(0, 90, 0), 1.90, 0.90):
		fridge_node = _last_spawned_node
	else:
		_build_detailed_retro_fridge(Vector3(-3.28, 0.0, -2.62))
	_add_xz_collider(Vector3(-3.28, 0.0, -2.62), Vector2(0.92, 0.90))

	_spawn_fitted_prop(FLAT_MODELS + "electric_stove.glb", Vector3(-3.30, 0.0, -1.45), Vector3(0, 90, 0), 0.92, 0.88)
	var stove_top := _last_prop_top_y
	var coffee_node: Node3D = null
	if _spawn_fitted_prop(FLAT_MODELS + "pot_enamel_01.glb", Vector3(-3.28, stove_top - 0.015, -1.42), Vector3(0, 35, 0), 0.28, 0.36, false):
		coffee_node = _last_spawned_node
	var coffee_pos := Vector3(-3.28, stove_top + 0.14, -1.42)
	_spawn_fitted_prop(FLAT_MODELS + "painted_wooden_cabinet.glb", Vector3(-3.30, 0.0, -0.25), Vector3(0, 90, 0), 0.92, 1.15)
	var cab_top := _last_prop_top_y
	_spawn_fitted_prop(SHARED_MODELS + "russian_food_cans_01.glb", Vector3(-3.24, cab_top - 0.01, -0.35), Vector3(0, 20, 0), 0.16, 0.35, false)
	_spawn_fitted_prop(FLAT_MODELS + "metal_trash_can.glb", Vector3(-3.30, 0.0, 0.72), Vector3(0, 15, 0), 0.56, 0.46, false)
	_spawn_fitted_prop(SHARED_MODELS + "trashbag.glb", Vector3(-2.65, 0.0, -2.90), Vector3(0, 40, 0), 0.52, 0.50, false)
	_add_xz_collider(Vector3(-3.30, 0.0, -0.55), Vector2(0.92, 2.85))

	# --- Living Room Area (South-West / Center) ---
	_spawn_fitted_prop(FLAT_MODELS + "sofa_02.glb", Vector3(-0.65, 0.0, 2.62), Vector3(0, 180, 0), 0.88, 2.15)
	_add_xz_collider(Vector3(-0.65, 0.0, 2.62), Vector2(2.15, 0.98))

	_spawn_fitted_prop(FLAT_MODELS + "modern_coffee_table_01.glb", Vector3(-0.65, 0.0, 1.42), Vector3(0, 0, 0), 0.46, 1.18)
	var ctable_top := _last_prop_top_y
	_spawn_fitted_prop(SHARED_MODELS + "binder_notebook.glb", Vector3(-0.55, ctable_top - 0.01, 1.40), Vector3(0, -18, 0), 0.06, 0.32, false)
	_add_xz_collider(Vector3(-0.65, 0.0, 1.42), Vector2(1.18, 0.68))

	_spawn_fitted_prop(FLAT_MODELS + "drawer_cabinet.glb", Vector3(-3.08, 0.0, 2.40), Vector3(0, 90, 0), 0.86, 1.10)
	var tv_stand_top := _last_prop_top_y
	_spawn_fitted_prop(SHARED_MODELS + "Television_01.glb", Vector3(-3.05, tv_stand_top - 0.01, 2.40), Vector3(0, 108, 0), 0.54, 0.72)
	_add_xz_collider(Vector3(-3.08, 0.0, 2.40), Vector2(0.95, 1.15))

	_spawn_fitted_prop(FLAT_MODELS + "hanging_picture_frame_01.glb", Vector3(-0.65, 1.62, 3.22), Vector3(0, 180, 0), 0.68, 0.92, false)

	# --- Work Table (South-East, 2x bigger): laptop rests flush on the tabletop with live game screen ---
	_spawn_fitted_prop(SHARED_MODELS + "WoodenTable_01.glb", Vector3(1.52, 0.0, 2.55), Vector3(0, 0, 0), 1.08, 2.90)
	var desk_top := _last_prop_top_y
	_add_xz_collider(Vector3(1.52, 0.0, 2.55), Vector2(2.40, 1.30))
	_spawn_fitted_prop(SHARED_MODELS + "WoodenChair_01.glb", Vector3(1.52, 0.0, 1.62), Vector3(0, 16, 0), 1.30, 1.24)
	_add_xz_collider(Vector3(1.52, 0.0, 1.62), Vector2(0.85, 0.85))
	var laptop_node: Node3D = null
	if _spawn_fitted_prop(SHARED_MODELS + "classic_laptop.glb", Vector3(1.52, desk_top - 0.02, 2.48), Vector3(0, 180, 0), 0.36, 0.52, false):
		laptop_node = _last_spawned_node
	var laptop_aabb := _last_prop_world_aabb
	if laptop_aabb.size.length() < 0.05:
		laptop_aabb = AABB(Vector3(1.24, desk_top - 0.02, 2.24), Vector3(0.56, 0.38, 0.48))

	# Live game state screen overlay on the open laptop lid
	var scr_quad := MeshInstance3D.new()
	scr_quad.name = "LaptopLiveScreen"
	var qm := QuadMesh.new()
	qm.size = Vector2(0.42, 0.27)
	scr_quad.mesh = qm
	_laptop_screen_mat = StandardMaterial3D.new()
	_laptop_screen_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laptop_screen_mat.albedo_color = Color(0.95, 1.0, 0.95)
	_laptop_screen_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	scr_quad.material_override = _laptop_screen_mat
	scr_quad.position = Vector3(1.52, desk_top + 0.19, 2.63)
	scr_quad.rotation_degrees = Vector3(-12.0, 180.0, 0.0)
	_world_root.add_child(scr_quad)

	# --- Sleeping Corner & Tablet Charger (East Wall) ---
	_spawn_fitted_prop(FLAT_MODELS + "vintage_day_bed.glb", Vector3(2.85, 0.0, -0.45), Vector3(0, -90, 0), 0.86, 2.10)
	_add_xz_collider(Vector3(2.85, 0.0, -0.45), Vector2(1.45, 2.15))

	_spawn_fitted_prop(SHARED_MODELS + "wooden_bookshelf_worn.glb", Vector3(3.38, 0.0, -2.18), Vector3(0, -90, 0), 1.92, 1.10)
	_add_xz_collider(Vector3(3.38, 0.0, -2.18), Vector2(0.68, 1.14))

	# Nightstand + Alarm Clock + Glowing Tablet Charger Dock (East-South)
	_spawn_fitted_prop(FLAT_MODELS + "ClassicNightstand_01.glb", Vector3(3.26, 0.0, 1.62), Vector3(0, -90, 0), 0.74, 0.72)
	var ns_top := _last_prop_top_y
	_add_xz_collider(Vector3(3.26, 0.0, 1.62), Vector2(0.76, 0.76))
	_spawn_fitted_prop(FLAT_MODELS + "alarm_clock_01.glb", Vector3(3.32, ns_top - 0.01, 1.38), Vector3(0, -70, 0), 0.14, 0.18, false)
	var charger_node := _add_emissive_box(Vector3(3.16, ns_top + 0.015, 1.72), Vector3(0.28, 0.045, 0.22), Color(0.12, 0.18, 0.20), Color(0.16, 0.85, 0.68), 1.45)
	_charger_glow = OmniLight3D.new()
	_charger_glow.position = Vector3(3.04, ns_top + 0.28, 1.72)
	_charger_glow.light_color = Color(0.22, 0.92, 0.72)
	_charger_glow.light_energy = 0.62
	_charger_glow.omni_range = 2.4
	_world_root.add_child(_charger_glow)

	# Window Plant on the Window Sill (North-East)
	var plant_node: Node3D = null
	if _spawn_fitted_prop(SHARED_MODELS + "potted_plant_01.glb", Vector3(2.15, 1.00, -3.10), Vector3(0, 20, 0), 0.56, 0.52):
		plant_node = _last_spawned_node

	_interactables = [
		{"id": "fridge", "pos": Vector3(-2.70, 1.1, -2.62), "radius": 2.25, "node": fridge_node},
		{"id": "coffee", "pos": coffee_pos, "radius": 2.25, "node": coffee_node},
		{"id": "plant", "pos": Vector3(2.15, 1.2, -2.85), "radius": 2.25, "node": plant_node},
		{"id": "phone", "pos": Vector3(1.52, desk_top + 0.16, 2.48), "radius": 2.45, "node": laptop_node},
		{"id": "charger", "pos": Vector3(3.16, ns_top + 0.05, 1.72), "radius": 2.25, "node": charger_node},
		{"id": "front_door", "pos": Vector3(0.0, 1.1, -3.18), "radius": 2.15, "node": null},
	]

	# Silhouette outline material applied directly over the hovered object's 3D meshes
	_hover_outline_mat = StandardMaterial3D.new()
	_hover_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hover_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	_hover_outline_mat.grow = true
	_hover_outline_mat.grow_amount = 0.016
	_hover_outline_mat.albedo_color = Color(0.25, 1.0, 0.45, 1.0)

func _apply_fov_setting() -> void:
	if _cam == null:
		return
	var st := get_node_or_null("/root/Settings")
	_cam.fov = FLAT_BASE_FOV + (float(st.fov) - float(st.FOV_DEFAULT) if st != null else 0.0)

func _build_player_controller() -> void:
	_player = Node3D.new()
	_player.position = Vector3(0.0, 0.0, 0.15)
	_world_root.add_child(_player)

	_cam = Camera3D.new()
	_apply_fov_setting()
	var st := get_node_or_null("/root/Settings")
	if st != null:
		st.settings_changed.connect(_apply_fov_setting)
	_cam.position = Vector3(0.0, EYE_HEIGHT, 0.0)
	_player.add_child(_cam)
	_cam.make_current()

func _build_hud() -> void:
	var font := load("res://assets/fonts/consolab.ttf") as Font
	_hud_lbl = Label.new()
	_hud_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hud_lbl.offset_left = 16.0
	_hud_lbl.offset_top = 12.0
	_hud_lbl.offset_right = -240.0
	_hud_lbl.offset_bottom = 44.0
	_hud_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font: _hud_lbl.add_theme_font_override("font", font)
	_hud_lbl.add_theme_font_size_override("font_size", 14)
	_hud_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 0.90))
	_hud_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_hud_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_hud_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_hud_lbl.visible = false
	add_child(_hud_lbl)

	_tasks_lbl = Label.new()
	_tasks_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tasks_lbl.offset_left = -235.0
	_tasks_lbl.offset_top = 12.0
	_tasks_lbl.offset_right = -14.0
	_tasks_lbl.offset_bottom = 140.0
	_tasks_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tasks_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font: _tasks_lbl.add_theme_font_override("font", font)
	_tasks_lbl.add_theme_font_size_override("font_size", 12)
	_tasks_lbl.add_theme_color_override("font_color", Color(0.78, 0.90, 0.86))
	_tasks_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_tasks_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_tasks_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_tasks_lbl.visible = false
	add_child(_tasks_lbl)

	_crosshair_lbl = Label.new()
	_crosshair_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair_lbl.offset_left = -12.0
	_crosshair_lbl.offset_top = -12.0
	_crosshair_lbl.offset_right = 12.0
	_crosshair_lbl.offset_bottom = 12.0
	_crosshair_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair_lbl.text = "+"
	_crosshair_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font: _crosshair_lbl.add_theme_font_override("font", font)
	_crosshair_lbl.add_theme_font_size_override("font_size", 18)
	add_child(_crosshair_lbl)

	_msg_lbl = Label.new()
	_msg_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_msg_lbl.offset_left = 18.0
	_msg_lbl.offset_top = -72.0
	_msg_lbl.offset_right = -18.0
	_msg_lbl.offset_bottom = -14.0
	_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_msg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font: _msg_lbl.add_theme_font_override("font", font)
	_msg_lbl.add_theme_font_size_override("font_size", 15)
	_msg_lbl.add_theme_color_override("font_color", Color(0.85, 1.0, 0.88))
	_msg_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_msg_lbl.add_theme_constant_override("shadow_offset_x", 1)
	_msg_lbl.add_theme_constant_override("shadow_offset_y", 1)
	_msg_lbl.visible = false
	add_child(_msg_lbl)

func _strip_embedded_physics(node: Node, cast_shadows: bool = true) -> void:
	for ch in node.get_children():
		if ch is CollisionObject3D or ch is CollisionShape3D:
			ch.queue_free()
			continue
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if mi.mesh:
				for s_idx in range(mi.mesh.get_surface_count()):
					var src_mat := mi.get_active_material(s_idx)
					if src_mat is BaseMaterial3D:
						var dup := src_mat.duplicate() as BaseMaterial3D
						dup.roughness = clampf(dup.roughness, 0.52, 0.94)
						dup.albedo_color = dup.albedo_color.lerp(Color(0.84, 0.80, 0.74), 0.14)
						mi.set_surface_override_material(s_idx, dup)
		_strip_embedded_physics(ch, cast_shadows)

func _compute_local_aabb(root: Node3D) -> AABB:
	var combined := AABB()
	var has_any := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh:
				var aabb := mi.mesh.get_aabb()
				var cur := mi.get_parent()
				var full_xf := mi.transform
				while cur != null and cur != root and cur is Node3D:
					full_xf = (cur as Node3D).transform * full_xf
					cur = cur.get_parent()
				var world_aabb := full_xf * aabb
				if not has_any:
					combined = world_aabb
					has_any = true
				else:
					combined = combined.merge(world_aabb)
		for ch in n.get_children():
			stack.append(ch)
	return combined

func _spawn_fitted_prop(res_path: String, pos: Vector3, rot_deg: Vector3, target_h: float, max_horiz: float = 99.0, cast_shadows: bool = true) -> bool:
	_last_prop_top_y = pos.y + target_h
	_last_spawned_node = null
	if not ResourceLoader.exists(res_path):
		return false
	var packed: PackedScene = _flat_scene_cache.get(res_path, null) as PackedScene
	if packed == null:
		packed = load(res_path) as PackedScene
		if packed != null:
			_flat_scene_cache[res_path] = packed
	if packed == null:
		return false
	var inst := packed.instantiate() as Node3D
	if inst == null:
		return false
	_strip_embedded_physics(inst, cast_shadows)
	inst.rotation_degrees = rot_deg
	_world_root.add_child(inst)
	_last_spawned_node = inst

	var aabb := _compute_local_aabb(inst)
	if aabb.size.y > 0.001:
		var s := target_h / aabb.size.y
		var horiz := maxf(aabb.size.x, aabb.size.z)
		if max_horiz < 90.0 and horiz * s > max_horiz and horiz > 0.001:
			s = minf(s, max_horiz / horiz)
		inst.scale = Vector3(s, s, s)
		inst.position = Vector3(pos.x, pos.y - aabb.position.y * s, pos.z)
		_last_prop_top_y = inst.position.y + aabb.end.y * s
		_last_prop_world_aabb = inst.transform * aabb
	else:
		inst.position = pos
		_last_prop_world_aabb = AABB()
	return true

func _add_mat_box(pos: Vector3, sz: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_world_root.add_child(mi)
	return mi

func _add_visual_box(pos: Vector3, sz: Vector3, col: Color, rough: float = 0.85, metallic: float = 0.0) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.metallic = metallic
	return _add_mat_box(pos, sz, mat)

func _add_emissive_box(pos: Vector3, sz: Vector3, col: Color, emit_col: Color, energy: float) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = emit_col
	mat.emission_energy_multiplier = energy
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	_world_root.add_child(mi)
	return mi

func _add_xz_collider(center: Vector3, xz_size: Vector2) -> void:
	_colliders.append(Rect2(center.x - xz_size.x * 0.5, center.z - xz_size.y * 0.5, xz_size.x, xz_size.y))

func _toggle_world_overlays(entering: bool) -> void:
	if not is_inside_tree():
		return
	var names := ["Room3DContainer", "RoomStage2D"]
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if entering:
		_prev_vis.clear()
		for n in names:
			var ctrl := get_tree().root.find_child(n, true, false) as Control
			if ctrl:
				_prev_vis[n] = ctrl.visible
				ctrl.visible = false
		if tab and tab.has_method("play_put_away"):
			tab.play_put_away(0.32)
		else:
			var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
			if tab_cont:
				_prev_vis["Tablet3DContainer"] = tab_cont.visible
				tab_cont.visible = false
	else:
		for n in names:
			var ctrl := get_tree().root.find_child(n, true, false) as Control
			if ctrl and _prev_vis.has(n):
				ctrl.visible = bool(_prev_vis[n])
		if tab and tab.has_method("play_bring_back"):
			tab.play_bring_back(0.34)
		elif _prev_vis.has("Tablet3DContainer"):
			var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
			if tab_cont:
				tab_cont.visible = bool(_prev_vis["Tablet3DContainer"])
		_prev_vis.clear()

func _refresh_tasks_hud() -> void:
	if _tasks_lbl == null:
		return
	var f_mark := "[x]" if _done_tasks.has("fridge") else "[ ]"
	var p_mark := "[x]" if _done_tasks.has("plant") else "[ ]"
	var c_mark := "[x]" if _done_tasks.has("charger") else "[ ]"
	_tasks_lbl.text = "%s Fridge (+HP/Needs)\n%s Plant (+2 ATK)\n%s Charger (+4 Limit)\n[>] Click Laptop -> Return" % [f_mark, p_mark, c_mark]

func _sync_laptop_live_screen() -> void:
	if _laptop_screen_mat == null or not is_inside_tree():
		return
	var r3d_vp := get_tree().root.find_child("Room3DViewport", true, false) as SubViewport
	var tab_vp := get_tree().root.find_child("Tablet3DViewport", true, false) as SubViewport
	if r3d_vp != null and r3d_vp.get_texture() != null:
		_laptop_screen_mat.albedo_texture = r3d_vp.get_texture()
	elif tab_vp != null and tab_vp.get_texture() != null:
		_laptop_screen_mat.albedo_texture = tab_vp.get_texture()

func enter_flat() -> void:
	_ensure_built()
	_active = true
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_apply_full_rect(self)
	if _vp_cont != null:
		_apply_full_rect(_vp_cont)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control if is_inside_tree() else null
	move_to_front()
	if tab_cont != null and tab_cont.get_parent() == get_parent():
		tab_cont.move_to_front()
	# Wake up right beside the laptop desk with clear room ahead (-Z)
	if _player != null:
		_player.position = Vector3(1.52, 0.0, 1.02)
	if _cam != null:
		_cam.make_current()
	_yaw = 0.0
	_pitch = -6.0
	_bob_time = 0.0
	_set_node_outline(_outlined_node, false)
	_outlined_node = null
	_last_outline_id = ""
	_done_tasks.clear()
	_refresh_tasks_hud()
	_sync_laptop_live_screen()
	_toggle_world_overlays(true)
	if _vp_cont != null:
		if _vp_cont.is_inside_tree():
			_vp_cont.grab_focus()
	elif is_inside_tree():
		grab_focus()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	var rs := _get_rs()
	var loop_n := int(rs.loop_count) if rs else 1
	var outcome := str(rs.last_loop_outcome) if rs else "first_boot"
	if _msg_lbl != null:
		if outcome == "final_boss_victory":
			_msg_lbl.text = "DEMO COMPLETE. Click the laptop to dive back in."
		else:
			_msg_lbl.text = "You push back from your PC. Click the laptop to go back in."
	_ending_active = false
	if _ending_overlay != null and is_instance_valid(_ending_overlay):
		_ending_overlay.visible = false
	_start_flat_phone_call()
	_play_stand_up_from_pc()
	var am := _get_am()
	if am and am.has_method("play_music"):
		am.play_music("flat_ambient", 0.5, true)

func _start_flat_phone_call() -> void:
	_call_active = true
	var rs := _get_rs()
	var idx := (int(rs.loop_count) if rs != null else 0) % FLAT_CALLERS.size()
	_current_caller = FLAT_CALLERS[idx]
	if _msg_lbl != null:
		_msg_lbl.text = str(_current_caller.get("ring", "Phone is ringing..."))

func _resolve_flat_phone_call(answered: bool) -> void:
	if not _call_active:
		return
	_call_active = false
	var cid := str(_current_caller.get("id", ""))
	var rs := _get_rs()
	if not answered and cid == "mom" and rs != null:
		rs.emma_calls_declined = int(rs.get("emma_calls_declined")) + 1
		if rs.has_method("save_profile"):
			rs.save_profile()
	if _msg_lbl != null:
		_msg_lbl.text = str(_current_caller.get("answer" if answered else "decline", ""))
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("key_enter" if answered else "bad_command", 0.04)

func _shake_front_door() -> void:
	if _front_door_node == null or not is_instance_valid(_front_door_node):
		return
	var base := _front_door_base_pos
	var tw := create_tween()
	tw.tween_property(_front_door_node, "position", base + Vector3(0.0, 0.0, 0.06), 0.05)
	tw.tween_property(_front_door_node, "position", base + Vector3(0.0, 0.0, -0.02), 0.06)
	tw.tween_property(_front_door_node, "position", base + Vector3(0.0, 0.0, 0.03), 0.05)
	tw.tween_property(_front_door_node, "position", base, 0.07)

func enter_flat_demo_ending() -> void:
	enter_flat()
	_call_active = false
	_ending_active = true
	var am := _get_am()
	if am and am.has_method("stop_music"):
		am.stop_music()
	if _msg_lbl != null:
		_msg_lbl.text = "You slam the laptop shut and push away from the desk."
	var tw := create_tween()
	tw.tween_interval(1.45)
	# Heavy approaching stomps outside the apartment door
	for _i in range(3):
		tw.tween_callback(func() -> void:
			var a := _get_am()
			if a and a.has_method("play_sfx"):
				a.play_sfx("footstep", 0.02, 0.0, 1.35)
		)
		tw.tween_interval(0.52)
	# Turn camera directly toward the North front door
	tw.tween_callback(func() -> void:
		_standing_up = true
		if _msg_lbl != null:
			_msg_lbl.text = "..."
	)
	if _cam != null:
		var door_target := Vector3(0.0, 1.25, -ROOM_D * 0.5 + 0.06)
		if _front_door_node != null and is_instance_valid(_front_door_node):
			door_target = Vector3(_front_door_node.position.x, 1.25, _front_door_node.position.z)
		var cam_world := (_player.position if _player != null else Vector3.ZERO) + Vector3(0.0, EYE_HEIGHT, 0.0)
		var to_door := (door_target - cam_world).normalized()
		var target_yaw := rad_to_deg(atan2(-to_door.x, -to_door.z))
		var target_pitch := rad_to_deg(asin(clampf(to_door.y, -0.95, 0.95)))
		tw.tween_property(_cam, "rotation_degrees", Vector3(target_pitch, target_yaw, 0.0), 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Three loud knocks with visible 3D front-door shake
	for _k in range(3):
		tw.tween_callback(func() -> void:
			_shake_front_door()
			var a := _get_am()
			if a and a.has_method("play_sfx"):
				a.play_sfx("door_open", 0.02, 0.22, 1.5)
		)
		tw.tween_interval(0.42)
	tw.tween_interval(0.55)
	tw.tween_callback(_show_demo_end_card)

func _show_demo_end_card() -> void:
	var am := _get_am()
	if am and am.has_method("play_music"):
		am.play_music("ending_credits", 0.6, true)
	if _ending_overlay == null or not is_instance_valid(_ending_overlay):
		_ending_overlay = ColorRect.new()
		_ending_overlay.name = "DemoEndOverlay"
		_ending_overlay.color = Color(0.0, 0.0, 0.0, 1.0)
		_apply_full_rect(_ending_overlay)
		var lbl := Label.new()
		lbl.text = "PARABOLAN DUST\n\nEND OF DEMO\n\n[Press ENTER or ESC to return]"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_apply_full_rect(lbl)
		var font := load("res://assets/fonts/consolab.ttf") as Font
		if font != null:
			lbl.add_theme_font_override("font", font)
		lbl.add_theme_font_size_override("font_size", 22)
		lbl.add_theme_color_override("font_color", Color(0.75, 0.95, 0.80))
		_ending_overlay.add_child(lbl)
		add_child(_ending_overlay)
	_ending_overlay.visible = true
	_ending_overlay.move_to_front()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _play_stand_up_from_pc() -> void:
	if _cam == null:
		return
	if _standup_tween != null and _standup_tween.is_valid():
		_standup_tween.kill()
	_standing_up = true
	_cam.position = Vector3(0.0, 1.06, 1.06)
	_cam.rotation_degrees = Vector3(-14.0, 180.0, -2.5)
	var tw := create_tween()
	_standup_tween = tw
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam, "position", Vector3(0.08, 1.36, 0.56), 0.42)
	tw.parallel().tween_property(_cam, "rotation_degrees", Vector3(-10.0, 145.0, 2.2), 0.42)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cam, "position", Vector3(0.0, EYE_HEIGHT, 0.0), 0.88)
	tw.parallel().tween_property(_cam, "rotation_degrees", Vector3(_pitch, _yaw, 0.0), 0.88)
	tw.tween_callback(func() -> void:
		_standing_up = false
		if _cam != null:
			_cam.position = Vector3(0.0, EYE_HEIGHT, 0.0)
			_cam.rotation_degrees = Vector3(_pitch, _yaw, 0.0)
	)

func exit_flat() -> void:
	if not _active:
		return
	_active = false
	_standing_up = false
	if _standup_tween != null and _standup_tween.is_valid():
		_standup_tween.kill()
	visible = false
	if _vp != null:
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_toggle_world_overlays(false)
	var rs := _get_rs()
	if rs and str(rs.last_loop_outcome) != "pause_escape":
		rs.loop_count = int(rs.loop_count) + 1
	flat_exited.emit()

func _nearest_interactable() -> Dictionary:
	if _player == null or _cam == null:
		return {}
	var best: Dictionary = {}
	var best_score := -1.0
	var cam_pos := _cam.global_position
	var cam_fwd := -_cam.global_transform.basis.z.normalized()
	for it in _interactables:
		var p: Vector3 = it["pos"]
		var max_r := float(it.get("radius", 2.25))
		var to_obj := p - cam_pos
		var dist := to_obj.length()
		if dist > max_r or dist < 0.05:
			continue
		var align := cam_fwd.dot(to_obj / dist)
		if align < 0.72:
			continue
		var score := align - dist * 0.06
		if score > best_score:
			best_score = score
			best = it
	return best

func _set_node_outline(node: Node, enabled: bool) -> void:
	if node == null or not is_instance_valid(node):
		return
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.material_override is BaseMaterial3D:
				(mi.material_override as BaseMaterial3D).next_pass = _hover_outline_mat if enabled else null
			elif mi.mesh != null:
				for s_idx in range(mi.mesh.get_surface_count()):
					var m := mi.get_active_material(s_idx)
					if m is BaseMaterial3D:
						(m as BaseMaterial3D).next_pass = _hover_outline_mat if enabled else null
		for ch in n.get_children():
			stack.append(ch)

func _update_hover_outline(it: Dictionary) -> void:
	var target_node: Node3D = it.get("node", null) as Node3D if not it.is_empty() else null
	if target_node == _outlined_node:
		return
	_set_node_outline(_outlined_node, false)
	_outlined_node = target_node
	_set_node_outline(_outlined_node, true)

func _spawn_item_feedback_text(world_pos: Vector3, msg: String, col: Color = Color(0.35, 1.0, 0.55)) -> void:
	if _world_root == null or msg.is_empty():
		return
	var lbl := Label3D.new()
	lbl.text = msg
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.font_size = 28
	lbl.pixel_size = 0.0045
	lbl.modulate = col
	lbl.outline_size = 6
	lbl.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	var font := load("res://assets/fonts/consolab.ttf") as Font
	if font != null:
		lbl.font = font
	lbl.position = world_pos + Vector3(0.0, 0.42, 0.0)
	_world_root.add_child(lbl)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y + 0.28, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7).set_delay(1.7)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.7).set_delay(1.7)
	tw.chain().tween_callback(lbl.queue_free)

func _interact_with(it: Dictionary) -> void:
	if it.is_empty():
		return
	var id := str(it["id"])
	var pos: Vector3 = it.get("pos", Vector3.ZERO)
	var rs := _get_rs()
	var am := _get_am()
	if id == "front_door":
		if am: am.play_sfx("door_locked", 0.04)
		_spawn_item_feedback_text(pos, "Bolted shut. Click the laptop to return.", Color(1.0, 0.85, 0.35))
		return
	if id == "phone":
		if am: am.play_sfx("key_enter", 0.04)
		exit_flat()
		return

	if _done_tasks.has(id):
		_spawn_item_feedback_text(pos, "Already used.", Color(0.75, 0.82, 0.80))
		return
	_done_tasks[id] = true
	_refresh_tasks_hud()
	if am: am.play_sfx("item_attained", 0.04)
	match id:
		"coffee":
			if rs:
				rs.coffee = 100
				rs.hp = mini(int(rs.max_hp), int(rs.hp) + 15)
				rs.base_atk = int(rs.base_atk) + 1
			if am: am.play_sfx("heal_med", 0.04)
			_spawn_item_feedback_text(pos, "Coffee brewed (+15 HP, +1 ATK, COF 100%)")
		"fridge":
			if rs:
				rs.max_hp = int(rs.max_hp) + 10
				rs.hp = int(rs.max_hp)
				rs.feed_and_hydrate(100, 100)
			_spawn_item_feedback_text(pos, "Ate & drank (+10 Max HP)")
		"plant":
			if rs:
				rs.base_atk = int(rs.base_atk) + 2
			_spawn_item_feedback_text(pos, "Plant watered (+2 ATK)")
		"charger":
			if rs:
				rs.char_limit = int(rs.char_limit) + 4
			_spawn_item_feedback_text(pos, "Tablet charged (+4 chars)")

func _resolve_xz_collisions(pos: Vector2) -> Vector2:
	var half_w := ROOM_W * 0.5 - PLAYER_RADIUS
	var half_d := ROOM_D * 0.5 - PLAYER_RADIUS
	var p := Vector2(clampf(pos.x, -half_w, half_w), clampf(pos.y, -half_d, half_d))
	for rect in _colliders:
		var cx := clampf(p.x, rect.position.x, rect.position.x + rect.size.x)
		var cy := clampf(p.y, rect.position.y, rect.position.y + rect.size.y)
		var dx := p.x - cx
		var dy := p.y - cy
		var dist_sq := dx * dx + dy * dy
		if dist_sq < PLAYER_RADIUS * PLAYER_RADIUS:
			if dist_sq > 0.00001:
				var dist := sqrt(dist_sq)
				var push := PLAYER_RADIUS - dist
				p.x += (dx / dist) * push
				p.y += (dy / dist) * push
			else:
				var left_d := absf(p.x - rect.position.x)
				var right_d := absf((rect.position.x + rect.size.x) - p.x)
				var top_d := absf(p.y - rect.position.y)
				var bot_d := absf((rect.position.y + rect.size.y) - p.y)
				var m := minf(minf(left_d, right_d), minf(top_d, bot_d))
				if m == left_d: p.x = rect.position.x - PLAYER_RADIUS
				elif m == right_d: p.x = rect.position.x + rect.size.x + PLAYER_RADIUS
				elif m == top_d: p.y = rect.position.y - PLAYER_RADIUS
				else: p.y = rect.position.y + rect.size.y + PLAYER_RADIUS
	p.x = clampf(p.x, -half_w, half_w)
	p.y = clampf(p.y, -half_d, half_d)
	return p

func step_movement(move_input: Vector2, delta: float) -> bool:
	if _player == null:
		return false
	if move_input.length_squared() <= 0.0001:
		return false
	var inp := move_input.normalized()
	var fwd := Vector3(-sin(deg_to_rad(_yaw)), 0.0, -cos(deg_to_rad(_yaw)))
	var right := Vector3(cos(deg_to_rad(_yaw)), 0.0, -sin(deg_to_rad(_yaw)))
	var world_move := fwd * inp.y + right * inp.x
	var cur := Vector2(_player.position.x, _player.position.z)
	var step_xz := Vector2(world_move.x, world_move.z) * MOVE_SPEED * delta
	var next_x := _resolve_xz_collisions(Vector2(cur.x + step_xz.x, cur.y))
	var next_xz := _resolve_xz_collisions(Vector2(next_x.x, next_x.y + step_xz.y))
	_player.position = Vector3(next_xz.x, 0.0, next_xz.y)
	return true

func _input(event: InputEvent) -> void:
	if not _active:
		return
	if _ending_active:
		if event is InputEventKey and event.pressed and not event.echo:
			var ek := event as InputEventKey
			if _ending_overlay != null and _ending_overlay.visible and ek.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE, KEY_SPACE]:
				_ending_active = false
				_ending_overlay.visible = false
				exit_flat()
		get_viewport().set_input_as_handled()
		return
	if _call_active and event is InputEventKey and event.pressed and not event.echo:
		var ck := event as InputEventKey
		if ck.keycode == KEY_1:
			_resolve_flat_phone_call(true)
			get_viewport().set_input_as_handled()
			return
		elif ck.keycode == KEY_2:
			_resolve_flat_phone_call(false)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_yaw -= mm.relative.x * 0.22
			_pitch = clampf(_pitch - mm.relative.y * 0.20, -68.0, 68.0)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			else:
				_interact_with(_nearest_interactable())
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.physical_keycode == KEY_E or k.keycode == KEY_E:
			_interact_with(_nearest_interactable())
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_BACKSPACE:
			exit_flat()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _active or _player == null or _cam == null:
		return

	# Subtle liminal fluorescent hum flicker & CRT shimmer
	_flicker_t += delta
	if _kitchen_spot != null:
		var dip := 0.72 if fmod(_flicker_t, 7.3) > 7.18 else 1.0
		_kitchen_spot.light_energy = 2.4 * dip * (0.97 + 0.03 * sin(_flicker_t * 28.0))
	if _tv_glow != null:
		_tv_glow.light_energy = 0.42 + 0.07 * sin(_flicker_t * 11.5)

	if _standing_up:
		return

	var move_in := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move_in.y += 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move_in.y -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move_in.x += 1.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move_in.x -= 1.0

	var moved := step_movement(move_in, delta)
	if moved:
		_bob_time += delta * 9.5
		_step_cooldown -= delta
		if _step_cooldown <= 0.0:
			_step_cooldown = 0.46
			var am := _get_am()
			if am and am.has_method("play_sfx"):
				am.play_sfx("cursor_move", 0.03)

	var bob_y := sin(_bob_time) * 0.032 if moved else 0.0
	_cam.position = Vector3(0.0, EYE_HEIGHT + bob_y, 0.0)
	_cam.rotation_degrees = Vector3(_pitch, _yaw, 0.0)

	var near := _nearest_interactable()
	_update_hover_outline(near)
	if not near.is_empty():
		if _crosshair_lbl:
			_crosshair_lbl.text = "●"
			_crosshair_lbl.add_theme_font_size_override("font_size", 20)
			_crosshair_lbl.add_theme_color_override("font_color", Color(0.25, 1.0, 0.45))
	else:
		if _crosshair_lbl:
			_crosshair_lbl.text = "+"
			_crosshair_lbl.add_theme_font_size_override("font_size", 16)
			_crosshair_lbl.add_theme_color_override("font_color", Color(0.85, 0.90, 0.88, 0.55))
