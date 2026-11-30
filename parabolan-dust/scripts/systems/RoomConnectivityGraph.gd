class_name RoomConnectivityGraph
extends RefCounted

## Causal, zone-based liminal room generator.
## Enforces architectural anchors (wall-flush, tabletop sockets, corner nature intrusion with
## wall-clipping, causal spill puddles for WetFloorSign & Barrel) and computes memory_load
## for the low-memory pixelation shader.

const THEMES: Dictionary = {
	"liminal_office": {
		"wall_tex": "res://assets/textures/rooms/beige_wall_001.jpg",
		"floor_tex": "res://assets/textures/rooms/anti_skid_tiles.jpg",
		"wall_color": Color(0.76, 0.72, 0.62),
		"floor_color": Color(0.48, 0.50, 0.46),
		"light_color": Color(1.0, 0.90, 0.72),
		"ambient_color": Color(0.11, 0.10, 0.08),
		"center_furniture": "metal_office_desk",
		"chair": "SchoolChair_01",
		"tabletop_pool": ["classic_laptop", "binder_notebook", "potted_plant_01", "can_rusted"],
		"wall_pool": ["steel_frame_shelves_01", "standing_chalkboard_01", "korean_public_payphone_01", "wall_clock"],
		"corner_pool": ["WetFloorSign_01", "korean_fire_extinguisher_01", "trashbag", "potted_plant_02"],
	},
	"tiled_corridor": {
		"wall_tex": "res://assets/textures/rooms/blue_plaster_weathered.jpg",
		"floor_tex": "res://assets/textures/rooms/blue_floor_tiles_01.jpg",
		"wall_color": Color(0.62, 0.72, 0.78),
		"floor_color": Color(0.55, 0.62, 0.68),
		"light_color": Color(0.84, 0.96, 1.0),
		"ambient_color": Color(0.08, 0.11, 0.14),
		"center_furniture": "WoodenTable_01",
		"chair": "WoodenChair_01",
		"tabletop_pool": ["Television_01", "vintage_radio_transceiver", "potted_plant_01", "medical_box"],
		"wall_pool": ["korean_public_payphone_01", "steel_frame_shelves_01", "wall_clock"],
		"corner_pool": ["WetFloorSign_01", "Barrel_01", "trashbag", "korean_fire_extinguisher_01"],
	},
	"overgrown_shop": {
		"wall_tex": "res://assets/textures/rooms/black_painted_planks.jpg",
		"floor_tex": "res://assets/textures/rooms/anti_slip_concrete.jpg",
		"wall_color": Color(0.54, 0.58, 0.48),
		"floor_color": Color(0.45, 0.44, 0.40),
		"light_color": Color(1.0, 0.86, 0.62),
		"ambient_color": Color(0.09, 0.11, 0.08),
		"center_furniture": "WoodenTable_01",
		"chair": "WoodenChair_01",
		"tabletop_pool": ["CashRegister_01", "treasure_chest", "brass_blowtorch", "russian_food_cans_01"],
		"wall_pool": ["wooden_bookshelf_worn", "steel_frame_shelves_01", "wall_clock"],
		"corner_pool": ["wooden_crate_01", "Barrel_01", "potted_plant_02", "metal_toolbox"],
	},
	"brick_bunker": {
		"wall_tex": "res://assets/textures/rooms/brick_4.jpg",
		"floor_tex": "res://assets/textures/rooms/anti_slip_concrete.jpg",
		"wall_color": Color(0.60, 0.42, 0.38),
		"floor_color": Color(0.36, 0.34, 0.32),
		"light_color": Color(1.0, 0.52, 0.36),
		"ambient_color": Color(0.11, 0.05, 0.05),
		"center_furniture": "metal_office_desk",
		"chair": "SchoolChair_01",
		"tabletop_pool": ["vintage_radio_transceiver", "medical_box", "old_gas_mask", "stick_grenade"],
		"wall_pool": ["steel_frame_shelves_01", "wooden_crate_01", "standing_chalkboard_01"],
		"corner_pool": ["Barrel_01", "metal_toolbox", "korean_fire_extinguisher_01", "trashbag"],
	},
	"bsod_closet": {
		"wall_tex": "res://assets/textures/rooms/asbestos_sheet_02.jpg",
		"floor_tex": "res://assets/textures/rooms/anti_skid_tiles.jpg",
		"wall_color": Color(0.28, 0.42, 0.80),
		"floor_color": Color(0.22, 0.28, 0.50),
		"light_color": Color(0.28, 0.58, 1.0),
		"ambient_color": Color(0.04, 0.09, 0.24),
		"center_furniture": "metal_office_desk",
		"chair": "SchoolChair_01",
		"tabletop_pool": ["Television_01", "classic_laptop", "binder_notebook"],
		"wall_pool": ["steel_frame_shelves_01", "wooden_crate_01"],
		"corner_pool": ["Barrel_01", "trashbag", "WetFloorSign_01"],
	},
}

