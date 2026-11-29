extends AspectRatioContainer

## Syncs AspectRatioContainer ratio with Settings.aspect_mode.

func _ready() -> void:
	ratio = Settings.get_aspect_ratio()
	Settings.aspect_changed.connect(_on_aspect_changed)

func _on_aspect_changed(new_ratio: float, _mode_name: String) -> void:
	ratio = new_ratio
