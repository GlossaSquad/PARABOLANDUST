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
	"liminal_bedroom": {
		"wall_tex": "res://assets/textures/rooms/beige_wall_001.jpg",
		"floor_tex": "res://assets/textures/rooms/black_painted_planks.jpg",
		"wall_color": Color(0.68, 0.62, 0.54),
		"floor_color": Color(0.40, 0.34, 0.28),
		"light_color": Color(1.0, 0.82, 0.56),
		"ambient_color": Color(0.09, 0.07, 0.05),
		"center_furniture": "kaykit_furniture/bed_single_A",
		"chair": "kaykit_furniture/armchair_pillows",
		"tabletop_pool": ["kaykit_furniture/book_set", "binder_notebook"],
		"wall_pool": ["kaykit_furniture/cabinet_medium_decorated", "kaykit_furniture/shelf_B_large_decorated", "wall_clock", "kaykit_furniture/pictureframe_large_A"],
		"corner_pool": ["kaykit_furniture/lamp_standing", "kaykit_furniture/couch_pillows", "kaykit_furniture/cactus_medium_A", "trashbag"],
	},
	"retro_diner": {
		"wall_tex": "res://assets/textures/rooms/blue_plaster_weathered.jpg",
		"floor_tex": "res://assets/textures/rooms/anti_skid_tiles.jpg",
		"wall_color": Color(0.66, 0.70, 0.64),
		"floor_color": Color(0.50, 0.48, 0.46),
		"light_color": Color(1.0, 0.86, 0.64),
		"ambient_color": Color(0.10, 0.08, 0.06),
		"center_furniture": "kaykit_restaurant/table_round_A_decorated",
		"chair": "kaykit_restaurant/chair_A",
		"tabletop_pool": ["kaykit_restaurant/menu", "kaykit_restaurant/plate_dirty", "kaykit_restaurant/pot_A_stew"],
		"wall_pool": ["kaykit_restaurant/fridge_A_decorated", "kaykit_restaurant/stove_multi_decorated", "kaykit_restaurant/kitchencounter_sink", "kaykit_restaurant/kitchencounter_straight_A_decorated"],
		"corner_pool": ["kaykit_restaurant/oven", "kaykit_restaurant/chair_stool", "WetFloorSign_01", "trashbag"],
	},
	"mystic_cave": {
		"wall_tex": "res://assets/textures/rooms/brick_4.jpg",
		"floor_tex": "res://assets/textures/rooms/anti_slip_concrete.jpg",
		"wall_color": Color(0.42, 0.46, 0.42),
		"floor_color": Color(0.32, 0.34, 0.32),
		"light_color": Color(0.68, 0.96, 0.62),
		"ambient_color": Color(0.05, 0.09, 0.06),
		"center_furniture": "kaykit_dungeon/table_medium_broken",
		"chair": "kaykit_dungeon/keg_decorated",
		"tabletop_pool": ["kaykit_dungeon/candle_triple", "kaykit_dungeon/bottle_A_labeled_green", "kaykit_dungeon/candle_melted", "kaykit_dungeon/bottle_B_brown"],
		"wall_pool": ["kaykit_dungeon/pillar_decorated", "kaykit_dungeon/shelf_small_candles", "kaykit_dungeon/banner_red", "kaykit_dungeon/torch_mounted"],
		"corner_pool": ["kaykit_dungeon/rubble_half", "kaykit_dungeon/crates_stacked", "kaykit_dungeon/pillar", "Barrel_01"],
	},
}

const SURFACE_HEIGHTS: Dictionary = {
	"metal_office_desk": 0.79,
	"WoodenTable_01": 0.55,
	"kaykit_furniture/bed_single_A": 0.58,
	"kaykit_restaurant/table_round_A_decorated": 0.78,
	"kaykit_dungeon/table_medium_broken": 0.80,
}

const WALL_MOUNT_Y: Dictionary = {
	"korean_public_payphone_01": 1.15,
	"wall_clock": 2.25,
	"kaykit_dungeon/torch_mounted": 1.85,
	"kaykit_dungeon/banner_red": 2.05,
	"kaykit_furniture/pictureframe_large_A": 1.75,
}

