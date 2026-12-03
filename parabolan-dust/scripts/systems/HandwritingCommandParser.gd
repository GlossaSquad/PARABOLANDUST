class_name HandwritingCommandParser
extends RefCounted

## Dedicated handwriting-to-CommandParser module for the No-Tablet / Pencil-on-Paper Boss.
## Recognizes hand-drawn pencil strokes into characters and transfers the resulting string
## directly into the regular CommandParser.parse_command(...) pipeline.

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")

const RESAMPLE_N := 20

# Simplified single-path normalized templates in [0..1] x [0..1]
static func _get_templates() -> Dictionary:
	return {
		"$": [Vector2(0.8, 0.15), Vector2(0.2, 0.25), Vector2(0.8, 0.75), Vector2(0.2, 0.85), Vector2(0.5, 0.0), Vector2(0.5, 1.0)],
		"|": [Vector2(0.5, 0.0), Vector2(0.5, 0.5), Vector2(0.5, 1.0)],
		";": [Vector2(0.5, 0.2), Vector2(0.5, 0.6), Vector2(0.35, 0.95)],
		"a": [Vector2(0.15, 0.95), Vector2(0.5, 0.05), Vector2(0.85, 0.95), Vector2(0.25, 0.6), Vector2(0.75, 0.6)],
		"t": [Vector2(0.15, 0.15), Vector2(0.85, 0.15), Vector2(0.5, 0.15), Vector2(0.5, 0.95)],
		"k": [Vector2(0.2, 0.05), Vector2(0.2, 0.95), Vector2(0.8, 0.15), Vector2(0.2, 0.5), Vector2(0.85, 0.95)],
		"d": [Vector2(0.2, 0.05), Vector2(0.2, 0.95), Vector2(0.8, 0.75), Vector2(0.8, 0.25), Vector2(0.2, 0.05)],
		"e": [Vector2(0.8, 0.1), Vector2(0.2, 0.1), Vector2(0.2, 0.5), Vector2(0.7, 0.5), Vector2(0.2, 0.5), Vector2(0.2, 0.9), Vector2(0.8, 0.9)],
		"f": [Vector2(0.8, 0.1), Vector2(0.2, 0.1), Vector2(0.2, 0.95), Vector2(0.2, 0.5), Vector2(0.7, 0.5)],
		"o": [Vector2(0.5, 0.05), Vector2(0.1, 0.5), Vector2(0.5, 0.95), Vector2(0.9, 0.5), Vector2(0.5, 0.05)],
		"c": [Vector2(0.85, 0.2), Vector2(0.2, 0.2), Vector2(0.15, 0.5), Vector2(0.2, 0.85), Vector2(0.85, 0.85)],
		"s": [Vector2(0.85, 0.15), Vector2(0.2, 0.15), Vector2(0.2, 0.5), Vector2(0.85, 0.5), Vector2(0.85, 0.88), Vector2(0.15, 0.88)],
		"u": [Vector2(0.15, 0.1), Vector2(0.15, 0.85), Vector2(0.5, 0.95), Vector2(0.85, 0.85), Vector2(0.85, 0.1)],
		"l": [Vector2(0.25, 0.05), Vector2(0.25, 0.9), Vector2(0.85, 0.9)],
		"h": [Vector2(0.2, 0.05), Vector2(0.2, 0.95), Vector2(0.2, 0.5), Vector2(0.8, 0.5), Vector2(0.8, 0.05), Vector2(0.8, 0.95)],
		"r": [Vector2(0.2, 0.95), Vector2(0.2, 0.1), Vector2(0.8, 0.25), Vector2(0.2, 0.5), Vector2(0.8, 0.95)],
		"n": [Vector2(0.2, 0.95), Vector2(0.2, 0.1), Vector2(0.8, 0.95), Vector2(0.8, 0.1)],
	}

