extends AspectRatioContainer

## Syncs AspectRatioContainer ratio and 3D tablet framing with Settings.aspect_mode.

func _ready() -> void:
	_apply_aspect(Settings.get_aspect_ratio(), Settings.aspect_mode)
	Settings.aspect_changed.connect(_on_aspect_changed)

func _on_aspect_changed(new_ratio: float, mode_name: String) -> void:
	_apply_aspect(new_ratio, mode_name)

func _apply_aspect(new_ratio: float, _mode_name: String) -> void:
	ratio = new_ratio
	var tab_cont := get_node_or_null("GameContainer/Tablet3DContainer") as Control
	if tab_cont:
		tab_cont.anchor_left = 0.0
		tab_cont.anchor_top = 0.0
		tab_cont.anchor_right = 1.0
		tab_cont.anchor_bottom = 1.0
		tab_cont.offset_left = 0.0
		tab_cont.offset_top = 0.0
		tab_cont.offset_right = 0.0
		tab_cont.offset_bottom = 0.0
