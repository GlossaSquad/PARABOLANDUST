class_name SlotAutoGenerator
extends RefCounted

## Stage 1B: Parametric Slot Auto-Generator.
## Walks walls, corners, Poisson-disk floor free space (respecting 2u walkways),
## ceiling lights, and walkway-grid patrol waypoints. Never overwrites manual slots.

const DEFAULT_DENSITY: Dictionary = {
	"wall_density": 0.75,
	"floor_density": 0.65,
	"surface_density": 0.70,
	"clutter_density": 0.70,
	"enemy_slot_density": 0.65,
}

const MIN_COMPATIBLE_FOOTPRINT: Dictionary = {
	"wall_storage": Vector3(0.6, 0.4, 0.8),
	"decor_wall": Vector3(0.5, 0.08, 0.5),
	"corner_clutter": Vector3(0.5, 0.5, 0.5),
	"floor_centerpiece": Vector3(1.2, 0.9, 0.6),
	"floor_clutter": Vector3(0.45, 0.45, 0.4),
	"door_side": Vector3(0.45, 0.45, 0.5),
	"light_point": Vector3(0.5, 0.3, 0.2),
	"patrol_waypoint": Vector3(0.6, 0.6, 1.6),
	"enemy_spawn": Vector3(0.7, 0.7, 1.6),
}


static func _classify_zone(pos: Vector3, bounds: Dictionary, openings: Array) -> String:
	var half_w := float(bounds.get("w", 11.0)) * 0.5
	var back_z := float(bounds.get("back_z", -2.5))
	var d := float(bounds.get("d", 7.0))
	var front_z := back_z + d

	for op in openings:
		var ox := float(op.get("x", 0.0))
		var oz := float(op.get("z", 0.0))
		if Vector2(pos.x - ox, pos.z - oz).length() < 1.85:
			return "Entry"
	if pos.z > front_z - 1.6 and absf(pos.x) < 1.8:
		return "Entry"
	if absf(pos.x) > half_w - 1.65 and (pos.z < back_z + 1.65 or pos.z > front_z - 2.1):
		return "Corner"
	if absf(pos.x) > half_w - 1.35 or pos.z < back_z + 1.15:
		return "Storage"
	if absf(pos.x) < 2.2 and pos.z < back_z + d * 0.55:
		return "Trade"
	return "Patrol"


static func _near_opening(pos: Vector3, openings: Array, margin: float = 1.35) -> bool:
	for op in openings:
		var ox := float(op.get("x", 0.0))
		var oz := float(op.get("z", 0.0))
		if Vector2(pos.x - ox, pos.z - oz).length() < margin:
			return true
	return false


static func _overlaps_any(pos: Vector3, min_dist: float, existing: Array, y_filter: float = -1.0) -> bool:
	for s in existing:
		var pa: Array = s.get("position", [0.0, 0.0, 0.0])
		if y_filter >= 0.0 and absf(float(pa[1]) - y_filter) > 0.7:
			continue
		if Vector2(float(pa[0]) - pos.x, float(pa[2]) - pos.z).length() < min_dist:
			return true
	return false


static func _blocks_walkway_grid(pos: Vector3, bounds: Dictionary) -> bool:
	# Preserve 2.0-unit wide walkway lanes:
	# 1. Central spine (x in [-1.0, +1.0]) connecting Entry (front) to back door
	# 2. Cross lane (z in [0.1, 2.1]) connecting left & right walls/doors
	var back_z := float(bounds.get("back_z", -2.5))
	var d := float(bounds.get("d", 7.0))
	var cross_z := back_z + d * 0.50
	if absf(pos.x) < 1.0 and pos.z > back_z + 1.2:
		return true
	if absf(pos.z - cross_z) < 1.0:
		return true
	return false


static func _fits_min_size(slot_type: String, size: Vector3) -> bool:
	var min_s: Vector3 = MIN_COMPATIBLE_FOOTPRINT.get(slot_type, Vector3(0.4, 0.4, 0.4))
	return size.x >= min_s.x and size.y >= min_s.y and size.z >= min_s.z


