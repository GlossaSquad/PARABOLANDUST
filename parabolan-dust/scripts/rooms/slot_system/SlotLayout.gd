class_name SlotLayout
extends RefCounted

## Stage 1: Data-driven room slot layout loader, generator, and serializer.
## Generates parametric room slots from room bounds and persists to slots.json.

const DEFAULT_SLOTS_PATH := "res://data/rooms/slots.json"
const SlotAutoGenerator = preload("res://scripts/rooms/slot_system/SlotAutoGenerator.gd")

const SLOT_TYPES: Array[String] = [
	"wall_storage", "floor_centerpiece", "surface_small", "corner_clutter",
	"floor_clutter", "door_side", "light_point", "decor_wall",
	"enemy_spawn", "patrol_waypoint", "ambush_spot", "loot_point", "player_spawn"
]

const ZONES: Array[String] = ["Entry", "Trade", "Storage", "Corner", "Patrol"]
const MOUNTS: Array[String] = ["floor", "wall", "surface", "corner", "ceiling"]


static func _make_slot(
	id: String,
	slot_type: String,
	pos: Vector3,
	yaw: float,
	size: Vector3,
	zone: String,
	mount: String,
	fill: String = "optional",
	probability: float = 0.75,
	min_clearance_front: float = 0.8,
	parent_slot: String = "",
	tags_required: Array = [],
	tags_forbidden: Array = [],
	is_auto: bool = false
) -> Dictionary:
	return {
		"id": id,
		"type": slot_type,
		"position": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(pos.z, 0.01)],
		"yaw": snappedf(yaw, 0.001),
		"size": [snappedf(size.x, 0.01), snappedf(size.y, 0.01), snappedf(size.z, 0.01)],
		"zone": zone,
		"mount": mount,
		"tags_required": tags_required.duplicate(),
		"tags_forbidden": tags_forbidden.duplicate(),
		"fill": fill,
		"probability": snappedf(probability, 0.01),
		"parent_slot": parent_slot,
		"min_clearance_front": snappedf(min_clearance_front, 0.01),
		"auto": is_auto,
	}


