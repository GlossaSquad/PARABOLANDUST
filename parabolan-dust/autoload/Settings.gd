extends Node

## Global user settings (aspect ratio, music/SFX volumes, controls, command aliases).
## Persists to user://settings.cfg.

signal aspect_changed(ratio: float, mode_name: String)
signal settings_changed()

const CFG_PATH := "user://settings.cfg"

const ASPECT_RATIOS := {
	"4:3": 4.0 / 3.0,
	"16:9": 16.0 / 9.0,
}

const ASPECT_ALIASES := {
	"3:4": "4:3",
	"9:16": "16:9",
}

const END_TURN_OPTIONS: Array[String] = [";", "end", "done"]
## Vertical FOV of the room camera, in degrees. The flat keeps its own wider base and shifts with it.
const FOV_MIN := 40.0
const FOV_MAX := 76.0
const FOV_STEP := 2.0
const FOV_DEFAULT := 52.0
const DEV_SUDO_CODE: String = "00220011"

var aspect_mode: String = "4:3"
var fov: float = FOV_DEFAULT
var music_volume: float = 0.80
var sfx_volume: float = 0.85
var end_turn_key: String = ";"
var terminal_mouse_enabled: bool = false
var boot_count: int = 0
var dev_sudo_unlocked: bool = false
var cmd_history: Array[String] = []
var aliases: Dictionary = {
	"a": "attack",
	"h": "heal",
	"e": "enter",
}

func _ready() -> void:
	_load_settings()
	_apply_audio_and_controls()
	_apply_retro_cursor()

func _load_cursor_tex(res_path: String) -> Texture2D:
	var img: Image = null
	if ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			img = t.get_image()
	if img == null:
		var abs_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(abs_p):
			img = Image.load_from_file(abs_p)
	if img == null:
		return null
	# Pixelate to chunky low-res retro cursor (12x12 -> 24x24 nearest-neighbor)
	var low := img.duplicate() as Image
	low.resize(12, 12, Image.INTERPOLATE_NEAREST)
	low.resize(24, 24, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(low)

func _apply_retro_cursor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var arrow := _load_cursor_tex("res://assets/ui/cursors/arrow.png")
	if arrow != null:
		Input.set_custom_mouse_cursor(arrow, Input.CURSOR_ARROW, Vector2(2, 2))
		Input.set_custom_mouse_cursor(arrow, Input.CURSOR_POINTING_HAND, Vector2(2, 2))
	var ibeam := _load_cursor_tex("res://assets/ui/cursors/ibeam.png")
	if ibeam != null:
		Input.set_custom_mouse_cursor(ibeam, Input.CURSOR_IBEAM, Vector2(10, 12))

func set_aspect_mode(mode: String) -> void:
	var canonical: String = ASPECT_ALIASES.get(mode, mode)
	if not ASPECT_RATIOS.has(canonical):
		return
	aspect_mode = canonical
	_save_settings()
	aspect_changed.emit(ASPECT_RATIOS[canonical], canonical)
	settings_changed.emit()

func set_fov(val: float) -> void:
	fov = clampf(val, FOV_MIN, FOV_MAX)
	_save_settings()
	settings_changed.emit()

func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	AudioManager.set_music_volume(music_volume)
	_save_settings()
	settings_changed.emit()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	AudioManager.set_sfx_volume(sfx_volume)
	_save_settings()
	settings_changed.emit()

func set_end_turn_key(key_str: String) -> void:
	if key_str.strip_edges().is_empty():
		return
	end_turn_key = key_str.strip_edges()
	RunState.end_turn_keyword = end_turn_key
	_save_settings()
	settings_changed.emit()

func set_terminal_mouse_enabled(enabled: bool) -> void:
	terminal_mouse_enabled = enabled
	_save_settings()
	settings_changed.emit()

func set_alias(short_cmd: String, target_cmd: String) -> void:
	var k := short_cmd.strip_edges().to_lower()
	var v := target_cmd.strip_edges()
	if k.is_empty():
		return
	if v.is_empty():
		aliases.erase(k)
	else:
		aliases[k] = v
	_save_settings()
	settings_changed.emit()

func get_aspect_ratio() -> float:
	return ASPECT_RATIOS.get(aspect_mode, 4.0 / 3.0)

func consume_boot_intro_is_rare(rare_chance: float = 0.10) -> bool:
	var is_first_startup := (boot_count <= 0)
	boot_count += 1
	_save_settings()
	if is_first_startup:
		return false
	return randf() < rare_chance

func record_cmd_history(cmd: String, max_items: int = 50) -> void:
	var clean := cmd.strip_edges()
	if clean.is_empty():
		return
	var existing_idx := cmd_history.find(clean)
	if existing_idx >= 0:
		cmd_history.remove_at(existing_idx)
	cmd_history.append(clean)
	if cmd_history.size() > max_items:
		cmd_history = cmd_history.slice(cmd_history.size() - max_items)
	_save_settings()

func unlock_dev_sudo() -> void:
	dev_sudo_unlocked = true
	_save_settings()
	settings_changed.emit()

func is_dev_sudo_unlocked() -> bool:
	return dev_sudo_unlocked

func _apply_audio_and_controls() -> void:
	AudioManager.set_music_volume(music_volume)
	AudioManager.set_sfx_volume(sfx_volume)
	RunState.end_turn_keyword = end_turn_key

func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "aspect_mode", aspect_mode)
	cfg.set_value("display", "fov", fov)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("controls", "end_turn_key", end_turn_key)
	cfg.set_value("controls", "terminal_mouse_enabled", terminal_mouse_enabled)
	cfg.set_value("aliases", "map", aliases)
	cfg.set_value("meta", "boot_count", boot_count)
	cfg.set_value("dev", "sudo_unlocked", dev_sudo_unlocked)
	cfg.set_value("terminal", "cmd_history", cmd_history)
	cfg.save(CFG_PATH)

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		var saved: String = str(cfg.get_value("display", "aspect_mode", "4:3"))
		var canonical: String = ASPECT_ALIASES.get(saved, saved)
		if ASPECT_RATIOS.has(canonical):
			aspect_mode = canonical
		fov = clampf(float(cfg.get_value("display", "fov", FOV_DEFAULT)), FOV_MIN, FOV_MAX)
		music_volume = clampf(float(cfg.get_value("audio", "music_volume", 0.80)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
		end_turn_key = str(cfg.get_value("controls", "end_turn_key", ";"))
		terminal_mouse_enabled = bool(cfg.get_value("controls", "terminal_mouse_enabled", false))
		boot_count = maxi(int(cfg.get_value("meta", "boot_count", 0)), 0)
		dev_sudo_unlocked = bool(cfg.get_value("dev", "sudo_unlocked", false))
		var saved_aliases: Variant = cfg.get_value("aliases", "map", aliases)
		if saved_aliases is Dictionary:
			aliases = saved_aliases
		var saved_hist: Variant = cfg.get_value("terminal", "cmd_history", [])
		if saved_hist is Array:
			cmd_history.clear()
			for entry in saved_hist:
				var s := str(entry).strip_edges()
				if not s.is_empty() and not cmd_history.has(s):
					cmd_history.append(s)
