extends Node3D

## First-person 3D room camera with smooth left/right look-around
## and clickable 3D/Sprite3D edge pickup discovery.

@export var max_yaw_deg: float = 34.0
@export var yaw_speed_deg: float = 55.0
@export var edge_margin: float = 0.22

@onready var cam: Camera3D = %Camera3D
@onready var pickup_area: Area3D = %HiddenPickupArea

var _yaw_deg: float = 0.0
var _collected: bool = false

func _ready() -> void:
	if pickup_area:
		pickup_area.input_event.connect(_on_pickup_input_event)

func _process(delta: float) -> void:
	if not cam:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var mouse_x := get_viewport().get_mouse_position().x
	var norm_x := clampf(mouse_x / maxf(vp_size.x, 1.0), 0.0, 1.0)

	var dir := 0.0
	if norm_x < edge_margin:
		dir = 1.0 - (norm_x / edge_margin)
	elif norm_x > (1.0 - edge_margin):
		dir = -((norm_x - (1.0 - edge_margin)) / edge_margin)

	if Input.is_key_pressed(KEY_ALT):
		if Input.is_key_pressed(KEY_LEFT):
			dir = 1.0
		elif Input.is_key_pressed(KEY_RIGHT):
			dir = -1.0

	if absf(dir) > 0.01:
		_yaw_deg = clampf(_yaw_deg + dir * yaw_speed_deg * delta, -max_yaw_deg, max_yaw_deg)
		cam.rotation_degrees.y = _yaw_deg

func _on_pickup_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if _collected:
		return
	var term := get_tree().root.find_child("TerminalUI", true, false)
	if term and term.has_method("is_startup_active") and bool(term.is_startup_active()):
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_collected = true
		pickup_area.visible = false
		if term and term.has_method("_append_log"):
			term._append_log("[color=lime]@Picked up: Rusted Can (+1 Scrap)[/color]")
