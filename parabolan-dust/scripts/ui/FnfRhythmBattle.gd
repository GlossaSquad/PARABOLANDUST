extends Control

## Friday Night Funkin'-style 4-lane rhythm battle overlay for Parabolan Dust.
## Lanes: 0=LEFT (A/Left), 1=DOWN (S/Down), 2=UP (W/Up), 3=RIGHT (D/Right).

signal battle_finished(won: bool, score: int, max_combo: int, accuracy: float)

const LANE_COLORS: Array[Color] = [
	Color(0.95, 0.28, 0.85, 1.0), # Left - Magenta
	Color(0.22, 0.88, 0.98, 1.0), # Down - Cyan
	Color(0.32, 0.96, 0.42, 1.0), # Up   - Lime
	Color(0.98, 0.34, 0.34, 1.0), # Right - Red
]
const LANE_LABELS: Array[String] = ["<", "v", "^", ">"]

const HIT_SICK := 0.065
const HIT_GOOD := 0.120
const HIT_OK := 0.175
const MISS_WINDOW := 0.190
const SCROLL_SPEED := 230.0 # pixels per second (tuned for tablet/desktop viewport)

var _active: bool = false
var _track_id: String = "combat_boss"
var _enemy_name: String = "Rhythm Phantom"
var _bpm: float = 142.0
var _song_time: float = 0.0
var _song_duration: float = 28.0
var _notes: Array[Dictionary] = [] # { time: float, lane: int, hit: bool, missed: bool }
var _lane_flash: Array[float] = [0.0, 0.0, 0.0, 0.0]

var _score: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _hits: int = 0
var _misses: int = 0
var _tug_hp: float = 50.0 # 0 = defeat, 100 = instant win
var _judge_text: String = ""
var _judge_color: Color = Color.WHITE
var _judge_timer: float = 0.0
var _font: Font = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = load("res://assets/fonts/consolab.ttf") as Font

func is_battle_active() -> bool:
	return _active

static func generate_chart(bpm: float, num_beats: int = 48, seed_val: int = 42) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var sec_per_beat := 60.0 / maxf(bpm, 60.0)
	var out: Array[Dictionary] = []
	var patterns: Array = [
		[0, 1, 2, 3],
		[3, 2, 1, 0],
		[0, 2, 1, 3],
		[1, 1, 2, 3],
		[0, 3, 2, 1],
	]
	var lead_in := 2.0
	for b in range(num_beats):
		# Leave a brief breathing rest every 16th beat
		if b % 16 == 15:
			continue
		var pat: Array = patterns[(b / 4) % patterns.size()]
		var lane: int = int(pat[b % 4])
		var t := lead_in + float(b) * sec_per_beat
		out.append({"time": t, "lane": lane, "hit": false, "missed": false})
		# Add occasional eighth-note syncopation
		if b % 4 == 2 and rng.randf() < 0.55:
			var sub_lane := (lane + 1) % 4
			out.append({"time": t + sec_per_beat * 0.5, "lane": sub_lane, "hit": false, "missed": false})
	return out

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func start_battle(track_id: String = "combat_boss", enemy_name: String = "Rhythm Phantom") -> void:
	_active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_track_id = track_id
	_enemy_name = enemy_name
	var am := _get_am()
	_bpm = float(am.TRACK_BPM.get(track_id, 132.0)) if am != null else 132.0
	_notes = generate_chart(_bpm, 44, hash(enemy_name) + int(Time.get_ticks_msec() % 1000))
	_song_time = 0.0
	_song_duration = (float(_notes[_notes.size() - 1]["time"]) + 1.8) if not _notes.is_empty() else 20.0
	_score = 0
	_combo = 0
	_max_combo = 0
	_hits = 0
	_misses = 0
	_tug_hp = 50.0
	_judge_text = "GET READY!"
	_judge_color = Color(0.95, 0.95, 0.45)
	_judge_timer = 1.4
	_lane_flash = [0.0, 0.0, 0.0, 0.0]
	if am != null and am.has_method("play_music"):
		am.play_music(track_id, 0.25, true)
	queue_redraw()

