class_name WorldFilesystem
extends RefCounted

## World-as-a-Filesystem engine for Parabolan Dust.
## Read scope: /room/* and /inv/*
## Write scope: unlocked non-root files via 'worm' item (1 edit/room, ±1..3 step-bounded shifts or line swap).

const RoomData = preload("res://scripts/data/RoomData.gd")
const EnemyData = preload("res://scripts/data/EnemyData.gd")

const MAX_WORM_STEP := 3
const MAX_EDITS_PER_ROOM := 1

static func _get_game_db(run_state: Node) -> Node:
	if run_state != null and run_state.get_tree() != null:
		return run_state.get_tree().root.get_node_or_null("GameDB")
	return null

static func normalize_path(raw: String) -> String:
	var p := raw.strip_edges().to_lower()
	if p.is_empty():
		return "/"
	if not p.begins_with("/"):
		p = "/" + p
	while p.length() > 1 and p.ends_with("/"):
		p = p.substr(0, p.length() - 1)
	return p

static func is_fs_path(token: String) -> bool:
	var t := token.strip_edges().to_lower()
	return t.begins_with("/") or t.begins_with("room/") or t.begins_with("inv/") or t == "room" or t == "inv"

static func list_dir(run_state: Node, raw_path: String = "/") -> Dictionary:
	var path := normalize_path(raw_path)
	var room: RoomData = run_state.get_current_room()
	match path:
		"/":
			return {
				"ok": true,
				"lines": [
					"[color=yellow][FS /][/color] dr-x room/   dr-x inv/",
					"[color=gray]Use: ls /room | ls /inv | cat /room/info.txt[/color]"
				]
			}
		"/room":
			if room == null:
				return {"ok": false, "lines": ["[color=red]No active /room mounted.[/color]"]}
			var entries: Array[String] = ["-r-- info.txt", "-r-- exits.cfg"]
			if (room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS) and not room.completed:
				entries.append("-rw- enemy.stat")
			if room.room_type == RoomData.RoomType.SHOP:
				entries.append("-rw- shop.cfg")
			if not room.character_ids.is_empty():
				entries.append("-r-- npc.cfg")
			return {
				"ok": true,
				"lines": [
					"[color=yellow][FS /room][/color] (F%d-R%d | worm edits left: %d)" % [
						room.floor_index,
						room.room_index + 1,
						maxi(0, MAX_EDITS_PER_ROOM - int(run_state.fs_edits_in_room))
					],
					"  " + "   ".join(entries)
				]
			}
		"/inv":
			return {
				"ok": true,
				"lines": [
					"[color=yellow][FS /inv][/color]",
					"  -rw- stats.cfg   -r-- items.cfg   -r-- pickups.cfg"
				]
			}
		_:
			return {"ok": false, "lines": ["[color=red]ls: cannot access '%s': No such directory (try /, /room, /inv).[/color]" % path]}

