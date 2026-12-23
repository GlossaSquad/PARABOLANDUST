extends Control

## Turn scale at the top of the fight view: which enemy strikes, in what order and when.
## Enemy icons ride along a lane toward the strike line; an icon touches the line exactly at
## its impact, so F has to be pressed while it crosses the bright parry zone.
## During the player's turn it is a still preview of the next enemy turn.
## All data comes from TerminalUI.get_turn_scale(), this node only draws it.
## Everything is drawn on a low-res grid with pixels as big as those of the 3D room view.
## Loaded with preload() (no class_name) so a fresh clone runs without an editor re-import.

const PNGS_DIR := "res://assets/pngs/"
const ROOM_VIEW_H := 270.0 ## height of Room3DViewport, sets the pixel size
# All sizes below are in those big pixels.
const W := 168
const H := 29
const TOP := 4
const LINE_X := 17 ## strike line
const LANE_Y := 18
const ICON_H := 15
const ICON_MAX_W := 20
const FLASH_TIME := 0.4

const COL_BG := Color8(5, 12, 9, 225)
const COL_DIM := Color8(34, 84, 54)
const COL_TEXT := Color8(98, 214, 128)
const COL_DANGER := Color8(255, 84, 84)
const COL_CUE := Color8(255, 216, 60)
const COL_PARRY := Color8(80, 240, 240)

## 5 pixels tall, rows from the top, width = length / 5.
const GLYPHS := {
	"A": "010101111101101", "B": "110101110101110", "C": "011100100100011", "D": "110101101101110",
	"E": "111100110100111", "F": "111100110100100", "G": "011100101101011", "H": "101101111101101",
	"I": "111010010010111", "J": "001001001101010", "K": "101101110101101", "L": "100100100100111",
	"M": "1000111011101011000110001", "N": "10011101101110011001", "O": "010101101101010", "P": "110101110100100",
	"Q": "010101101110011", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010",
	"U": "101101101101111", "V": "101101101101010", "W": "1000110001101011101110001", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111", "0": "111101101101111", "1": "010110010010111",
	"2": "110001010100111", "3": "110001010001110", "4": "101101111001001", "5": "111100110001110",
	"6": "011100111101111", "7": "111001010010010", "8": "111101111101111", "9": "111101111001110",
	"!": "11101", "-": "000000111000000", ":": "01010", "=": "000111000111000",
	"+": "000010111010000", "/": "001001010100100",
}

var source: Node = null ## TerminalUI
var _state: Dictionary = {}
var _span: float = 4.0 ## seconds covered by the lane
var _was_live: bool = false
var _done_seen: int = 0
var _flash_left: float = 0.0
var _flash_parried: bool = false
var _icons: Dictionary = {} ## enemy id -> Texture2D (null = no sprite)
var _texts: Dictionary = {} ## text -> Texture2D, white
var _room_view: Control = null

func _ready() -> void:
	name = "EnemyTurnScale"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_room_view = get_parent().get_node_or_null("Room3DContainer") as Control

func _px() -> float:
	return maxf(2.0, floorf(size.y / ROOM_VIEW_H))

## Lower edge on screen, 0 while hidden, so other texts can stay below it.
func bottom_edge() -> float:
	return 0.0 if _state.is_empty() else float(TOP + H) * _px()

func _process(delta: float) -> void:
	var had := not _state.is_empty()
	_state = {}
	if source != null and is_instance_valid(source) and (_room_view == null or _room_view.visible):
		_state = source.get_turn_scale()
	if _state.is_empty():
		_was_live = false
		_done_seen = 0
		_flash_left = 0.0
		if had:
			queue_redraw()
		return
	var live := bool(_state["live"])
	var items: Array = _state["items"]
	# The zoom is fixed for a whole enemy turn, so the icons move at an even speed.
	if not live or not _was_live:
		var last_t := float(items[-1]["t"]) if not items.is_empty() else 0.0
		_span = maxf(3.0, last_t + 0.2)
	_was_live = live
	_flash_left = maxf(0.0, _flash_left - delta)
	var done: Array = _state["done"]
	if done.size() > _done_seen:
		_flash_left = FLASH_TIME
		_flash_parried = bool(done[-1]["parried"])
	_done_seen = done.size()
	queue_redraw()

# --- Pixel art helpers -----------------------------------------------------------