static func _make_auto_slot(
	id: String,
	slot_type: String,
	pos: Vector3,
	yaw: float,
	size: Vector3,
	zone: String,
	mount: String,
	probability: float = 0.75,
	min_clearance_front: float = 0.8,
	extra: Dictionary = {}
) -> Dictionary:
	var s := {
		"id": id,
		"type": slot_type,
		"position": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)],
		"yaw": snappedf(yaw, 0.001),
		"size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01), snappedf(size.z, 0.01)],
		"zone": zone,
		"mount": mount,
		"tags_required": [],
		"tags_forbidden": [],
		"fill": "optional",
		"probability": snappedf(probability, 0.01),
		"parent_slot": "",
		"min_clearance_front": snappedf(min_clearance_front, 0.01),
		"auto": true,
	}
	for k in extra.keys():
		s[k] = extra[k]
	return s


static func generate_auto_slots(
	bounds: Dictionary,
	manual_slots: Array,
	openings: Array,
	density: Dictionary,
	rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var w := float(bounds.get("w", 11.0))
	var d := float(bounds.get("d", 7.0))
	var h := float(bounds.get("h", 4.5))
	var back_z := float(bounds.get("back_z", -2.5))
	var half_w := w * 0.5
	var front_z := back_z + d

	var wall_dens := clampf(float(density.get("wall_density", 0.75)), 0.1, 1.0)
	var floor_dens := clampf(float(density.get("floor_density", 0.65)), 0.1, 1.0)
	var clutter_dens := clampf(float(density.get("clutter_density", 0.70)), 0.1, 1.0)
	var enemy_dens := clampf(float(density.get("enemy_slot_density", 0.65)), 0.1, 1.0)

	var auto_slots: Array[Dictionary] = []
	var occupied: Array = manual_slots.duplicate()

	# 1. Wall perimeter walk (wall_storage at y=0, decor_wall at y=h*0.42, gap 0.05)
	var wall_spacing := lerpf(2.8, 1.5, wall_dens)
	var corner_skip := 1.25
	var wall_defs := [
		{"name": "back", "start": Vector3(-half_w + corner_skip, 0.0, back_z + 0.05), "end": Vector3(half_w - corner_skip, 0.0, back_z + 0.05), "yaw": 0.0, "inward": Vector3(0.0, 0.0, 1.0)},
		{"name": "left", "start": Vector3(-half_w + 0.05, 0.0, back_z + corner_skip), "end": Vector3(-half_w + 0.05, 0.0, front_z - corner_skip), "yaw": PI * 0.5, "inward": Vector3(1.0, 0.0, 0.0)},
		{"name": "right", "start": Vector3(half_w - 0.05, 0.0, back_z + corner_skip), "end": Vector3(half_w - 0.05, 0.0, front_z - corner_skip), "yaw": -PI * 0.5, "inward": Vector3(-1.0, 0.0, 0.0)},
	]
	for wd in wall_defs:
		var a: Vector3 = wd["start"]
		var b: Vector3 = wd["end"]
		var wall_len := a.distance_to(b)
		var steps := maxi(int(floor(wall_len / wall_spacing)), 1)
		for i in range(steps + 1):
			var t := float(i) / float(maxi(steps, 1))
			var base_p := a.lerp(b, t)
			if _near_opening(base_p, openings, 1.35):
				continue
			var inward: Vector3 = wd["inward"]
			var storage_p: Vector3 = base_p + inward * 0.45
			var storage_size := Vector3(minf(wall_spacing * 0.85, 1.8), 0.85, 2.2)
			if not _overlaps_any(storage_p, 1.15, occupied, 0.0) and _fits_min_size("wall_storage", storage_size):
				var s_slot := _make_auto_slot(
					"auto_wall_%s_%d" % [wd["name"], i],
					"wall_storage", storage_p, float(wd["yaw"]), storage_size,
					_classify_zone(storage_p, bounds, openings), "wall", 0.80, 1.2
				)
				auto_slots.append(s_slot)
				occupied.append(s_slot)

			var decor_p := Vector3(base_p.x, h * 0.42, base_p.z)
			var decor_size := Vector3(1.15, 0.15, 1.15)
			if not _overlaps_any(decor_p, 1.1, occupied, h * 0.42) and _fits_min_size("decor_wall", decor_size):
				var d_slot := _make_auto_slot(
					"auto_decor_%s_%d" % [wd["name"], i],
					"decor_wall", decor_p, float(wd["yaw"]), decor_size,
					_classify_zone(decor_p, bounds, openings), "wall", 0.75, 0.3
				)
				auto_slots.append(d_slot)
				occupied.append(d_slot)

	# 2. Corner slots: 1 per inside corner + optional 2nd offset along wall
	var corners := [
		{"name": "bl", "pos": Vector3(-half_w + 0.85, 0.0, back_z + 0.85), "yaw": PI * 0.25, "off": Vector3(0.95, 0.0, 0.0)},
		{"name": "br", "pos": Vector3(half_w - 0.85, 0.0, back_z + 0.85), "yaw": -PI * 0.25, "off": Vector3(-0.95, 0.0, 0.0)},
		{"name": "fl", "pos": Vector3(-half_w + 0.85, 0.0, front_z - 1.10), "yaw": PI * 0.75, "off": Vector3(0.0, 0.0, -0.95)},
		{"name": "fr", "pos": Vector3(half_w - 0.85, 0.0, front_z - 1.10), "yaw": -PI * 0.75, "off": Vector3(0.0, 0.0, -0.95)},
	]
	for c in corners:
		var cp: Vector3 = c["pos"]
		var csize := Vector3(1.15, 1.15, 1.8)
		if not _overlaps_any(cp, 0.95, occupied, 0.0) and _fits_min_size("corner_clutter", csize):
			var cs := _make_auto_slot("auto_corner_%s_0" % c["name"], "corner_clutter", cp, float(c["yaw"]), csize, "Corner", "corner", 0.85, 0.8)
			auto_slots.append(cs)
			occupied.append(cs)
		if clutter_dens >= 0.5:
			var off: Vector3 = c["off"]
			var cp2: Vector3 = cp + off
			var csize2 := Vector3(0.95, 0.95, 1.5)
			if not _near_opening(cp2, openings, 1.25) and not _overlaps_any(cp2, 0.85, occupied, 0.0) and _fits_min_size("corner_clutter", csize2):
				var cs2 := _make_auto_slot("auto_corner_%s_1" % c["name"], "corner_clutter", cp2, float(c["yaw"]), csize2, "Corner", "corner", 0.65, 0.7)
				auto_slots.append(cs2)
				occupied.append(cs2)

	# 3. Floor Poisson-disk sampling (rejects 2u walkways and overlaps)
	var min_d := lerpf(2.2, 1.25, floor_dens)
	var max_floor := int(round(lerpf(3.0, 8.0, floor_dens)))
	var floor_added := 0
	var attempts := 0
	while floor_added < max_floor and attempts < 80:
		attempts += 1
		var fx := rng.randf_range(-half_w + 1.4, half_w - 1.4)
		var fz := rng.randf_range(back_z + 1.3, front_z - 1.5)
		var fp := Vector3(fx, 0.0, fz)
		if _blocks_walkway_grid(fp, bounds) or _near_opening(fp, openings, 1.35):
			continue
		if _overlaps_any(fp, min_d, occupied, 0.0):
			continue
		var is_central := absf(fx) < 2.2 and fz < back_z + d * 0.45
		var ftype := "floor_centerpiece" if is_central else "floor_clutter"
		var fsize := Vector3(1.8, 1.2, 1.4) if is_central else Vector3(1.05, 1.05, 1.2)
		if not _fits_min_size(ftype, fsize):
			continue
		var fslot := _make_auto_slot(
			"auto_floor_%d" % floor_added, ftype, fp, rng.randf_range(-0.4, 0.4), fsize,
			_classify_zone(fp, bounds, openings), "floor", 0.70, 0.9
		)
		auto_slots.append(fslot)
		occupied.append(fslot)
		floor_added += 1

	# 4. Ceiling lights: 1 per 28 sq. units away from existing lights
	var area := w * d
	var target_lights := maxi(int(floor(area / 28.0)), 1)
	var light_xs := [-half_w * 0.48, half_w * 0.48, 0.0]
	for li in range(mini(target_lights, light_xs.size())):
		var lp := Vector3(float(light_xs[li]), h - 0.35, back_z + d * 0.45)
		if not _overlaps_any(lp, 2.4, occupied, h - 0.35):
			var lslot := _make_auto_slot("auto_light_%d" % li, "light_point", lp, 0.0, Vector3(1.2, 0.5, 0.35), "Trade", "ceiling", 0.9, 0.0)
			auto_slots.append(lslot)
			occupied.append(lslot)

	# 5. Patrol waypoint closed loop along the 2u walkway grid + enemy_spawn candidates in Corner/Storage
	var cross_z := back_z + d * 0.50
	var wp_points := [
		Vector3(0.0, 0.0, front_z - 1.3),
		Vector3(-half_w * 0.55, 0.0, cross_z),
		Vector3(0.0, 0.0, back_z + 1.55),
		Vector3(half_w * 0.55, 0.0, cross_z),
	]
	if enemy_dens >= 0.7:
		wp_points.insert(2, Vector3(-half_w * 0.55, 0.0, back_z + 1.75))
		wp_points.append(Vector3(half_w * 0.55, 0.0, back_z + 1.75))
	var wp_count := wp_points.size()
	for wi in range(wp_count):
		var prev_id := "auto_wp_%d" % ((wi - 1 + wp_count) % wp_count)
		var next_id := "auto_wp_%d" % ((wi + 1) % wp_count)
		var wp_slot := _make_auto_slot(
			"auto_wp_%d" % wi, "patrol_waypoint", wp_points[wi], 0.0, Vector3(0.8, 0.8, 1.8),
			_classify_zone(wp_points[wi], bounds, openings), "floor", 1.0, 0.5,
			{"neighbors": [prev_id, next_id]}
		)
		auto_slots.append(wp_slot)

	var enemy_candidates := [
		Vector3(-half_w + 1.45, 0.0, back_z + 1.45),
		Vector3(half_w - 1.45, 0.0, back_z + 1.45),
		Vector3(-half_w + 1.45, 0.0, cross_z + 1.1),
		Vector3(half_w - 1.45, 0.0, cross_z + 1.1),
	]
	var max_enemy := clampi(int(round(lerpf(1.0, 4.0, enemy_dens))), 1, enemy_candidates.size())
	for ei in range(max_enemy):
		var ep: Vector3 = enemy_candidates[ei]
		var eslot := _make_auto_slot(
			"auto_enemy_spawn_%d" % ei, "enemy_spawn", ep, 0.0, Vector3(0.9, 0.9, 1.8),
			_classify_zone(ep, bounds, openings), "floor", 0.85, 0.8
		)
		auto_slots.append(eslot)

	return auto_slots


static func merge_manual_and_auto(manual_slots: Array, auto_slots: Array) -> Array[Dictionary]:
	var merged: Array[Dictionary] = []
	var used_ids: Dictionary = {}
	for s in manual_slots:
		if s is Dictionary and not bool(s.get("auto", false)):
			var copy: Dictionary = s.duplicate(true)
			copy["auto"] = false
			merged.append(copy)
			used_ids[str(copy.get("id", ""))] = true
	for a in auto_slots:
		if a is Dictionary:
			var aid := str(a.get("id", ""))
			if not used_ids.has(aid):
				merged.append(a)
				used_ids[aid] = true
	return merged
