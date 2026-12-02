class_name EnemySlotSolver
extends RefCounted

## Stage 5: Enemy & gameplay slot solver applied AFTER furniture & surface props are placed.
## Solves enemy_spawn (no LOS to player_spawn), patrol_waypoint graph, ambush_spot behind cover,
## and loot_point near patrol lanes.

const MIN_ENEMY_DIST: float = 3.2
const LOOT_PATROL_RADIUS: float = 3.8


static func solve_enemy_slots(
	slots: Array,
	placements: Array[Dictionary],
	bounds: Dictionary
) -> Dictionary:
	var player_pos := Vector2(0.0, float(bounds.get("back_z", -2.5)) + float(bounds.get("d", 7.0)) * 0.84)
	var raw_enemy_spawns: Array[Dictionary] = []
	var patrol_waypoints: Array[Dictionary] = []

	for s in slots:
		if not (s is Dictionary):
			continue
		var st := str(s.get("type", ""))
		var pa: Array = s.get("position", [0.0, 0.0, 0.0])
		if st == "player_spawn":
			player_pos = Vector2(float(pa[0]), float(pa[2]))
		elif st == "enemy_spawn":
			raw_enemy_spawns.append(s)
		elif st == "patrol_waypoint":
			patrol_waypoints.append(s)

	# Build AABB blockers from placed furniture/cover items
	var blockers: Array[Rect2] = []
	var cover_items: Array[Dictionary] = []
	for p in placements:
		if str(p.get("mount", "floor")) in ["ceiling", "surface"]:
			continue
		var fp: Array = p.get("footprint", [0.6, 0.6, 0.8])
		var fw := float(fp[0]) if fp.size() > 0 else 0.6
		var fd := float(fp[1]) if fp.size() > 1 else 0.6
		var fh := float(fp[2]) if fp.size() > 2 else 0.8
		var px := float(p.get("x", 0.0))
		var pz := float(p.get("z", 0.0))
		var rect := Rect2(px - fw * 0.5, pz - fd * 0.5, fw, fd)
		var tags: Array = p.get("tags", [])
		if fh >= 0.85 or tags.has("cover"):
			blockers.append(rect)
		if tags.has("cover"):
			cover_items.append(p)

	# 1. Validate enemy_spawn slots (no LOS to player_spawn, min dist, not inside collider)
	var valid_enemy_spawns: Array[Dictionary] = []
	var rejected_enemy_spawns: Array[String] = []
	var sight_rays: Array = []

	for es in raw_enemy_spawns:
		var pa: Array = es.get("position", [0.0, 0.0, 0.0])
		var ep := Vector2(float(pa[0]), float(pa[2]))
		var dist := ep.distance_to(player_pos)
		var inside := _point_inside_any(ep, blockers)
		var los := _has_line_of_sight(player_pos, ep, blockers)
		sight_rays.append([
			Vector3(player_pos.x, 1.35, player_pos.y),
			Vector3(ep.x, 1.35, ep.y),
			los,
		])
		if dist >= MIN_ENEMY_DIST and not inside and not los:
			var copy: Dictionary = es.duplicate(true)
			copy["solved"] = true
			valid_enemy_spawns.append(copy)
		else:
			rejected_enemy_spawns.append(str(es.get("id", "")))

	# 2. Ambush spots: behind items tagged "cover" with sight on nearest Patrol waypoint
	var ambush_spots: Array[Dictionary] = []
	var wp_vecs: Array[Vector2] = []
	for wp in patrol_waypoints:
		var pa: Array = wp.get("position", [0.0, 0.0, 0.0])
		wp_vecs.append(Vector2(float(pa[0]), float(pa[2])))

	var amb_idx := 0
	for ci in cover_items:
		if wp_vecs.is_empty():
			break
		var cp := Vector2(float(ci.get("x", 0.0)), float(ci.get("z", 0.0)))
		var nearest_wp := wp_vecs[0]
		var best_d := cp.distance_to(nearest_wp)
		for wv in wp_vecs:
			var dd := cp.distance_to(wv)
			if dd < best_d:
				best_d = dd
				nearest_wp = wv
		if best_d > 4.2 or best_d < 0.4:
			continue
		var away := (cp - nearest_wp).normalized()
		var amb_p := cp + away * 0.85
		var hw := float(bounds.get("w", 11.0)) * 0.5 - 0.5
		var bz := float(bounds.get("back_z", -2.5)) + 0.5
		var fz := float(bounds.get("back_z", -2.5)) + float(bounds.get("d", 7.0)) - 0.5
		if absf(amb_p.x) > hw or amb_p.y < bz or amb_p.y > fz:
			continue
		if _point_inside_any(amb_p, blockers):
			continue
		ambush_spots.append({
			"id": "solved_ambush_%d" % amb_idx,
			"type": "ambush_spot",
			"position": [snappedf(amb_p.x, 0.01), 0.0, snappedf(amb_p.y, 0.01)],
			"yaw": snappedf(atan2(nearest_wp.x - amb_p.x, nearest_wp.y - amb_p.y), 0.001),
			"size": [0.8, 0.8, 1.8],
			"zone": str(ci.get("zone", "Storage")),
			"mount": "floor",
			"tags_required": [],
			"tags_forbidden": [],
			"fill": "optional",
			"probability": 1.0,
			"parent_slot": str(ci.get("slot_id", "")),
			"min_clearance_front": 0.6,
			"auto": true,
		})
		amb_idx += 1
		if amb_idx >= 3:
			break

	# 3. Loot points: surface placements tagged "loot" within R units of patrol waypoints
	var loot_points: Array[Dictionary] = []
	var loot_idx := 0
	for p in placements:
		var tags: Array = p.get("tags", [])
		if not tags.has("loot"):
			continue
		var lp := Vector2(float(p.get("x", 0.0)), float(p.get("z", 0.0)))
		var near_patrol := wp_vecs.is_empty()
		for wv in wp_vecs:
			if lp.distance_to(wv) <= LOOT_PATROL_RADIUS:
				near_patrol = true
				break
		if near_patrol:
			loot_points.append({
				"id": "solved_loot_%d" % loot_idx,
				"type": "loot_point",
				"position": [float(p.get("x", 0.0)), float(p.get("y", 0.0)), float(p.get("z", 0.0))],
				"yaw": float(p.get("rot_y", 0.0)),
				"size": [0.5, 0.5, 0.5],
				"zone": str(p.get("zone", "Trade")),
				"mount": "surface",
				"tags_required": ["loot"],
				"tags_forbidden": [],
				"fill": "optional",
				"probability": 1.0,
				"parent_slot": str(p.get("slot_id", "")),
				"min_clearance_front": 0.4,
				"auto": true,
			})
			loot_idx += 1

	return {
		"enemy_spawns": valid_enemy_spawns,
		"rejected_enemy_spawns": rejected_enemy_spawns,
		"patrol_waypoints": patrol_waypoints,
		"ambush_spots": ambush_spots,
		"loot_points": loot_points,
		"sight_rays": sight_rays,
	}