func _load_image(path: String) -> Image:
	var img: Image = null
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			img = t.get_image()
	elif FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		img = Image.load_from_file(ProjectSettings.globalize_path(path))
	if img != null and img.is_compressed():
		img.decompress()
	return img

## The enemy sprite shrunk to a tiny icon: hard edges, few colours, evened-out brightness
## (some sprites are almost black, some almost white).
func _get_icon(id: String) -> Texture2D:
	if _icons.has(id):
		return _icons[id]
	_icons[id] = null
	var candidates := [PNGS_DIR + id + "/idle_0.png", PNGS_DIR + id + ".png"]
	if id == "motherly_figure":
		candidates = [PNGS_DIR + "emma/stage_3_furious.png", PNGS_DIR + "emma.png"]
	elif id == "meowbert":
		candidates = [PNGS_DIR + "nyanbert/close.png"]
	for path: String in candidates:
		var full := _load_image(path)
		if full == null or full.get_used_rect().size.y < 1:
			continue
		var img := full.get_region(full.get_used_rect())
		img.convert(Image.FORMAT_RGBA8)
		img.premultiply_alpha()
		var k := minf(float(ICON_H) / float(img.get_height()), float(ICON_MAX_W) / float(img.get_width()))
		img.resize(maxi(4, roundi(img.get_width() * k)), maxi(4, roundi(img.get_height() * k)), Image.INTERPOLATE_LANCZOS)
		var lum := 0.0
		var n := 0
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c := img.get_pixel(x, y)
				if c.a < 0.45:
					img.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
					continue
				c = Color(c.r / c.a, c.g / c.a, c.b / c.a, 1.0)
				img.set_pixel(x, y, c)
				lum += c.get_luminance()
				n += 1
		var gain := clampf(0.5 / maxf(lum / maxf(float(n), 1.0), 0.01), 0.7, 2.6)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c := img.get_pixel(x, y)
				if c.a > 0.0:
					img.set_pixel(x, y, Color(snappedf(minf(c.r * gain, 1.0), 0.125), snappedf(minf(c.g * gain, 1.0), 0.125), snappedf(minf(c.b * gain, 1.0), 0.125)))
		_icons[id] = ImageTexture.create_from_image(img)
		break
	return _icons[id]

func _text_tex(text: String) -> Texture2D:
	if _texts.has(text):
		return _texts[text]
	var w := 0
	for ch in text:
		w += 3 if ch == " " else (String(GLYPHS[ch]).length() / 5 + 1 if GLYPHS.has(ch) else 0)
	if w <= 0:
		_texts[text] = null
		return null
	var img := Image.create_empty(w, 5, false, Image.FORMAT_RGBA8)
	var x := 0
	for ch in text:
		if ch == " ":
			x += 3
		elif GLYPHS.has(ch):
			var bits := String(GLYPHS[ch])
			var gw := bits.length() / 5
			for i in range(bits.length()):
				if bits[i] == "1":
					img.set_pixel(x + i % gw, i / gw, Color.WHITE)
			x += gw + 1
	_texts[text] = ImageTexture.create_from_image(img)
	return _texts[text]

func _text(x: int, y: int, text: String, col: Color, right_aligned: bool = false) -> void:
	var tex := _text_tex(text.to_upper())
	if tex != null:
		# the texture ends with one empty column
		draw_texture(tex, Vector2(x - tex.get_width() + 1 if right_aligned else x, y), col)

func _box(x: int, y: int, w: int, h: int, col: Color) -> void:
	draw_rect(Rect2(x, y, w, h), col)

func _frame(x: int, y: int, w: int, h: int, col: Color, cut: int = 0) -> void:
	_box(x + cut, y, w - 2 * cut, 1, col)
	_box(x + cut, y + h - 1, w - 2 * cut, 1, col)
	_box(x, y + 1, 1, h - 2, col)
	_box(x + w - 1, y + 1, 1, h - 2, col)

# --- Drawing ---------------------------------------------------------------------

