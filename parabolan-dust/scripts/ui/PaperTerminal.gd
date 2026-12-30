extends Control

## The terminal without a tablet: after the trap room smashed it (RunState.tablet_broken) the
## player writes the same commands with a pen on a sheet of paper.
## TerminalUI still owns the input line, the log and the rules; it calls show_state() and this
## node only draws them as handwriting:
## - every typed letter is written stroke by stroke, a deleted one is crossed out;
## - with an attack or at the end of the turn the sheet is crumpled up and thrown (throw_sheet),
##   a focused attack folds it into a paper plane first;
## - a parry with F holds the sheet up and the enemy rips it in half (play_parry_rip);
## - after both, the next sheet is torn out of the notepad;
## - with nothing to write for a while the hand taps the pen and doodles in the corner.
## The handwriting itself (letters, doodles) is in PaperInk.gd.
## Drawn on a low-res grid like EnemyTurnScale, sprites come from assets/pngs/paper/.
## Loaded with preload() (no class_name) so a fresh clone runs without an editor re-import.

const PaperInk := preload("res://scripts/ui/PaperInk.gd")
const PAPER_DIR := "res://assets/pngs/paper/"
const HANDS_DIR := "res://assets/pngs/hands/"
const GRID_H := 270.0 ## same pixel size as EnemyTurnScale

# Sheet layout, in big pixels from its top left corner. The ruled lines are 12 px apart.
const W := 250
const H := 168
const TEXT_X := 29
const TEXT_W := 214
## The chars left, circled in the margin above the left hand.
const COUNT_AT := Vector2i(1, 29)
const COUNT_SIZE := Vector2i(23, 18)
# Text sits on the ruled lines, so these are the y of its base line.
const HEADER_Y := 27
const LOG_Y := 39
const LOG_ROWS := 6
const ROW_H := 12
const CMD_LINE_Y := 123 ## first of the two big rows the command is written on
const CMD_ROW_H := 24
const CMD_Y := 103 ## the part of the sheet they take up, doodles included
const CMD_H := 62
const PROMPT_W := 16

# Hand sprites are drawn at 2 big pixels per sprite pixel.
const HAND_SCALE := 2.0
const LEFT_THUMB := Vector2(107, 4) ## sprite pixel that holds the paper
## The right hand: writing, resting with the pen, gripping paper. "at" = pen or thumb tip in the sprite.
const RIGHT_HANDS := {
	"write": {"file": "hand_write.png", "at": Vector2(0, 55)},
	"rest": {"file": "hand_pen.png", "at": Vector2(0, 89)},
	"grip": {"file": "hand_grip.png", "at": Vector2(0, 28)},
}
const WRITE_IDLE := 0.7 ## seconds without a key before the hand moves off the text

# Ctrl +/-: size of the sheet and the hands on the screen.
const ZOOM_MIN := 0.7
const ZOOM_MAX := 1.4
const ZOOM_STEP := 0.1

const CRUMPLE_TIME := 0.16
const BALL_TIME := 0.24 ## flight, the command takes effect when it lands
const BALL_FALL := 0.51 ## it bounces off and drops
const FOLD_STEP := 0.06 ## seconds per folding frame
const FOLD_H := 212 ## a frame of fold.png is W x FOLD_H
## Where the left hand holds the paper in each folding frame, the right one mirrors it.
const FOLD_HOLD: Array[Vector2] = [
	Vector2(20, 66), Vector2(44, 80), Vector2(42, 84), Vector2(62, 126), Vector2(76, 134), Vector2(78, 122), Vector2(80, 122),
]
const AIM_TIME := 0.24 ## the plane is drawn back and let go
const PLANE_TIME := 0.62
const PLANE_CELL := Vector2(150, 120)
const PLANE_FLY := 9 ## cells of plane.png: 1 in the hand, then these, then PLANE_FALL
const PLANE_FALL := 6
const SHIELD_TIME := 0.09
const RIPPED_TIME := 0.30 ## empty hands before the next sheet, also after the plane
const FETCH_TIME := 0.55
const HALVES_TIME := 0.8
const CLOSE_TIME := 0.35
const MAX_CELLS := 70

# Nothing to write.
const TAP_AT := 2.4 ## seconds without a key
const TAP_STEP := 0.17
const TAPS := 3
const DOODLE_AT := 5.0
const DOODLE_SPEED := 210.0 ## path points per second
const DOODLE_W := 42
const DOODLE_MAX := 3 ## on one sheet, a long command still fits next to them
const DOODLE_Y := 158

const PAPER_TINT := Color(0.93, 0.91, 0.87) ## a dim room, not an office

enum Sheet { READY, CRUMPLE, FOLD, SHIELD, NONE, FETCH }

var covered: bool = false ## something else fills the screen right now

