class_name ItemPool
extends RefCounted

## Stage 2: Data-driven item pool loader & candidate matcher (reads items.json).
## Adding a new model = adding one entry to items.json; zero code changes required.

const DEFAULT_ITEMS_PATH := "res://data/rooms/items.json"


static func load_items(path: String = DEFAULT_ITEMS_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		push_warning("ItemPool: items.json not found at %s" % path)
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and parsed.get("items", []) is Array:
		for it in parsed["items"]:
			if it is Dictionary:
				out.append(it)
	return out


static func get_candidates(
	items: Array[Dictionary],
	slot: Dictionary,
	used_counts: Dictionary,
	present_tags: Dictionary,
	adjacent_models: Array[String] = []
) -> Array[Dictionary]:
	var slot_type := str(slot.get("type", ""))
	var slot_zone := str(slot.get("zone", ""))
	var slot_size: Array = slot.get("size", [1.0, 1.0, 1.0])
	var sw := float(slot_size[0]) if slot_size.size() > 0 else 1.0
	var sd := float(slot_size[1]) if slot_size.size() > 1 else 1.0
	var sh := float(slot_size[2]) if slot_size.size() > 2 else 1.0
	var req_tags: Array = slot.get("tags_required", [])
	var forb_tags: Array = slot.get("tags_forbidden", [])

	var strict: Array[Dictionary] = []
	var relaxed_adj: Array[Dictionary] = []

	for it in items:
		var fits: Array = it.get("fits_slot_types", [])
		if not fits.has(slot_type):
			continue
		var zones: Array = it.get("zones_allowed", [])
		if not zones.is_empty() and not zones.has(slot_zone):
			continue

		var model := str(it.get("model", ""))
		var max_room := int(it.get("max_per_room", 2))
		if int(used_counts.get(model, 0)) >= max_room:
			continue

		# Footprint <= slot.size (with slight tolerance for surface/wall mounts)
		var fp: Array = it.get("footprint", [0.5, 0.5, 0.5])
		var fw := float(fp[0]) if fp.size() > 0 else 0.5
		var fd := float(fp[1]) if fp.size() > 1 else 0.5
		var fh := float(fp[2]) if fp.size() > 2 else 0.5
		if fw > sw + 0.35 or fd > sd + 0.35 or fh > sh + 0.45:
			continue

		var itags: Array = it.get("tags", [])
		var ok_tags := true
		for rt in req_tags:
			if not itags.has(rt):
				ok_tags = false
				break
		if not ok_tags:
			continue
		for ft in forb_tags:
			if itags.has(ft):
				ok_tags = false
				break
		if not ok_tags:
			continue

		# Item-level requires / excludes against already-placed tags
		var item_reqs: Array = it.get("requires", [])
		for ir in item_reqs:
			if not present_tags.has(str(ir)):
				ok_tags = false
				break
		if not ok_tags:
			continue
		var item_excl: Array = it.get("excludes", [])
		for ie in item_excl:
			if present_tags.has(str(ie)):
				ok_tags = false
				break
		if not ok_tags:
			continue

		if adjacent_models.has(model):
			relaxed_adj.append(it)
		else:
			strict.append(it)

	return strict if not strict.is_empty() else relaxed_adj


static func weighted_pick(candidates: Array[Dictionary], rng: RandomNumberGenerator) -> Dictionary:
	if candidates.is_empty():
		return {}
	var total := 0.0
	for c in candidates:
		total += maxf(float(c.get("weight", 1.0)), 0.01)
	var roll := rng.randf_range(0.0, total)
	var acc := 0.0
	for c in candidates:
		acc += maxf(float(c.get("weight", 1.0)), 0.01)
		if roll <= acc:
			return c
	return candidates[candidates.size() - 1]