static func generate_default_layout(bounds: Dictionary = {"w": 11.0, "d": 7.0, "h": 4.5, "back_z": -2.5}) -> Dictionary:
	var w := float(bounds.get("w", 11.0))
	var d := float(bounds.get("d", 7.0))
	var h := float(bounds.get("h", 4.5))
	var back_z := float(bounds.get("back_z", -2.5))

	var half_w := w * 0.5
	var wall_margin := 0.55
	var corner_margin := 0.85

	var slots: Array[Dictionary] = [
		_make_slot("light_center", "light_point", Vector3(0.0, h - 0.35, back_z + d * 0.32), 0.0, Vector3(1.4, 0.5, 0.35), "Trade", "ceiling", "required", 1.0, 0.0),
		_make_slot("centerpiece_main", "floor_centerpiece", Vector3(0.0, 0.0, back_z + d * 0.30), 0.0, Vector3(2.4, 1.5, 1.4), "Trade", "floor", "required", 1.0, 1.5),
		_make_slot("wall_storage_back_l", "wall_storage", Vector3(-half_w * 0.54, 0.0, back_z + wall_margin), 0.0, Vector3(1.8, 0.85, 2.2), "Storage", "wall", "required", 1.0, 1.2),
		_make_slot("wall_storage_back_r", "wall_storage", Vector3(half_w * 0.54, 0.0, back_z + wall_margin), 0.0, Vector3(1.8, 0.85, 2.2), "Storage", "wall", "optional", 0.85, 1.2),
		_make_slot("wall_storage_left", "wall_storage", Vector3(-half_w + wall_margin, 0.0, back_z + d * 0.52), PI * 0.5, Vector3(1.6, 0.85, 2.2), "Storage", "wall", "optional", 0.75, 1.2),
		_make_slot("corner_back_l", "corner_clutter", Vector3(-half_w + corner_margin, 0.0, back_z + corner_margin), PI * 0.25, Vector3(1.2, 1.2, 1.8), "Corner", "corner", "optional", 0.85, 0.8),
		_make_slot("corner_back_r", "corner_clutter", Vector3(half_w - corner_margin, 0.0, back_z + corner_margin), -PI * 0.25, Vector3(1.2, 1.2, 1.8), "Corner", "corner", "optional", 0.85, 0.8),
		_make_slot("corner_front_l", "corner_clutter", Vector3(-half_w + corner_margin, 0.0, back_z + d * 0.68), PI * 0.65, Vector3(1.2, 1.2, 1.8), "Corner", "corner", "optional", 0.70, 0.8),
		_make_slot("corner_front_r", "corner_clutter", Vector3(half_w - corner_margin, 0.0, back_z + d * 0.68), -PI * 0.65, Vector3(1.2, 1.2, 1.8), "Corner", "corner", "optional", 0.70, 0.8),
		_make_slot("door_side_back_l", "door_side", Vector3(-1.35, 0.0, back_z + wall_margin), 0.0, Vector3(0.9, 0.8, 1.4), "Entry", "floor", "optional", 0.65, 0.9),
		_make_slot("door_side_back_r", "door_side", Vector3(1.35, 0.0, back_z + wall_margin), 0.0, Vector3(0.9, 0.8, 1.4), "Entry", "floor", "optional", 0.65, 0.9),
		_make_slot("floor_clutter_l", "floor_clutter", Vector3(-half_w * 0.48, 0.0, back_z + d * 0.56), 0.2, Vector3(1.1, 1.1, 1.2), "Patrol", "floor", "optional", 0.70, 0.9),
		_make_slot("floor_clutter_r", "floor_clutter", Vector3(half_w * 0.48, 0.0, back_z + d * 0.56), -0.2, Vector3(1.1, 1.1, 1.2), "Patrol", "floor", "optional", 0.70, 0.9),
		_make_slot("decor_wall_back_l", "decor_wall", Vector3(-half_w * 0.36, h * 0.42, back_z + 0.04), 0.0, Vector3(1.2, 0.15, 1.2), "Trade", "wall", "optional", 0.80, 0.3),
		_make_slot("decor_wall_back_r", "decor_wall", Vector3(half_w * 0.36, h * 0.42, back_z + 0.04), 0.0, Vector3(1.2, 0.15, 1.2), "Trade", "wall", "optional", 0.80, 0.3),
		_make_slot("decor_wall_left", "decor_wall", Vector3(-half_w + 0.04, h * 0.40, back_z + d * 0.24), PI * 0.5, Vector3(1.2, 0.15, 1.2), "Storage", "wall", "optional", 0.75, 0.3),
		_make_slot("decor_wall_right", "decor_wall", Vector3(half_w - 0.04, h * 0.40, back_z + d * 0.24), -PI * 0.5, Vector3(1.2, 0.15, 1.2), "Patrol", "wall", "optional", 0.75, 0.3),
		_make_slot("player_spawn_main", "player_spawn", Vector3(0.0, 0.0, back_z + d * 0.84), 0.0, Vector3(1.0, 1.0, 1.8), "Entry", "floor", "required", 1.0, 1.5),
	]

	return {
		"version": 1,
		"bounds": {"w": w, "d": d, "h": h, "back_z": back_z},
		"slots": slots,
	}


static func load_slots(path: String = DEFAULT_SLOTS_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return generate_default_layout()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return generate_default_layout()
	var text := f.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary and parsed.has("slots") and parsed["slots"] is Array:
		return parsed
	return generate_default_layout()


static func save_slots(layout: Dictionary, path: String = DEFAULT_SLOTS_PATH) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(layout, "\t"))
	return true


static func regenerate_slots(
	density: Dictionary = SlotAutoGenerator.DEFAULT_DENSITY,
	seed_val: int = -1,
	openings: Array = [],
	path: String = DEFAULT_SLOTS_PATH
) -> Dictionary:
	var existing := load_slots(path)
	var bounds: Dictionary = existing.get("bounds", {"w": 11.0, "d": 7.0, "h": 4.5, "back_z": -2.5})
	var manual_slots: Array = []
	for s in existing.get("slots", []):
		if s is Dictionary and not bool(s.get("auto", false)):
			manual_slots.append(s)

	var use_openings := openings
	if use_openings.is_empty():
		var hw := float(bounds.get("w", 11.0)) * 0.5
		var bz := float(bounds.get("back_z", -2.5))
		use_openings = [
			{"x": 0.0, "z": bz},
			{"x": -hw, "z": -0.35},
			{"x": hw, "z": -0.35},
		]

	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var auto_slots := SlotAutoGenerator.generate_auto_slots(bounds, manual_slots, use_openings, density, rng)
	var merged := SlotAutoGenerator.merge_manual_and_auto(manual_slots, auto_slots)
	var out := {
		"version": 1,
		"bounds": bounds,
		"density": density.duplicate(),
		"slots": merged,
	}
	save_slots(out, path)
	return out