var _open: bool = false
var _close_t: float = 0.0
var _sheet: int = Sheet.NONE
var _sheet_t: float = 0.0
var _tear_played: bool = false
var _ball_t: float = -1.0 ## the thrown ball or plane, < 0 = none
var _is_plane: bool = false
var _fold_tex: ImageTexture = null ## the folding frames with the player's own text on them
var _ball_from: Vector2 = Vector2.ZERO
var _on_hit: Callable = Callable()
var _halves: Array[Texture2D] = []
var _halves_t: float = 0.0
var _halves_at: Vector2 = Vector2.ZERO
var _shake_t: float = 1.0
var _twitch_t: float = 1.0

var _text: String = ""
var _cursor: int = 0
var _chars: int = 0
var _over: bool = false
var _busy: bool = false ## enemy turn: nothing to write
## Letters of the command: {"ch", "v" variant, "p" written 0..1, "crossed", "cp" crossed out 0..1, "x", "row", "dy"}
var _cells: Array[Dictionary] = []
var _first_row: int = 0
var _pen: Vector2 = Vector2.ZERO ## sheet pixel under the pen
var _since_key: float = 9.0
var _idle_t: float = 0.0
var _doodles: Array[Dictionary] = [] ## on this sheet: {"ink", "p" drawn 0..1, "x"}
var _doodle_bag: Array = []
var _is_doodling: bool = false ## the last one is being drawn
var _scratch_t: float = 0.0
var _hand: Vector2 = Vector2.ZERO ## tip of the pen or the thumb, big pixels
var _hand_kind: String = "rest"
var _hand_set: bool = false
var _zoom: float = 1.0
var _zoom_shown: float = 1.0

var _notes_key: String = ""
var _log_lines: Array[String] = [] ## wrapped
var _header: Array[String] = ["", ""]
var _scroll: int = 0
var _reveal: float = 0.0
var _notes_img: Image = null
var _notes_tex: ImageTexture = null
var _cmd_img: Image = null
var _cmd_tex: ImageTexture = null
var _cmd_dirty: bool = true
var _count_img: Image = null
var _count_tex: ImageTexture = null

var _tex: Dictionary = {} ## file name -> Texture2D (null = missing)
var _images: Dictionary = {} ## the same for the images that get written on

func _ready() -> void:
	name = "PaperTerminal"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_notes_img = Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	_notes_tex = ImageTexture.create_from_image(_notes_img)
	_cmd_img = Image.create_empty(W, CMD_H, false, Image.FORMAT_RGBA8)
	_cmd_tex = ImageTexture.create_from_image(_cmd_img)
	_count_img = Image.create_empty(COUNT_SIZE.x, COUNT_SIZE.y, false, Image.FORMAT_RGBA8)
	_count_tex = ImageTexture.create_from_image(_count_img)
	_draw_count()

# --- Called by TerminalUI ---------------------------------------------------------

func open() -> void:
	_open = true
	_close_t = 0.0
	_text = ""
	_cells.clear()
	_notes_key = ""
	_scroll = 0
	_ball_t = -1.0
	_on_hit = Callable()
	_halves.clear()
	_hand_set = false
	_cmd_dirty = true
	_go(Sheet.FETCH)

func close(instant: bool = false) -> void:
	_open = false
	_on_hit = Callable()
	if instant:
		_close_t = CLOSE_TIME
		visible = false

## s = {"text", "cursor", "chars", "over", "busy", "header": [left, right], "log": plain lines}
func show_state(s: Dictionary) -> void:
	_cursor = int(s["cursor"])
	_busy = bool(s["busy"])
	if int(s["chars"]) != _chars or bool(s["over"]) != _over:
		_chars = int(s["chars"])
		_over = bool(s["over"])
		_draw_count()
	_set_text(str(s["text"]))
	var header: Array = s["header"]
	var log_lines: Array = s["log"]
	var key := "%s\n%s\n%s" % [header[0], header[1], "\n".join(log_lines)]
	if key == _notes_key:
		return
	_notes_key = key
	_scroll = 0
	_header = [str(header[0]), str(header[1])]
	_log_lines.clear()
	for l in log_lines:
		_log_lines.append_array(_wrap(str(l), TEXT_W))
	_draw_notes()

## The line was sent without throwing the sheet: start an empty one, nothing is crossed out.
func next_line() -> void:
	_cells.clear()
	_text = ""
	_cmd_dirty = true

func is_throwing() -> bool:
	return _on_hit.is_valid()

## Throws the sheet at the enemy, as a crumpled ball or a paper plane; on_hit is called when it lands.
func throw_sheet(on_hit: Callable = Callable(), as_plane: bool = false) -> void:
	_is_plane = as_plane and _make_fold()
	next_line()
	_ball_t = -1.0
	_on_hit = on_hit
	if _is_plane:
		AudioManager.play_sfx("paper_fold", 0.05)
		_go(Sheet.FOLD)
	else:
		AudioManager.play_sfx("paper_crumple", 0.08)
		_go(Sheet.CRUMPLE)

