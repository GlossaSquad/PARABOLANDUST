extends Node

signal tablet_back_changed()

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
var hunger: int = 100 # 0..100; <=25 switches BG music to starving track
var thirst: int = 100 # 0..100; <=25 switches BG music to starving track
var loop_count: int = 1
var last_loop_outcome: String = "first_boot"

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

# Active combat / room encounter state
var enemy_hp: int = 0
var enemy_atk_override: int = -1
var player_block: int = 0
var shield_active: bool = false
var last_combat_verb: String = ""
var char_limit_override: int = 0
var active_used_in_room: Dictionary = {}
var fs_edits_in_room: int = 0
var boss_wire_order: Array[String] = []
var boss_banned_char: String = ""
var shop_stock: Array[Dictionary] = []
var active_door_minigame: Dictionary = {}
var active_door_boss: Dictionary = {}

# Free-time zone inspection & persistent cross-floor NPC state
var inspected_rooms: Dictionary = {} # "F1-R0" -> Array[String] of inspected targets
var npc_states: Dictionary = {} # npc_id -> { name, role, attitude (-2..2), scene_count, met_floors, last_choice, choices_history, taught_codes }
var taught_battle_codes: Array[String] = []

# Per-run tablet back scratchpad & discovered commands (clears on new run)
var discovered_commands: Array[String] = []
var tablet_back_notes: Array[String] = [""]
var tablet_back_strokes: Array = [] # Array of Array[Vector2] freehand scratches on back of tablet

const SIGIL_COLORS := {
	"$": "#ff6b6b",
	"#": "#4dd0e1",
	"*": "#ffd54f",
	"@": "#b388ff",
	"new": "#ff66cc",
}

func get_command_color(cmd: String, is_newly_discovered: bool = false) -> String:
	if is_newly_discovered:
		return SIGIL_COLORS["new"]
	var trimmed := cmd.strip_edges()
	if not trimmed.is_empty():
		var first := trimmed.substr(0, 1)
		if SIGIL_COLORS.has(first):
			return SIGIL_COLORS[first]
	return "#d0d8e0"

func register_discovered_command(cmd: String) -> bool:
	var norm := cmd.strip_edges()
	if norm.is_empty():
		return false
	if discovered_commands.has(norm):
		return false
	discovered_commands.append(norm)
	tablet_back_changed.emit()
	return true

func append_tablet_back_text(ch: String) -> void:
	if tablet_back_notes.is_empty():
		tablet_back_notes.append("")
	if ch == "\n":
		tablet_back_notes.append("")
	else:
		tablet_back_notes[tablet_back_notes.size() - 1] += ch
	tablet_back_changed.emit()

func backspace_tablet_back() -> void:
	if tablet_back_notes.is_empty():
		return
	var last_idx := tablet_back_notes.size() - 1
	var cur: String = tablet_back_notes[last_idx]
	if cur.length() > 0:
		tablet_back_notes[last_idx] = cur.substr(0, cur.length() - 1)
	elif last_idx > 0:
		tablet_back_notes.remove_at(last_idx)
	tablet_back_changed.emit()

func add_tablet_back_note(line: String) -> void:
	var clean := line.strip_edges()
	if clean.is_empty():
		return
	if tablet_back_notes.size() == 1 and tablet_back_notes[0].is_empty():
		tablet_back_notes[0] = clean
	else:
		tablet_back_notes.append(clean)
	tablet_back_changed.emit()

func has_sudo() -> bool:
	return inventory_codes.has("sudo")

func is_hungry_or_thirsty() -> bool:
	return hunger <= 25 or thirst <= 25

func feed_and_hydrate(food_amt: int, water_amt: int) -> void:
	hunger = clampi(hunger + food_amt, 0, 100)
	thirst = clampi(thirst + water_amt, 0, 100)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("sync_needs_music"):
		am.sync_needs_music(is_hungry_or_thirsty())

func _ready() -> void:
	_ensure_npc_states()
	generate_floor(1)

