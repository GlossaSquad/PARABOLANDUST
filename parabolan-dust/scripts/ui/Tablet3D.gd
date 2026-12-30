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
var _taken_away: bool = false ## put down by the game (tutorial intro, flat, paper boss), not by the player with ~
var _paw_handoff_t: float = 0.0 # 1.0 = sitting on Meowbert's paw, 0.0 = normal pose
# Hands + combat moves (tablet parry / two-handed smash). The offsets are added on top of the pose every frame.
var _act_pos: Vector3 = Vector3.ZERO
var _act_rot: Vector3 = Vector3.ZERO ## degrees
var _act_tween: Tween = null
var _hands_root: Node3D = null
var _left_hand: Node3D = null
var _counter_cue: Label3D = null
var _right_hand: Node3D = null
var _grip_t: float = 0.0 ## 0 = tablet horizontal, hands on the short edges, 1 = upright book grip
var _right_out_t: float = 0.0 ## 1 = the right hand has let go and left the view
# Typing: the right hand lets go of the edge, pokes the tablet with one finger and takes the
# edge again when the typing stops.
var _type_hand: Node3D = null
var _type_tex_up: Texture2D = null
var _type_tex_down: Texture2D = null
var _type_on: bool = false
var _type_t: float = 0.0 ## 0 = right hand on the edge, 1 = finger over the tablet
var _type_idle: float = 0.0
var _type_press: float = 0.0 ## seconds the finger stays down
var _type_at: Vector2 = TYPE_HOME
var _type_target: Vector2 = TYPE_HOME
var _finger_hijack_t: float = 0.0 ## >0: BSOD boss is physically pulling/nudging the player's finger
var _finger_hijack_target: Vector2 = TYPE_HOME
var _finger_hijack_tap: bool = false
# AFK trick: the tablet spins on the tip of one finger.
var _spin_hand: Node3D = null
var _spinning: bool = false
var _afk_t: float = 0.0
var _spin_time: float = 0.0
var _spin_speed: float = 0.0 ## deg/s
var _spin_t: float = 0.0 ## 0 = normal pose, 1 = lying on the fingertip
var _spin_angle: float = 0.0
var _left_free_t: float = 0.0 ## 0 = left hand on the edge, 1 = at _left_free_pos
var _left_free_pos: Vector3 = Vector3.ZERO
var _spin_kicks: int = 0 ## pushes given so far
var _kick_wait: float = 0.0
var _left_tween: Tween = null
var _spin_tween: Tween = null
var _menu_saved_pose: Dictionary = {} ## pose to go back to when the paused-game BIOS closes
# Smashed tablet (the trap room): a crack, then two halves that slip out of the hands.
var _broken: bool = false ## out of use; keys go straight to the terminal, which writes on paper
var _screen_fx_t: float = -1.0 ## seconds since the screen was smashed, < 0 = the screen works
var _crack_mesh: MeshInstance3D = null
var _crack_tex: Array[Texture2D] = []
var _halves: Array[Node3D] = [] ## left, right; built for the first break
var _split_open: float = 0.0 ## 0 = in one piece, 1 = a half in each hand
var _split_drop: float = 0.0 ## 1 = both halves have fallen out of view
var _tape_mesh: MeshInstance3D = null ## tape over the seam, stays until the end of the run
var _taped: bool = false
var _shards: Array[Dictionary] = [] ## {"node", "vel", "spin", "left"}

# AFK Idle Variety: spin, napkin->random dish, holographic food (no napkin), holographic Arp/Gio nag.
enum IdleTrick { NONE, SPIN, NAPKIN_DISH, HOLO_FOOD, HOLO_NPC }
const IDLE_DISH_COUNT := 9
const IDLE_DISH_DIR := "res://assets/pngs/idle_dishes/"
const HOLO_NPC_SPECS: Array[Dictionary] = [
	{
		"id": "arp",
		"open": "res://assets/pngs/arp/open-arp.png",
		"closed": "res://assets/pngs/arp/close-arp.png",
		"voice": "voice_duo_1",
		"tint": Color(0.25, 0.92, 1.0),
		"lines": [
			"ARP: Stop wasting time! Type something!",
			"ARP: Quit staring at the tablet. We're on the clock.",
			"ARP: Move it, operator! No time to idle!",
		],
	},
	{
		"id": "gio",
		"open": "res://assets/pngs/gio/gio-open.png",
		"closed": "res://assets/pngs/gio/gio-closed.png",
		"voice": "voice_duo_2",
		"tint": Color(0.45, 0.78, 1.0),
		"lines": [
			"GIO: Hello?! Don't waste time! Press a key!",
			"GIO: Less daydreaming, more moving! Come on!",
			"GIO: Are you asleep?! Stop wasting time!",
		],
	},
]
var _idle_trick: int = IdleTrick.NONE
var _idle_last_trick: int = IdleTrick.NONE
var _idle_manual: bool = false
var _idle_manual_grace: float = 0.0
var _idle_t: float = 0.0
var _idle_dish_idx: int = 0
var _idle_npc_id: String = ""
var _idle_npc_line: String = ""
var _idle_npc_tex_open: Texture2D = null
var _idle_npc_tex_closed: Texture2D = null
var _idle_props_root: Node3D = null
var _dish_mesh: MeshInstance3D = null
var _napkin_mesh: MeshInstance3D = null
var _holo_beam: MeshInstance3D = null
var _holo_mesh: MeshInstance3D = null
var _holo_caption: Label3D = null
var _holo_shader: Shader = null
var _napkin_tex: Texture2D = null
var _dish_tex_cache: Dictionary = {}
var _idle_tween: Tween = null
var _napkin_pos: Vector3 = Vector3(1.5, -0.35, 0.09)
var _napkin_rot_z: float = 0.0
var _napkin_vis: bool = false
var _dish_vis: bool = false
var _holo_scale_t: float = 0.0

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
	_build_hands()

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
	const TABLET_BACK_HEADER := "look | inspect <x> | talk | enter <dir>\natk | def | foc | ; (end turn)\ninv | st -i | help | tip"
	var note_text := ""
	if rs != null:
		var notes: Array = rs.get("tablet_back_notes")
		note_text = "\n".join(notes)
	if note_text.strip_edges().is_empty():
		carved_commands.text = "[color=#16181d]%s[/color]" % TABLET_BACK_HEADER
	else:
		carved_commands.text = "[color=#16181d]%s\n\n%s[/color]" % [TABLET_BACK_HEADER, note_text]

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
	if _broken:
		return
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
	_tick_break_fx(delta)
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
		_update_hands()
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

	# Combat move offsets (parry / smash / recoil); zero outside the enemy turn.
	tablet_pivot.position.x = _act_pos.x
	tablet_pivot.position.y += _act_pos.y
	tablet_pivot.position.z += _act_pos.z
	tablet_pivot.rotation_degrees.x += _act_rot.x
	tablet_pivot.rotation_degrees.y += _act_rot.y
	tablet_pivot.rotation_degrees.z = _act_rot.z
	_tick_afk_spin(delta)
	_tick_typing(delta)
	_apply_spin_pose()
	_update_hands()

	_poll_back_mouse_drawing()

# --- Hands ---------------------------------------------------------------------
# First-person hands as flat pixel-art cutouts, like the enemy billboards: the photo
# cutouts in assets/pngs/hands/ went through the same pixelate_cutout() step as the
# enemy frames and are pixelated again on load with NEAREST (see RoomBillboard2D).
# Grip taken from a reference photo of holding a book: each hand on a side edge,
# thumb on the front bezel, forearm running down and out of frame.
# They are children of the tablet pivot, so they follow every pose; the animations
# only move _hands_root / _right_hand and the tablet offsets.

const HAND_Z := 0.062 ## just in front of the screen face (0.048)
const HAND_PIXEL_H := 160 ## runtime NEAREST re-pixelation cap (the sprites are already at enemy pixel size)
## Sprite, quad size (world units) and the thumb tip in UV (v from the top).
const HAND_LEFT := {
	"path": "res://assets/pngs/hands/hand_left.png",
	"size": Vector2(1.6479, 1.9243),
	"thumb_uv": Vector2(0.9621, 0.0),
}
const HAND_RIGHT := {
	"path": "res://assets/pngs/hands/hand_right.png",
	"size": Vector2(2.4886, 1.5962),
	"thumb_uv": Vector2(0.0214, 0.0),
}
## Right hand while typing, two frames: finger lifted / finger down. "thumb_uv" is the index fingertip.
const HAND_TYPE := {
	"path": "res://assets/pngs/hands/hand_type_up.png",
	"path_down": "res://assets/pngs/hands/hand_type_down.png",
	"size": Vector2(1.968, 1.968),
	"thumb_uv": Vector2(0.03, 0.2),
}
const TYPE_Z := 0.075
const TYPE_ROWS: Array[String] = ["1234567890-=", "qwertyuiop[]", "asdfghjkl;'", "zxcvbnm,./"]
## The keys are spread over the lower right corner of the tablet, clear of the prompt line.
const TYPE_KEYS := Rect2(0.38, -0.29, 0.30, -0.13) ## x, y of the top left key; width, height (downwards)
const TYPE_HOME := Vector2(0.53, -0.35)
const TYPE_LIFT := Vector2(0.015, 0.05) ## fingertip offset between two taps
const TYPE_PRESS_TIME := 0.08
const TYPE_LEAVE_AFTER := 1.4 ## seconds without a key before the hand goes back
const TYPE_IN_TIME := 0.18
const TYPE_OUT_TIME := 0.34
## Halfway between edge and keys the gripping hand is swapped for the typing one.
const TYPE_SWAP_GRIP := Vector2(0.14, -0.20) ## the gripping hand moves this far off the edge...
const TYPE_SWAP_FROM := Vector2(0.88, -0.30) ## ...and the typing finger starts from here