## F in time: the sheet takes the strike instead of the player.
func play_parry_rip() -> void:
	next_line()
	_go(Sheet.SHIELD)

func play_parry_whiff() -> void:
	_twitch_t = 0.0

func play_hit_recoil() -> void:
	_shake_t = 0.0

func zoom(dir: int) -> void:
	_zoom = clampf(_zoom + ZOOM_STEP * dir, ZOOM_MIN, ZOOM_MAX)
	AudioManager.play_sfx("tablet_zoom")

func scroll_log(dir: int) -> void:
	_scroll = clampi(_scroll - dir * (LOG_ROWS - 2), 0, maxi(0, _log_lines.size() - LOG_ROWS))
	_draw_notes()

# --- Time -------------------------------------------------------------------------

func _go(sheet: int) -> void:
	_sheet = sheet
	_sheet_t = 0.0
	_tear_played = false
	_idle_t = 0.0
	_is_doodling = false
	if sheet == Sheet.FETCH: # a clean one
		_doodles.clear()
		_layout_cells()
		_cmd_dirty = true

func _process(delta: float) -> void:
	if not _open:
		_close_t += delta
		if _close_t >= CLOSE_TIME:
			visible = false
			return
	visible = not covered
	_shake_t += delta
	_twitch_t += delta
	_since_key += delta
	_zoom_shown = move_toward(_zoom_shown, _zoom, delta * 1.2)
	_reveal = minf(1.0, _reveal + delta / 0.30)
	_tick_sheet(delta)
	if not _halves.is_empty():
		_halves_t += delta
		if _halves_t >= HALVES_TIME:
			_halves.clear()
	if _sheet == Sheet.READY:
		if not _tick_writing(delta):
			_tick_idle(delta)
	if _cmd_dirty:
		_draw_command()
	_tick_hand(delta)
	queue_redraw()
	_tick_ball(delta) # last: the landing runs the command, which may close the paper

func _tick_sheet(delta: float) -> void:
	_sheet_t += delta
	match _sheet:
		Sheet.CRUMPLE:
			if _sheet_t >= CRUMPLE_TIME:
				_ball_t = 0.0
				_ball_from = _sheet_center()
				_go(Sheet.FETCH)
		Sheet.FOLD:
			if _sheet_t >= _fold_time() + AIM_TIME:
				_ball_t = 0.0
				_ball_from = _aim_pos(1.0)
				AudioManager.play_sfx("plane_throw", 0.06)
				_go(Sheet.NONE) # watch it go first
		Sheet.SHIELD:
			if _sheet_t >= SHIELD_TIME:
				_halves_at = _shield_center(1.0)
				_make_halves()
				_halves_t = 0.0
				AudioManager.play_sfx("paper_rip", 0.05)
				_go(Sheet.NONE)
		Sheet.NONE:
			if _open and _sheet_t >= RIPPED_TIME:
				_go(Sheet.FETCH)
		Sheet.FETCH:
			if not _tear_played and _sheet_t >= FETCH_TIME * 0.32:
				_tear_played = true
				_reveal = 0.0
				AudioManager.play_sfx("paper_rip", 0.10, 0.0, 0.6)
			if _sheet_t >= FETCH_TIME:
				_reveal = 0.0
				_go(Sheet.READY)

func _tick_ball(delta: float) -> void:
	if _ball_t < 0.0:
		return
	var before := _ball_t
	_ball_t += delta
	var lands := PLANE_TIME if _is_plane else BALL_TIME
	if before < lands and _ball_t >= lands and _on_hit.is_valid():
		var hit := _on_hit
		_on_hit = Callable()
		hit.call()
	if _ball_t >= lands + BALL_FALL:
		_ball_t = -1.0

# --- Handwriting ------------------------------------------------------------------

func _set_text(text: String) -> void:
	if text == _text:
		return
	var keep := 0
	while keep < mini(text.length(), _text.length()) and text[keep] == _text[keep]:
		keep += 1
	_text = text
	_since_key = 0.0
	_idle_t = 0.0
	_is_doodling = false # left unfinished
	var kept: Array[Dictionary] = []
	var live := 0
	for c in _cells:
		if not bool(c["crossed"]):
			live += 1
			if live > keep:
				if c["ch"] == " " or float(c["p"]) <= 0.0:
					continue # nothing on the paper yet
				c["crossed"] = true
		kept.append(c)
	_cells = kept
	for i in range(keep, text.length()):
		_cells.append({"ch": text[i], "v": randi() % PaperInk.VARIANTS, "p": 0.0, "crossed": false, "cp": 0.0, "x": 0, "row": 0, "dy": randi_range(-1, 1)})
	if _cells.size() > MAX_CELLS: # too messy: go on without the crossed out letters
		_cells.assign(_cells.filter(func(c: Dictionary) -> bool: return not bool(c["crossed"])))
	_layout_cells()
	_cmd_dirty = true

func _cell_w(c: Dictionary) -> float:
	return PaperInk.char_w(c["ch"], PaperInk.BIG)