func _ensure_npc_states() -> void:
	if not npc_states.is_empty():
		return
	npc_states = {
		"meowbert": {
			"name": "Meowbert",
			"role": "Watcher & Purveyor",
			"attitude": 1,
			"scene_count": 0,
			"met_floors": [],
			"last_choice": "",
			"choices_history": [],
			"taught_codes": [],
		},
		"arp": {
			"name": "Arp",
			"role": "Lost Pair (Quiet)",
			"attitude": 0,
			"scene_count": 0,
			"met_floors": [],
			"last_choice": "",
			"choices_history": [],
			"taught_codes": [],
		},
		"gio": {
			"name": "Gio",
			"role": "Lost Pair (Guarded)",
			"attitude": 0,
			"scene_count": 0,
			"met_floors": [],
			"last_choice": "",
			"choices_history": [],
			"taught_codes": [],
		},
		"emma": {
			"name": "Emma",
			"role": "Motherly Figure",
			"attitude": 1,
			"scene_count": 0,
			"met_floors": [],
			"last_choice": "",
			"choices_history": [],
			"taught_codes": [],
		},
	}

func get_npc_state(npc_id: String) -> Dictionary:
	_ensure_npc_states()
	var key := npc_id.to_lower()
	if not npc_states.has(key):
		npc_states[key] = {
			"name": npc_id.capitalize(),
			"role": "Wanderer",
			"attitude": 0,
			"scene_count": 0,
			"met_floors": [],
			"last_choice": "",
			"choices_history": [],
			"taught_codes": [],
		}
	return npc_states[key]

func record_npc_choice(npc_id: String, choice_key: String, attitude_delta: int = 0, taught_code: String = "") -> Dictionary:
	var st := get_npc_state(npc_id)
	st["attitude"] = clampi(int(st.get("attitude", 0)) + attitude_delta, -2, 2)
	st["scene_count"] = int(st.get("scene_count", 0)) + 1
	st["last_choice"] = choice_key
	var hist: Array = st.get("choices_history", [])
	hist.append("F%d:%s" % [current_floor, choice_key])
	st["choices_history"] = hist
	var floors: Array = st.get("met_floors", [])
	if not floors.has(current_floor):
		floors.append(current_floor)
	st["met_floors"] = floors
	if not taught_code.is_empty():
		var codes: Array = st.get("taught_codes", [])
		if not codes.has(taught_code):
			codes.append(taught_code)
		st["taught_codes"] = codes
		if not taught_battle_codes.has(taught_code):
			taught_battle_codes.append(taught_code)
	npc_states[npc_id.to_lower()] = st
	return st

func get_npc_attitude_label(attitude: int) -> String:
	match clampi(attitude, -2, 2):
		-2: return "Hostile"
		-1: return "Wary"
		0: return "Neutral"
		1: return "Warm"
		2: return "Allied"
		_: return "Neutral"

func get_room_key(room: RoomData) -> String:
	if room == null:
		return "F0-R0"
	return "F%d-R%d" % [room.floor_index, room.room_index]

func has_inspected_target(room: RoomData, target: String) -> bool:
	var rkey := get_room_key(room)
	var arr: Array = inspected_rooms.get(rkey, [])
	return arr.has(target.to_lower())

func mark_inspected_target(room: RoomData, target: String) -> void:
	var rkey := get_room_key(room)
	var arr: Array = inspected_rooms.get(rkey, [])
	var norm := target.to_lower()
	if not arr.has(norm):
		arr.append(norm)
	inspected_rooms[rkey] = arr

