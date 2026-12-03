extends Control

## Freehand writable/scratchable canvas on the back of the 3D tablet.
## Renders RunState.tablet_back_strokes as bold visible dark lines; clears on new run.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 10

func _draw() -> void:
	var rs := get_node_or_null("/root/RunState")
	if rs == null:
		return
	var strokes: Array = rs.get("tablet_back_strokes")
	var col := Color(0.06, 0.06, 0.08, 0.98)
	for st in strokes:
		if st is Array:
			if st.size() == 1:
				draw_circle(st[0] as Vector2, 2.5, col)
			elif st.size() >= 2:
				var pts := PackedVector2Array()
				for p in st:
					pts.append(p as Vector2)
				draw_polyline(pts, col, 4.0, true)