func _cell_ink(c: Dictionary) -> Dictionary:
	return PaperInk.letter(c["ch"], int(c["v"]), PaperInk.BIG)

func _layout_cells() -> void:
	var x := float(PROMPT_W)
	var row := 0
	var space := float(TEXT_W)
	var was_crossed := false
	for c in _cells:
		var w := _cell_w(c)
		if bool(c["crossed"]) != was_crossed: # a gap around what is crossed out
			was_crossed = not was_crossed
			x += 4.0
		if x + w > space:
			x = 0.0
			row += 1
			space = float(TEXT_W - DOODLE_W * _doodles.size()) # they are in the way from the second row on
		c["x"] = x
		c["row"] = row
		x += w
	_first_row = maxi(0, row - 1)

## Sheet pixel where a letter starts on its ruled line.
func _cell_pos(c: Dictionary) -> Vector2:
	return Vector2(TEXT_X + roundf(float(c["x"])), CMD_LINE_Y + (int(c["row"]) - _first_row) * CMD_ROW_H + int(c["dy"]))

func _is_unfinished(c: Dictionary) -> bool:
	return float(c["p"]) < 1.0 or (bool(c["crossed"]) and float(c["cp"]) < 1.0)

## False = everything is written already.
func _tick_writing(delta: float) -> bool:
	var left := 0
	for c in _cells:
		if _is_unfinished(c):
			left += 1
	if left == 0:
		return false
	_since_key = 0.0
	_cmd_dirty = true
	var budget := delta * (14.0 + left * 8.0) # letters; the pen hurries when it falls behind
	for c in _cells:
		if budget <= 0.0:
			break
		if float(c["p"]) < 1.0:
			var step := minf(budget, 1.0 - float(c["p"]))
			c["p"] = 1.0 if c["ch"] == " " else float(c["p"]) + step
			budget -= step
			_pen = _cell_pos(c) + (Vector2(3.0, -4.0) if c["ch"] == " " else PaperInk.pen_at(_cell_ink(c), float(c["p"])))
		if bool(c["crossed"]) and float(c["cp"]) < 1.0 and budget > 0.0:
			var cross := minf(budget * 2.0, 1.0 - float(c["cp"]))
			c["cp"] = float(c["cp"]) + cross
			budget -= cross * 0.5
			_pen = _cell_pos(c) + Vector2(_cell_w(c) * float(c["cp"]), -5.0)
	return true

## The player is thinking: taps the pen, then draws something in the corner of the sheet.
func _tick_idle(delta: float) -> void:
	if _busy or covered or not _open:
		_idle_t = 0.0
		_is_doodling = false
		return
	if _is_doodling:
		var d := _doodles[-1]
		var ink: Dictionary = d["ink"]
		d["p"] = minf(1.0, float(d["p"]) + delta * DOODLE_SPEED / maxi(1, (ink["path"] as PackedVector2Array).size()))
		_pen = Vector2(int(d["x"]), DOODLE_Y) + PaperInk.pen_at(ink, float(d["p"]))
		_since_key = 0.0
		_cmd_dirty = true
		_scratch_t -= delta
		if _scratch_t <= 0.0:
			_scratch_t = randf_range(0.14, 0.26)
			AudioManager.play_sfx("pen_write", 0.15, 0.0, 0.5)
		if float(d["p"]) >= 1.0:
			_is_doodling = false
			_idle_t = 0.0
		return
	var before := _idle_t
	_idle_t += delta
	for i in range(TAPS):
		var down := TAP_AT + TAP_STEP * (i + 1)
		if before < down and _idle_t >= down:
			AudioManager.play_sfx("pen_tap", 0.08)
	if _idle_t < DOODLE_AT:
		return
	_idle_t = 0.0
	if _doodles.size() >= DOODLE_MAX or _cells.any(func(c: Dictionary) -> bool: return int(c["row"]) > 0):
		return # no room left
	if _doodle_bag.is_empty():
		_doodle_bag = PaperInk.DOODLES.keys()
		_doodle_bag.shuffle()
	_doodles.append({"ink": PaperInk.doodle(str(_doodle_bag.pop_back())), "p": 0.0, "x": TEXT_X + TEXT_W - DOODLE_W * (_doodles.size() + 1) + 8})
	_is_doodling = true