const NATURE_PROPS: Array[String] = [
	"fern_02", "moss_01", "root_cluster_01", "weed_plant_02"
]

## Weighted parent -> child prop interconnection graph.
## Each rule: { "child": String, "prob": float, "offset": Vector3, "rot_y": float, "scale": float, "zone": String }
const PROP_GRAPH: Dictionary = {
	"Television_01": [
		{"child": "WoodenChair_01", "prob": 0.85, "offset": Vector3(0.0, -0.55, 1.35), "rot_y": PI, "scale": 0.44, "zone": "graph_companion"},
		{"child": "kaykit_furniture/couch_pillows", "prob": 0.60, "offset": Vector3(0.0, -0.55, 1.65), "rot_y": PI, "scale": 1.0, "zone": "graph_companion"},
		{"child": "vintage_radio_transceiver", "prob": 0.45, "offset": Vector3(0.45, 0.0, 0.05), "rot_y": 0.25, "scale": 1.0, "zone": "graph_companion"},
	],
	"steel_frame_shelves_01": [
		{"child": "russian_food_cans_01", "prob": 0.75, "offset": Vector3(-0.22, 0.82, 0.0), "rot_y": 0.2, "scale": 1.0, "zone": "graph_shelf"},
		{"child": "binder_notebook", "prob": 0.65, "offset": Vector3(0.22, 1.24, 0.0), "rot_y": -0.15, "scale": 1.0, "zone": "graph_shelf"},
		{"child": "medical_box", "prob": 0.50, "offset": Vector3(0.0, 0.40, 0.0), "rot_y": 0.1, "scale": 0.9, "zone": "graph_shelf"},
	],
	"wooden_bookshelf_worn": [
		{"child": "binder_notebook", "prob": 0.80, "offset": Vector3(-0.18, 0.85, 0.05), "rot_y": 0.1, "scale": 1.0, "zone": "graph_shelf"},
		{"child": "can_rusted", "prob": 0.60, "offset": Vector3(0.20, 1.25, 0.05), "rot_y": 0.4, "scale": 1.0, "zone": "graph_shelf"},
		{"child": "vintage_radio_transceiver", "prob": 0.45, "offset": Vector3(0.0, 0.45, 0.05), "rot_y": -0.2, "scale": 0.95, "zone": "graph_shelf"},
	],
	"classic_laptop": [
		{"child": "desk_lamp_arm_01", "prob": 0.75, "offset": Vector3(-0.38, 0.0, -0.08), "rot_y": 0.45, "scale": 0.85, "zone": "graph_companion"},
		{"child": "binder_notebook", "prob": 0.55, "offset": Vector3(0.36, 0.0, 0.08), "rot_y": -0.25, "scale": 0.9, "zone": "graph_companion"},
	],
	"wooden_crate_01": [
		{"child": "brass_blowtorch", "prob": 0.50, "offset": Vector3(0.0, 0.62, 0.0), "rot_y": 0.6, "scale": 1.0, "zone": "graph_top"},
		{"child": "crowbar_01", "prob": 0.45, "offset": Vector3(0.35, 0.0, 0.25), "rot_y": 1.1, "scale": 1.0, "zone": "graph_companion"},
	],
	"kaykit_furniture/bed_single_A": [
		{"child": "kaykit_furniture/cabinet_small_decorated", "prob": 0.85, "offset": Vector3(1.15, 0.0, -0.25), "rot_y": 0.0, "scale": 1.0, "zone": "graph_companion"},
		{"child": "kaykit_furniture/lamp_table", "prob": 0.70, "offset": Vector3(1.15, 0.62, -0.25), "rot_y": 0.0, "scale": 1.0, "zone": "graph_top"},
		{"child": "kaykit_furniture/rug_rectangle_A", "prob": 0.80, "offset": Vector3(0.0, 0.01, 0.95), "rot_y": 0.0, "scale": 1.0, "zone": "graph_floor"},
	],
	"kaykit_furniture/couch_pillows": [
		{"child": "kaykit_furniture/table_low", "prob": 0.75, "offset": Vector3(0.0, 0.0, 1.15), "rot_y": 0.0, "scale": 1.0, "zone": "graph_companion"},
		{"child": "kaykit_furniture/rug_oval_A", "prob": 0.65, "offset": Vector3(0.0, 0.01, 0.85), "rot_y": 0.0, "scale": 1.0, "zone": "graph_floor"},
	],
	"kaykit_restaurant/table_round_A_decorated": [
		{"child": "kaykit_restaurant/chair_A", "prob": 0.85, "offset": Vector3(0.0, 0.0, 0.85), "rot_y": PI, "scale": 1.0, "zone": "graph_companion"},
	],
	"kaykit_restaurant/kitchencounter_straight_A_decorated": [
		{"child": "kaykit_restaurant/dishrack_plates", "prob": 0.70, "offset": Vector3(0.0, 0.90, 0.0), "rot_y": 0.0, "scale": 1.0, "zone": "graph_top"},
	],
	"kaykit_dungeon/table_medium_broken": [
		{"child": "kaykit_dungeon/candle_lit", "prob": 0.85, "offset": Vector3(-0.35, 0.80, 0.0), "rot_y": 0.0, "scale": 1.0, "zone": "graph_top"},
		{"child": "kaykit_dungeon/rubble_half", "prob": 0.60, "offset": Vector3(0.85, 0.0, 0.45), "rot_y": 0.4, "scale": 1.0, "zone": "graph_companion"},
	],
}

