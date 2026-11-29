extends Control

## Retro console Settings overlay (toggled with Esc).
## Switches rendering aspect ratio between 3:4, 4:3, and 16:9.

@onready var btn_34: Button = %Btn34
@onready var btn_43: Button = %Btn43
@onready var btn_169: Button = %Btn169
@onready var btn_close: Button = %BtnClose
@onready var status_label: Label = %AspectStatus

func _ready() -> void:
	visible = false
	btn_34.pressed.connect(func(): _select_aspect("3:4"))
	btn_43.pressed.connect(func(): _select_aspect("4:3"))
	btn_169.pressed.connect(func(): _select_aspect("16:9"))
	btn_close.pressed.connect(func(): visible = false)
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		visible = not visible
		_refresh()
		get_viewport().set_input_as_handled()

func _select_aspect(mode: String) -> void:
	Settings.set_aspect_mode(mode)
	_refresh()

func _refresh() -> void:
	if status_label:
		status_label.text = "ASPECT: %s" % Settings.aspect_mode
