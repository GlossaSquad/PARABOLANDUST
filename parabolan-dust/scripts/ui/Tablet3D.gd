extends Node3D

## Holds the 3D tablet mesh at bottom-center.
## Press Alt (or @flip) to instantly flip 180 degrees (no animation) to read
## all commands carved onto the back surface.

@onready var tablet_pivot: Node3D = %TabletPivot
@onready var terminal_viewport: SubViewport = %TerminalViewport
@onready var back_viewport: SubViewport = %BackViewport
@onready var casing_mesh: MeshInstance3D = %CasingMesh
@onready var screen_mesh: MeshInstance3D = %ScreenMesh
@onready var back_mesh: MeshInstance3D = %BackMesh

var _time: float = 0.0
var _is_flipped: bool = false

func _ready() -> void:
	set_process_input(true)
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

func toggle_flip() -> void:
	_is_flipped = not _is_flipped
	if tablet_pivot:
		tablet_pivot.rotation_degrees.y = 180.0 if _is_flipped else 0.0

func _process(delta: float) -> void:
	_time += delta
	if not tablet_pivot:
		return
	var vp_size := get_viewport().get_visible_rect().size
	var norm_x := clampf(get_viewport().get_mouse_position().x / maxf(vp_size.x, 1.0), 0.0, 1.0)
	var base_yaw := 180.0 if _is_flipped else 0.0
	var tilt := lerpf(4.0, -4.0, norm_x)
	tablet_pivot.rotation_degrees.y = base_yaw + tilt
	tablet_pivot.position.y = sin(_time * 1.8) * 0.008

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ALT:
		toggle_flip()
		get_viewport().set_input_as_handled()
		return
	if not _is_flipped and terminal_viewport and (event is InputEventKey or event is InputEventMouseButton):
		terminal_viewport.push_input(event)