static func read_file(run_state: Node, raw_path: String) -> Dictionary:
	var path := normalize_path(raw_path)
	var room: RoomData = run_state.get_current_room()
	var db := _get_game_db(run_state)

	match path:
		"/room/info.txt":
			if room == null:
				return {"ok": false, "lines": ["[color=red]No active room.[/color]"]}
			return {
				"ok": true,
				"lines": [
					"[color=yellow][cat /room/info.txt] (-r-- read-only)[/color]",
					"floor=%d" % room.floor_index,
					"room=%d" % (room.room_index + 1),
					"completed=%s" % str(room.completed),
					"props=%d" % room.prop_placements.size()
				]
			}
		"/room/exits.cfg":
			if room == null:
				return {"ok": false, "lines": ["[color=red]No active room.[/color]"]}
			var ex_names: Array[String] = []
			for ex in room.open_exits:
				ex_names.append("R%d" % (ex + 1))
			return {
				"ok": true,
				"lines": [
					"[color=yellow][cat /room/exits.cfg] (-r-- read-only)[/color]",
					"open_exits=%s" % (", ".join(ex_names) if not ex_names.is_empty() else "none"),
					"locked_exit=%s" % ("R%d" % (room.locked_exit + 1) if room.locked_exit >= 0 else "none")
				]
			}
		"/room/enemy.stat":
			if room == null or room.completed or (room.room_type != RoomData.RoomType.ACTION_FIGHT and room.room_type != RoomData.RoomType.BOSS):
				return {"ok": false, "lines": ["[color=red]cat: /room/enemy.stat: No active enemy in this room.[/color]"]}
			var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
			if e == null:
				return {"ok": false, "lines": ["[color=red]cat: /room/enemy.stat: Enemy record missing.[/color]"]}
			var lines: Array[String] = [
				"[color=yellow][cat /room/enemy.stat] (-rw- writable via worm ±1..3)[/color]",
				"id=%s" % e.id,
				"hp=%d  # max=%d (writable, floor>=1)" % [run_state.enemy_hp, e.max_hp],
				"atk=%d  # writable, floor>=1" % run_state.get_effective_enemy_atk(e),
				"rule=%s" % e.tactical_rule_id
			]
			if not run_state.boss_wire_order.is_empty():
				lines.append("wires=%s  # swappable: worm /room/enemy.stat swap <1-3> <1-3>" % ",".join(run_state.boss_wire_order))
			return {"ok": true, "lines": lines}
		"/room/shop.cfg":
			if room == null or room.room_type != RoomData.RoomType.SHOP:
				return {"ok": false, "lines": ["[color=red]cat: /room/shop.cfg: Not in a shop room.[/color]"]}
			var lines: Array[String] = [
				"[color=yellow][cat /room/shop.cfg] (-rw- writable via worm ±1..3 or swap)[/color]"
			]
			for i in range(run_state.shop_stock.size()):
				var slot: Dictionary = run_state.shop_stock[i]
				var st_tag := "SOLD" if bool(slot.get("sold", false)) else "OPEN"
				lines.append("price%d=%d  # %s (%s)" % [i + 1, int(slot.get("price", 0)), str(slot.get("code", "")), st_tag])
			return {"ok": true, "lines": lines}
		"/room/npc.cfg":
			if room == null or room.character_ids.is_empty():
				return {"ok": false, "lines": ["[color=red]cat: /room/npc.cfg: No NPC in this room.[/color]"]}
			var cid: String = room.character_ids[0]
			var st: Dictionary = run_state.get_npc_state(cid)
			return {
				"ok": true,
				"lines": [
					"[color=yellow][cat /room/npc.cfg] (-r-- read-only)[/color]",
					"id=%s" % cid,
					"name=%s" % str(st.get("name", cid)),
					"attitude=%d (%s)" % [int(st.get("attitude", 0)), run_state.get_npc_attitude_label(int(st.get("attitude", 0)))],
					"scene_count=%d" % int(st.get("scene_count", 0))
				]
			}
		"/inv/stats.cfg":
			return {
				"ok": true,
				"lines": [
					"[color=yellow][cat /inv/stats.cfg] (-rw- writable via worm ±1..3)[/color]",
					"hp=%d/%d  # read-only" % [run_state.hp, run_state.max_hp],
					"atk=%d  # writable" % run_state.base_atk,
					"limit=%d  # writable (min 10)" % run_state.char_limit,
					"coins=%d  # read-only" % run_state.money
				]
			}
		"/inv/items.cfg":
			var it_list := ", ".join(run_state.inventory_codes) if not run_state.inventory_codes.is_empty() else "none"
			return {
				"ok": true,
				"lines": [
					"[color=yellow][cat /inv/items.cfg] (-r-- read-only)[/color]",
					"items=%s" % it_list
				]
			}
		"/inv/pickups.cfg":
			var parts: Array[String] = []
			for k in run_state.pickup_counts.keys():
				parts.append("%s=%d" % [str(k), int(run_state.pickup_counts[k])])
			return {
				"ok": true,
				"lines": [
					"[color=yellow][cat /inv/pickups.cfg] (-r-- read-only)[/color]",
					"pickups=%s" % (", ".join(parts) if not parts.is_empty() else "none")
				]
			}
		_:
			return {"ok": false, "lines": ["[color=red]cat: '%s': No such file (try ls /room or ls /inv).[/color]" % path]}