func stop_battle(won: bool) -> void:
	if not _active:
		return
	_active = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var total := maxi(1, _hits + _misses)
	var acc := float(_hits) / float(total) * 100.0
	if is_inside_tree():
		var am := get_tree().root.get_node_or_null("AudioManager")
		if am != null and am.has_method("stop_music"):
			am.stop_music()
	battle_finished.emit(won, _score, _max_combo, acc)

func _input(event: InputEvent) -> void:
	if not _active or not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo:
		return
	if k.keycode == KEY_ESCAPE:
		return # Let VHS Pause handle ESC
	var lane := -1
	match k.keycode:
		KEY_LEFT, KEY_A: lane = 0
		KEY_DOWN, KEY_S: lane = 1
		KEY_UP, KEY_W: lane = 2
		KEY_RIGHT, KEY_D: lane = 3
	if lane >= 0:
		_on_lane_press(lane)
		get_viewport().set_input_as_handled()

func _on_lane_press(lane: int) -> void:
	_lane_flash[lane] = 1.0
	var best_idx := -1
	var best_diff := 999.0
	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		if bool(n["hit"]) or bool(n["missed"]) or int(n["lane"]) != lane:
			continue
		var diff := absf(float(n["time"]) - _song_time)
		if diff < best_diff:
			best_diff = diff
			best_idx = i

	var am := _get_am()
	if best_idx >= 0 and best_diff <= HIT_OK:
		_notes[best_idx]["hit"] = true
		_hits += 1
		_combo += 1
		_max_combo = maxi(_max_combo, _combo)
		if best_diff <= HIT_SICK:
			_score += 350
			_tug_hp = minf(100.0, _tug_hp + 4.0)
			_set_judge("SICK!", Color(0.30, 1.0, 0.55))
			if am: am.play_sfx("attack_crit", 0.04, 0.14, 0.45)
		elif best_diff <= HIT_GOOD:
			_score += 200
			_tug_hp = minf(100.0, _tug_hp + 2.5)
			_set_judge("GOOD", Color(0.35, 0.90, 1.0))
			if am: am.play_sfx("attack", 0.04, 0.12, 0.40)
		else:
			_score += 100
			_tug_hp = minf(100.0, _tug_hp + 1.0)
			_set_judge("OK", Color(1.0, 0.88, 0.35))
			if am: am.play_sfx("menu_select", 0.04, 0.10, 0.35)
		if _tug_hp >= 100.0:
			stop_battle(true)
	else:
		# Ghost tap miss
		_combo = 0
		_misses += 1
		_tug_hp = maxf(0.0, _tug_hp - 4.0)
		_set_judge("MISS", Color(1.0, 0.30, 0.30))
		if am: am.play_sfx("bad_command", 0.04, 0.15, 0.35)
		if _tug_hp <= 0.0:
			stop_battle(false)

func _set_judge(txt: String, col: Color) -> void:
	_judge_text = txt
	_judge_color = col
	_judge_timer = 0.55

func _process(delta: float) -> void:
	if not _active:
		return
	_song_time += delta
	for i in range(4):
		_lane_flash[i] = maxf(0.0, _lane_flash[i] - delta * 6.0)
	if _judge_timer > 0.0:
		_judge_timer = maxf(0.0, _judge_timer - delta)

	# Check passed/missed notes
	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		if not bool(n["hit"]) and not bool(n["missed"]):
			if _song_time - float(n["time"]) > MISS_WINDOW:
				n["missed"] = true
				_misses += 1
				_combo = 0
				_tug_hp = maxf(0.0, _tug_hp - 7.0)
				_set_judge("MISS", Color(1.0, 0.28, 0.28))
				var am := _get_am()
				if am: am.play_sfx("take_damage", 0.04, 0.15, 0.875)
				if _tug_hp <= 0.0:
					stop_battle(false)
					return

	if _song_time >= _song_duration:
		stop_battle(_tug_hp >= 50.0)
		return
	queue_redraw()