func _draw() -> void:
	if _state.is_empty():
		return
	var px := _px()
	draw_set_transform(Vector2(roundf((size.x - W * px) * 0.5), TOP * px), 0.0, Vector2(px, px))
	var live := bool(_state["live"])
	var items: Array = _state["items"]
	var done: Array = _state["done"]
	var smash := float(_state.get("smash", -1.0))
	var swing := bool(_state.get("swing", false))
	var edge := COL_DIM
	if smash >= 0.0 or swing:
		edge = COL_PARRY
	elif live:
		edge = COL_DANGER
	_box(1, 1, W - 2, H - 2, COL_BG)
	_frame(0, 0, W, H, edge, 1)

	if smash >= 0.0 or swing:
		_text(4, 3, "F: SMASH ALL!" if smash >= 0.0 else "SMASH!", COL_PARRY)
		_draw_pips(done, items)
		_box(LINE_X, LANE_Y - 2, int((W - LINE_X - 8) * maxf(smash, 0.0)), 5, COL_PARRY)
		_draw_key(true)
		return

	var pps := float(W - LINE_X - 12) / _span ## big pixels per second
	for x in range(LINE_X, W - 6, 4):
		_box(x, LANE_Y, 1, 1, COL_DIM)
	for s in range(1, int(_span) + 1):
		_box(LINE_X + int(s * pps), LANE_Y - 2, 1, 5, COL_DIM)
	# parry zone around the strike line, never thinner than the eye can catch
	var win: Vector2 = _state["window"]
	var hot := live and not items.is_empty() and float(items[0]["t"]) <= win.x
	var before := maxi(2, roundi(win.x * pps))
	var after := maxi(1, roundi(win.y * pps))
	_box(LINE_X - after, LANE_Y - 8, after + 1 + before, 17, Color(COL_CUE, 0.75) if hot else Color(COL_PARRY, 0.4))
	_box(LINE_X, LANE_Y - 8, 1, 17, Color.WHITE)
	_draw_key(hot)

	# the farthest first, so the next attacker is drawn on top
	for i in range(items.size() - 1, -1, -1):
		_draw_item(items[i], LINE_X + roundi(float(items[i]["t"]) * pps), i == 0, live)
	if _flash_left > 0.0:
		var r := 4 + int(8.0 * (1.0 - _flash_left / FLASH_TIME))
		_frame(LINE_X - r, LANE_Y - mini(r, 9), r * 2 + 1, mini(r, 9) * 2 + 1, COL_PARRY if _flash_parried else COL_DANGER, 2)

	if not live:
		_text(4, 3, "NEXT TURN", COL_TEXT)
		var total := 0
		for it in items:
			total += int(it["atk"])
		if total > 0:
			_text(W - 4, 3, "-%d" % total, COL_DANGER, true)
		var stunned: Array = _state["stunned"]
		if not stunned.is_empty():
			_text(56, 3, "STUN: %s" % " ".join(stunned.map(func(n: int) -> String: return str(n))), COL_CUE)
		return
	if _flash_left > 0.0:
		_text(4, 3, "PARRY!" if _flash_parried else "HIT!", COL_PARRY if _flash_parried else COL_DANGER)
	elif not items.is_empty():
		var title := "%d %s" % [int(items[0]["n"]), str(items[0]["name"])]
		if int(items[0]["atk"]) > 0:
			title += " -%d" % int(items[0]["atk"])
		_text(4, 3, title, COL_CUE)
	_draw_pips(done, items)

func _draw_key(hot: bool) -> void:
	_box(4, LANE_Y - 4, 7, 9, COL_CUE if hot else COL_DIM)
	_text(6, LANE_Y - 2, "F", Color.BLACK if hot else COL_TEXT)

func _draw_item(item: Dictionary, x: int, is_next: bool, live: bool) -> void:
	var tint := Color.WHITE if (is_next or not live) else Color(0.6, 0.6, 0.6)
	var icon := _get_icon(str(item["id"]))
	var iw := icon.get_width() if icon != null else 8
	var left := x - iw / 2
	if icon != null:
		draw_texture(icon, Vector2(left, LANE_Y - icon.get_height() / 2), tint)
	else:
		_box(left, LANE_Y - 4, iw, 9, COL_DANGER * tint)
	# the same number the player types as a target
	_box(left - 5, LANE_Y - 8, 5, 7, COL_DANGER if (is_next or not live) else COL_DIM)
	_text(left - 4, LANE_Y - 7, str(item["n"]), Color.WHITE)

## One square per attack: parried / taken / still to come.
func _draw_pips(done: Array, items: Array) -> void:
	var total := done.size() + items.size()
	for i in range(total):
		var x := W - 4 - (total - i) * 5 + 1
		if i < done.size():
			_box(x, 3, 4, 4, COL_PARRY if bool(done[i]["parried"]) else COL_DANGER)
		else:
			_frame(x, 3, 4, 4, COL_TEXT)