const SURFACE_HEIGHTS: Dictionary = {
	"metal_office_desk": 0.79,
	"WoodenTable_01": 0.55,
}

const WALL_MOUNT_Y: Dictionary = {
	"korean_public_payphone_01": 1.15,
	"wall_clock": 2.25,
}

const NATURE_PROPS: Array[String] = [
	"fern_02", "moss_01", "root_cluster_01", "rock_moss_set_01", "weed_plant_02"
]


static func generate_connected_room(rng: RandomNumberGenerator, theme_override: String = "") -> Dictionary:
	var keys := THEMES.keys()
	var alias_map := {
		"office": "liminal_office",
		"shop": "overgrown_shop",
		"bunker": "brick_bunker",
		"bsod": "bsod_closet",
		"storage": "tiled_corridor",
	}
	var resolved := str(alias_map.get(theme_override, theme_override))
	var theme_id := resolved if THEMES.has(resolved) else str(keys[rng.randi_range(0, keys.size() - 1)])
	var theme: Dictionary = THEMES[theme_id]

	var placements: Array[Dictionary] = []
	var decals: Array[Dictionary] = []

	# 1. Ceiling fluorescent fixture
	placements.append({
		"prop_id": "mounted_fluorescent_lights",
		"zone": "ceiling",
		"x": 0.0, "y": 4.15, "z": -0.3,
		"rot_y": 0.0, "scale": 1.0, "allow_wall_clip": false
	})

	# 2. Functional Center-Piece Anchor (Desk/Table + Tucked Chair + Tabletop Sockets)
	var desk_id: String = str(theme["center_furniture"])
	var desk_x := rng.randf_range(-0.65, 0.65)
	var desk_z := rng.randf_range(-0.65, -0.15)
	var desk_rot := rng.randf_range(-0.14, 0.14)
	var surface_y: float = float(SURFACE_HEIGHTS.get(desk_id, 0.75))

	placements.append({
		"prop_id": desk_id, "zone": "furniture_anchor",
		"x": snappedf(desk_x, 0.01), "y": 0.0, "z": snappedf(desk_z, 0.01),
		"rot_y": snappedf(desk_rot, 0.01), "scale": 1.0, "allow_wall_clip": false
	})

	# Tucked chair logically positioned beside/behind the desk
	var chair_id := str(theme["chair"])
	var chair_scale := 0.44 if chair_id == "WoodenChair_01" else 1.0
	placements.append({
		"prop_id": chair_id, "zone": "furniture_companion",
		"x": snappedf(desk_x + rng.randf_range(-0.25, 0.25), 0.01),
		"y": 0.0,
		"z": snappedf(desk_z - 0.62, 0.01),
		"rot_y": snappedf(desk_rot + rng.randf_range(-0.35, 0.35), 0.01),
		"scale": chair_scale, "allow_wall_clip": false
	})

	# Tabletop items snapped cleanly onto surface_y
	var tt_pool: Array = theme["tabletop_pool"].duplicate()
	var tt_slots := [-0.42, 0.0, 0.42]
	var tt_count := mini(rng.randi_range(2, 3), tt_pool.size())
	for i in range(tt_count):
		var pick_idx := rng.randi_range(0, tt_pool.size() - 1)
		var item_id := str(tt_pool[pick_idx])
		tt_pool.remove_at(pick_idx)
		var slot_x: float = desk_x + float(tt_slots[i])
		var s := 0.55 if item_id == "treasure_chest" else (0.36 if item_id == "potted_plant_01" else 1.0)
		placements.append({
			"prop_id": item_id, "zone": "tabletop",
			"x": snappedf(slot_x, 0.01), "y": surface_y, "z": snappedf(desk_z + rng.randf_range(-0.12, 0.12), 0.01),
			"rot_y": snappedf(desk_rot + rng.randf_range(-0.35, 0.35), 0.01),
			"scale": s, "allow_wall_clip": false
		})

	# 3. Wall-Flush Zone (Back wall & side walls)
	var wall_pool: Array = theme["wall_pool"].duplicate()
	var wall_slots := [
		{"x": -3.2, "z": -2.15, "rot_y": 0.05},
		{"x": 3.1, "z": -2.15, "rot_y": -0.05},
		{"x": -1.6, "z": -2.38, "rot_y": 0.0},
	]
	var wall_count := mini(rng.randi_range(2, 3), wall_pool.size())
	for i in range(wall_count):
		var pick_idx := rng.randi_range(0, wall_pool.size() - 1)
		var w_id := str(wall_pool[pick_idx])
		wall_pool.remove_at(pick_idx)
		var sl: Dictionary = wall_slots[i]
		var wy: float = float(WALL_MOUNT_Y.get(w_id, 0.0))
		placements.append({
			"prop_id": w_id, "zone": "wall_flush",
			"x": float(sl["x"]), "y": wy, "z": float(sl["z"]),
			"rot_y": float(sl["rot_y"]), "scale": 1.0,
			"allow_wall_clip": (w_id == "steel_frame_shelves_01" or w_id == "wooden_bookshelf_worn")
		})

	# 4. Corner Utility & Causal Storytelling Clusters (WetFloorSign->water, Barrel->oil)
	var corner_pool: Array = theme["corner_pool"].duplicate()
	var corner_anchors: Array[Vector2] = [
		Vector2(-3.5, 0.65),
		Vector2(3.4, 0.55),
	]
	for ca: Vector2 in corner_anchors:
		if corner_pool.is_empty():
			break
		var pick_idx := rng.randi_range(0, corner_pool.size() - 1)
		var c_id := str(corner_pool[pick_idx])
		corner_pool.remove_at(pick_idx)
		placements.append({
			"prop_id": c_id, "zone": "corner_utility",
			"x": snappedf(ca.x, 0.01), "y": 0.0, "z": snappedf(ca.y, 0.01),
			"rot_y": snappedf(rng.randf_range(-0.6, 0.6), 0.01),
			"scale": 1.0, "allow_wall_clip": false
		})

		# Causal rule: WetFloorSign MUST have a water puddle + damp moss nearby!
		if c_id == "WetFloorSign_01":
			var px := ca.x + (0.65 if ca.x < 0.0 else -0.65)
			var pz := ca.y + 0.25
			decals.append({"type": "decal_water", "x": snappedf(px, 0.01), "z": snappedf(pz, 0.01), "radius": 0.85})
			placements.append({
				"prop_id": "moss_01", "zone": "causal_nature",
				"x": snappedf(px + 0.35, 0.01), "y": 0.0, "z": snappedf(pz - 0.2, 0.01),
				"rot_y": snappedf(rng.randf_range(0.0, TAU), 0.01),
				"scale": 0.9, "allow_wall_clip": true
			})
		# Causal rule: Barrel MUST have an oil slick + rusted can/crowbar close by!
		elif c_id == "Barrel_01":
			var ox := ca.x + (0.45 if ca.x < 0.0 else -0.45)
			var oz := ca.y + 0.20
			decals.append({"type": "decal_oil", "x": snappedf(ox, 0.01), "z": snappedf(oz, 0.01), "radius": 0.78})
			var buddy := "can_rusted" if rng.randf() < 0.5 else "crowbar_01"
			placements.append({
				"prop_id": buddy, "zone": "causal_companion",
				"x": snappedf(ox + 0.28, 0.01), "y": 0.0, "z": snappedf(oz + 0.18, 0.01),
				"rot_y": snappedf(rng.randf_range(0.0, TAU), 0.01),
				"scale": 1.0, "allow_wall_clip": false
			})

	# 5. Nature Intrusion Cluster (Wall-Clipping Allowed — roots/ferns emerging from wall corner!)
	var nat_side := -1.0 if rng.randf() < 0.5 else 1.0
	var nat_origin := Vector2(nat_side * 4.45, rng.randf_range(-2.25, -1.35))
	var nat_cluster: Array[String] = ["root_cluster_01", "fern_02", "moss_01", "rock_moss_set_01", "weed_plant_02"]
	var nat_count := rng.randi_range(3, 5)
	for i in range(nat_count):
		var n_id: String = nat_cluster[i]
		var offset := Vector2(rng.randf_range(-0.65, 0.65), rng.randf_range(-0.55, 0.55))
		placements.append({
			"prop_id": n_id, "zone": "nature_intrusion",
			"x": snappedf(nat_origin.x + offset.x, 0.01),
			"y": 0.0,
			"z": snappedf(nat_origin.y + offset.y, 0.01),
			"rot_y": snappedf(rng.randf_range(0.0, TAU), 0.01),
			"scale": snappedf(rng.randf_range(0.85, 1.35), 0.01),
			"allow_wall_clip": true
		})

	var memory_load := clampf(float(placements.size()) / 18.0, 0.25, 0.95)
	return {
		"theme_id": theme_id,
		"anchor_id": desk_id,
		"wall_tex": theme["wall_tex"],
		"floor_tex": theme["floor_tex"],
		"wall_color": theme["wall_color"],
		"floor_color": theme["floor_color"],
		"light_color": theme["light_color"],
		"ambient_color": theme["ambient_color"],
		"memory_load": snappedf(memory_load, 0.01),
		"placements": placements,
		"decals": decals,
	}