static func apply_worm(run_state: Node, args: Array) -> Dictionary:
	var is_sudo: bool = run_state.has_method("has_sudo") and bool(run_state.has_sudo())
	if not is_sudo and not run_state.inventory_codes.has("worm"):
		return {"ok": false, "lines": ["[color=red]worm: item 'worm' not in inventory.[/color]"]}
	if not is_sudo and int(run_state.fs_edits_in_room) >= MAX_EDITS_PER_ROOM:
		return {"ok": false, "lines": ["[color=yellow]worm: room edit limit reached (1 edit per room).[/color]"]}
	if args.size() < 3:
		return {
			"ok": false,
			"lines": [
				"[color=yellow]usage: worm <path> <key> <delta -3..3> | worm <path> swap <a> <b>[/color]",
				"[color=gray]example: worm /room/enemy.stat atk -3 | worm /inv/stats.cfg atk 2[/color]"
			]
		}

	var path := normalize_path(str(args[0]))
	var key := str(args[1]).strip_edges().to_lower()
	var room: RoomData = run_state.get_current_room()
	var db := _get_game_db(run_state)

	# Reject read-only or out-of-scope files explicitly (unless sudo)
	if not is_sudo and path in ["/room/info.txt", "/room/exits.cfg", "/room/npc.cfg", "/inv/items.cfg", "/inv/pickups.cfg"]:
		return {"ok": false, "lines": ["[color=red]worm: permission denied — '%s' is read-only (-r--).[/color]" % path]}

	# Handle swap mode: worm <path> swap <a_idx> <b_idx>
	if key == "swap":
		if args.size() < 4 or not str(args[2]).is_valid_int() or not str(args[3]).is_valid_int():
			return {"ok": false, "lines": ["[color=yellow]usage: worm <path> swap <idx1> <idx2>[/color]"]}
		var ia := str(args[2]).to_int() - 1
		var ib := str(args[3]).to_int() - 1
		if ia == ib:
			return {"ok": false, "lines": ["[color=red]worm: swap indices must differ.[/color]"]}
		if path == "/room/shop.cfg" and room != null and room.room_type == RoomData.RoomType.SHOP:
			if ia < 0 or ib < 0 or ia >= run_state.shop_stock.size() or ib >= run_state.shop_stock.size():
				return {"ok": false, "lines": ["[color=red]worm: shop slot index out of range.[/color]"]}
			if bool(run_state.shop_stock[ia].get("sold", false)) or bool(run_state.shop_stock[ib].get("sold", false)):
				return {"ok": false, "lines": ["[color=red]worm: cannot swap a SOLD slot.[/color]"]}
			var tmp_price: int = int(run_state.shop_stock[ia]["price"])
			run_state.shop_stock[ia]["price"] = int(run_state.shop_stock[ib]["price"])
			run_state.shop_stock[ib]["price"] = tmp_price
			run_state.fs_edits_in_room += 1
			return {"ok": true, "lines": ["[color=lime][WORM] Swapped prices of shop slots %d and %d![/color]" % [ia + 1, ib + 1]]}
		elif path == "/room/enemy.stat" and not run_state.boss_wire_order.is_empty():
			if ia < 0 or ib < 0 or ia >= run_state.boss_wire_order.size() or ib >= run_state.boss_wire_order.size():
				return {"ok": false, "lines": ["[color=red]worm: wire index out of range (1-%d).[/color]" % run_state.boss_wire_order.size()]}
			var tmp_w: String = run_state.boss_wire_order[ia]
			run_state.boss_wire_order[ia] = run_state.boss_wire_order[ib]
			run_state.boss_wire_order[ib] = tmp_w
			run_state.fs_edits_in_room += 1
			return {"ok": true, "lines": ["[color=lime][WORM] Swapped wire order -> %s[/color]" % " - ".join(run_state.boss_wire_order)]}
		return {"ok": false, "lines": ["[color=red]worm: swap not supported on '%s'.[/color]" % path]}

	# Numeric shift mode: enforce ±1..3 step bound (unless sudo)
	var raw_delta := str(args[2]).strip_edges()
	if not raw_delta.is_valid_int():
		return {"ok": false, "lines": ["[color=red]worm: delta must be an integer in -3..3 (excluding 0).[/color]"]}
	var delta := raw_delta.to_int()
	if not is_sudo and (delta == 0 or abs(delta) > MAX_WORM_STEP):
		return {"ok": false, "lines": ["[color=red]worm: step-bounded shift only! Delta must be within ±1..%d.[/color]" % MAX_WORM_STEP]}

	match path:
		"/room/enemy.stat":
			if room == null or room.completed or (room.room_type != RoomData.RoomType.ACTION_FIGHT and room.room_type != RoomData.RoomType.BOSS):
				return {"ok": false, "lines": ["[color=red]worm: no active enemy mounted at /room/enemy.stat.[/color]"]}
			var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
			if e == null:
				return {"ok": false, "lines": ["[color=red]worm: enemy record missing.[/color]"]}
			if key == "atk":
				var before_atk: int = run_state.get_effective_enemy_atk(e)
				var after_atk := maxi(1, before_atk + delta)
				run_state.enemy_atk_override = after_atk
				run_state.fs_edits_in_room += 1
				return {"ok": true, "lines": ["[color=lime][WORM] /room/enemy.stat atk: %d -> %d[/color]" % [before_atk, after_atk]]}
			elif key == "hp":
				var before_hp: int = run_state.enemy_hp
				var after_hp := maxi(0, before_hp + delta) if is_sudo else clampi(before_hp + delta, 1, e.max_hp)
				run_state.enemy_hp = after_hp
				if not is_sudo:
					run_state.fs_edits_in_room += 1
				return {"ok": true, "lines": ["[color=lime][WORM] /room/enemy.stat hp: %d -> %d[/color]" % [before_hp, after_hp]]}
			return {"ok": false, "lines": ["[color=red]worm: field '%s' is not writable in /room/enemy.stat (try atk or hp).[/color]" % key]}
		"/room/shop.cfg":
			if room == null or room.room_type != RoomData.RoomType.SHOP:
				return {"ok": false, "lines": ["[color=red]worm: not in a shop room.[/color]"]}
			if not key.begins_with("price") or not key.substr(5).is_valid_int():
				return {"ok": false, "lines": ["[color=red]worm: use price1..price%d in /room/shop.cfg.[/color]" % run_state.shop_stock.size()]}
			var idx := key.substr(5).to_int() - 1
			if idx < 0 or idx >= run_state.shop_stock.size():
				return {"ok": false, "lines": ["[color=red]worm: shop slot %d does not exist.[/color]" % (idx + 1)]}
			if bool(run_state.shop_stock[idx].get("sold", false)):
				return {"ok": false, "lines": ["[color=red]worm: slot %d is already SOLD.[/color]" % (idx + 1)]}
			var before_p := int(run_state.shop_stock[idx]["price"])
			var after_p := maxi(1, before_p + delta)
			run_state.shop_stock[idx]["price"] = after_p
			run_state.fs_edits_in_room += 1
			return {"ok": true, "lines": ["[color=lime][WORM] /room/shop.cfg %s: %dc -> %dc[/color]" % [key, before_p, after_p]]}
		"/inv/stats.cfg":
			if key == "atk":
				var before_a: int = run_state.base_atk
				run_state.base_atk = maxi(1, before_a + delta)
				if not is_sudo:
					run_state.fs_edits_in_room += 1
				return {"ok": true, "lines": ["[color=lime][WORM] /inv/stats.cfg atk: %d -> %d[/color]" % [before_a, run_state.base_atk]]}
			elif key == "limit":
				var before_l: int = run_state.char_limit
				run_state.char_limit = maxi(10, before_l + delta)
				if not is_sudo:
					run_state.fs_edits_in_room += 1
				return {"ok": true, "lines": ["[color=lime][WORM] /inv/stats.cfg limit: %d -> %d[/color]" % [before_l, run_state.char_limit]]}
			elif is_sudo and key == "hp":
				var before_h: int = run_state.hp
				run_state.hp = maxi(1, before_h + delta)
				run_state.max_hp = maxi(run_state.max_hp, run_state.hp)
				return {"ok": true, "lines": ["[color=lime][SUDO WORM] /inv/stats.cfg hp: %d -> %d[/color]" % [before_h, run_state.hp]]}
			elif is_sudo and key == "coins":
				var before_c: int = run_state.money
				run_state.money = maxi(0, before_c + delta)
				return {"ok": true, "lines": ["[color=lime][SUDO WORM] /inv/stats.cfg coins: %d -> %d[/color]" % [before_c, run_state.money]]}
			return {"ok": false, "lines": ["[color=red]worm: field '%s' is not writable in /inv/stats.cfg (try atk or limit).[/color]" % key]}
		_:
			return {"ok": false, "lines": ["[color=red]worm: '%s' is not a writable world file.[/color]" % path]}
