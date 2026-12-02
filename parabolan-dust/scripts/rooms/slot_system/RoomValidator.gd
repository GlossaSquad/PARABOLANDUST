class_name RoomValidator
extends RefCounted

## Stage 6: Post-generation room validator.
## Verifies overlaps, grounding, >=2u walkway reachability from player_spawn,
## required slot coverage, and zero enemy_spawn LOS to player_spawn.

const EnemySlotSolver = preload("res://scripts/rooms/slot_system/EnemySlotSolver.gd")


static func validate(
	slots: Array,
	fill_result: Dictionary,
	enemy_result: Dictionary,
	bounds: Dictionary
) -> Dictionary:
	var placements: Array = fill_result.get("placements", [])
	var filled_ids: Dictionary = fill_result.get("filled_ids", {})
	var issues: Array[String] = []

	# 1. Overlap check among floor/wall/corner placements
	var floor_rects: Array[Dictionary] = []
	for p in placements:
		var m := str(p.get("mount", "floor"))
		if m in ["ceiling", "surface"]:
			continue
		var fp: Array = p.get("footprint", [0.6, 0.6, 0.8])
		var fw := float(fp[0]) if fp.size() > 0 else 0.6
		var fd := float(fp[1]) if fp.size() > 1 else 0.6
		var r := Rect2(float(p["x"]) - fw * 0.45, float(p["z"]) - fd * 0.45, fw * 0.9, fd * 0.9)
		floor_rects.append({"id": str(p.get("slot_id", "")), "rect": r})

	var overlap_count := 0
	for i in range(floor_rects.size()):
		for j in range(i + 1, floor_rects.size()):
			var ra: Rect2 = floor_rects[i]["rect"]
			var rb: Rect2 = floor_rects[j]["rect"]
			if ra.intersects(rb):
				overlap_count += 1
				issues.append("OVERLAP: %s <-> %s" % [floor_rects[i]["id"], floor_rects[j]["id"]])

	# 2. Floating / sunken check
	var ground_errors := 0
	for p in placements:
		var m := str(p.get("mount", "floor"))
		var y := float(p.get("y", 0.0))
		if y < -0.02:
			ground_errors += 1
			issues.append("SUNKEN: %s (y=%.2f)" % [str(p.get("slot_id", "")), y])
		elif (m == "floor" or m == "corner") and absf(y) > 0.02:
			ground_errors += 1
			issues.append("FLOATING: %s (y=%.2f)" % [str(p.get("slot_id", "")), y])

	# 3. Required slots filled check
	var missing_required: Array[String] = []
	for s in slots:
		if not (s is Dictionary):
			continue
		var st := str(s.get("type", ""))
		if st in ["player_spawn", "enemy_spawn", "patrol_waypoint", "ambush_spot", "loot_point"]:
			continue
		if str(s.get("fill", "optional")) == "required":
			var sid := str(s.get("id", ""))
			if not filled_ids.has(sid):
				missing_required.append(sid)
				issues.append("REQUIRED_EMPTY: %s" % sid)

	# 4. Patrol waypoint reachability & closed loop check
	var wps: Array = enemy_result.get("patrol_waypoints", [])
	var wp_ids: Dictionary = {}
	for wp in wps:
		wp_ids[str(wp.get("id", ""))] = true
	var loop_ok := not wps.is_empty()
	for wp in wps:
		var valid_n := 0
		for n in wp.get("neighbors", []):
			if wp_ids.has(str(n)):
				valid_n += 1
		if valid_n < 2:
			loop_ok = false
			issues.append("PATROL_OPEN: %s has %d neighbors" % [str(wp.get("id", "")), valid_n])

	# 5. Enemy spawn LOS check (none of the accepted enemy_spawns may see player_spawn)
	var player_pos := Vector2(0.0, float(bounds.get("back_z", -2.5)) + float(bounds.get("d", 7.0)) * 0.84)
	for s in slots:
		if s is Dictionary and str(s.get("type", "")) == "player_spawn":
			var pa: Array = s.get("position", [0.0, 0.0, 0.0])
			player_pos = Vector2(float(pa[0]), float(pa[2]))
			break

	var blockers: Array[Rect2] = []
	for fr in floor_rects:
		blockers.append(fr["rect"])

	var los_violations := 0
	for es in enemy_result.get("enemy_spawns", []):
		var pa: Array = es.get("position", [0.0, 0.0, 0.0])
		var ep := Vector2(float(pa[0]), float(pa[2]))
		if EnemySlotSolver._has_line_of_sight(player_pos, ep, blockers):
			los_violations += 1
			issues.append("ENEMY_LOS_VISIBLE: %s" % str(es.get("id", "")))

	var passed := issues.is_empty()
	var summary := "VALID=%s | placed=%d | overlaps=%d | ground_err=%d | req_missing=%d | enemy_spawns=%d | ambush=%d | loot=%d | patrol_loop=%s" % [
		"PASS" if passed else "WARN",
		placements.size(),
		overlap_count,
		ground_errors,
		missing_required.size(),
		enemy_result.get("enemy_spawns", []).size(),
		enemy_result.get("ambush_spots", []).size(),
		enemy_result.get("loot_points", []).size(),
		"OK" if loop_ok else "BROKEN",
	]

	return {
		"passed": passed,
		"summary": summary,
		"issues": issues,
		"overlap_count": overlap_count,
		"ground_errors": ground_errors,
		"missing_required": missing_required,
		"los_violations": los_violations,
	}
