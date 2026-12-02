extends AspectRatioContainer

## Syncs AspectRatioContainer ratio and 3D tablet framing with Settings.aspect_mode.

func _ready() -> void:
	_apply_aspect(Settings.get_aspect_ratio(), Settings.aspect_mode)
	Settings.aspect_changed.connect(_on_aspect_changed)

func _on_aspect_changed(new_ratio: float, mode_name: String) -> void:
	_apply_aspect(new_ratio, mode_name)

func _apply_aspect(new_ratio: float, mode_name: String) -> void:
	ratio = new_ratio
	var tab_cont := get_node_or_null("GameContainer/Tablet3DContainer") as Control
	if tab_cont:
		if mode_name == "16:9":
			tab_cont.anchor_left = 0.22
			tab_cont.anchor_top = 0.50
			tab_cont.anchor_right = 0.78
			tab_cont.anchor_bottom = 1.02
		else:
			tab_cont.anchor_left = 0.14
			tab_cont.anchor_top = 0.52
			tab_cont.anchor_right = 0.86
			tab_cont.anchor_bottom = 1.02