func _draw_command() -> void:
	_cmd_dirty = false
	_cmd_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var line := CMD_LINE_Y - CMD_Y
	if _first_row == 0:
		PaperInk.stamp(_cmd_img, PaperInk.letter(">", 0, PaperInk.BIG), TEXT_X, line)
	for d in _doodles:
		PaperInk.stamp(_cmd_img, d["ink"], int(d["x"]), DOODLE_Y - CMD_Y, float(d["p"]))
	for c in _cells:
		if int(c["row"]) < _first_row:
			continue
		var at := Vector2i(_cell_pos(c)) - Vector2i(0, CMD_Y)
		if c["ch"] != " ":
			PaperInk.stamp(_cmd_img, _cell_ink(c), at.x, at.y, float(c["p"]))
		if bool(c["crossed"]):
			# struck through twice, there and back; the lines of neighbours join up
			var w := ceili(_cell_w(c)) + 2
			var drawn := int(w * 2 * float(c["cp"]))
			var line_y := line + (int(c["row"]) - _first_row) * CMD_ROW_H
			for i in range(mini(drawn, w)):
				_cmd_img.fill_rect(Rect2i(at.x + i, line_y - 7, 1, 1), PaperInk.INK[1])
			for i in range(maxi(0, drawn - w)):
				_cmd_img.fill_rect(Rect2i(at.x + w - 1 - i, line_y - 4, 1, 2), PaperInk.INK[1])
	_cmd_tex.update(_cmd_img)

func _draw_count() -> void:
	_count_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var num := str(_chars)
	_stamp_text(_count_img, num, (COUNT_SIZE.x - _text_w(num)) * 0.5, 12)
	var mid := Vector2(COUNT_SIZE - Vector2i.ONE) * 0.5
	for i in range(90): # one loop of the pen that does not quite meet its start, two when over the limit
		var a := i / 90.0 * (TAU * 1.06) - 1.9
		_count_img.set_pixelv(Vector2i((mid + Vector2(cos(a), sin(a)) * (mid - Vector2(0.6, 0.6) - Vector2.ONE * (i / 90.0))).round()), PaperInk.INK[2])
		if _over:
			_count_img.set_pixelv(Vector2i((mid + Vector2(cos(a + 0.4), sin(a + 0.4)) * (mid - Vector2(2.2, 1.4))).round()), PaperInk.INK[1])
	_count_tex.update(_count_img)

func _draw_notes() -> void:
	_notes_img.fill(Color(0.0, 0.0, 0.0, 0.0))
	_stamp_text(_notes_img, _header[0], TEXT_X, HEADER_Y)
	_stamp_text(_notes_img, _header[1], TEXT_X + TEXT_W - _text_w(_header[1]), HEADER_Y)
	var end := _log_lines.size() - _scroll
	var first := maxi(0, end - LOG_ROWS)
	for i in range(first, end):
		_stamp_text(_notes_img, _log_lines[i], TEXT_X, LOG_Y + (i - first) * ROW_H)
	_notes_tex.update(_notes_img)

func _wrap(text: String, width: int) -> Array[String]:
	var out: Array[String] = []
	var line := ""
	for word in text.split(" ", false):
		var longer := word if line.is_empty() else line + " " + word
		if _text_w(longer) <= width:
			line = longer
			continue
		if not line.is_empty():
			out.append(line)
		line = word
		while _text_w(line) > width: # one endless word
			var n := line.length() - 1
			while n > 1 and _text_w(line.substr(0, n)) > width:
				n -= 1
			out.append(line.substr(0, n))
			line = line.substr(n)
	if not line.is_empty():
		out.append(line)
	return out

## Small writing, y = the ruled line.
func _stamp_text(img: Image, text: String, x: float, y: int) -> void:
	for i in range(text.length()):
		var ch := text[i]
		if ch != " ":
			PaperInk.stamp(img, PaperInk.letter(ch, (i * 7 + ch.unicode_at(0)) % PaperInk.VARIANTS, PaperInk.SMALL), roundi(x), y)
		x += PaperInk.char_w(ch, PaperInk.SMALL)

func _text_w(text: String) -> float:
	return PaperInk.text_w(text, PaperInk.SMALL)

# --- Places on the screen, in big pixels --------------------------------------------

func _px() -> float:
	return maxf(2.0, floorf(size.y / GRID_H)) * _zoom_shown

func _view() -> Vector2:
	return size / _px()

func _sheet_center() -> Vector2:
	var v := _view()
	return Vector2(roundf(v.x * 0.5) - 6.0, roundf(v.y - H * 0.5) + 8.0)

func _enemy_at() -> Vector2:
	var v := _view()
	return Vector2(v.x * 0.5, v.y * 0.36)

## The sheet thrown up in front of the face; k = 0..1.
func _shield_center(k: float) -> Vector2:
	return _sheet_center().lerp(_view() * Vector2(0.5, 0.52), k)

func _fold_time() -> float:
	return FOLD_STEP * FOLD_HOLD.size()

## Where the hands hold the paper while folding it, from the sheet's top left corner.
func _fold_hold() -> Vector2:
	var t := _sheet_t / FOLD_STEP
	var last := FOLD_HOLD.size() - 1
	return FOLD_HOLD[mini(int(t), last)].lerp(FOLD_HOLD[mini(int(t) + 1, last)], fposmod(t, 1.0))

