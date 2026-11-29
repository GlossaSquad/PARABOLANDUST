extends Node

## Global user settings (aspect ratio switching: 3:4, 4:3, 16:9).
## Persists to user://settings.cfg.

signal aspect_changed(ratio: float, mode_name: String)

const CFG_PATH := "user://settings.cfg"

const ASPECT_RATIOS := {
	"4:3": 4.0 / 3.0,
	"16:9": 16.0 / 9.0,
}

const ASPECT_ALIASES := {
	"3:4": "4:3",
	"9:16": "16:9",
}

var aspect_mode: String = "4:3"

func _ready() -> void:
	_load_settings()

func set_aspect_mode(mode: String) -> void:
	var canonical: String = ASPECT_ALIASES.get(mode, mode)
	if not ASPECT_RATIOS.has(canonical):
		return
	aspect_mode = canonical
	_save_settings()
	aspect_changed.emit(ASPECT_RATIOS[canonical], canonical)

func get_aspect_ratio() -> float:
	return ASPECT_RATIOS.get(aspect_mode, 4.0 / 3.0)

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "aspect_mode", aspect_mode)
	cfg.save(CFG_PATH)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		var saved: String = str(cfg.get_value("display", "aspect_mode", "4:3"))
		var canonical: String = ASPECT_ALIASES.get(saved, saved)
		if ASPECT_RATIOS.has(canonical):
			aspect_mode = canonical
