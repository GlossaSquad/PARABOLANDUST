extends Node3D

## Holds the 3D tablet mesh at bottom-center, adds subtle idle/pan tilt,
## and forwards keyboard events to the embedded TerminalViewport.

@onready var tablet_pivot: Node3D = %TabletPivot
@onready var terminal_viewport: SubViewport = %TerminalViewport

var _time: float = 0.0

func _ready() -> void:
	set_process_input(true)

func _process(delta: float) -> void:
	_time += delta
	if not tablet_pivot:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var norm_x := clampf(get_viewport().get_mouse_position().x / maxf(vp_size.x, 1.0), 0.0, 1.0)
	var target_yaw := lerpf(4.5, -4.5, norm_x)
	var bob_y := sin(_time * 1.8) * 0.008
	tablet_pivot.rotation_degrees.y = lerpf(tablet_pivot.rotation_degrees.y, target_yaw, minf(delta * 8.0, 1.0))
	tablet_pivot.position.y = bob_y

func _input(event: InputEvent) -> void:
	if terminal_viewport and (event is InputEventKey or event is InputEventMouseButton):
		terminal_viewport.push_input(event)