const WALL_DECAL_POOLS: Dictionary = {
	"liminal_office": ["grunge_stain", "wood_patch", "floral_vine", "leak_01", "leak_02"],
	"tiled_corridor": ["grunge_stain", "claw_scratch", "floral_vine", "leak_02", "leak_03"],
	"overgrown_shop": ["floral_vine", "wood_patch", "grunge_stain", "leak_01", "leak_04"],
	"brick_bunker": ["claw_scratch", "grunge_stain", "leak_03", "leak_04"],
	"bsod_closet": ["grunge_stain", "claw_scratch", "leak_02"],
	"liminal_bedroom": ["floral_vine", "wood_patch", "leak_01", "grunge_stain"],
	"retro_diner": ["grunge_stain", "leak_02", "leak_03", "wood_patch"],
	"mystic_cave": ["claw_scratch", "floral_vine", "leak_03", "leak_04", "grunge_stain"],
}

const DOOR_STYLES: Dictionary = {
	"liminal_office": {"style": "office_wood", "color": Color(0.42, 0.28, 0.18), "frame": Color(0.20, 0.18, 0.16)},
	"tiled_corridor": {"style": "steel_bulkhead", "color": Color(0.32, 0.38, 0.42), "frame": Color(0.16, 0.18, 0.20)},
	"overgrown_shop": {"style": "shop_shutter", "color": Color(0.28, 0.34, 0.26), "frame": Color(0.18, 0.16, 0.12)},
	"brick_bunker": {"style": "locked_vault", "color": Color(0.38, 0.20, 0.18), "frame": Color(0.15, 0.12, 0.12)},
	"bsod_closet": {"style": "glitch_door", "color": Color(0.14, 0.28, 0.68), "frame": Color(0.08, 0.12, 0.30)},
	"liminal_bedroom": {"style": "office_wood", "color": Color(0.48, 0.34, 0.22), "frame": Color(0.22, 0.18, 0.14)},
	"retro_diner": {"style": "shop_shutter", "color": Color(0.36, 0.44, 0.42), "frame": Color(0.18, 0.20, 0.22)},
	"mystic_cave": {"style": "locked_vault", "color": Color(0.24, 0.32, 0.22), "frame": Color(0.12, 0.16, 0.12)},
}