static func recognize_glyph(strokes: Array) -> String:
	var flat: Array[Vector2] = []
	for st in strokes:
		if st is Array:
			for pt in st:
				if pt is Vector2:
					flat.append(pt)
	if flat.size() < 2:
		return ""

	# Compute bounding box
	var min_p := flat[0]
	var max_p := flat[0]
	for p in flat:
		min_p.x = minf(min_p.x, p.x)
		min_p.y = minf(min_p.y, p.y)
		max_p.x = maxf(max_p.x, p.x)
		max_p.y = maxf(max_p.y, p.y)

	var w := maxf(max_p.x - min_p.x, 1.0)
	var h := maxf(max_p.y - min_p.y, 1.0)
	# Straight vertical line shortcut -> "|"
	if w / h < 0.24 and strokes.size() == 1:
		return "|"
	# Two tiny vertical marks -> ";"
	if w / h < 0.35 and strokes.size() == 2:
		return ";"

	var norm := _normalize_points(_resample_points(flat, RESAMPLE_N))
	var templates := _get_templates()
	var best_ch := "a"
	var best_dist := 999999.0
	for ch in templates.keys():
		var t_pts: Array[Vector2] = []
		for tp in templates[ch]:
			t_pts.append(tp)
		var t_norm := _normalize_points(_resample_points(t_pts, RESAMPLE_N))
		var d := _path_distance(norm, t_norm)
		if d < best_dist:
			best_dist = d
			best_ch = str(ch)
	return best_ch

## Transfers a recognized handwritten string directly into the regular CommandParser.
static func transfer_to_command_parser(recognized_text: String, char_limit: int = 30, end_kw: String = ";") -> Dictionary:
	var cleaned := recognized_text.strip_edges()
	var parsed := CommandParser.parse_command(cleaned, char_limit, end_kw)
	parsed["raw_handwritten"] = cleaned
	return parsed

static func _resample_points(pts: Array[Vector2], n: int) -> Array[Vector2]:
	if pts.size() <= 1:
		return pts.duplicate()
	var total_len := 0.0
	for i in range(1, pts.size()):
		total_len += pts[i - 1].distance_to(pts[i])
	if total_len < 0.001:
		var same: Array[Vector2] = []
		for _i in range(n):
			same.append(pts[0])
		return same
	var step := total_len / float(n - 1)
	var out: Array[Vector2] = [pts[0]]
	var acc := 0.0
	var src: Array[Vector2] = pts.duplicate()
	var i := 1
	while i < src.size() and out.size() < n:
		var d: float = src[i - 1].distance_to(src[i])
		if acc + d >= step:
			var t := (step - acc) / maxf(d, 0.0001)
			var q: Vector2 = src[i - 1].lerp(src[i], t)
			out.append(q)
			src.insert(i, q)
			acc = 0.0
		else:
			acc += d
		i += 1
	while out.size() < n:
		out.append(pts[pts.size() - 1])
	return out

static func _normalize_points(pts: Array[Vector2]) -> Array[Vector2]:
	if pts.is_empty():
		return []
	var min_p := pts[0]
	var max_p := pts[0]
	for p in pts:
		min_p.x = minf(min_p.x, p.x)
		min_p.y = minf(min_p.y, p.y)
		max_p.x = maxf(max_p.x, p.x)
		max_p.y = maxf(max_p.y, p.y)
	var scale_x := maxf(max_p.x - min_p.x, 1.0)
	var scale_y := maxf(max_p.y - min_p.y, 1.0)
	var out: Array[Vector2] = []
	for p in pts:
		out.append(Vector2((p.x - min_p.x) / scale_x, (p.y - min_p.y) / scale_y))
	return out

static func _path_distance(a: Array[Vector2], b: Array[Vector2]) -> float:
	var count := mini(a.size(), b.size())
	if count == 0:
		return 999999.0
	var s := 0.0
	for i in range(count):
		s += a[i].distance_to(b[i])
	return s / float(count)
