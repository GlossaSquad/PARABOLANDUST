class_name RoomConnectivityGraph
extends RefCounted

## Graph-based procedural room generator.
## Connects room themes (floor/wall textures + lighting) -> anchor props -> compatible companion props.

const THEMES: Dictionary = {
	"office": {
		"wall_tex": "res://assets/models/rust_office_asbestos_sheet_diff_1k.jpg",
		"floor_tex": "res://assets/models/rust_office_aerial_grass_rock_diff_1k.jpg",
		"wall_color": Color(0.55, 0.45, 0.36),
		"floor_color": Color(0.40, 0.42, 0.32),
		"light_color": Color(1.0, 0.82, 0.62),
		"ambient_color": Color(0.10, 0.08, 0.06),
		"anchors": ["classic_laptop", "Television_01", "Barrel_01"],
	},
	"shop": {
		"wall_tex": "res://assets/models/rust_office_dining_table_diff_1k.jpg",
		"floor_tex": "res://assets/models/rust_office_aerial_grass_rock_diff_1k.jpg",
		"wall_color": Color(0.45, 0.50, 0.38),
		"floor_color": Color(0.36, 0.34, 0.28),
		"light_color": Color(1.0, 0.88, 0.65),
		"ambient_color": Color(0.08, 0.11, 0.08),
		"anchors": ["CashRegister_01", "treasure_chest"],
	},
	"bunker": {
		"wall_tex": "res://assets/models/rust_office_asbestos_sheet_diff_1k.jpg",
		"floor_tex": "res://assets/models/rust_office_aerial_grass_rock_diff_1k.jpg",
		"wall_color": Color(0.42, 0.24, 0.22),
		"floor_color": Color(0.28, 0.26, 0.24),
		"light_color": Color(1.0, 0.42, 0.30),
		"ambient_color": Color(0.12, 0.04, 0.04),
		"anchors": ["Barrel_01", "stick_grenade", "old_gas_mask"],
	},
	"bsod": {
		"wall_tex": "res://assets/models/rust_office_asbestos_sheet_diff_1k.jpg",
		"floor_tex": "res://assets/models/rust_office_aerial_grass_rock_diff_1k.jpg",
		"wall_color": Color(0.20, 0.32, 0.65),
		"floor_color": Color(0.16, 0.22, 0.40),
		"light_color": Color(0.25, 0.55, 1.0),
		"ambient_color": Color(0.03, 0.07, 0.22),
		"anchors": ["Television_01", "classic_laptop"],
	},
	"storage": {
		"wall_tex": "res://assets/models/rust_office_dining_table_diff_1k.jpg",
		"floor_tex": "res://assets/models/rust_office_asbestos_sheet_diff_1k.jpg",
		"wall_color": Color(0.48, 0.48, 0.44),
		"floor_color": Color(0.32, 0.32, 0.30),
		"light_color": Color(0.85, 0.94, 1.0),
		"ambient_color": Color(0.08, 0.10, 0.12),
		"anchors": ["metal_toolbox", "korean_fire_extinguisher_01", "Barrel_01"],
	},
}

## Adjacency list: anchor prop -> connected companion props that logically belong in the same room.
const OBJECT_GRAPH: Dictionary = {
	"classic_laptop": ["binder_notebook", "desk_lamp_arm_01", "Television_01", "korean_public_payphone_01"],
	"Television_01": ["classic_laptop", "vintage_radio_transceiver", "security_camera_01", "binder_notebook"],
	"CashRegister_01": ["treasure_chest", "medical_box", "russian_food_cans_01", "brass_blowtorch"],
	"treasure_chest": ["medical_box", "brass_blowtorch", "crowbar_01", "metal_toolbox"],
	"Barrel_01": ["can_rusted", "crowbar_01", "WetFloorSign_01", "korean_fire_extinguisher_01", "metal_toolbox"],
	"metal_toolbox": ["brass_blowtorch", "crowbar_01", "can_rusted", "WetFloorSign_01"],
	"old_gas_mask": ["medical_box", "stick_grenade", "vintage_radio_transceiver", "Barrel_01"],
	"stick_grenade": ["old_gas_mask", "crowbar_01", "Barrel_01", "metal_toolbox"],
	"korean_fire_extinguisher_01": ["WetFloorSign_01", "Barrel_01", "korean_public_payphone_01"],
}


static func generate_connected_room(rng: RandomNumberGenerator, theme_override: String = "") -> Dictionary:
	var theme_keys := THEMES.keys()
	var theme_id := theme_override if THEMES.has(theme_override) else str(theme_keys[rng.randi_range(0, theme_keys.size() - 1)])
	var theme: Dictionary = THEMES[theme_id]
	var anchors: Array = theme["anchors"]
	var anchor_id := str(anchors[rng.randi_range(0, anchors.size() - 1)])

	# Walk connectivity graph from anchor to pick 4-5 connected companion props
	var selected: Array[String] = [anchor_id]
	var frontier: Array = OBJECT_GRAPH.get(anchor_id, []).duplicate()
	var target_count := rng.randi_range(5, 7)

	while selected.size() < target_count and not frontier.is_empty():
		var idx := rng.randi_range(0, frontier.size() - 1)
		var next_id := str(frontier[idx])
		frontier.remove_at(idx)
		if not selected.has(next_id):
			selected.append(next_id)
			for neighbor in OBJECT_GRAPH.get(next_id, []):
				if not selected.has(str(neighbor)) and not frontier.has(neighbor):
					frontier.append(neighbor)

	# Place selected props in non-overlapping 3D floor coordinates
	var placements: Array[Dictionary] = []
	for prop_id in selected:
		var placed := false
		for _attempt in range(30):
			var x := rng.randf_range(-3.6, 3.6)
			var z := rng.randf_range(-1.6, 1.4)
			var ok := true
			for ex in placements:
				var dx := float(ex["x"]) - x
				var dz := float(ex["z"]) - z
				if sqrt(dx * dx + dz * dz) < 1.15:
					ok = false
					break
			if ok:
				placements.append({
					"prop_id": prop_id,
					"x": snappedf(x, 0.01),
					"y": 0.0,
					"z": snappedf(z, 0.01),
					"rot_y": snappedf(rng.randf_range(-0.6, 0.6), 0.01),
					"scale": snappedf(rng.randf_range(0.95, 1.25), 0.01),
				})
				placed = true
				break
		if not placed:
			placements.append({
				"prop_id": prop_id,
				"x": snappedf(rng.randf_range(-3.5, 3.5), 0.01),
				"y": 0.0,
				"z": snappedf(rng.randf_range(-1.5, 1.5), 0.01),
				"rot_y": 0.0,
				"scale": 1.0,
			})

	return {
		"theme_id": theme_id,
		"anchor_id": anchor_id,
		"wall_tex": theme["wall_tex"],
		"floor_tex": theme["floor_tex"],
		"wall_color": theme["wall_color"],
		"floor_color": theme["floor_color"],
		"light_color": theme["light_color"],
		"ambient_color": theme["ambient_color"],
		"placements": placements,
	}