const PROP_RADII: Dictionary = {
	"metal_office_desk": 1.05,
	"WoodenTable_01": 0.95,
	"SchoolChair_01": 0.48,
	"WoodenChair_01": 0.48,
	"steel_frame_shelves_01": 0.72,
	"wooden_bookshelf_worn": 0.72,
	"standing_chalkboard_01": 0.65,
	"wooden_crate_01": 0.55,
	"Barrel_01": 0.48,
	"WetFloorSign_01": 0.38,
	"korean_fire_extinguisher_01": 0.32,
	"trashbag": 0.42,
	"potted_plant_02": 0.42,
	"metal_toolbox": 0.38,
	"can_rusted": 0.24,
	"crowbar_01": 0.35,
	"moss_01": 0.35,
	"fern_02": 0.40,
	"root_cluster_01": 0.40,
	"weed_plant_02": 0.35,
	"rock_moss_set_01": 0.52,
	"kaykit_furniture/bed_single_A": 1.15,
	"kaykit_furniture/bed_double_A": 1.35,
	"kaykit_furniture/couch_pillows": 1.05,
	"kaykit_furniture/armchair_pillows": 0.62,
	"kaykit_furniture/lamp_standing": 0.35,
	"kaykit_furniture/cabinet_small_decorated": 0.55,
	"kaykit_furniture/cabinet_medium_decorated": 0.75,
	"kaykit_furniture/table_low": 0.65,
	"kaykit_furniture/shelf_B_large_decorated": 0.75,
	"kaykit_furniture/cactus_medium_A": 0.40,
	"kaykit_restaurant/table_round_A_decorated": 0.85,
	"kaykit_restaurant/chair_A": 0.48,
	"kaykit_restaurant/chair_stool": 0.38,
	"kaykit_restaurant/fridge_A_decorated": 0.68,
	"kaykit_restaurant/oven": 0.62,
	"kaykit_restaurant/stove_multi_decorated": 0.72,
	"kaykit_restaurant/kitchencounter_straight_A_decorated": 0.72,
	"kaykit_restaurant/kitchencounter_sink": 0.72,
	"kaykit_dungeon/table_medium_broken": 0.90,
	"kaykit_dungeon/keg_decorated": 0.48,
	"kaykit_dungeon/pillar_decorated": 0.62,
	"kaykit_dungeon/pillar": 0.62,
	"kaykit_dungeon/shelf_small_candles": 0.62,
	"kaykit_dungeon/rubble_half": 0.65,
	"kaykit_dungeon/crates_stacked": 0.65,
}


static func generate_connected_room(rng: RandomNumberGenerator, theme_override: String = "") -> Dictionary:
	var keys := THEMES.keys()
	var alias_map := {
		"office": "liminal_office",
		"shop": "overgrown_shop",
		"bunker": "brick_bunker",
		"bsod": "bsod_closet",
		"storage": "tiled_corridor",
		"bedroom": "liminal_bedroom",
		"diner": "retro_diner",
		"cave": "mystic_cave",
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

	# 5. Nature Intrusion Cluster (Wall-Clipping Allowed — roots/ferns emerging from wall corner)
	var nat_side := -1.0 if rng.randf() < 0.5 else 1.0
	var nat_origin := Vector2(nat_side * 4.85, rng.randf_range(-2.25, -1.55))
	var nat_cluster: Array[String] = ["root_cluster_01", "fern_02", "moss_01", "weed_plant_02"]
	if theme_id == "overgrown_shop" or theme_id == "brick_bunker":
		nat_cluster.append("rock_moss_set_01")
	var nat_count := mini(rng.randi_range(2, 4), nat_cluster.size())
	for i in range(nat_count):
		var n_id: String = nat_cluster[i]
		var offset := Vector2(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.45, 0.45))
		var nat_scale := rng.randf_range(0.32, 0.45) if n_id == "root_cluster_01" else (
			rng.randf_range(0.35, 0.55) if n_id == "rock_moss_set_01" else (
			rng.randf_range(0.65, 0.85) if n_id == "weed_plant_02" else rng.randf_range(0.80, 1.15)
		))
		placements.append({
			"prop_id": n_id, "zone": "nature_intrusion",
			"x": snappedf(nat_origin.x + offset.x, 0.01),
			"y": 0.0,
			"z": snappedf(nat_origin.y + offset.y, 0.01),
			"rot_y": snappedf(rng.randf_range(0.0, TAU), 0.01),
			"scale": snappedf(nat_scale, 0.01),
			"allow_wall_clip": true
		})

	# 6. Visible Doors with name stickers (flush against BackWall z=-2.5, LeftWall x=-5.5, RightWall x=5.5)
	var doors := _generate_doors(theme_id, rng)

	# 7. Expand weighted Prop Graph pointers (table->chair, tv->chair, shelves->items, etc.)
	_expand_prop_graph(placements, doors, rng)

	# 8. Extra non-overlapping room clutter so rooms feel inhabited without ever intersecting
	_add_extra_clutter(placements, doors, theme, rng)

	# 9. Wall Decal Quads (lians, paintings, blood, water stains)
	var wall_decals := _generate_wall_decals(theme_id, rng)

	var memory_load := clampf(float(placements.size()) / 20.0, 0.25, 0.95)
	var oscillate_light := (theme_id == "brick_bunker" or theme_id == "bsod_closet" or theme_id == "mystic_cave" or rng.randf() < 0.45)
	var fog_density := rng.randf_range(0.05, 0.14) if (theme_id == "brick_bunker" or theme_id == "overgrown_shop" or theme_id == "mystic_cave" or rng.randf() < 0.45) else 0.0
	var random_blur := rng.randf_range(0.18, 0.42) if (theme_id == "bsod_closet" or rng.randf() < 0.30) else 0.0
	return {
		"theme_id": theme_id,
		"anchor_id": desk_id,
		"wall_tex": theme["wall_tex"],
		"floor_tex": theme["floor_tex"],
		"wall_color": theme["wall_color"],
		"floor_color": theme["floor_color"],
		"light_color": theme["light_color"],
		"ambient_color": theme["ambient_color"],
		"oscillate_light": oscillate_light,
		"fog_density": snappedf(fog_density, 0.01),
		"random_blur": snappedf(random_blur, 0.01),
		"memory_load": snappedf(memory_load, 0.01),
		"placements": placements,
		"decals": decals,
		"doors": doors,
		"wall_decals": wall_decals,
	}


