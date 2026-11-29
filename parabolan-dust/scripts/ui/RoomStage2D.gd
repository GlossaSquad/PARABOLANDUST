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

var _pan_x: float = 0.0
var _max_pan: float = 200.0
var _pickup_collected: bool = false

signal pickup_found(pickup_name: String)

func _ready() -> void:
	_recalc_bounds()
	get_viewport().size_changed.connect(_recalc_bounds)
	if hidden_pickup:
		hidden_pickup.pressed.connect(_on_pickup_pressed)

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

func _process(delta: float) -> void:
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
	if _pickup_collected:
		return
	_pickup_collected = true
	hidden_pickup.visible = false
	pickup_found.emit("Rusted Can (+1 Scrap)")
	var term := get_tree().root.find_child("TerminalUI", true, false)
	if term and term.has_method("_append_log"):
		term._append_log("[color=lime]@Picked up: Rusted Can (+1 Scrap)[/color]")
