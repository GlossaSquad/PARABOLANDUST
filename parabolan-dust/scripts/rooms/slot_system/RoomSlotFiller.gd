class_name RoomSlotFiller
extends RefCounted

## Stages 3 & 4: Deterministic slot-based furniture fill + recursive surface/stacked prop fill.
## Zero hardcoded coordinates or model names; driven 100% by slots.json and items.json.

const ItemPool = preload("res://scripts/rooms/slot_system/ItemPool.gd")

const ENEMY_SLOT_TYPES: Array[String] = [
	"enemy_spawn", "patrol_waypoint", "ambush_spot", "loot_point", "player_spawn"
]


static func fill_room(
	slots: Array,
	items: Array[Dictionary],
	rng: RandomNumberGenerator,
	surface_density: float = 0.70,
	max_passes: int = 2
) -> Dictionary:
	var placements: Array[Dictionary] = []
	var filled_ids: Dictionary = {}
	var used_counts: Dictionary = {}
	var present_tags: Dictionary = {}
	var warnings: Array[String] = []
	var generated_child_slots: Array[Dictionary] = []

	# Partition furniture/decor slots: required first, then optional (parents before children)
	var req_slots: Array[Dictionary] = []
	var opt_slots: Array[Dictionary] = []
	for s in slots:
		if not (s is Dictionary):
			continue
		var st := str(s.get("type", ""))
		if ENEMY_SLOT_TYPES.has(st):
			continue
		if str(s.get("fill", "optional")) == "required":
			req_slots.append(s)
		else:
			opt_slots.append(s)

	var sort_parent_first := func(a: Dictionary, b: Dictionary) -> bool:
		var pa := str(a.get("parent_slot", "")).is_empty()
		var pb := str(b.get("parent_slot", "")).is_empty()
		if pa != pb:
			return pa
		return str(a.get("id", "")) < str(b.get("id", ""))

	req_slots.sort_custom(sort_parent_first)
	opt_slots.sort_custom(sort_parent_first)

	var queue: Array[Dictionary] = []
	queue.append_array(req_slots)
	queue.append_array(opt_slots)

	for _pass_idx in range(maxi(max_passes, 1)):
		var next_pass_slots: Array[Dictionary] = []
		for slot in queue:
			var sid := str(slot.get("id", ""))
			if filled_ids.has(sid):
				continue
			var is_req := str(slot.get("fill", "optional")) == "required"
			if not is_req:
				var prob := float(slot.get("probability", 0.75))
				if rng.randf() > prob:
					continue

			var adj_models := _find_adjacent_models(slot, placements, 2.2)
			var candidates := ItemPool.get_candidates(items, slot, used_counts, present_tags, adj_models)
			if candidates.is_empty():
				if is_req:
					warnings.append("No candidate fits required slot '%s' (type=%s)" % [sid, str(slot.get("type", ""))])
				continue

			var picked := ItemPool.weighted_pick(candidates, rng)
			var placement := _place_item_in_slot(slot, picked, rng)
			placements.append(placement)
			filled_ids[sid] = placement

			var model := str(picked.get("model", ""))
			used_counts[model] = int(used_counts.get(model, 0)) + 1
			for t in picked.get("tags", []):
				present_tags[str(t)] = true

			# Stage 4: Spawn item's authored children_slots + auto stackable/surface slots
			var child_slots := _spawn_children_slots(slot, placement, picked, surface_density, rng)
			for cs in child_slots:
				generated_child_slots.append(cs)
				next_pass_slots.append(cs)

		if next_pass_slots.is_empty():
			break
		queue = next_pass_slots

	return {
		"placements": placements,
		"filled_ids": filled_ids,
		"child_slots": generated_child_slots,
		"warnings": warnings,
		"used_counts": used_counts,
		"present_tags": present_tags,
	}


static func _find_adjacent_models(slot: Dictionary, placements: Array[Dictionary], radius: float) -> Array[String]:
	var pa: Array = slot.get("position", [0.0, 0.0, 0.0])
	var sp := Vector2(float(pa[0]), float(pa[2]))
	var out: Array[String] = []
	for p in placements:
		var pp: Array = p.get("position", [0.0, 0.0, 0.0])
		if Vector2(float(pp[0]), float(pp[2])).distance_to(sp) <= radius:
			var m := str(p.get("model", ""))
			if not out.has(m):
				out.append(m)
	return out


static func _apply_rotation_rule(slot_yaw: float, rule: String, rng: RandomNumberGenerator) -> float:
	match rule:
		"face_wall":
			return slot_yaw + PI
		"snap90":
			return snappedf(slot_yaw, PI * 0.5)
		"free":
			return slot_yaw + rng.randf_range(-0.65, 0.65)
		_:
			# "face_room"
			return slot_yaw


static func _place_item_in_slot(slot: Dictionary, item: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var pa: Array = slot.get("position", [0.0, 0.0, 0.0])
	var mount := str(slot.get("mount", "floor"))
	var y := float(pa[1])
	if mount == "floor" or mount == "corner":
		y = 0.0
	var yaw := _apply_rotation_rule(float(slot.get("yaw", 0.0)), str(item.get("rotation_rule", "face_room")), rng)
	return {
		"slot_id": str(slot.get("id", "")),
		"slot_type": str(slot.get("type", "")),
		"model": str(item.get("model", "")),
		"prop_id": str(item.get("model", "")),
		"position": [snappedf(float(pa[0]), 0.01), snappedf(y, 0.01), snappedf(float(pa[2]), 0.01)],
		"x": snappedf(float(pa[0]), 0.01),
		"y": snappedf(y, 0.01),
		"z": snappedf(float(pa[2]), 0.01),
		"rot_y": snappedf(yaw, 0.001),
		"scale": 1.0,
		"footprint": item.get("footprint", [0.5, 0.5, 0.5]),
		"tags": item.get("tags", []).duplicate(),
		"zone": str(slot.get("zone", "")),
		"mount": mount,
		"parent_slot": str(slot.get("parent_slot", "")),
	}


static func _spawn_children_slots(
	parent_slot: Dictionary,
	placement: Dictionary,
	item: Dictionary,
	surface_density: float,
	rng: RandomNumberGenerator
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var parent_id := str(parent_slot.get("id", ""))
	var ppos := Vector3(float(placement["x"]), float(placement["y"]), float(placement["z"]))
	var pyaw := float(placement["rot_y"])
	var zone := str(parent_slot.get("zone", "Trade"))
	var children_defs: Array = item.get("children_slots", [])

	var idx := 0
	for cdef in children_defs:
		if not (cdef is Dictionary):
			continue
		if rng.randf() > clampf(surface_density + 0.15, 0.15, 1.0):
			continue
		var lo: Array = cdef.get("local_offset", [0.0, 0.75, 0.0])
		var local_v := Vector3(float(lo[0]), float(lo[1]), float(lo[2])).rotated(Vector3.UP, pyaw)
		var world_v := ppos + local_v
		out.append({
			"id": "%s_child_%d" % [parent_id, idx],
			"type": str(cdef.get("type", "surface_small")),
			"position": [snappedf(world_v.x, 0.01), snappedf(world_v.y, 0.01), snappedf(world_v.z, 0.01)],
			"yaw": snappedf(pyaw, 0.001),
			"size": [0.65, 0.65, 0.75],
			"zone": zone,
			"mount": "surface",
			"tags_required": [],
			"tags_forbidden": [],
			"fill": "optional",
			"probability": snappedf(surface_density, 0.01),
			"parent_slot": parent_id,
			"min_clearance_front": 0.2,
			"auto": true,
			"loot_capable": true,
		})
		idx += 1

	return out