func reset_run(clear_npc_memory: bool = false) -> void:
	hp = max_hp
	hunger = 100
	thirst = 100
	char_limit = 30
	char_limit_override = 0
	inventory_codes.clear()
	pickup_counts.clear()
	money = 0
	turn_action_used = false
	clickbait_used_in_room = false
	shop_stock.clear()
	inspected_rooms.clear()
	enemy_atk_override = -1
	fs_edits_in_room = 0
	active_door_minigame.clear()
	active_door_boss.clear()
	discovered_commands.clear()
	tablet_back_notes = [""]
	tablet_back_strokes.clear()
	if clear_npc_memory:
		npc_states.clear()
		taught_battle_codes.clear()
	_ensure_npc_states()
	generate_floor(1)
	tablet_back_changed.emit()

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

	var reg_enemies := ["fluffy_rabbit", "static_hound", "syntax_leech", "flag_jammer"]
	var item_codes := GameDB.items_by_code.keys()

	for i in range(flow.size()):
		var r := RoomData.new()
		r.floor_index = floor_idx
		r.room_index = i
		r.room_type = flow[i]
		r.prop_placements = PropPlacementGenerator.generate_for_room(r.room_type, rng)
		if r.room_type == RoomData.RoomType.ACTION_FIGHT:
			r.enemy_id = reg_enemies[rng.randi_range(0, reg_enemies.size() - 1)]
		elif r.room_type == RoomData.RoomType.BOSS:
			r.enemy_id = "rust_warden" if floor_idx == 1 else "null_auditor"
		elif r.room_type == RoomData.RoomType.ACTION_CHEST:
			if not item_codes.is_empty():
				r.reward_item_ids.append(str(item_codes[rng.randi_range(0, item_codes.size() - 1)]))
			r.reward_pickup_ids.append("med")
		elif r.room_type == RoomData.RoomType.ACTION_DIALOG:
			var npc_rotation := ["arp", "emma", "gio"]
			r.character_ids.append(npc_rotation[(floor_idx - 1) % npc_rotation.size()])
		elif r.room_type == RoomData.RoomType.SHOP:
			r.character_ids.append("meowbert")
		if i < flow.size() - 1:
			r.open_exits = [i + 1] # Always at least 1 open exit (no softlock)
		if i == 1:
			r.door_minigame_kind = "simon_says" if floor_idx % 2 == 1 else "depressed_door"
		elif i == 3:
			r.door_minigame_kind = "depressed_door" if floor_idx % 2 == 1 else "simon_says"
		floor_rooms.append(r)

	if not floor_rooms.is_empty():
		_init_room_state(floor_rooms[0])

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

func get_effective_char_limit() -> int:
	return char_limit_override if char_limit_override > 0 else char_limit

func enter_room(room_idx: int) -> void:
	active_test_room = null
	current_room_idx = room_idx
	turn_action_used = false
	clickbait_used_in_room = false
	if room_idx > 0:
		hunger = maxi(0, hunger - 8)
		thirst = maxi(0, thirst - 10)
		if hunger == 0 or thirst == 0:
			hp = maxi(1, hp - 3)
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("sync_needs_music"):
			am.sync_needs_music(is_hungry_or_thirsty())
	var room := get_current_room()
	if room != null:
		_init_room_state(room)

func _init_room_state(room: RoomData) -> void:
	enemy_hp = 0
	enemy_atk_override = -1
	player_block = 0
	shield_active = false
	last_combat_verb = ""
	char_limit_override = 0
	active_used_in_room.clear()
	fs_edits_in_room = 0
	active_door_minigame.clear()
	boss_wire_order.clear()
	boss_banned_char = ""
	if room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS:
		var e = GameDB.enemies.get(room.enemy_id, null)
		if e != null:
			enemy_hp = e.max_hp
			enemy_atk_override = e.base_atk
			roll_boss_twist(e)
	elif room.room_type == RoomData.RoomType.SHOP and shop_stock.is_empty():
		_generate_shop_stock(room.floor_index)

func get_effective_enemy_atk(e) -> int:
	if enemy_atk_override >= 0:
		return enemy_atk_override
	return e.base_atk if e != null else 0

func roll_boss_twist(e) -> void:
	if e == null:
		return
	if e.tactical_rule_id == "wire_cut_lock":
		var pool := ["c1", "a2", "b3", "d4"]
		pool.shuffle()
		boss_wire_order = [pool[0], pool[1], pool[2]]
	elif e.tactical_rule_id == "forbidden_key":
		var chars := ["a", "e", "t", "|"]
		boss_banned_char = chars[randi() % chars.size()]

