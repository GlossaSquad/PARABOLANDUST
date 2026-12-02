class_name SlotDebugVisualizer
extends Node3D

## Debug visualizer for data-driven room slots, zones, waypoint graphs, and sight rays.

const TYPE_COLORS: Dictionary = {
	"wall_storage": Color(0.25, 0.65, 1.0),
	"floor_centerpiece": Color(0.95, 0.82, 0.20),
	"surface_small": Color(0.25, 0.95, 0.85),
	"corner_clutter": Color(0.70, 0.45, 0.95),
	"floor_clutter": Color(0.45, 0.85, 0.35),
	"door_side": Color(0.95, 0.55, 0.20),
	"light_point": Color(1.0, 1.0, 0.65),
	"decor_wall": Color(0.95, 0.45, 0.75),
	"enemy_spawn": Color(1.0, 0.25, 0.25),
	"patrol_waypoint": Color(0.20, 0.95, 0.45),
	"ambush_spot": Color(1.0, 0.50, 0.15),
	"loot_point": Color(1.0, 0.88, 0.15),
	"player_spawn": Color(0.20, 1.0, 1.0),
}


func clear() -> void:
	for ch in get_children():
		ch.queue_free()


func render_slots(slots: Array, filled_ids: Dictionary = {}) -> void:
	clear()
	var wp_positions: Dictionary = {}
	for s in slots:
		if not (s is Dictionary):
			continue
		var slot_id := str(s.get("id", "slot"))
		var slot_type := str(s.get("type", "floor_clutter"))
		var zone := str(s.get("zone", ""))
		var mount := str(s.get("mount", "floor"))
		var is_auto := bool(s.get("auto", false))
		var is_required := str(s.get("fill", "optional")) == "required"
		var pos_arr: Array = s.get("position", [0.0, 0.0, 0.0])
		var size_arr: Array = s.get("size", [1.0, 1.0, 1.0])
		var yaw := float(s.get("yaw", 0.0))

		var pos_v := Vector3(float(pos_arr[0]), float(pos_arr[1]), float(pos_arr[2]))
		if slot_type == "patrol_waypoint":
			wp_positions[slot_id] = pos_v + Vector3(0.0, 0.45, 0.0)

		var w := float(size_arr[0]) if size_arr.size() > 0 else 1.0
		var d := float(size_arr[1]) if size_arr.size() > 1 else 1.0
		var h := float(size_arr[2]) if size_arr.size() > 2 else 1.0

		var is_filled := filled_ids.has(slot_id)
		var base_col: Color = TYPE_COLORS.get(slot_type, Color.WHITE)
		var col: Color
		if not is_filled and is_required:
			col = Color(1.0, 0.15, 0.15)
		elif is_auto:
			col = base_col.lerp(Color(0.20, 0.88, 1.0), 0.45)
		else:
			col = base_col.lerp(Color(1.0, 0.90, 0.25), 0.30)

		var marker := Node3D.new()
		marker.name = "SlotViz_" + slot_id
		marker.position = pos_v
		marker.rotation.y = yaw

		var box := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, d)
		box.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(col.r, col.g, col.b, 0.20 if is_auto else 0.34)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		box.material_override = mat

		var y_center := h * 0.5
		if mount == "ceiling":
			y_center = -h * 0.5
		elif mount == "wall" and float(pos_arr[1]) > 0.1:
			y_center = 0.0
		box.position = Vector3(0.0, y_center, 0.0)
		marker.add_child(box)

		# Forward-facing yaw indicator bar on the front (+Z) edge
		var bar := MeshInstance3D.new()
		var bar_mesh := BoxMesh.new()
		bar_mesh.size = Vector3(minf(w * 0.55, 0.7), 0.05, 0.08)
		bar.mesh = bar_mesh
		var bar_mat := StandardMaterial3D.new()
		bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bar_mat.albedo_color = col
		bar.material_override = bar_mat
		bar.position = Vector3(0.0, maxf(y_center - h * 0.5 + 0.04, 0.04), d * 0.5 + 0.05)
		marker.add_child(bar)

		var src_tag := "A" if is_auto else "M"
		var lbl := Label3D.new()
		lbl.text = "[%s] %s\n[%s | %s]" % [src_tag, slot_id, slot_type, zone]
		lbl.font_size = 22
		lbl.pixel_size = 0.0052
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.shaded = false
		lbl.modulate = col
		lbl.outline_size = 4
		lbl.outline_modulate = Color(0.02, 0.02, 0.02)
		lbl.position = Vector3(0.0, y_center + h * 0.5 + 0.18, 0.0)
		marker.add_child(lbl)

		add_child(marker)

	# Draw closed patrol_waypoint graph edges
	var wp_edges: Array = []
	for s in slots:
		if not (s is Dictionary) or str(s.get("type", "")) != "patrol_waypoint":
			continue
		var sid := str(s.get("id", ""))
		if not wp_positions.has(sid):
			continue
		for nid in s.get("neighbors", []):
			var nkey := str(nid)
			if wp_positions.has(nkey) and sid < nkey:
				wp_edges.append([wp_positions[sid], wp_positions[nkey]])
	render_lines(wp_edges, Color(0.20, 1.0, 0.45))


func render_sight_rays(sight_rays: Array) -> void:
	var blocked_edges: Array = []
	var visible_edges: Array = []
	for ray in sight_rays:
		if ray is Array and ray.size() >= 3:
			if bool(ray[2]):
				visible_edges.append([ray[0], ray[1]])
			else:
				blocked_edges.append([ray[0], ray[1]])
	render_lines(blocked_edges, Color(0.20, 0.85, 0.95))
	render_lines(visible_edges, Color(1.0, 0.25, 0.20))


func render_lines(edges: Array, color: Color) -> void:
	if edges.is_empty():
		return
	var mi := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for edge in edges:
		if edge is Array and edge.size() >= 2:
			im.surface_add_vertex(edge[0])
			im.surface_add_vertex(edge[1])
	im.surface_end()
	mi.mesh = im
	add_child(mi)