## Raised index finger for the AFK spin; stands in the scene, not on the turning tablet.
const HAND_SPIN := {
	"path": "res://assets/pngs/hands/hand_spin.png",
	"size": Vector2(1.0997, 1.91),
	"thumb_uv": Vector2(0.178, 0.0076),
}
const SPIN_AFTER := 15.0 ## seconds after the idle face appears (itself 20 s without a key)
const SPIN_POS := Vector3(0.0, 0.20, -0.35)
const SPIN_TILT := -62.0
## Spin-up: the left hand turns the tablet back by SPIN_WINDUP, then pushes the edge away,
## and gives it more pushes; each one brings it to the next speed (deg/s).
const SPIN_WINDUP := 38.0
const SPIN_KICKS: Array[float] = [230.0, 400.0, 580.0]
const SPIN_KICK_PAUSE := 0.80
const SPIN_FRICTION := 0.045 ## share of the speed lost per second
const SPIN_KEEP := 340.0 ## slower than this: one more push
const HAND_SPIN_OUT := Vector3(0.55, -1.75, 0.0)
## Left hand while pushing (scene space): out of view, at the near rim, at the end of the push.
const PUSH_OUT := Vector3(-2.0, -1.3, 0.0)
const PUSH_FROM := Vector3(-0.70, 0.05, 0.06)
const PUSH_TO := Vector3(-0.88, 0.31, -0.32)

## Thumb tip positions on the tablet (pivot-local x, y).
## Normal hold: a hand on each short edge, tablet horizontal.
const HAND_LEFT_IDLE := Vector2(-0.79, 0.09)
const HAND_RIGHT_IDLE := Vector2(0.79, 0.09)
## Two-handed book grip: the tablet stands almost upright (its +x end is the top of the
## "book"), left hand on the long +y edge, right hand on the long -y edge.
const HAND_LEFT_GRIP := Vector2(0.13, 0.41)
const HAND_LEFT_CORNER := Vector2(-0.88, 0.48) ## the hands slide around the corners, not across the screen
const HAND_RIGHT_CORNER := Vector2(0.88, -0.48)
const HAND_RIGHT_GRIP := Vector2(0.13, -0.31)
const HAND_GRIP_ROT := -90.0 ## hands relative to the tablet in the book grip
const HAND_GRIP_SCALE := 1.25
## Tablet roll in the book grip: long side 35 deg off vertical, as in the reference photo.
const GRIP_ROLL := 55.0
const GRIP_POS := Vector3(0.0, 0.30, -0.45) ## tablet offset in the two-handed stance
const HAND_RIGHT_OUT := Vector2(1.7, -0.9) ## leaving along the forearm

func _build_hands() -> void:
	if tablet_pivot == null or _hands_root != null:
		return
	_hands_root = Node3D.new()
	_hands_root.name = "Hands"
	tablet_pivot.add_child(_hands_root)
	_left_hand = _make_hand(HAND_LEFT)
	_left_hand.name = "LeftHand"
	_hands_root.add_child(_left_hand)
	_right_hand = _make_hand(HAND_RIGHT)
	_right_hand.name = "RightHand"
	_hands_root.add_child(_right_hand)
	_type_hand = _make_hand(HAND_TYPE)
	_type_hand.name = "TypeHand"
	_hands_root.add_child(_type_hand)
	_type_tex_up = _load_hand_tex(String(HAND_TYPE["path"]), HAND_PIXEL_H)
	_type_tex_down = _load_hand_tex(String(HAND_TYPE["path_down"]), HAND_PIXEL_H)
	_spin_hand = _make_hand(HAND_SPIN)
	_spin_hand.name = "SpinHand"
	add_child(_spin_hand)
	_build_idle_props()
	_update_hands()

func _build_idle_props() -> void:
	if tablet_pivot == null or _idle_props_root != null:
		return
	_idle_props_root = Node3D.new()
	_idle_props_root.name = "IdleProps"
	tablet_pivot.add_child(_idle_props_root)

	if ResourceLoader.exists("res://assets/shaders/hologram_idle.gdshader"):
		_holo_shader = load("res://assets/shaders/hologram_idle.gdshader") as Shader

	# 1. Flat dish revealed on the tablet screen after moving the napkin
	_dish_mesh = MeshInstance3D.new()
	_dish_mesh.name = "NapkinDish"
	var dq := QuadMesh.new()
	dq.size = Vector2(0.84, 0.62)
	_dish_mesh.mesh = dq
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	dmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_dish_mesh.material_override = dmat
	_dish_mesh.position = Vector3(0.0, 0.01, 0.056)
	_dish_mesh.visible = false
	_idle_props_root.add_child(_dish_mesh)

	# 2. White linen napkin waved across the tablet
	_napkin_mesh = MeshInstance3D.new()
	_napkin_mesh.name = "NapkinCloth"
	var nq := QuadMesh.new()
	nq.size = Vector2(1.18, 0.94)
	_napkin_mesh.mesh = nq
	var nmat := StandardMaterial3D.new()
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	nmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_napkin_tex = _load_hand_tex(IDLE_DISH_DIR + "napkin.png", 160)
	if _napkin_tex != null:
		nmat.albedo_texture = _napkin_tex
	_napkin_mesh.material_override = nmat
	_napkin_mesh.visible = false
	_idle_props_root.add_child(_napkin_mesh)

	# 3. Holographic projection beam rising from the tablet screen
	_holo_beam = MeshInstance3D.new()
	_holo_beam.name = "HoloBeam"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.14
	cyl.height = 0.56
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	_holo_beam.mesh = cyl
	var bmat := StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat.albedo_color = Color(0.18, 0.85, 1.0, 0.22)
	_holo_beam.material_override = bmat
	_holo_beam.position = Vector3(0.0, 0.28, 0.08)
	_holo_beam.visible = false
	_idle_props_root.add_child(_holo_beam)

	# 4. Floating holographic quad (displays either random fine-dining food OR Arp / Gio)
	_holo_mesh = MeshInstance3D.new()
	_holo_mesh.name = "HoloProjection"
	var hq := QuadMesh.new()
	hq.size = Vector2(0.76, 0.62)
	_holo_mesh.mesh = hq
	if _holo_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = _holo_shader
		_holo_mesh.material_override = smat
	else:
		var fmat := StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		fmat.albedo_color = Color(0.45, 0.95, 1.0, 0.85)
		_holo_mesh.material_override = fmat
	_holo_mesh.position = Vector3(0.0, 0.44, 0.11)
	_holo_mesh.visible = false
	_idle_props_root.add_child(_holo_mesh)

	# 5. Holographic speech caption for Arp / Gio nagging us not to waste time
	_holo_caption = Label3D.new()
	_holo_caption.name = "HoloCaption"
	_holo_caption.text = ""
	_holo_caption.modulate = Color(0.42, 0.96, 1.0, 0.95)
	_holo_caption.outline_modulate = Color(0.02, 0.08, 0.14, 0.95)
	_holo_caption.font_size = 34
	_holo_caption.outline_size = 10
	_holo_caption.pixel_size = 0.0028
	_holo_caption.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_holo_caption.no_depth_test = true
	_holo_caption.render_priority = 9
	_holo_caption.position = Vector3(0.0, 0.84, 0.12)
	_holo_caption.visible = false
	_idle_props_root.add_child(_holo_caption)

func _get_dish_tex(idx: int) -> Texture2D:
	var ci := posmod(idx, IDLE_DISH_COUNT)
	if not _dish_tex_cache.has(ci):
		_dish_tex_cache[ci] = _load_hand_tex(IDLE_DISH_DIR + "dish_%d.png" % ci, 144)
	return _dish_tex_cache[ci] as Texture2D

func _set_holo_visual(tex: Texture2D, tint: Color, quad_sz: Vector2) -> void:
	if _holo_mesh == null:
		return
	var hq := _holo_mesh.mesh as QuadMesh
	if hq != null:
		hq.size = quad_sz
	var mat := _holo_mesh.material_override
	if mat is ShaderMaterial:
		var sm := mat as ShaderMaterial
		sm.set_shader_parameter("albedo_tex", tex)
		sm.set_shader_parameter("holo_tint", Vector3(tint.r, tint.g, tint.b))
	elif mat is StandardMaterial3D:
		var st := mat as StandardMaterial3D
		st.albedo_texture = tex
		st.albedo_color = Color(tint.r, tint.g, tint.b, 0.86)
	if _holo_beam != null and _holo_beam.material_override is StandardMaterial3D:
		(_holo_beam.material_override as StandardMaterial3D).albedo_color = Color(tint.r, tint.g, tint.b, 0.24)

