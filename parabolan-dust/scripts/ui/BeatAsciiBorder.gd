extends Control

## Renders beat-synchronized random ASCII symbol effects inside the left & right
## pillarboxes ONLY when the screen is rendered in 4:3 aspect ratio.

const FONT_PATH := "res://assets/fonts/consolab.ttf"
const HIGH_GLYPHS: Array[String] = ["@", "#", "$", "%", "&", "*", "+", "=", "/", "\\", "^", "~", "|", "?", "!"]
const DECAY_GLYPHS: Array[String] = [".", ":", "-", "+", "*", "#"]
const CELL_W: float = 16.0
const CELL_H: float = 20.0

var _font: Font
var _rng := RandomNumberGenerator.new()
var _particles: Array[Dictionary] = [] # {x, y, glyph, life, max_life, color}
var _last_bpm: float = 105.0
var _last_beat: int = 0
var _beat_flash: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	if ResourceLoader.exists(FONT_PATH):
		_font = load(FONT_PATH) as Font
	else:
		_font = ThemeDB.fallback_font
	AudioManager.beat_hit.connect(_on_beat_hit)
	Settings.aspect_changed.connect(_on_aspect_changed)
	_on_aspect_changed(Settings.aspect_mode)

func _on_aspect_changed(mode: String) -> void:
	visible = (mode == "4:3")
	if not visible:
		_particles.clear()
	queue_redraw()

func _on_beat_hit(beat_index: int, bpm: float) -> void:
	if not visible:
		return
	_last_bpm = bpm
	_last_beat = beat_index
	_beat_flash = 1.0

	var pillar_w := _get_pillar_width()
	if pillar_w < CELL_W:
		return

	var is_downbeat := (beat_index % 4 == 0)
	var base_color := _pick_palette_color(beat_index)
	var cols := int(floor(pillar_w / CELL_W))
	var rows := int(floor(size.y / CELL_H))
	if cols <= 0 or rows <= 0:
		return

	# Spawn random ASCII burst characters on both left & right pillarboxes
	var burst_count := 16 if is_downbeat else 9
	var beat_dur := clampf(60.0 / maxf(bpm, 40.0), 0.25, 1.2)
	for _i in range(burst_count):
		var side := 0 if _rng.randf() < 0.5 else 1
		var c := _rng.randi_range(0, cols - 1)
		var r := _rng.randi_range(0, rows - 1)
		var px := c * CELL_W + 4.0 if side == 0 else (size.x - pillar_w) + c * CELL_W + 4.0
		var py := (r + 1) * CELL_H
		_particles.append({
			"x": px,
			"y": py,
			"glyph": HIGH_GLYPHS[_rng.randi_range(0, HIGH_GLYPHS.size() - 1)],
			"life": beat_dur * _rng.randf_range(0.8, 1.7),
			"max_life": beat_dur * 1.5,
			"color": base_color,
		})

	# Downbeat horizontal ASCII scanline wave across both pillarboxes
	if is_downbeat:
		var wave_row := _rng.randi_range(1, maxi(rows - 2, 1))
		var wave_glyphs: Array[String] = ["=", "/", ":", "~"]
		var wave_glyph: String = wave_glyphs[(beat_index / 4) % 4]
		for c in range(cols):
			for side in [0, 1]:
				var px := c * CELL_W + 4.0 if side == 0 else (size.x - pillar_w) + c * CELL_W + 4.0
				_particles.append({
					"x": px,
					"y": (wave_row + 1) * CELL_H,
					"glyph": wave_glyph,
					"life": beat_dur * 0.9,
					"max_life": beat_dur * 0.9,
					"color": Color(0.55, 1.0, 0.65, 1.0),
				})

	# Cap particle count to keep rendering ultra-light
	if _particles.size() > 260:
		_particles = _particles.slice(_particles.size() - 260)
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	if _beat_flash > 0.0:
		_beat_flash = maxf(_beat_flash - delta * 3.5, 0.0)
	if _particles.is_empty():
		return
	for i in range(_particles.size() - 1, -1, -1):
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			_particles.remove_at(i)
	queue_redraw()

func _draw() -> void:
	if not visible or _font == null:
		return
	var pillar_w := _get_pillar_width()
	if pillar_w < CELL_W:
		return

	for p in _particles:
		var t := clampf(float(p["life"]) / maxf(float(p["max_life"]), 0.01), 0.0, 1.0)
		var col: Color = p["color"]
		col.a = t * 0.85
		var ch: String = str(p["glyph"])
		# Degrade glyph density as it fades out (ASCII decay effect)
		if t < 0.55:
			var idx := clampi(int(floor(t * float(DECAY_GLYPHS.size()))), 0, DECAY_GLYPHS.size() - 1)
			ch = DECAY_GLYPHS[idx]
		draw_string(_font, Vector2(float(p["x"]), float(p["y"])), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)

	# Subtle BPM readout in bottom-left pillarbox
	var pulse_col := Color(0.30, 0.90, 0.45, 0.35 + _beat_flash * 0.55)
	var marker := "*" if _beat_flash > 0.35 else "."
	var label := "%d BPM %s" % [int(round(_last_bpm)), marker]
	if pillar_w >= 88.0:
		draw_string(_font, Vector2(8.0, size.y - 12.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, pulse_col)

func _get_pillar_width() -> float:
	if size.y <= 0.0:
		return 0.0
	var inner_w := size.y * (4.0 / 3.0)
	return maxf((size.x - inner_w) * 0.5, 0.0)

func _pick_palette_color(beat_index: int) -> Color:
	var palette: Array[Color] = [
		Color(0.28, 0.95, 0.42), # Terminal green
		Color(0.95, 0.72, 0.30), # Warm amber
		Color(0.35, 0.85, 0.98), # CRT cyan
		Color(0.82, 0.85, 0.78), # Dusty bone
	]
	return palette[(beat_index / 2) % palette.size()]
