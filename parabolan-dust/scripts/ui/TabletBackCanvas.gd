extends Control

## Freehand writable/scratchable canvas on the back of the 3D tablet.
## Renders archived strokes from prior runs at 20% opacity and current-run strokes at full opacity.

const CURRENT_STROKE_COLOR := Color(0.06, 0.06, 0.08, 0.98)
const ARCHIVED_STROKE_COLOR := Color(0.06, 0.06, 0.08, 0.20)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10

func _draw() -> void:
	var rs := get_node_or_null("/root/RunState")
	if rs == null:
		return
	var archived: Variant = rs.get("tablet_back_archived_strokes")
	if archived is Array:
		_draw_stroke_list(archived as Array, ARCHIVED_STROKE_COLOR)
	var strokes: Variant = rs.get("tablet_back_strokes")
	if strokes is Array:
		_draw_stroke_list(strokes as Array, CURRENT_STROKE_COLOR)

func _draw_stroke_list(strokes: Array, col: Color) -> void:
	for st in strokes:
		if st is Array:
			if st.size() == 1:
				draw_circle(st[0] as Vector2, 1.0, col)
			elif st.size() >= 2:
				var pts := PackedVector2Array()
				for p in st:
					pts.append(p as Vector2)
				draw_polyline(pts, col, 1.8, true)