## The finished plane in the hand: drawn back, then forward; k = 0..1.
func _aim_pos(k: float) -> Vector2:
	var c := _sheet_center() + Vector2(0.0, -14.0)
	var back := Vector2(30.0, 40.0)
	if k < 0.6:
		return c + back * ease(k / 0.6, 0.4)
	return c + back.lerp(Vector2(-4.0, -34.0), pow((k - 0.6) / 0.4, 2.0))

## A wide S on the way to the enemy; k = 0..1.
func _plane_pos(k: float) -> Vector2:
	return _ball_from.lerp(_enemy_at(), k) + Vector2(-60.0 * sin(k * TAU) * (1.0 - 0.4 * k), -36.0 * sin(k * PI))

func _pad_offset() -> Vector2:
	var k := _sheet_t / FETCH_TIME
	if k < 0.24:
		return Vector2(-58.0, -6.0 + 190.0 * pow(1.0 - k / 0.24, 2.0))
	if k < 0.62:
		return Vector2(-58.0, -6.0)
	var o := (k - 0.62) / 0.38
	return Vector2(-58.0 - 70.0 * o, -6.0 + 215.0 * o * o)

## Where the sheet is while the next one is torn out of the notepad.
func _fetched_offset() -> Vector2:
	var k := clampf((_sheet_t / FETCH_TIME - 0.32) / 0.30, 0.0, 1.0)
	var at := _pad_offset() if k <= 0.0 else Vector2(-58.0, -6.0).lerp(Vector2.ZERO, k * k)
	if k > 0.0 and k < 1.0:
		at += Vector2(0.0, sin(k * 34.0) * 2.0) # it comes off tooth by tooth
	return at

func _tick_hand(delta: float) -> void:
	var c := _sheet_center()
	var corner := c - Vector2(W, H) * 0.5
	var rest := corner + Vector2(W - 12, H - 22)
	var to := rest
	var speed := 11.0
	_hand_kind = "rest"
	match _sheet:
		Sheet.READY:
			if not _busy and _since_key < WRITE_IDLE:
				_hand_kind = "write"
				to = corner + _pen + (Vector2.ZERO if _since_key <= 0.0 else Vector2(4.0, -3.0))
				speed = 42.0
			elif _idle_t > TAP_AT and _idle_t < TAP_AT + TAP_STEP * TAPS:
				to.y -= 9.0 * absf(sin((_idle_t - TAP_AT) / TAP_STEP * PI))
				speed = 45.0
		Sheet.FOLD:
			_hand_kind = "grip"
			if _sheet_t < _fold_time():
				var hold := _fold_hold()
				to = corner + Vector2(W - hold.x, hold.y)
				speed = 34.0
			else: # by the keel
				to = _aim_pos(clampf((_sheet_t - _fold_time()) / AIM_TIME, 0.0, 1.0)) + Vector2(0.0, 42.0)
				speed = 70.0
		Sheet.CRUMPLE:
			_hand_kind = "grip"
			to = c + Vector2(-40.0, sin(_sheet_t * 70.0) * 6.0)
			speed = 34.0
		Sheet.SHIELD:
			_hand_kind = "grip"
			to = _shield_center(1.0) + Vector2(W * 0.56 - 46.0, 6.0)
			speed = 46.0
		Sheet.NONE:
			_hand_kind = "grip" # nothing left in it
			to = _shield_center(0.4) + Vector2(W * 0.5 - 10.0, 10.0)
			speed = 9.0
		Sheet.FETCH:
			if _ball_t >= 0.0 and _ball_t < 0.12:
				_hand_kind = "grip"
				to = Vector2(c.x - 14.0, _view().y * 0.50) # follow-through of the throw
				speed = 28.0
			elif _sheet_t < FETCH_TIME * 0.74:
				_hand_kind = "grip" # takes the page by the corner and rips it off the spiral
				to = c + _fetched_offset() + Vector2(W * 0.5 - 56.0, -H * 0.5 + 34.0)
				speed = 26.0
	if not _hand_set:
		_hand_set = true
		_hand = rest + Vector2(60.0, 160.0)
	_hand = _hand.lerp(to, 1.0 - exp(-speed * delta))

# --- Drawing ----------------------------------------------------------------------

func _load_image(path: String) -> Image:
	var img: Image = null
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			img = t.get_image()
	elif FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		img = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null:
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
	return img

## An own copy to write on.
func _get_image(path: String) -> Image:
	if not _images.has(path):
		_images[path] = _load_image(path)
	return _images[path].duplicate() if _images[path] != null else null

func _blend_writing(img: Image) -> void:
	img.blend_rect(_notes_img, Rect2i(0, 0, W, H), Vector2i.ZERO)
	img.blend_rect(_cmd_img, Rect2i(0, 0, W, CMD_H), Vector2i(0, CMD_Y))
	img.blend_rect(_count_img, Rect2i(Vector2i.ZERO, COUNT_SIZE), COUNT_AT)

func _get_tex(path: String) -> Texture2D:
	if not _tex.has(path):
		var img := _load_image(path)
		if img == null:
			push_warning("PaperTerminal: sprite missing: %s" % path)
		_tex[path] = ImageTexture.create_from_image(img) if img != null else null
	return _tex[path]

