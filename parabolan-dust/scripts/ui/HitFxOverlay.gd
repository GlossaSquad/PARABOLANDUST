class_name HitFxOverlay
extends Control

## Displays PNG special effects on top of the enemy zone whenever the player lands a hit.
## Drop any .png files into res://assets/vfx/hit/ — they are auto-discovered at runtime.
## Supports both imported Godot Texture2D resources and raw PNG files on disk.

const VFX_DIR := "res://assets/vfx/hit"

var _textures: Dictionary = {} # stem (lowercase) -> Texture2D
var _keys: Array[String] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	reload_vfx()

func reload_vfx() -> void:
	_textures.clear()
	_keys.clear()
	var dir := DirAccess.open(VFX_DIR)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while not fname.is_empty():
		if not dir.current_is_dir() and fname.to_lower().ends_with(".png"):
			var path := "%s/%s" % [VFX_DIR, fname]
			var tex := _load_png_texture(path)
			if tex != null:
				var stem := fname.get_basename().to_lower()
				_textures[stem] = tex
				_keys.append(stem)
		fname = dir.get_next()
	dir.list_dir_end()
	_keys.sort()

func _load_png_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var res := load(res_path)
		if res is Texture2D:
			return res
	var img := Image.new()
	var abs_path := ProjectSettings.globalize_path(res_path)
	if img.load(abs_path) == OK:
		return ImageTexture.create_from_image(img)
	return null

func get_vfx_names() -> Array[String]:
	return _keys.duplicate()

## Plays a PNG hit effect over the enemy center (upper-center above the 3D tablet).
## If effect_name is empty or not found, picks a random PNG from assets/vfx/hit/ (or a fallback flash).
func play_hit_fx(effect_name: String = "", dmg: int = 0) -> String:
	if _keys.is_empty():
		reload_vfx()

	var chosen_key := effect_name.to_lower().strip_edges()
	var tex: Texture2D = null
	if not chosen_key.is_empty() and _textures.has(chosen_key):
		tex = _textures[chosen_key]
	elif not _keys.is_empty():
		chosen_key = _keys[randi() % _keys.size()]
		tex = _textures[chosen_key]

	var center := Vector2(size.x * 0.5, size.y * 0.34)
	var jitter := Vector2(randf_range(-28.0, 28.0), randf_range(-18.0, 18.0))
	var spawn_pos := center + jitter

	if tex != null:
		var sprite := TextureRect.new()
		sprite.texture = tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var fx_size := Vector2(180.0, 180.0)
		sprite.size = fx_size
		sprite.pivot_offset = fx_size * 0.5
		sprite.position = spawn_pos - fx_size * 0.5
		sprite.rotation = randf_range(-0.18, 0.18)
		sprite.scale = Vector2(0.75, 0.75)
		add_child(sprite)

		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(sprite, "scale", Vector2(1.15, 1.15), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(sprite, "modulate:a", 0.0, 0.28).set_delay(0.14)
		tw.chain().tween_callback(sprite.queue_free)
		_spawn_dmg_pop(spawn_pos, dmg)
		return chosen_key

	# Fallback crisp pixel burst if no PNGs are in assets/vfx/hit/ yet
	var burst := ColorRect.new()
	burst.color = Color(1.0, 0.25, 0.2, 0.85)
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	burst.size = Vector2(96.0, 96.0)
	burst.pivot_offset = burst.size * 0.5
	burst.position = spawn_pos - burst.size * 0.5
	burst.rotation = randf_range(-0.4, 0.4)
	add_child(burst)

	var tw_fb := create_tween()
	tw_fb.set_parallel(true)
	tw_fb.tween_property(burst, "scale", Vector2(1.4, 1.4), 0.14)
	tw_fb.tween_property(burst, "modulate:a", 0.0, 0.22)
	tw_fb.chain().tween_callback(burst.queue_free)
	_spawn_dmg_pop(spawn_pos, dmg)
	return "fallback_flash"

func _spawn_dmg_pop(pos: Vector2, dmg: int) -> void:
	if dmg <= 0:
		return
	var lbl := Label.new()
	lbl.text = "-%d" % dmg
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 28)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.9, 0.2, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 1.0))
	lbl.add_theme_constant_override("outline_size", 5)
	lbl.position = pos + Vector2(-20.0, -56.0)
	add_child(lbl)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 36.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.15)
	tw.chain().tween_callback(lbl.queue_free)