func _generate_shop_stock(floor_idx: int) -> void:
	shop_stock.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("shop_%d" % floor_idx)
	var codes := GameDB.items_by_code.keys()
	for _i in range(2):
		if not codes.is_empty():
			var c := str(codes[rng.randi_range(0, codes.size() - 1)])
			var it = GameDB.get_item_by_code(c)
			var price := rng.randi_range(15, 25) if it.rarity == ItemData.Rarity.REGULAR else rng.randi_range(26, 35)
			shop_stock.append({"kind": "item", "code": c, "label": it.display_name_key, "price": price, "sold": false})
	shop_stock.append({"kind": "pickup", "code": "med", "label": "Medkit (+25 HP)", "price": 10, "sold": false})
	shop_stock.append({"kind": "pickup", "code": "food", "label": "Ration Pack (+35 Hunger)", "price": 6, "sold": false})
	shop_stock.append({"kind": "pickup", "code": "water", "label": "Water Bottle (+40 Thirst)", "price": 5, "sold": false})
	shop_stock.append({"kind": "pickup", "code": "bmb", "label": "Bomb (30 DMG)", "price": 12, "sold": false})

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
		"food":
			hp = mini(max_hp, hp + 5)
			feed_and_hydrate(p.value, 0)
			AudioManager.play_sfx("heal_med")
			return {"ok": true, "msg": "Ate ration! Hunger %d%%, HP %d/%d" % [hunger, hp, max_hp]}
		"water":
			feed_and_hydrate(0, p.value)
			AudioManager.play_sfx("heal_med")
			return {"ok": true, "msg": "Drank water! Thirst %d%%" % thirst}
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

func debug_spawn_enemy(enemy_key: String = "fluffy_rabbit") -> Dictionary:
	var e = GameDB.get_enemy_by_id_or_tag(enemy_key)
	if e == null:
		return {"ok": false, "msg": "unknown enemy '%s' (try: %s)" % [enemy_key, ", ".join(GameDB.enemies.keys())]}
	var room := get_current_room()
	if room == null:
		return {"ok": false, "msg": "no active room"}
	room.room_type = RoomData.RoomType.BOSS if e.is_boss else RoomData.RoomType.ACTION_FIGHT
	room.enemy_id = e.id
	room.completed = false
	turn_action_used = false
	_init_room_state(room)
	return {"ok": true, "msg": "spawned %s (%d HP, %d ATK)" % [e.display_name_key, e.max_hp, e.base_atk]}

func debug_spawn_chest(item_code: String = "") -> Dictionary:
	var room := get_current_room()
	if room == null:
		return {"ok": false, "msg": "no active room"}
	room.room_type = RoomData.RoomType.ACTION_CHEST
	room.completed = false
	room.reward_item_ids.clear()
	room.reward_pickup_ids.clear()
	if not item_code.is_empty():
		var it = GameDB.get_item_by_code(item_code)
		if it == null:
			return {"ok": false, "msg": "unknown item '%s'" % item_code}
		room.reward_item_ids.append(it.code)
	else:
		var codes := GameDB.items_by_code.keys()
		if not codes.is_empty():
			room.reward_item_ids.append(str(codes[randi() % codes.size()]))
	room.reward_pickup_ids.append("med")
	turn_action_used = false
	_init_room_state(room)
	return {"ok": true, "msg": "spawned chest (items: %s)" % ", ".join(room.reward_item_ids)}

func debug_spawn_shop() -> Dictionary:
	var room := get_current_room()
	if room == null:
		return {"ok": false, "msg": "no active room"}
	room.room_type = RoomData.RoomType.SHOP
	room.completed = false
	shop_stock.clear()
	turn_action_used = false
	_init_room_state(room)
	return {"ok": true, "msg": "spawned 5-slot shop"}

func debug_spawn_dialog() -> Dictionary:
	var room := get_current_room()
	if room == null:
		return {"ok": false, "msg": "no active room"}
	room.room_type = RoomData.RoomType.ACTION_DIALOG
	room.completed = false
	turn_action_used = false
	_init_room_state(room)
	return {"ok": true, "msg": "spawned dialog encounter"}

func debug_set_stat(stat_name: String, val: int) -> Dictionary:
	match stat_name.to_lower():
		"hp":
			hp = clampi(val, 1, maxi(max_hp, val))
			if hp > max_hp:
				max_hp = hp
		"maxhp", "max_hp":
			max_hp = maxi(1, val)
			hp = mini(hp, max_hp)
		"atk":
			base_atk = maxi(1, val)
		"lim", "limit", "char_limit":
			char_limit = maxi(5, val)
			char_limit_override = 0
		"coins", "money", "gold":
			money = maxi(0, val)
		_:
			return {"ok": false, "msg": "unknown stat '%s' (use: hp, maxhp, atk, lim, coins)" % stat_name}
	return {"ok": true, "msg": "HP:%d/%d ATK:%d LIM:%d COINS:%d" % [hp, max_hp, base_atk, get_effective_char_limit(), money]}
