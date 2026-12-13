extends Control

## Pan-able pre-rendered first-person room stage.
## Pans left/right when the cursor moves near screen edges (or via PageUp/PageDown / Alt+Arrows)
## so the player can search for hidden pickups along the room edges without blocking terminal typing.

@export var pan_speed: float = 420.0
@export var edge_pan_margin: float = 0.22

@onready var pan_layer: Control = %PanLayer
@onready var backdrop: TextureRect = %RoomBackdrop
@onready var center_object: TextureRect = %CenterObject
@onready var hidden_pickup: TextureButton = %HiddenPickup

const RoomData = preload("res://scripts/data/RoomData.gd")

const BACKDROP_BY_TYPE: Dictionary = {
	RoomData.RoomType.SPAWN: "res://assets/rooms/room_spawn_backdrop.png",
	RoomData.RoomType.SHOP: "res://assets/rooms/room_shop_backdrop.png",
	RoomData.RoomType.BOSS: "res://assets/rooms/room_boss_backdrop.png",
	RoomData.RoomType.LOCKED_BONUS: "res://assets/rooms/room_bsod_backdrop.png",
	RoomData.RoomType.ACTION_FIGHT: "res://assets/rooms/room_rust_office_backdrop.png",
	RoomData.RoomType.ACTION_DIALOG: "res://assets/rooms/room_rust_office_backdrop.png",
	RoomData.RoomType.ACTION_CHEST: "res://assets/rooms/room_rust_office_backdrop.png",
}

var _pan_x: float = 0.0
var _max_pan: float = 200.0
var _pickup_collected: bool = false
var _props_layer: Control = null

signal pickup_found(pickup_name: String)

func _ready() -> void:
	_props_layer = Control.new()
	_props_layer.name = "PropsLayer"
	_props_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if pan_layer:
		pan_layer.add_child(_props_layer)
	_recalc_bounds()
	get_viewport().size_changed.connect(_recalc_bounds)
	if hidden_pickup:
		hidden_pickup.pressed.connect(_on_pickup_pressed)

func load_room(room: RoomData) -> void:
	if room == null:
		return
	var tex_path: String = str(BACKDROP_BY_TYPE.get(room.room_type, "res://assets/rooms/room_rust_office_backdrop.png"))
	if backdrop and ResourceLoader.exists(tex_path):
		backdrop.texture = load(tex_path) as Texture2D
	_pan_x = 0.0
	_pickup_collected = false
	if hidden_pickup:
		hidden_pickup.visible = true
	_recalc_bounds()
	_spawn_2d_props(room)

func _spawn_2d_props(room: RoomData) -> void:
	if _props_layer == null or pan_layer == null:
		return
	for child in _props_layer.get_children():
		child.queue_free()
	_props_layer.size = pan_layer.size
	for p in room.prop_placements:
		var prop_id := str(p.get("prop_id", ""))
		var sprite_path := "res://assets/objects/catalog/%s.png" % prop_id
		if not ResourceLoader.exists(sprite_path):
			continue
		var tr := TextureRect.new()
		tr.name = prop_id
		tr.texture = load(sprite_path) as Texture2D
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var z_val := clampf(float(p.get("z", 1.5)), 0.8, 2.6)
		var depth_t := (z_val - 0.8) / 1.8 # 0 = foreground, 1 = background
		var base_size := lerpf(150.0, 92.0, depth_t) * float(p.get("scale", 1.0))
		tr.size = Vector2(base_size, base_size)
		var norm_x := clampf((float(p.get("x", 0.0)) + 4.5) / 9.0, 0.08, 0.92)
		var norm_y := lerpf(0.74, 0.56, depth_t)
		tr.position = Vector2(norm_x * pan_layer.size.x - base_size * 0.5, norm_y * pan_layer.size.y - base_size)
		_props_layer.add_child(tr)

func _recalc_bounds() -> void:
	if not backdrop or not backdrop.texture:
		return
	var vp_size := get_viewport_rect().size
	var tex_size := backdrop.texture.get_size()
	if tex_size.y <= 0.0:
		return
	var scale_factor := vp_size.y / tex_size.y
	var scaled_w := tex_size.x * scale_factor
	pan_layer.size = Vector2(maxf(scaled_w, vp_size.x), vp_size.y)
	backdrop.size = pan_layer.size
	_max_pan = maxf((pan_layer.size.x - vp_size.x) * 0.5, 0.0)
	_pan_x = clampf(_pan_x, -_max_pan, _max_pan)
	_apply_pan()

func _is_startup_active() -> bool:
	var term := get_tree().root.find_child("TerminalUI", true, false)
	return term != null and term.has_method("is_startup_active") and bool(term.is_startup_active())

func _process(delta: float) -> void:
	if not visible or _is_startup_active():
		return
	if _max_pan <= 1.0:
		return
	var vp_size := get_viewport_rect().size
	var mouse_x := get_viewport().get_mouse_position().x
	var norm_x := clampf(mouse_x / maxf(vp_size.x, 1.0), 0.0, 1.0)

	var dir := 0.0
	if norm_x < edge_pan_margin:
		dir = 1.0 - (norm_x / edge_pan_margin)
	elif norm_x > (1.0 - edge_pan_margin):
		dir = -((norm_x - (1.0 - edge_pan_margin)) / edge_pan_margin)

	if Input.is_key_pressed(KEY_ALT):
		if Input.is_key_pressed(KEY_LEFT):
			dir = 1.0
		elif Input.is_key_pressed(KEY_RIGHT):
			dir = -1.0

	if absf(dir) > 0.01:
		_pan_x = clampf(_pan_x + dir * pan_speed * delta, -_max_pan, _max_pan)
		_apply_pan()

func _apply_pan() -> void:
	var vp_size := get_viewport_rect().size
	var base_x := (vp_size.x - pan_layer.size.x) * 0.5
	pan_layer.position = Vector2(base_x + _pan_x, 0.0)

func _on_pickup_pressed() -> void:
	if not visible or _pickup_collected or _is_startup_active():
		return
	_pickup_collected = true
	hidden_pickup.visible = false
	AudioManager.play_sfx("item_attained")
	var rs := get_tree().root.get_node_or_null("RunState")
	if rs != null and rs.has_method("add_pickup"):
		rs.add_pickup("med", 1)
	pickup_found.emit("Medkit (+25 HP)")
	var term := get_tree().root.find_child("TerminalUI", true, false)
	if term and term.has_method("_append_log"):
		term._append_log("[color=lime]@Picked up: Medkit (+25 HP) — use *use med to heal![/color]")
