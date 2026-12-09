class_name PropPlacementGenerator
extends RefCounted

## Deterministic, non-overlapping random 3D prop placement generator for rooms.
## Each placement maps to res://assets/models/props/<prop_id>.glb.

const RoomData = preload("res://scripts/data/RoomData.gd")

const PROP_POOLS: Dictionary = {
	RoomData.RoomType.SPAWN: [
		"classic_laptop", "binder_notebook", "korean_fire_extinguisher_01",
		"WetFloorSign_01", "Barrel_01", "korean_public_payphone_01", "desk_lamp_arm_01"
	],
	RoomData.RoomType.SHOP: [
		"CashRegister_01", "treasure_chest", "brass_blowtorch", "medical_box",
		"metal_toolbox", "vintage_radio_transceiver", "old_gas_mask", "Barrel_01"
	],
	RoomData.RoomType.BOSS: [
		"Barrel_01", "stick_grenade", "old_gas_mask", "crowbar_01",
		"security_camera_01", "metal_toolbox", "WetFloorSign_01"
	],
	RoomData.RoomType.ACTION_FIGHT: [
		"Barrel_01", "can_rusted", "crowbar_01", "stick_grenade",
		"metal_toolbox", "WetFloorSign_01", "security_camera_01"
	],
	RoomData.RoomType.ACTION_DIALOG: [
		"binder_notebook", "classic_laptop", "Television_01", "vintage_radio_transceiver",
		"korean_public_payphone_01", "desk_lamp_arm_01", "russian_food_cans_01"
	],
	RoomData.RoomType.ACTION_CHEST: [
		"treasure_chest", "medical_box", "can_rusted", "russian_food_cans_01",
		"brass_blowtorch", "metal_toolbox", "Barrel_01"
	],
	RoomData.RoomType.LOCKED_BONUS: [
		"treasure_chest", "Television_01", "medical_box", "brass_blowtorch",
		"vintage_radio_transceiver", "old_gas_mask"
	],
}


static func generate_for_room(
	room_type: int,
	rng: RandomNumberGenerator,
	count: int = 5,
	half_width: float = 4.2,
	min_z: float = 0.8,
	max_z: float = 2.6,
	min_spacing: float = 1.05,
	center_clear_x: float = 0.95
) -> Array[Dictionary]:
	var pool: Array = PROP_POOLS.get(room_type, PROP_POOLS[RoomData.RoomType.ACTION_FIGHT])
	var placements: Array[Dictionary] = []
	if pool.is_empty() or count <= 0:
		return placements

	var available: Array = pool.duplicate()
	# Deterministic Fisher-Yates shuffle so every placed prop in a room is distinct
	for i in range(available.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = available[i]
		available[i] = available[j]
		available[j] = tmp
	var next_pick := 0

	var max_attempts := count * 20
	var attempts := 0
	while placements.size() < count and attempts < max_attempts:
		attempts += 1
		var x := rng.randf_range(-half_width, half_width)
		if absf(x) < center_clear_x:
			continue
		var z := rng.randf_range(min_z, max_z)

		var too_close := false
		for existing in placements:
			var dx: float = float(existing["x"]) - x
			var dz: float = float(existing["z"]) - z
			if sqrt(dx * dx + dz * dz) < min_spacing:
				too_close = true
				break
		if too_close:
			continue

		var prop_id: String = str(available[next_pick % available.size()])
		next_pick += 1
		placements.append({
			"prop_id": prop_id,
			"x": snappedf(x, 0.01),
			"z": snappedf(z, 0.01),
			"rot_y": snappedf(rng.randf_range(0.0, TAU), 0.01),
			"scale": snappedf(rng.randf_range(0.9, 1.15), 0.01),
		})

	return placements