func _at(pos: Vector2, rot: float = 0.0, sc: float = 1.0) -> void:
	var px := _px()
	draw_set_transform((pos * px).round(), rot, Vector2(px, px) * sc)

func _blit(tex: Texture2D, center: Vector2, rot: float = 0.0, sc: float = 1.0, col: Color = PAPER_TINT) -> void:
	if tex == null:
		return
	_at(center, rot, sc)
	draw_texture(tex, -(tex.get_size() * 0.5).floor(), col)

func _draw_sheet(center: Vector2, rot: float = 0.0, sc: float = 1.0, written: bool = true) -> void:
	_blit(_get_tex(PAPER_DIR + "sheet.png"), center, rot, sc)
	if not written:
		return
	var tl := -Vector2(W, H) * 0.5
	var shown := roundf(H * _reveal)
	draw_texture_rect_region(_notes_tex, Rect2(tl, Vector2(W, shown)), Rect2(0, 0, W, shown))
	draw_texture(_cmd_tex, tl + Vector2(0, CMD_Y))
	draw_texture(_count_tex, tl + Vector2(COUNT_AT))

## The enemy tears the sheet along a crooked line; what was written stays on the halves.
func _make_halves() -> void:
	_halves.clear()
	var src := _get_image(PAPER_DIR + "sheet.png")
	if src == null:
		return
	_blend_writing(src)
	var left := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var right := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var cut := W / 2 + randi_range(-14, 14)
	for y in range(mini(H, src.get_height())):
		cut = clampi(cut + randi_range(-3, 3), W / 2 - 26, W / 2 + 26)
		left.blit_rect(src, Rect2i(0, y, cut, 1), Vector2i(0, y))
		right.blit_rect(src, Rect2i(cut, y, W - cut, 1), Vector2i(cut, y))
	_halves = [ImageTexture.create_from_image(left), ImageTexture.create_from_image(right)]

## Folding frames with what is on the sheet right now; fold_text.png marks where it still shows.
func _make_fold() -> bool:
	var frames := _get_image(PAPER_DIR + "fold.png")
	var mask := _get_image(PAPER_DIR + "fold_text.png")
	if frames == null or mask == null:
		return false
	for c in _cells: # the pen may be a letter behind
		c["p"] = 1.0
		if bool(c["crossed"]):
			c["cp"] = 1.0
	_draw_command()
	var text := Image.create_empty(W, FOLD_H, false, Image.FORMAT_RGBA8)
	_blend_writing(text)
	for x in range(0, mask.get_width(), W):
		frames.blend_rect_mask(text, mask.get_region(Rect2i(x, 0, W, FOLD_H)), Rect2i(0, 0, W, FOLD_H), Vector2i(x, 0))
	_fold_tex = ImageTexture.create_from_image(frames)
	return true

func _draw() -> void:
	var c := _sheet_center()
	var drop := 0.0
	if not _open:
		drop = 240.0 * pow(_close_t / CLOSE_TIME, 2.0)
	if _shake_t < 0.35:
		var s := 1.0 - _shake_t / 0.35
		c += Vector2(sin(_shake_t * 75.0) * 7.0 * s, 16.0 * s).round()
	if _twitch_t < 0.24:
		c.y -= roundf(sin(_twitch_t / 0.24 * PI) * 14.0)
	c.y += drop

	var thumb := c + Vector2(-W * 0.5 + 7.0, -10.0)
	match _sheet:
		Sheet.READY:
			_draw_sheet(c)
			_draw_caret(c)
		Sheet.CRUMPLE:
			_blit(_get_tex(PAPER_DIR + "crumple.png"), c, _sheet_t * 1.5, 1.25 - 0.5 * _sheet_t / CRUMPLE_TIME)
		Sheet.FOLD:
			var aim := (_sheet_t - _fold_time()) / AIM_TIME
			var last_hold := c - Vector2(W, H) * 0.5 + _fold_hold()
			if aim < 0.0:
				var frame := mini(int(_sheet_t / FOLD_STEP), FOLD_HOLD.size() - 1)
				_at(c)
				draw_texture_rect_region(_fold_tex, Rect2(-Vector2(W, H) * 0.5, Vector2(W, FOLD_H)), Rect2(frame * W, 0, W, FOLD_H), PAPER_TINT)
				thumb = last_hold
			else:
				_draw_plane(0, _aim_pos(minf(aim, 1.0)) + c - _sheet_center())
				thumb = last_hold.lerp(c + Vector2(-W * 0.5 - 10.0, 60.0), minf(aim * 1.6, 1.0))
		Sheet.SHIELD:
			var k := clampf(_sheet_t / SHIELD_TIME, 0.0, 1.0)
			var at := _shield_center(k) + Vector2(0.0, drop)
			_draw_sheet(at, -0.05 * k, 1.0 + 0.12 * k)
			thumb = at + Vector2(-W * 0.5, 8.0)
		Sheet.NONE:
			thumb = c + Vector2(-W * 0.5 - 10.0, 60.0)
		Sheet.FETCH:
			var pad := c + _pad_offset()
			_blit(_get_tex(PAPER_DIR + "notepad.png"), pad)
			var rot := 0.05 * sin(clampf((_sheet_t / FETCH_TIME - 0.32) / 0.30, 0.0, 1.0) * PI)
			_draw_sheet(c + _fetched_offset(), rot, 1.0, false)
			thumb = pad + Vector2(-W * 0.5 - 2.0, -10.0)
			if _sheet_t > FETCH_TIME * 0.72: # the pad is gone, the hand takes the sheet
				thumb = thumb.lerp(c + Vector2(-W * 0.5 + 7.0, -10.0), clampf((_sheet_t / FETCH_TIME - 0.72) / 0.28, 0.0, 1.0))
	_draw_hand(HANDS_DIR + "hand_left.png", LEFT_THUMB, thumb)

	for i in range(_halves.size()):
		var side := -1.0 if i == 0 else 1.0
		var t := _halves_t
		_blit(_halves[i], _halves_at + Vector2(side * (12.0 + 95.0 * t), -30.0 * t + 420.0 * t * t), side * t * 0.9, 1.12)
	if _ball_t >= 0.0:
		if _is_plane:
			_draw_flight()
		else:
			_draw_ball()
	var right: Dictionary = RIGHT_HANDS[_hand_kind]
	_draw_hand(HANDS_DIR + str(right["file"]), right["at"], _hand + c - _sheet_center())
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_hand(path: String, hold: Vector2, at: Vector2) -> void:
	var tex := _get_tex(path)
	if tex != null:
		_at(at, 0.0, HAND_SCALE)
		draw_texture(tex, -hold)