## Prefer raw PNG on disk in dev/fresh clones (avoids missing .godot/imported/*.ctex errors),
## falling back to ResourceLoader in exported PCK builds; NEAREST down to pixel_h.
func _load_hand_tex(res_path: String, pixel_h: int) -> Texture2D:
	var img: Image = null
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		img = Image.load_from_file(abs_p)
	if img == null and ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			img = t.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	if pixel_h > 0 and img.get_height() > pixel_h:
		var aspect := float(img.get_width()) / maxf(float(img.get_height()), 1.0)
		var low := img.duplicate() as Image
		low.resize(maxi(8, int(round(float(pixel_h) * aspect))), pixel_h, Image.INTERPOLATE_NEAREST)
		img = low
	return ImageTexture.create_from_image(img)

func _make_hand(spec: Dictionary) -> Node3D:
	var hand := Node3D.new()
	var tex := _load_hand_tex(String(spec["path"]), HAND_PIXEL_H)
	if tex == null:
		push_warning("Tablet3D: hand sprite missing: %s" % spec["path"])
		return hand
	var size: Vector2 = spec["size"]
	var uv: Vector2 = spec["thumb_uv"]
	var mi := _make_cutout(tex, size)
	# the hand node's origin is the thumb tip, so it can be placed and turned around it
	mi.position = Vector3((0.5 - uv.x) * size.x, (uv.y - 0.5) * size.y, 0.0)
	hand.add_child(mi)
	return hand

func _update_hands() -> void:
	if _hands_root == null:
		return
	# hidden while the cat holds the tablet and in the full-face (startup/loading) pose
	_hands_root.visible = _paw_handoff_t <= 0.01 and _pose_t < 0.5
	# flipping spins the tablet 180 deg; the hands stay where they are, on the side facing us
	_hands_root.rotation_degrees.y = 180.0 if _is_flipped else 0.0
	if _left_hand != null:
		var g := clampf(_grip_t, 0.0, 1.0)
		_place_hand(_left_hand, HAND_LEFT_IDLE.bezier_interpolate(HAND_LEFT_CORNER, HAND_LEFT_CORNER, HAND_LEFT_GRIP, g), HAND_GRIP_ROT * g, lerpf(1.0, HAND_GRIP_SCALE, g))
		if _spin_t > 0.001:
			_place_left_hand_in_scene()
	if _right_hand != null:
		var gr := clampf(_grip_t, 0.0, 1.0)
		# there is only one right hand: on the edge, typing or under the spinning tablet
		_right_hand.visible = _type_t < 0.5 and _right_out_t < 0.99
		var at := HAND_RIGHT_IDLE.bezier_interpolate(HAND_RIGHT_CORNER, HAND_RIGHT_CORNER, HAND_RIGHT_GRIP, gr)
		at += TYPE_SWAP_GRIP * smoothstep(0.0, 0.5, _type_t) + HAND_RIGHT_OUT * _right_out_t
		_place_hand(_right_hand, at, HAND_GRIP_ROT * gr, lerpf(1.0, HAND_GRIP_SCALE, gr))
	if _is_split() and _menu_saved_pose.is_empty(): # each hand is left with its half
		_left_hand.transform = _half_transform(-1.0) * _left_hand.transform
		_right_hand.transform = _half_transform(1.0) * _right_hand.transform
	if _type_hand != null:
		_type_hand.visible = _type_t >= 0.5 and _right_out_t <= 0.01
		var down := _type_press > 0.0 and _type_t > 0.85
		_place_hand(_type_hand, TYPE_SWAP_FROM.lerp(_type_at + (Vector2.ZERO if down else TYPE_LIFT), smoothstep(0.5, 1.0, _type_t)), 0.0, 1.0)
		_type_hand.position.z = TYPE_Z
		if _type_hand.get_child_count() > 0:
			var mi := _type_hand.get_child(0) as MeshInstance3D
			(mi.material_override as StandardMaterial3D).albedo_texture = _type_tex_down if down else _type_tex_up
	if _spin_hand != null:
		_spin_hand.visible = _spin_t > 0.01 and _hands_root.visible
		_spin_hand.position = SPIN_POS + Vector3(0.0, _spin_bob() - 0.03, 0.0) + HAND_SPIN_OUT * (1.0 - _spin_t)

## While the tablet lies on the finger the left hand can't be glued to it: it faces the camera
## like the other hands and either holds the edge or follows its own path (_left_free_pos).
func _place_left_hand_in_scene() -> void:
	var edge := tablet_pivot.transform * Vector3(HAND_LEFT_IDLE.x, HAND_LEFT_IDLE.y, HAND_Z)
	var rot := tablet_pivot.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, clampf(_spin_t * 1.5, 0.0, 1.0))
	_left_hand.transform = tablet_pivot.transform.affine_inverse() * Transform3D(Basis(rot), edge.lerp(_left_free_pos, _left_free_t))

func _place_hand(hand: Node3D, at: Vector2, rot_deg: float, sc: float) -> void:
	hand.position = Vector3(at.x, at.y, HAND_Z)
	hand.rotation_degrees = Vector3(0.0, 0.0, rot_deg)
	hand.scale = Vector3(sc, sc, 1.0)

# --- Typing --------------------------------------------------------------------

## A key went into the terminal: the finger taps the matching spot.
func _on_typed_key(k: InputEventKey) -> void:
	var at := _type_key_pos(k)
	if at == Vector2.INF:
		return
	_type_on = true
	_type_idle = 0.0
	_type_target = at
	_type_press = TYPE_PRESS_TIME
	if _type_t <= 0.5:
		_type_at = at # just letting go of the edge: go straight to the first key

## Spot of a key on the tablet, laid out like a real keyboard whatever the language is.
## Vector2.INF for keys that don't type anything.
func _type_key_pos(k: InputEventKey) -> Vector2:
	if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return Vector2.INF
	var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
	var uv := Vector2(0.5, 0.5)
	match code:
		KEY_SPACE:
			uv = Vector2(0.45, 1.1)
		KEY_ENTER, KEY_KP_ENTER:
			uv = Vector2(1.1, 0.65)
		KEY_BACKSPACE, KEY_DELETE:
			uv = Vector2(1.1, 0.0)
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			uv = Vector2(1.1, 1.1)
		_:
			if k.unicode < 32:
				return Vector2.INF
			var ch := String.chr(code).to_lower() if code >= 32 and code < 127 else ""
			for row in range(TYPE_ROWS.size()):
				var col := TYPE_ROWS[row].find(ch) if not ch.is_empty() else -1
				if col >= 0:
					uv = Vector2((float(col) + float(row) * 0.4) / 12.0, float(row) / 3.0)
					break
	return TYPE_KEYS.position + TYPE_KEYS.size * uv

func _tick_typing(delta: float) -> void:
	if _finger_hijack_t > 0.0:
		if _is_flipped or absf(_pose_t) > 0.5 or _grip_t > 0.05 or _paw_handoff_t > 0.01:
			_finger_hijack_t = 0.0
			_finger_hijack_tap = false
		else:
			_finger_hijack_t = maxf(0.0, _finger_hijack_t - delta)
			_type_on = true
			_type_idle = 0.0
			_type_target = _finger_hijack_target + Vector2(sin(_time * 48.0) * 0.014, cos(_time * 55.0) * 0.012)
			if _finger_hijack_tap and _finger_hijack_t <= 0.14:
				_type_press = maxf(_type_press, TYPE_PRESS_TIME)
				_finger_hijack_tap = false
	elif _is_bsod_active() and not _is_flipped and absf(_pose_t) <= 0.5 and _grip_t <= 0.05 and _paw_handoff_t <= 0.01 and _is_tablet_shown():
		var hit_vp := _raycast_quad_to_vp(screen_mesh, terminal_viewport)
		if hit_vp.x >= 0.0:
			var local_pt := _screen_vp_to_tablet_local(hit_vp)
			if local_pt != Vector2.INF:
				_type_on = true
				_type_idle = 0.0
				_type_target = local_pt
				if _type_t <= 0.5:
					_type_at = local_pt
	if _type_on:
		_type_idle += delta
		if _type_idle >= TYPE_LEAVE_AFTER or _is_flipped or absf(_pose_t) > 0.5:
			_type_on = false
	_type_t = move_toward(_type_t, 1.0 if _type_on else 0.0, delta / (TYPE_IN_TIME if _type_on else TYPE_OUT_TIME))
	_type_at = _type_at.lerp(_type_target, 1.0 - exp(-32.0 * delta))
	if _type_t > 0.85: # the tap waits until the hand has arrived
		_type_press = maxf(0.0, _type_press - delta)