static func _point_inside_any(pt: Vector2, rects: Array[Rect2]) -> bool:
	for r in rects:
		if r.grow(0.15).has_point(pt):
			return true
	return false


static func _has_line_of_sight(a: Vector2, b: Vector2, blockers: Array[Rect2]) -> bool:
	for r in blockers:
		if _segment_intersects_rect(a, b, r):
			return false
	return true


static func _segment_intersects_rect(p0: Vector2, p1: Vector2, rect: Rect2) -> bool:
	var d := p1 - p0
	var tmin := 0.0
	var tmax := 1.0
	for axis in [0, 1]:
		var origin := p0.x if axis == 0 else p0.y
		var dir := d.x if axis == 0 else d.y
		var rmin := rect.position.x if axis == 0 else rect.position.y
		var rmax := (rect.position.x + rect.size.x) if axis == 0 else (rect.position.y + rect.size.y)
		if absf(dir) < 0.0001:
			if origin < rmin or origin > rmax:
				return false
		else:
			var t1 := (rmin - origin) / dir
			var t2 := (rmax - origin) / dir
			if t1 > t2:
				var tmp := t1
				t1 = t2
				t2 = tmp
			tmin = maxf(tmin, t1)
			tmax = minf(tmax, t2)
			if tmin > tmax:
				return false
	return true