static func _expand_prop_graph(placements: Array[Dictionary], doors: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	var base_count := placements.size()
	for i in range(base_count):
		var parent: Dictionary = placements[i]
		var pid := str(parent.get("prop_id", ""))
		if not PROP_GRAPH.has(pid):
			continue
		var rules: Array = PROP_GRAPH[pid]
		var px := float(parent.get("x", 0.0))
		var py := float(parent.get("y", 0.0))
		var pz := float(parent.get("z", 0.0))
		var prot := float(parent.get("rot_y", 0.0))
		for rule in rules:
			if rng.randf() > float(rule.get("prob", 0.5)):
				continue
			var child_id := str(rule["child"])
			var off: Vector3 = rule.get("offset", Vector3.ZERO)
			var rot_off := off.rotated(Vector3.UP, prot)
			var cx := snappedf(px + rot_off.x, 0.01)
			var cy := snappedf(maxf(0.0, py + rot_off.y), 0.01)
			var cz := snappedf(pz + rot_off.z, 0.01)
			if cy <= 0.05:
				var r := float(PROP_RADII.get(child_id, 0.40))
				if not _can_place_floor(placements, doors, cx, cz, r):
					continue
			placements.append({
				"prop_id": child_id,
				"zone": str(rule.get("zone", "graph_child")),
				"x": cx,
				"y": cy,
				"z": cz,
				"rot_y": snappedf(prot + float(rule.get("rot_y", 0.0)), 0.01),
				"scale": float(rule.get("scale", 1.0)),
				"allow_wall_clip": false,
			})


static func _add_extra_clutter(placements: Array[Dictionary], doors: Array[Dictionary], theme: Dictionary, rng: RandomNumberGenerator) -> void:
	var clutter_pool: Array = []
	clutter_pool.append_array(theme.get("corner_pool", []))
	clutter_pool.append_array(["wooden_crate_01", "metal_toolbox", "can_rusted", "crowbar_01", "potted_plant_02"])
	var target_extra := rng.randi_range(4, 6)
	var added := 0
	var attempts := 0
	while added < target_extra and attempts < 40:
		attempts += 1
		var pid := str(clutter_pool[rng.randi_range(0, clutter_pool.size() - 1)])
		var r := float(PROP_RADII.get(pid, 0.42))
		var x := snappedf(rng.randf_range(-4.5, 4.5), 0.01)
		var z := snappedf(rng.randf_range(-1.9, 1.3), 0.01)
		if not _can_place_floor(placements, doors, x, z, r):
			continue
		placements.append({
			"prop_id": pid,
			"zone": "extra_clutter",
			"x": x,
			"y": 0.0,
			"z": z,
			"rot_y": snappedf(rng.randf_range(0.0, TAU), 0.01),
			"scale": 1.0,
			"allow_wall_clip": false,
		})
		added += 1


static func _can_place_floor(placements: Array[Dictionary], doors: Array[Dictionary], x: float, z: float, radius: float) -> bool:
	# Keep clear of all doors (so doors are never blocked by props)
	for d in doors:
		var dx := float(d.get("x", 0.0)) - x
		var dz := float(d.get("z", 0.0)) - z
		if sqrt(dx * dx + dz * dz) < (radius + 0.95):
			return false
	# Keep clear of all existing floor props
	for p in placements:
		if float(p.get("y", 0.0)) > 0.1:
			continue
		if bool(p.get("allow_wall_clip", false)):
			continue
		var pr := float(PROP_RADII.get(str(p.get("prop_id", "")), 0.42))
		var px := float(p.get("x", 0.0)) - x
		var pz := float(p.get("z", 0.0)) - z
		if sqrt(px * px + pz * pz) < (radius + pr + 0.12):
			return false
	return true


static func _generate_doors(theme_id: String, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var all_themes := THEMES.keys()
	# Exact wall planes: BackWall z=-2.5, LeftWall x=-5.5, RightWall x=5.5
	var slots := [
		{"wall": "back", "x": 0.0, "z": -2.47, "rot_y": 0.0},
		{"wall": "left", "x": -5.47, "z": -0.35, "rot_y": PI * 0.5},
		{"wall": "right", "x": 5.47, "z": -0.35, "rot_y": -PI * 0.5},
	]
	var door_count := rng.randi_range(2, 3)
	var doors: Array[Dictionary] = []
	for i in range(door_count):
		var sl: Dictionary = slots[i]
		var target_theme: String = str(all_themes[rng.randi_range(0, all_themes.size() - 1)])
		var dstyle: Dictionary = DOOR_STYLES.get(target_theme, DOOR_STYLES["liminal_office"])
		var is_locked := (i == 2 and rng.randf() < 0.4)
		var label_prefix := "LOCKED" if is_locked else "EXIT"
		var short_name := target_theme.replace("_", " ").to_upper()
		doors.append({
			"wall": sl["wall"],
			"x": sl["x"],
			"z": sl["z"],
			"rot_y": sl["rot_y"],
			"target_theme": target_theme,
			"style": "locked_vault" if is_locked else str(dstyle["style"]),
			"color": Color(0.28, 0.14, 0.14) if is_locked else dstyle["color"],
			"frame_color": dstyle["frame"],
			"label": "%s: %s" % [label_prefix, short_name],
			"locked": is_locked,
		})
	return doors


static func _generate_wall_decals(theme_id: String, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var pool: Array = WALL_DECAL_POOLS.get(theme_id, WALL_DECAL_POOLS["liminal_office"])
	var wall_slots := [
		{"x": -2.35, "y": 1.65, "z": -2.49, "rot_y": 0.0, "w": 1.15, "h": 1.15},
		{"x": 2.35, "y": 1.70, "z": -2.49, "rot_y": 0.0, "w": 1.05, "h": 1.25},
		{"x": -5.49, "y": 1.55, "z": -1.45, "rot_y": PI * 0.5, "w": 1.2, "h": 1.4},
		{"x": 5.49, "y": 1.55, "z": -1.45, "rot_y": -PI * 0.5, "w": 1.2, "h": 1.4},
	]
	var out: Array[Dictionary] = []
	for sl in wall_slots:
		if rng.randf() > 0.72:
			continue
		var d_id := str(pool[rng.randi_range(0, pool.size() - 1)])
		out.append({
			"decal_id": d_id,
			"x": sl["x"],
			"y": sl["y"],
			"z": sl["z"],
			"rot_y": sl["rot_y"],
			"w": sl["w"],
			"h": sl["h"],
		})
	return out