func _draw_ball() -> void:
	var target := _enemy_at()
	var at: Vector2
	var sc := 0.5
	if _ball_t < BALL_TIME:
		var k := _ball_t / BALL_TIME
		at = _ball_from.lerp(target, k) + Vector2(0.0, -26.0 * sin(k * PI))
		sc = lerpf(1.0, 0.5, k)
	else: # bounces off and drops
		var f := _ball_t - BALL_TIME
		at = target + Vector2(46.0 * f, -50.0 * f + 330.0 * f * f)
	_blit(_get_tex(PAPER_DIR + ("ball_0.png" if int(_ball_t * 18.0) % 2 == 0 else "ball_1.png")), at, _ball_t * 9.0, sc)

func _draw_plane(cell: int, at: Vector2) -> void:
	var tex := _get_tex(PAPER_DIR + "plane.png")
	if tex != null:
		_at(at)
		draw_texture_rect_region(tex, Rect2(-PLANE_CELL * 0.5, PLANE_CELL), Rect2(Vector2(cell * PLANE_CELL.x, 0.0), PLANE_CELL), PAPER_TINT)

func _draw_flight() -> void:
	# it gets smaller and seems slower the farther it is
	var k := 1.0 - pow(1.0 - minf(_ball_t / PLANE_TIME, 1.0), 1.5)
	var gone := maxf(0.0, _ball_t - PLANE_TIME)
	for i in range(1, 9): # a dashed trail, like in a doodle
		var back := k - i * 0.075
		var alpha := 0.75 - i * 0.07 - gone * 4.0
		if back > 0.0 and alpha > 0.0:
			_at(_plane_pos(back) + Vector2(0.0, 6.0 * (1.0 - back)))
			draw_rect(Rect2(-2, -1, 4, 2) if back < 0.6 else Rect2(-1, -1, 2, 2), Color(PAPER_TINT, alpha))
	if gone <= 0.0:
		_draw_plane(1 + mini(int(k * PLANE_FLY), PLANE_FLY - 1), _plane_pos(k))
	else: # the nose is crumpled, it tumbles down
		_draw_plane(1 + PLANE_FLY + int(gone * 15.0) % PLANE_FALL, _enemy_at() + Vector2(34.0 * gone, -46.0 * gone + 330.0 * gone * gone))

## A small mark under the line when the next letter does not go to its end.
func _draw_caret(center: Vector2) -> void:
	if _busy or _cursor >= _text.length():
		return
	var live := 0
	for c in _cells:
		if bool(c["crossed"]):
			continue
		if live == _cursor and int(c["row"]) >= _first_row:
			_at(center - Vector2(W, H) * 0.5)
			var p := _cell_pos(c) + Vector2(-1.0, 4.0)
			draw_rect(Rect2(p, Vector2(2, 2)), PaperInk.INK[1])
			draw_rect(Rect2(p + Vector2(-2, 2), Vector2(2, 2)), PaperInk.INK[1])
			draw_rect(Rect2(p + Vector2(2, 2), Vector2(2, 2)), PaperInk.INK[1])
			return
		live += 1