## Converts a 2D pixel coordinate on TerminalViewport (e.g. 560x280 BSOD desktop)
## into TabletPivot-local (x, y) coordinates for the 3D pointing finger.
func _screen_vp_to_tablet_local(vp_pos: Vector2) -> Vector2:
	var vp_sz := Vector2(560.0, 280.0)
	if terminal_viewport != null and terminal_viewport.size.x > 0 and terminal_viewport.size.y > 0:
		vp_sz = Vector2(terminal_viewport.size)
	var u := clampf(vp_pos.x / maxf(vp_sz.x, 1.0), 0.0, 1.0)
	var v := clampf(vp_pos.y / maxf(vp_sz.y, 1.0), 0.0, 1.0)
	var q_sz := Vector2(1.48, 0.78)
	var xform := Transform3D.IDENTITY
	if screen_mesh != null:
		xform = screen_mesh.transform
		var qm := screen_mesh.mesh as QuadMesh
		if qm != null:
			q_sz = qm.size
	var pivot_local := xform * Vector3((u - 0.5) * q_sz.x, (0.5 - v) * q_sz.y, 0.0)
	return Vector2(pivot_local.x, pivot_local.y)

## Moves the 3D right index finger directly over a 2D point on the tablet screen and optionally taps down.
func point_finger_at_screen(vp_pos: Vector2, pressed: bool = false) -> void:
	if _is_flipped or absf(_pose_t) > 0.5 or _grip_t > 0.05:
		return
	var local_pt := _screen_vp_to_tablet_local(vp_pos)
	if local_pt == Vector2.INF:
		return
	if pressed:
		_finger_hijack_t = 0.0
		_finger_hijack_tap = false
		_type_press = maxf(_type_press, TYPE_PRESS_TIME * 1.4)
	elif _finger_hijack_t > 0.0:
		return
	_type_on = true
	_type_idle = 0.0
	_type_target = local_pt
	if _type_t <= 0.5:
		_type_at = local_pt

## BSOD Boss physically grabs/nudges the 3D index finger to a target point on the tablet screen.
func nudge_finger_to_screen(vp_pos: Vector2, hold_sec: float = 0.45, tap: bool = false) -> void:
	if _is_flipped or absf(_pose_t) > 0.5 or _grip_t > 0.05:
		return
	var local_pt := _screen_vp_to_tablet_local(vp_pos)
	if local_pt == Vector2.INF:
		return
	_finger_hijack_t = maxf(0.1, hold_sec)
	_finger_hijack_target = local_pt
	_finger_hijack_tap = tap
	_type_on = true
	_type_idle = 0.0
	_type_target = local_pt
	if _type_t <= 0.5:
		_type_at = local_pt

func release_finger_hijack() -> void:
	_finger_hijack_t = 0.0
	_finger_hijack_tap = false

func get_finger_state() -> Dictionary:
	return {
		"on": _type_on,
		"t": _type_t,
		"target": _type_target,
		"at": _type_at,
		"press": _type_press,
		"hijack_t": _finger_hijack_t,
	}

# --- AFK: spinning the tablet on one finger ------------------------------------

func _can_spin() -> bool:
	if _broken or _is_flipped or absf(_pose_t) > 0.01 or _paw_handoff_t > 0.01 or not _is_tablet_shown() or _is_bsod_active():
		return false
	if _idle_manual:
		return true
	var term := _get_terminal_ui()
	return term != null and term.has_method("is_afk") and bool(term.is_afk())

func _tick_afk_spin(delta: float) -> void:
	if _idle_manual_grace > 0.0:
		_idle_manual_grace = maxf(0.0, _idle_manual_grace - delta)
	if not _can_spin():
		_afk_t = 0.0
		if _spinning or _idle_trick != IdleTrick.NONE:
			stop_spin()
		return
	if _idle_trick == IdleTrick.NONE:
		_afk_t += delta
		if _afk_t >= SPIN_AFTER:
			_start_random_idle_trick()
		return

	_idle_t += delta
	match _idle_trick:
		IdleTrick.SPIN:
			_spin_time += delta
			if _spin_kicks == 0:
				return # still being picked up and wound back, see _start_spin()
			_spin_speed *= exp(-SPIN_FRICTION * delta)
			_spin_angle = wrapf(_spin_angle - _spin_speed * delta, -180.0, 180.0)
			_kick_wait -= delta
			if _kick_wait <= 0.0 and (_spin_kicks < SPIN_KICKS.size() or _spin_speed < SPIN_KEEP):
				_push_tablet(false)
		IdleTrick.NAPKIN_DISH:
			_update_napkin_idle_visuals()
		IdleTrick.HOLO_FOOD, IdleTrick.HOLO_NPC:
			_update_holo_idle_visuals()

func _start_random_idle_trick() -> void:
	var pool: Array[int] = [IdleTrick.NAPKIN_DISH, IdleTrick.HOLO_FOOD, IdleTrick.HOLO_NPC, IdleTrick.SPIN]
	var choices: Array[int] = []
	for t in pool:
		if t != _idle_last_trick:
			choices.append(t)
	var pick: int = choices[randi() % choices.size()] if not choices.is_empty() else IdleTrick.NAPKIN_DISH
	_start_idle_trick_enum(pick)

## Launches a specific idle trick ("spin", "napkin", "holofood", "holonpc") or random when empty.
func trigger_idle_trick(kind: String = "", manual: bool = true) -> String:
	var k := kind.strip_edges().to_lower()
	if k == "stop" or k == "off" or k == "none":
		stop_spin()
		return "none"
	if _broken:
		return "none"
	var chosen := IdleTrick.NONE
	match k:
		"spin":
			chosen = IdleTrick.SPIN
		"napkin", "dish", "napkin_dish":
			chosen = IdleTrick.NAPKIN_DISH
		"holofood", "food", "holo_food":
			chosen = IdleTrick.HOLO_FOOD
		"holonpc", "npc", "arp", "gio", "holo_npc":
			chosen = IdleTrick.HOLO_NPC
		_:
			var pool: Array[int] = [IdleTrick.NAPKIN_DISH, IdleTrick.HOLO_FOOD, IdleTrick.HOLO_NPC, IdleTrick.SPIN]
			chosen = pool[randi() % pool.size()]
	stop_spin()
	_idle_manual = manual
	_idle_manual_grace = 0.25 if manual else 0.0
	_start_idle_trick_enum(chosen, k if (k == "arp" or k == "gio") else "")
	match chosen:
		IdleTrick.SPIN:
			return "spin"
		IdleTrick.NAPKIN_DISH:
			return "napkin"
		IdleTrick.HOLO_FOOD:
			return "holofood"
		IdleTrick.HOLO_NPC:
			return "holonpc:" + _idle_npc_id
	return "none"

func _start_idle_trick_enum(trick: int, forced_npc: String = "") -> void:
	_idle_trick = trick
	_idle_last_trick = trick
	_idle_t = 0.0
	match trick:
		IdleTrick.SPIN:
			_start_spin()
		IdleTrick.NAPKIN_DISH:
			_start_napkin_dish_idle()
		IdleTrick.HOLO_FOOD:
			_start_holo_food_idle()
		IdleTrick.HOLO_NPC:
			_start_holo_npc_idle(forced_npc)

func _restart_idle_tween() -> Tween:
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	_idle_tween = create_tween()
	return _idle_tween