func _draw() -> void:
	if not _active:
		return
	var sz := size
	# Retro desktop window frame inside tablet screen
	draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.06, 0.09, 0.96), true)
	draw_rect(Rect2(2.0, 2.0, sz.x - 4.0, 20.0), Color(0.06, 0.16, 0.48, 1.0), true)
	draw_rect(Rect2(1.0, 1.0, sz.x - 2.0, sz.y - 2.0), Color(0.72, 0.74, 0.78, 1.0), false, 2.0)

	var cx := sz.x * 0.5
	var lane_w := clampf(sz.x * 0.105, 44.0, 68.0)
	var arrow_r := clampf(lane_w * 0.30, 13.0, 22.0)
	var start_x := cx - lane_w * 2.0
	var receptor_y := 52.0

	# Draw 4 lane tracks inside desktop window
	for l in range(4):
		var lx := start_x + float(l) * lane_w
		draw_rect(Rect2(lx + 3.0, 24.0, lane_w - 6.0, sz.y - 54.0), Color(0.11, 0.12, 0.16, 0.85), true)
		var r_col := LANE_COLORS[l].lerp(Color.WHITE, _lane_flash[l] * 0.65)
		_draw_arrow(Vector2(lx + lane_w * 0.5, receptor_y), l, arrow_r, Color(r_col.r, r_col.g, r_col.b, 0.40 + _lane_flash[l] * 0.60), false)

	# Draw incoming notes
	for n in _notes:
		if bool(n["hit"]) or bool(n["missed"]):
			continue
		var dt := float(n["time"]) - _song_time
		var ny := receptor_y + dt * SCROLL_SPEED
		if ny < 24.0 or ny > sz.y - 26.0:
			continue
		var l: int = int(n["lane"])
		var lx := start_x + float(l) * lane_w + lane_w * 0.5
		_draw_arrow(Vector2(lx, ny), l, arrow_r, LANE_COLORS[l], true)

	# Tug-of-war health bar at bottom of desktop window
	var bar_w := minf(340.0, sz.x - 36.0)
	var bar_x := (sz.x - bar_w) * 0.5
	var bar_y := sz.y - 22.0
	var player_w := bar_w * clampf(_tug_hp / 100.0, 0.0, 1.0)
	draw_rect(Rect2(bar_x - 1.0, bar_y - 1.0, bar_w + 2.0, 14.0), Color.WHITE, false, 1.5)
	draw_rect(Rect2(bar_x, bar_y, bar_w, 12.0), Color(0.85, 0.20, 0.25, 1.0), true)
	draw_rect(Rect2(bar_x + (bar_w - player_w), bar_y, player_w, 12.0), Color(0.25, 0.92, 0.42, 1.0), true)

	# Desktop titlebar & judge HUD
	if _font != null:
		var header := "FNF.EXE - %s | SCR:%d | CMB:%d [ARROWS/WASD]" % [_enemy_name, _score, _combo]
		draw_string(_font, Vector2(8.0, 16.0), header, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 16.0, 12, Color(0.95, 0.98, 1.0))
		if _judge_timer > 0.0 and not _judge_text.is_empty():
			draw_string(_font, Vector2(cx - 46.0, receptor_y + 46.0), _judge_text, HORIZONTAL_ALIGNMENT_CENTER, 92, 18, _judge_color)

func _draw_arrow(center: Vector2, lane: int, radius: float, col: Color, filled: bool) -> void:
	# Base arrow pointing UP, rotated per lane
	var pts := PackedVector2Array([
		Vector2(0.0, -radius),
		Vector2(radius * 0.85, 0.0),
		Vector2(radius * 0.35, 0.0),
		Vector2(radius * 0.35, radius * 0.85),
		Vector2(-radius * 0.35, radius * 0.85),
		Vector2(-radius * 0.35, 0.0),
		Vector2(-radius * 0.85, 0.0),
	])
	var angle := 0.0
	match lane:
		0: angle = -PI * 0.5 # Left
		1: angle = PI        # Down
		2: angle = 0.0       # Up
		3: angle = PI * 0.5  # Right
	var xformed := PackedVector2Array()
	for p in pts:
		xformed.append(center + p.rotated(angle))
	if filled:
		draw_colored_polygon(xformed, col)
	else:
		xformed.append(xformed[0])
		draw_polyline(xformed, col, 3.0)
