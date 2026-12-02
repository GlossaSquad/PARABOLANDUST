extends Node

const ItemData = preload("res://scripts/data/ItemData.gd")
const RoomData = preload("res://scripts/data/RoomData.gd")
const PropPlacementGenerator = preload("res://scripts/systems/PropPlacementGenerator.gd")

## Terminal & Run State (persists across rooms within a run; resets on loop end).
## Room acts as orchestrator using this Terminal state + RoomData Event + Current Status.

# Player / Terminal stats (TODO: confirm exact starting HP/ATK in Combat/Stats check)
var max_hp: int = 100
var hp: int = 100
var base_atk: int = 10
var char_limit: int = 30 # Locked: initial 30 non-space characters
var end_turn_keyword: String = ";" # Locked: ";" by default, player-configurable

# Run inventory & resources
var inventory_codes: Array[String] = [] # Passive/Active/Stat items held by code
var pickup_counts: Dictionary = {} # pickup_id -> int
var money: int = 0

# Turn & Room state
var turn_action_used: bool = false
var clickbait_used_in_room: bool = false
var current_floor: int = 1
var current_room_idx: int = 0
var floor_rooms: Array[RoomData] = [] # Pre-spawned at floor start
var active_test_room: RoomData = null

func _ready() -> void:
	generate_floor(1)

func reset_run() -> void:
	hp = max_hp
	char_limit = 30
	inventory_codes.clear()
	pickup_counts.clear()
	money = 0
	turn_action_used = false
	clickbait_used_in_room = false
	generate_floor(1)

## Pre-spawns all 6 rooms of a floor upfront:
## Spawn(0) -> Action1(1) -> Action2(2) -> Shop(3) -> Action3(4) -> Boss(5)
func generate_floor(floor_idx: int) -> void:
	current_floor = floor_idx
	current_room_idx = 0
	floor_rooms.clear()

	var flow := [
		RoomData.RoomType.SPAWN,
		RoomData.RoomType.ACTION_FIGHT, # TODO: mix fight/dialog/chest per Rooms Grill-Me
		RoomData.RoomType.ACTION_DIALOG,
		RoomData.RoomType.SHOP,
		RoomData.RoomType.ACTION_CHEST,
		RoomData.RoomType.BOSS,
	]

	var rng := RandomNumberGenerator.new()
	rng.seed = hash("floor_%d" % floor_idx)

	for i in range(flow.size()):
		var r := RoomData.new()
		r.floor_index = floor_idx
		r.room_index = i
		r.room_type = flow[i]
		r.prop_placements = PropPlacementGenerator.generate_for_room(r.room_type, rng)
		if i < flow.size() - 1:
			r.open_exits = [i + 1] # Always at least 1 open exit (no softlock)
		floor_rooms.append(r)

func get_current_room() -> RoomData:
	if active_test_room != null:
		return active_test_room
	if current_room_idx >= 0 and current_room_idx < floor_rooms.size():
		return floor_rooms[current_room_idx]
	return null

func generate_test_room(seed_override: int = -1) -> RoomData:
	var rng := RandomNumberGenerator.new()
	if seed_override >= 0:
		rng.seed = seed_override
	else:
		rng.randomize()
	var types := [
		RoomData.RoomType.SPAWN,
		RoomData.RoomType.ACTION_FIGHT,
		RoomData.RoomType.ACTION_DIALOG,
		RoomData.RoomType.ACTION_CHEST,
		RoomData.RoomType.SHOP,
		RoomData.RoomType.BOSS,
		RoomData.RoomType.LOCKED_BONUS,
	]
	var r := RoomData.new()
	r.floor_index = current_floor
	r.room_index = rng.randi_range(0, 5)
	r.room_type = types[rng.randi_range(0, types.size() - 1)]
	r.prop_placements = PropPlacementGenerator.generate_for_room(r.room_type, rng, rng.randi_range(4, 7))
	active_test_room = r
	turn_action_used = false
	return r

func has_passive_tag(tag: String) -> bool:
	for code in inventory_codes:
		var item: ItemData = GameDB.get_item_by_code(code)
		if item != null and item.category == ItemData.Category.PASSIVE and item.effect_tags.has(tag):
			return true
	return false

func enter_room(room_idx: int) -> void:
	active_test_room = null
	current_room_idx = room_idx
	turn_action_used = false
	clickbait_used_in_room = false

func add_item(code: String) -> bool:
	var it := GameDB.get_item_by_code(code)
	if it == null:
		return false
	inventory_codes.append(it.code)
	if it.hp_delta != 0:
		max_hp = maxi(10, max_hp + it.hp_delta)
		hp = clampi(hp + maxi(it.hp_delta, 0), 1, max_hp)
	if it.atk_delta != 0:
		base_atk = maxi(1, base_atk + it.atk_delta)
	if it.char_limit_delta != 0:
		char_limit = maxi(10, char_limit + it.char_limit_delta)
	return true

func add_pickup(code: String, qty: int = 1) -> bool:
	var p := GameDB.get_pickup_by_code(code)
	if p == null or qty <= 0:
		return false
	if p.code == "coins":
		money += qty
	else:
		pickup_counts[p.code] = int(pickup_counts.get(p.code, 0)) + qty
	return true

func use_pickup(code: String) -> Dictionary:
	var c := code.to_lower()
	var p := GameDB.get_pickup_by_code(c)
	if p == null:
		return {"ok": false, "msg": "unknown pickup '%s'" % code}
	var count := int(pickup_counts.get(c, 0))
	if count <= 0:
		return {"ok": false, "msg": "no '%s' in inventory" % c}
	pickup_counts[c] = count - 1
	if pickup_counts[c] <= 0:
		pickup_counts.erase(c)
	match c:
		"med":
			hp = mini(max_hp, hp + p.value)
			AudioManager.play_sfx("heal_med")
			return {"ok": true, "msg": "+%d HP (%d/%d)" % [p.value, hp, max_hp]}
		"ptr":
			char_limit += p.value
			return {"ok": true, "msg": "+%d char limit (%d)" % [p.value, char_limit]}
		"bmb":
			AudioManager.play_sfx("bomb_explode")
			return {"ok": true, "msg": "bomb detonated (%d DMG / door breach)" % p.value}
		"key":
			return {"ok": true, "msg": "key used (100% unlock)"}
		"pick":
			var success := has_passive_tag("lockpick_100") or randf() <= 0.70
			if not success and has_passive_tag("lockpick_100"):
				success = true
			return {"ok": success, "msg": "lockpick unlocked!" if success else "lockpick broke!"}
		_:
			return {"ok": true, "msg": "used %s" % c}