func _start_napkin_dish_idle() -> void:
	_idle_dish_idx = randi() % IDLE_DISH_COUNT
	_napkin_vis = true
	_dish_vis = false
	_holo_scale_t = 0.0
	_napkin_pos = Vector3(1.45, -0.30, 0.09)
	_napkin_rot_z = -18.0
	if _dish_mesh != null and _dish_mesh.material_override is StandardMaterial3D:
		(_dish_mesh.material_override as StandardMaterial3D).albedo_texture = _get_dish_tex(_idle_dish_idx)
	if _holo_beam != null:
		_holo_beam.visible = false
	if _holo_mesh != null:
		_holo_mesh.visible = false
	if _holo_caption != null:
		_holo_caption.visible = false
	# Right hand lets go of the edge to flourish the napkin across the tablet
	var htw := _restart_spin_tween()
	htw.tween_property(self, "_right_out_t", 0.85, 0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	htw.tween_property(self, "_right_out_t", 0.0, 0.35).set_delay(1.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tw := _restart_idle_tween()
	# 1. Sweep napkin over the tablet
	tw.tween_property(self, "_napkin_pos", Vector3(0.0, 0.02, 0.09), 0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_napkin_rot_z", 5.0, 0.48)
	# 2. Dramatic magician wiggle -> spawn random fine-dining dish underneath
	tw.tween_callback(func() -> void:
		_dish_vis = true
		var am := _get_am()
		if am and am.has_method("play_sfx"):
			am.play_sfx("tablet_flip", 0.08)
	)
	tw.tween_property(self, "_napkin_pos", Vector3(-0.08, 0.06, 0.10), 0.24).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(self, "_napkin_rot_z", -6.0, 0.24)
	# 3. Whisk napkin away to reveal the plated fine-dining dish on the tablet!
	tw.tween_property(self, "_napkin_pos", Vector3(1.65, 0.42, 0.12), 0.46).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "_napkin_rot_z", -28.0, 0.46)
	tw.tween_callback(func() -> void:
		_napkin_vis = false
		var am := _get_am()
		if am and am.has_method("play_sfx"):
			am.play_sfx("item_shiny", 0.05)
	)
	_update_napkin_idle_visuals()

func _start_holo_food_idle() -> void:
	# Pure holographic projection — NO napkin, ONLY floating holographic fine-dining food
	_idle_dish_idx = randi() % IDLE_DISH_COUNT
	_napkin_vis = false
	_dish_vis = false
	_holo_scale_t = 0.0
	_set_holo_visual(_get_dish_tex(_idle_dish_idx), Color(0.24, 0.96, 0.88), Vector2(0.74, 0.56))
	if _holo_caption != null:
		_holo_caption.visible = false
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx("item_shiny", 0.10)
	var tw := _restart_idle_tween()
	tw.tween_property(self, "_holo_scale_t", 1.0, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update_holo_idle_visuals()

func _start_holo_npc_idle(forced_npc: String = "") -> void:
	# Holographic Arp or Gio beaming up to nag the player not to waste time!
	_napkin_vis = false
	_dish_vis = false
	_holo_scale_t = 0.0
	var spec: Dictionary = HOLO_NPC_SPECS[randi() % HOLO_NPC_SPECS.size()]
	if not forced_npc.is_empty():
		for sp in HOLO_NPC_SPECS:
			if str(sp["id"]) == forced_npc:
				spec = sp
				break
	_idle_npc_id = str(spec["id"])
	var lines: Array = spec["lines"]
	_idle_npc_line = str(lines[randi() % lines.size()])
	_idle_npc_tex_open = _load_hand_tex(str(spec["open"]), 160)
	_idle_npc_tex_closed = _load_hand_tex(str(spec["closed"]), 160)
	var tint: Color = spec["tint"]
	_set_holo_visual(_idle_npc_tex_open if _idle_npc_tex_open != null else _idle_npc_tex_closed, tint, Vector2(0.68, 0.72))
	if _holo_caption != null:
		_holo_caption.text = _idle_npc_line
		_holo_caption.modulate = Color(tint.r, tint.g, tint.b, 0.96)
		_holo_caption.visible = true
	var am := _get_am()
	if am and am.has_method("play_sfx"):
		am.play_sfx(str(spec["voice"]), 0.06)
	var tw := _restart_idle_tween()
	tw.tween_property(self, "_holo_scale_t", 1.0, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_update_holo_idle_visuals()

func _update_napkin_idle_visuals() -> void:
	if _napkin_mesh != null:
		_napkin_mesh.visible = _napkin_vis and _idle_props_root != null and _hands_root != null and _hands_root.visible
		_napkin_mesh.position = _napkin_pos + Vector3(0.0, sin(_idle_t * 9.0) * 0.012, 0.0)
		_napkin_mesh.rotation_degrees = Vector3(0.0, 0.0, _napkin_rot_z + sin(_idle_t * 7.0) * 2.5)
	if _dish_mesh != null:
		_dish_mesh.visible = _dish_vis and _hands_root != null and _hands_root.visible
		_dish_mesh.position = Vector3(0.0, 0.01 + sin(_idle_t * 2.4) * 0.004, 0.056)
		_dish_mesh.rotation_degrees = Vector3(0.0, 0.0, sin(_idle_t * 1.8) * 1.6)
	if _holo_beam != null:
		_holo_beam.visible = false
	if _holo_mesh != null:
		_holo_mesh.visible = false
	if _holo_caption != null:
		_holo_caption.visible = false

func _update_holo_idle_visuals() -> void:
	var vis := _holo_scale_t > 0.02 and (_hands_root == null or _hands_root.visible)
	if _napkin_mesh != null:
		_napkin_mesh.visible = false
	if _dish_mesh != null:
		_dish_mesh.visible = false
	if _holo_beam != null:
		_holo_beam.visible = vis
		_holo_beam.scale = Vector3(maxf(0.01, _holo_scale_t), maxf(0.01, _holo_scale_t), maxf(0.01, _holo_scale_t))
	if _holo_mesh != null:
		_holo_mesh.visible = vis
		var bob := sin(_idle_t * 2.6) * 0.024
		_holo_mesh.position = Vector3(0.0, 0.44 + bob, 0.11)
		_holo_mesh.rotation_degrees = Vector3(0.0, sin(_idle_t * 1.6) * 18.0, 0.0)
		var sc := maxf(0.01, _holo_scale_t)
		_holo_mesh.scale = Vector3(sc, sc, 1.0)
		# Mouth-flap animation while Arp/Gio scold us for wasting time
		if _idle_trick == IdleTrick.HOLO_NPC and _idle_npc_tex_open != null and _idle_npc_tex_closed != null:
			var mouth_open := fposmod(_idle_t, 0.34) < 0.18
			var cur_tex := _idle_npc_tex_open if mouth_open else _idle_npc_tex_closed
			if _holo_mesh.material_override is ShaderMaterial:
				(_holo_mesh.material_override as ShaderMaterial).set_shader_parameter("albedo_tex", cur_tex)
			elif _holo_mesh.material_override is StandardMaterial3D:
				(_holo_mesh.material_override as StandardMaterial3D).albedo_texture = cur_tex
	if _holo_caption != null:
		_holo_caption.visible = vis and _idle_trick == IdleTrick.HOLO_NPC
		_holo_caption.position = Vector3(0.0, 0.84 + sin(_idle_t * 2.6) * 0.02, 0.12)

func get_idle_trick_state() -> Dictionary:
	return {
		"trick": _idle_trick,
		"dish_idx": _idle_dish_idx,
		"napkin_vis": _napkin_vis,
		"dish_vis": _dish_vis,
		"holo_scale": _holo_scale_t,
		"npc_id": _idle_npc_id,
		"npc_line": _idle_npc_line,
	}

func _restart_spin_tween() -> Tween:
	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()
	_spin_tween = create_tween().set_parallel(true)
	return _spin_tween

## The right hand lets go and comes back under the tablet as one raised finger, the left hand
## turns the tablet back a little and pushes it off.
func _start_spin() -> void:
	_spinning = true
	_spin_time = 0.0
	_spin_speed = 0.0
	_spin_kicks = 0
	_left_free_t = 0.0
	var tw := _restart_spin_tween()
	tw.tween_property(self, "_right_out_t", 1.0, 0.30).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_spin_t", 1.0, 0.65).set_delay(0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_spin_angle", SPIN_WINDUP, 0.38).set_delay(0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.chain().tween_callback(_push_tablet.bind(true))

## One push of the left hand. from_edge = it is holding the edge already (the first push),
## otherwise it reaches in from outside.
func _push_tablet(from_edge: bool) -> void:
	_spin_kicks += 1
	_kick_wait = SPIN_KICK_PAUSE
	var speed := SPIN_KICKS[mini(_spin_kicks, SPIN_KICKS.size()) - 1]
	if _left_tween != null and _left_tween.is_valid():
		_left_tween.kill()
	_left_tween = create_tween()
	_left_free_pos = PUSH_FROM if from_edge else PUSH_OUT
	_left_free_t = 1.0
	if not from_edge:
		_left_tween.tween_property(self, "_left_free_pos", PUSH_FROM, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_left_tween.tween_callback(func() -> void:
		_spin_speed = speed
		var am := _get_am()
		if am != null and am.has_method("play_sfx") and _spin_kicks <= SPIN_KICKS.size():
			am.play_sfx("parry_whiff", 0.10)
	)
	_left_tween.tween_property(self, "_left_free_pos", PUSH_TO, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_left_tween.tween_property(self, "_left_free_pos", PUSH_OUT, 0.36).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

## The player is back: finish the turn the short way and take the edges again,
## and clear any active napkin/dish or holographic idle projection.
func stop_spin() -> void:
	_spinning = false
	_idle_trick = IdleTrick.NONE
	_idle_manual = false
	_idle_manual_grace = 0.0
	_afk_t = 0.0
	_spin_speed = 0.0
	_napkin_vis = false
	_dish_vis = false
	_holo_scale_t = 0.0
	if _idle_tween != null and _idle_tween.is_valid():
		_idle_tween.kill()
	if _napkin_mesh != null:
		_napkin_mesh.visible = false
	if _dish_mesh != null:
		_dish_mesh.visible = false
	if _holo_beam != null:
		_holo_beam.visible = false
	if _holo_mesh != null:
		_holo_mesh.visible = false
	if _holo_caption != null:
		_holo_caption.visible = false
	if _left_tween != null and _left_tween.is_valid():
		_left_tween.kill()
	var tw := _restart_spin_tween()
	tw.tween_property(self, "_spin_angle", 0.0, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_left_free_t", 0.0, 0.20).set_delay(0.10).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_right_out_t", 0.0, 0.22).set_delay(0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_spin_t", 0.0, 0.32).set_delay(0.06).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _spin_bob() -> float:
	return sin(_spin_time * 2.3) * 0.02 * _spin_t

func _apply_spin_pose() -> void:
	if _spin_t == 0.0 and _spin_angle == 0.0:
		return
	var s := _spin_t
	tablet_pivot.position = tablet_pivot.position.lerp(SPIN_POS + Vector3(0.0, _spin_bob(), 0.0), s)
	# the wobble of a plate that is never perfectly balanced; the slower it turns, the worse
	var wobble := lerpf(6.0, 2.0, clampf(_spin_speed / SPIN_KICKS[-1], 0.0, 1.0)) if _spin_kicks > 0 else 0.0
	tablet_pivot.rotation_degrees.x = lerpf(tablet_pivot.rotation_degrees.x, SPIN_TILT + sin(_spin_time * 3.1) * wobble, s)
	tablet_pivot.rotation_degrees.y = lerpf(tablet_pivot.rotation_degrees.y, sin(_spin_time * 2.6 + 1.0) * wobble, s)
	# z is applied first (YXZ order), so the tablet turns around its own face
	tablet_pivot.rotation_degrees.z += _spin_angle

# --- Combat moves (driven by TerminalUI during the enemy turn) ------------------

## True when the tablet is up and in hand, so it can block a strike.
func can_parry() -> bool:
	return not _broken and not is_stowed() and _is_tablet_shown() and _paw_handoff_t <= 0.01 and _pose_t < 0.5

## Enemy turn starts: turn the screen side back to the player.
func enter_combat_stance() -> void:
	_type_on = false
	release_finger_hijack()
	if _is_flipped:
		_is_flipped = false
		_scratching_back = false
		_refresh_tablet_back()

func _restart_act_tween() -> Tween:
	if _act_tween != null and _act_tween.is_valid():
		_act_tween.kill()
	_act_tween = create_tween().set_parallel(true)
	return _act_tween

func reset_combat_pose() -> void:
	if _act_tween != null and _act_tween.is_valid():
		_act_tween.kill()
	_act_tween = null
	_act_pos = Vector3.ZERO
	_act_rot = Vector3.ZERO
	_grip_t = 0.0
	release_finger_hijack()
	_show_counter_cue(false)

## BIOS over the paused game: hold the tablet docked, screen side up, whatever it was doing
## (stowed, flipped, mid-parry). The tree is paused, so the running tweens wait and go on
## from the restored values after end_menu_pose().
const MENU_POSE := {
	"_pose_t": 0.0, "_is_flipped": false, "_paw_handoff_t": 0.0,
	"_act_pos": Vector3.ZERO, "_act_rot": Vector3.ZERO, "_grip_t": 0.0,
	"_type_t": 0.0, "_spin_t": 0.0, "_spin_angle": 0.0, "_right_out_t": 0.0, "_left_free_t": 0.0,
}

func begin_menu_pose() -> void:
	if not _menu_saved_pose.is_empty():
		return
	for key: String in MENU_POSE:
		_menu_saved_pose[key] = get(key)
		set(key, MENU_POSE[key])
	_menu_saved_pose["cue"] = _counter_cue != null and _counter_cue.visible
	_show_counter_cue(false)
	_process(0.0)

func end_menu_pose() -> void:
	if _menu_saved_pose.is_empty():
		return
	for key: String in MENU_POSE:
		set(key, _menu_saved_pose[key])
	_show_counter_cue(bool(_menu_saved_pose["cue"]))
	_menu_saved_pose.clear()
	_process(0.0)

## F pressed in time: both hands grab the tablet like a book and throw it up as a shield.
## hold = this was the last attack and all were parried: the stance is held with the "F!"
## prompt until play_counter_swing() or play_parry_release(). Otherwise the tablet goes
## straight back down, ready for the next enemy.
func play_parry_block(hold: bool = true) -> void:
	_show_counter_cue(hold)
	_type_on = false
	release_finger_hijack()
	_type_t = 0.0 # a finger still on the way back from the keys: the hand is needed now
	var tw := _restart_act_tween()
	# 1) snap into the two-handed grip and punch it toward the strike
	tw.tween_property(self, "_grip_t", 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_pos", Vector3(0.0, 0.34, -0.75), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(-12.0, 0.0, GRIP_ROLL + 5.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# 2) the blow knocks it back into the hero's hands
	tw.chain().tween_property(self, "_act_pos", Vector3(0.04, 0.26, -0.25), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(13.0, 0.0, GRIP_ROLL - 7.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not hold:
		tw.chain()
		_tween_to_normal_hold(tw, 0.28)
		return
	# 3) steady: both hands keep it up while the counter prompt is on
	tw.chain().tween_property(self, "_act_pos", GRIP_POS, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(4.0, 0.0, GRIP_ROLL), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Parried, but no counter: lower the tablet back into the normal hold.
func play_parry_release() -> void:
	_show_counter_cue(false)
	_tween_to_normal_hold(_restart_act_tween(), 0.36)

func _tween_to_normal_hold(tw: Tween, sec: float) -> void:
	tw.tween_property(self, "_act_pos", Vector3.ZERO, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_act_rot", Vector3.ZERO, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_grip_t", 0.0, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## "F!" in front of the raised tablet: it covers the enemy, so a cue in the room would be hidden.
func _show_counter_cue(on: bool) -> void:
	if not on:
		if _counter_cue != null:
			_counter_cue.visible = false
		return
	if _counter_cue == null:
		_counter_cue = Label3D.new()
		_counter_cue.name = "CounterCue"
		_counter_cue.text = "F!"
		_counter_cue.modulate = Color(0.35, 1.0, 1.0)
		_counter_cue.outline_modulate = Color(0.05, 0.02, 0.02, 1.0)
		_counter_cue.font_size = 72
		_counter_cue.outline_size = 16
		_counter_cue.pixel_size = 0.0042
		_counter_cue.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_counter_cue.no_depth_test = true
		_counter_cue.render_priority = 10
		_counter_cue.position = Vector3(0.05, 0.02, -0.30)
		add_child(_counter_cue)
	_counter_cue.visible = true

## F pressed too early: a nervous twitch, no block.
func play_parry_whiff() -> void:
	var tw := _restart_act_tween()
	tw.tween_property(self, "_act_pos", Vector3(0.0, 0.12, 0.06), 0.07)
	tw.tween_property(self, "_act_rot", Vector3(5.0, 0.0, 0.0), 0.07)
	tw.chain().tween_property(self, "_act_pos", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_act_rot", Vector3.ZERO, 0.28).set_trans(Tween.TRANS_SINE)

## The enemy strike landed: the tablet is knocked down and shakes.
func play_hit_recoil() -> void:
	var side := -1.0 if randf() < 0.5 else 1.0
	var tw := _restart_act_tween()
	tw.tween_property(self, "_act_pos", Vector3(0.04 * side, -0.12, 0.10), 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(8.0, 0.0, 7.0 * side), 0.05)
	tw.chain().tween_property(self, "_act_pos", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3.ZERO, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Counter: straight from the two-handed parry stance, wind up and smash it forward.
## hit_t = seconds until the tablet connects, total_t = whole move.
## sweep = several enemies: the smash goes from side to side through all of them.
func play_counter_swing(hit_t: float, total_t: float, sweep: bool = false) -> void:
	var side := 0.42 if sweep else 0.0
	_show_counter_cue(false)
	var windup := hit_t * 0.72
	var slam := maxf(hit_t - windup, 0.04)
	var back := maxf(total_t - hit_t - (0.10 if sweep else 0.06), 0.1)
	var tw := _restart_act_tween()
	# 1) wind-up: lift it and tip the top back toward the hero (finishes the grab if F came very fast)
	tw.tween_property(self, "_grip_t", 1.0, 0.08)
	tw.tween_property(self, "_act_pos", Vector3(0.06 + side, 0.58, -0.12), windup).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(34.0, 0.0, GRIP_ROLL - 6.0), windup).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# 2) slam forward into the enemy, still upright
	tw.chain().tween_property(self, "_act_pos", Vector3(0.0, 0.22, -1.15), slam).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_act_rot", Vector3(-30.0, 0.0, GRIP_ROLL + 6.0), slam).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	# 3) impact hold, then back to the normal hold
	tw.chain().tween_property(self, "_act_pos", Vector3(-side, 0.20, -1.05), 0.10 if sweep else 0.06)
	tw.chain()
	_tween_to_normal_hold(tw, back)

# --- Smashed tablet (the trap room, driven by TerminalUI) -------------------------
# The blow lands in the middle of the screen, a crack runs up and down from there and the
# tablet snaps in two: each hand is left with a half, then both halves drop out of view.
# The halves are built once from the same materials as the casing and the screen.

const TABLET_ART_DIR := "res://assets/pngs/tablet/"
const FACE_SIZE := Vector2(1.68, 0.94) ## front of the casing
const SCREEN_SIZE := Vector2(1.44, 0.72)
const FACE_PX := 0.01 ## the face sprites are 168x94 px
const CASING_Z := 0.045 ## half of the casing's thickness
## Where it breaks, in face sprite pixels, top to bottom. The crack and board sprites are drawn along it.
const SPLIT_LINE: Array[Vector2] = [
	Vector2(86, 0), Vector2(82, 9), Vector2(88, 17), Vector2(80, 27), Vector2(84, 35), Vector2(90, 45),
	Vector2(81, 54), Vector2(87, 64), Vector2(79, 73), Vector2(85, 84), Vector2(82, 94),
]
const CRACK_AT := Vector2(0.0, 0.12) ## where the strike lands (pivot-local)
const CRACK_FRAMES := 5
const CRACK_STEP := 0.075 ## seconds per frame of the running crack
const BREAK_HOLD := Vector3(0.0, 0.16, 0.04) ## tablet offset while it comes apart

## parried = the tablet was raised as a shield first.
func play_break(parried: bool) -> void:
	_broken = true
	_taken_away = true
	_show_counter_cue(false)
	_type_on = false
	if is_stowed(): # put away with ~: broken all the same, just out of sight
		return
	if _pose_tween != null and _pose_tween.is_valid():
		_pose_tween.kill()
	_pose_t = 0.0
	_type_t = 0.0
	var tw := _restart_act_tween()
	var from := Vector3.ZERO
	var roll := 0.0
	if parried:
		# the same snap into the two-handed block as in play_parry_block()
		from = Vector3(0.0, 0.34, -0.75)
		roll = GRIP_ROLL
		tw.tween_property(self, "_grip_t", 1.0, 0.07)
		tw.tween_property(self, "_act_pos", from, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(self, "_act_rot", Vector3(-12.0, 0.0, roll + 5.0), 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.chain()
	tw.tween_callback(_crack_screen)
	tw.tween_property(self, "_act_pos", from * 0.5 + Vector3(0.03, -0.08, 0.20), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(15.0, 0.0, roll * 0.7 - 7.0), 0.06).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	# back in front of the eyes, held by the short edges, while the crack runs on
	tw.chain().tween_property(self, "_grip_t", 0.0, 0.18)
	tw.tween_property(self, "_act_pos", BREAK_HOLD, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_act_rot", Vector3(3.0, 0.0, 0.0), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# snap
	tw.chain().tween_callback(_split_in_two)
	tw.tween_property(self, "_split_open", 1.0, 0.24).from(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# a second to stare at the two halves, then they are gone
	tw.chain().tween_interval(0.45)
	tw.chain().tween_property(self, "_split_drop", 1.0, 0.44)
	tw.chain().tween_callback(_finish_break)

func _finish_break() -> void:
	reset_combat_pose()
	_pose_t = -1.0

func _crack_screen() -> void:
	_screen_fx_t = 0.0
	if _crack_mesh == null:
		for i in range(CRACK_FRAMES):
			_crack_tex.append(_load_hand_tex(TABLET_ART_DIR + "cracks_%d.png" % i, 0))
		_crack_mesh = _make_face_decal(_crack_tex[0], CASING_Z + 0.0038)
	_refresh_break_look()
	_throw_shards(6, false)

func _split_in_two() -> void:
	if _halves.is_empty():
		for side: float in [-1.0, 1.0]:
			_halves.append(_build_half(side))
	_split_open = 0.05
	_refresh_break_look()
	_throw_shards(16, true)
	var am := _get_am()
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("tablet_snap", 0.03)

## Glass flies off the point of the blow, or off the whole line of the break.
func _throw_shards(count: int, along_split: bool) -> void:
	for i in range(count):
		var tex := _load_hand_tex(TABLET_ART_DIR + "shard_%d.png" % (i % 3), 0)
		if tex == null:
			return
		var shard := _make_cutout(tex, Vector2(tex.get_size()) * randf_range(0.007, 0.013))
		add_child(shard)
		var off := Vector2.from_angle(randf() * TAU) * randf_range(0.03, 0.12)
		var at := CRACK_AT + off
		if along_split:
			var y := randf_range(-0.42, 0.42)
			at = Vector2(_split_x(y) + off.x, y)
		shard.position = tablet_pivot.transform * Vector3(at.x, at.y, 0.08)
		shard.rotation.z = randf() * TAU
		_shards.append({
			"node": shard,
			"vel": Vector3(off.x * 9.0 + randf_range(-0.3, 0.3), off.y * 5.0 + randf_range(0.5, 1.5), randf_range(0.3, 1.3)),
			"spin": randf_range(-11.0, 11.0),
			"left": randf_range(0.8, 1.2),
		})

func _tick_break_fx(delta: float) -> void:
	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		var node := s["node"] as Node3D
		s["left"] = float(s["left"]) - delta
		if float(s["left"]) <= 0.0:
			node.queue_free()
			_shards.remove_at(i)
			continue
		s["vel"] = (s["vel"] as Vector3) + Vector3(0.0, -4.6 * delta, 0.0)
		node.position += (s["vel"] as Vector3) * delta
		node.rotation.z += float(s["spin"]) * delta
	if _screen_fx_t < 0.0:
		return
	_screen_fx_t += delta
	_refresh_break_look()

## Whole, cracked or in two pieces. The settings menu always gets the whole tablet: it is
## the same menu as in any other fight.
func _refresh_break_look() -> void:
	var smashed := _screen_fx_t >= 0.0 and _menu_saved_pose.is_empty()
	var split := smashed and _is_split()
	for mesh: MeshInstance3D in [casing_mesh, screen_mesh, back_mesh]:
		if mesh != null:
			mesh.visible = not split
	if _tape_mesh != null:
		_tape_mesh.visible = _taped and not smashed
	if _crack_mesh != null:
		_crack_mesh.visible = smashed and not split
		if smashed:
			(_crack_mesh.material_override as StandardMaterial3D).albedo_texture = _crack_tex[mini(int(_screen_fx_t / CRACK_STEP), CRACK_FRAMES - 1)]
	for i in range(_halves.size()):
		_halves[i].visible = split
		_halves[i].transform = _half_transform(-1.0 if i == 0 else 1.0)
	if not smashed:
		_set_screen_tint(Color.WHITE)
		return
	# the picture flickers in a few wrong colours and dies
	const FLICKER: Array[Color] = [Color(2.4, 2.4, 2.4), Color(0.1, 0.1, 0.1), Color(1.8, 0.3, 0.4), Color(1.0, 1.0, 1.0), Color(0.4, 0.9, 2.0), Color(0.15, 0.15, 0.15), Color(1.2, 1.2, 1.2), Color(0.05, 0.05, 0.05), Color(0.6, 0.2, 0.9)]
	var step := int(_screen_fx_t / 0.06)
	_set_screen_tint(FLICKER[step] if step < FLICKER.size() else Color(0.05, 0.05, 0.06))

func _set_screen_tint(col: Color) -> void:
	var mat := screen_mesh.get_surface_override_material(0) as StandardMaterial3D if screen_mesh != null else null
	if mat != null:
		mat.albedo_color = col

func _is_split() -> bool:
	return _split_open > 0.0 and not _halves.is_empty()

## A half turns around the thumb that holds it: the broken end sags, then all of it falls.
func _half_transform(side: float) -> Transform3D:
	var hold := Vector3(HAND_RIGHT_IDLE.x * side, HAND_RIGHT_IDLE.y, 0.0)
	var fall := clampf(_split_drop * 1.25 - (0.25 if side > 0.0 else 0.0), 0.0, 1.0)
	fall *= fall
	var turn := Vector3(-24.0 * fall, side * -10.0 * _split_open, side * (12.0 * _split_open + 26.0 * fall))
	var shift := Vector3(side * (0.07 * _split_open + 0.20 * fall), -0.03 * _split_open - 2.0 * fall, 0.05 * _split_open)
	return Transform3D(Basis.from_euler(turn * (PI / 180.0)), hold + shift) * Transform3D(Basis.IDENTITY, -hold)

func _split_x(y: float) -> float:
	var row := FACE_SIZE.y * 0.5 / FACE_PX - y / FACE_PX
	for i in range(1, SPLIT_LINE.size()):
		if row <= SPLIT_LINE[i].y or i == SPLIT_LINE.size() - 1:
			var a := SPLIT_LINE[i - 1]
			var b := SPLIT_LINE[i]
			return (lerpf(a.x, b.x, clampf((row - a.y) / (b.y - a.y), 0.0, 1.0)) - FACE_SIZE.x * 0.5 / FACE_PX) * FACE_PX
	return 0.0

func _build_half(side: float) -> Node3D:
	var half := Node3D.new()
	half.name = "HalfLeft" if side < 0.0 else "HalfRight"
	tablet_pivot.add_child(half)
	var casing_mat := casing_mesh.get_surface_override_material(0)
	# BoxMesh shows a third by a half of its texture on the front, so the halves do the same
	half.add_child(_half_face(side, FACE_SIZE, CASING_Z, Vector2(1.0 / 3.0, 0.5), casing_mat))
	half.add_child(_half_rim(side, casing_mat))
	half.add_child(_half_face(side, SCREEN_SIZE, CASING_Z + 0.003, Vector2.ONE, screen_mesh.get_surface_override_material(0)))
	var crack := _make_cutout(_crack_tex[CRACK_FRAMES - 1], FACE_SIZE) # only for its material
	half.add_child(_half_face(side, FACE_SIZE, CASING_Z + 0.0045, Vector2.ONE, crack.material_override))
	crack.free()
	# the board and the torn wires stick out of the break
	var guts := _make_cutout(_load_hand_tex(TABLET_ART_DIR + ("guts_l.png" if side < 0.0 else "guts_r.png"), 0), FACE_SIZE)
	guts.position.z = CASING_Z - 0.02
	half.add_child(guts)
	return half

## The part of a centred rectangle between the outer edge and the break.
func _half_face(side: float, rect: Vector2, z: float, uv_scale: Vector2, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := _split_rows(rect.y)
	var outer := side * rect.x * 0.5
	for i in range(1, rows.size()):
		var top := rows[i - 1]
		var low := rows[i]
		var quad: Array[Vector2] = [Vector2(outer, top), Vector2(_split_x(top), top), Vector2(_split_x(low), low), Vector2(outer, low)]
		if side > 0.0:
			quad = [quad[1], quad[0], quad[3], quad[2]]
		for c: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.BACK)
			st.set_uv(Vector2(quad[c].x / rect.x + 0.5, 0.5 - quad[c].y / rect.y) * uv_scale)
			st.add_vertex(Vector3(quad[c].x, quad[c].y, z))
	return _mesh_node(st, mat)

## Thickness of a half: outer edge, top, bottom and the break itself.
func _half_rim(side: float, mat: Material) -> MeshInstance3D:
	var h := FACE_SIZE.y * 0.5
	var outer := side * FACE_SIZE.x * 0.5
	var line: Array[Vector2] = [Vector2(outer, -h), Vector2(outer, h)]
	for y in _split_rows(FACE_SIZE.y):
		line.append(Vector2(_split_x(y), y))
	line.append(line[0])
	if side > 0.0:
		line.reverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		var dir := (b - a).normalized()
		var quad: Array[Vector3] = [Vector3(a.x, a.y, -CASING_Z), Vector3(b.x, b.y, -CASING_Z), Vector3(b.x, b.y, CASING_Z), Vector3(a.x, a.y, CASING_Z)]
		for c: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3(-dir.y, dir.x, 0.0))
			st.set_uv(Vector2(0.01, 0.01)) # the dark corner pixel of the casing
			st.add_vertex(quad[c])
	return _mesh_node(st, mat)

func _split_rows(height: float) -> Array[float]:
	var rows: Array[float] = [height * 0.5]
	for p in SPLIT_LINE:
		var y := FACE_SIZE.y * 0.5 - p.y * FACE_PX
		if absf(y) < height * 0.5 - 0.001:
			rows.append(y)
	rows.append(-height * 0.5)
	return rows

func _mesh_node(st: SurfaceTool, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## The tablet works again. bring_back = also raise it into the normal hold; otherwise whoever
## called moves it (door transition, death screen, menu).
func repair_tablet(bring_back: bool) -> void:
	_screen_fx_t = -1.0
	_split_open = 0.0
	_split_drop = 0.0
	_refresh_break_look()
	if not _broken:
		return
	_broken = false
	_taken_away = false
	reset_combat_pose()
	if bring_back:
		_pose_t = -1.0
		pick_up_tablet(0.45)

func set_taped(on: bool) -> void:
	_taped = on
	if on and _tape_mesh == null:
		_tape_mesh = _make_face_decal(_load_hand_tex(TABLET_ART_DIR + "tape.png", 0), CASING_Z + 0.0044)
	_refresh_break_look()

## Pixel-art picture over the whole front of the casing.
func _make_face_decal(tex: Texture2D, z: float) -> MeshInstance3D:
	var mi := _make_cutout(tex, FACE_SIZE)
	mi.position.z = z
	tablet_pivot.add_child(mi)
	return mi

func _make_cutout(tex: Texture2D, size: Vector2) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.45
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var quad := QuadMesh.new()
	quad.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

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
	if target_t > -0.5:
		_taken_away = false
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

## by_player = false: the game takes the tablet away, and ~ can't bring it back until the game
## does it with pick_up_tablet() / play_bring_back() / play_receive_from_paw().
func put_down_tablet(duration: float = 0.32, on_done: Callable = Callable(), by_player: bool = false) -> void:
	_is_flipped = false
	if not by_player:
		_taken_away = true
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
	_taken_away = false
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

## Ctrl +/- in the settings menu; the game is paused, so the pose is refreshed by hand.
func zoom_menu(k: InputEventKey) -> bool:
	var zoom := zoom_dir(k)
	if zoom == 0 or _is_startup_active():
		return false
	adjust_zoom(ZOOM_STEP * zoom)
	_process(0.0)
	return true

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
	if _is_bsod_active():
		point_finger_at_screen(hit_vp, event is InputEventMouseButton and event.pressed)
	var ev_copy := event.duplicate() as InputEventMouse
	if ev_copy == null:
		return false
	ev_copy.position = hit_vp
	ev_copy.global_position = hit_vp
	terminal_viewport.push_input(ev_copy)
	return terminal_viewport.is_input_handled()

func _is_enemy_phase_active() -> bool:
	var term := _get_terminal_ui()
	return term != null and term.has_method("is_enemy_phase_active") and bool(term.is_enemy_phase_active())

## Ctrl and + or -: 1 closer, -1 further, 0 = another key.
static func zoom_dir(k: InputEventKey) -> int:
	if k == null or not k.pressed or not k.ctrl_pressed or k.alt_pressed:
		return 0
	if k.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD] or k.physical_keycode in [KEY_EQUAL, KEY_KP_ADD]:
		return 1
	if k.keycode in [KEY_MINUS, KEY_UNDERSCORE, KEY_KP_SUBTRACT] or k.physical_keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
		return -1
	return 0

func _input(event: InputEvent) -> void:
	# On paper there is no font size to change, so Ctrl+Shift does the same as Ctrl.
	var zoom := zoom_dir(event as InputEventKey)
	if zoom != 0 and _broken:
		var writer := _get_terminal_ui()
		if writer != null and writer.has_method("zoom_paper"):
			writer.zoom_paper(zoom)
		get_viewport().set_input_as_handled()
		return
	# Enemy turn: every key goes straight to the terminal (F = parry / counter);
	# no flipping, stowing or carving on the back while an attack is coming.
	if event is InputEventKey and _is_enemy_phase_active():
		if zoom != 0 and not (event as InputEventKey).shift_pressed:
			adjust_zoom(ZOOM_STEP * zoom)
			get_viewport().set_input_as_handled()
			return
		if terminal_viewport != null:
			terminal_viewport.push_input(event)
			if terminal_viewport.is_input_handled():
				get_viewport().set_input_as_handled()
		return
	# Smashed: nothing to flip, stow or zoom, but typing goes on (the terminal writes on paper).
	if _broken:
		if event is InputEventKey and terminal_viewport != null:
			var pk := event as InputEventKey
			if pk.keycode != KEY_QUOTELEFT and pk.physical_keycode != KEY_QUOTELEFT:
				terminal_viewport.push_input(event)
				if terminal_viewport.is_input_handled():
					get_viewport().set_input_as_handled()
		return
	var in_startup := _is_startup_active() or _is_death_active()
	if event is InputEventKey:
		var k_tilde := event as InputEventKey
		if not in_startup and k_tilde.pressed and not k_tilde.echo and (k_tilde.keycode == KEY_QUOTELEFT or k_tilde.physical_keycode == KEY_QUOTELEFT):
			if _is_tablet_shown():
				if _taken_away or _paw_handoff_t > 0.01:
					pass # not in the player's hands right now
				elif is_stowed():
					pick_up_tablet(0.28)
				else:
					put_down_tablet(0.28, Callable(), true)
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
		if not in_startup and zoom != 0 and not k.shift_pressed:
			adjust_zoom(ZOOM_STEP * zoom)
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
			if event.is_pressed() and _idle_manual and _idle_manual_grace <= 0.0:
				stop_spin()
			var term := _get_terminal_ui()
			var was_afk := term != null and term.has_method("is_afk") and bool(term.is_afk()) # that key only wakes the screen
			terminal_viewport.push_input(event)
			if terminal_viewport.is_input_handled():
				get_viewport().set_input_as_handled()
				if event.is_pressed() and not in_startup and not was_afk and not _is_enemy_phase_active():
					_on_typed_key(event as InputEventKey)
		elif event is InputEventMouseButton or event is InputEventMouseMotion:
			var hit_vp := _raycast_quad_to_vp(screen_mesh, terminal_viewport, Vector2(-1.0, -1.0))
			if hit_vp.x >= 0.0:
				if _is_bsod_active():
					point_finger_at_screen(hit_vp, event is InputEventMouseButton and event.pressed)
				var ev_copy := event.duplicate() as InputEventMouse
				if ev_copy != null:
					ev_copy.position = hit_vp
					ev_copy.global_position = hit_vp
					terminal_viewport.push_input(ev_copy)
					if terminal_viewport.is_input_handled():
						get_viewport().set_input_as_handled()
