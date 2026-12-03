class_name GameplayLoop
extends RefCounted

## Core turn, pipe-combat, chest, shop, and room progression engine for Parabolan Dust.
## Designed to run both inside TerminalUI and headlessly in tests/test_consistency.gd.

const RoomData = preload("res://scripts/data/RoomData.gd")
const EnemyData = preload("res://scripts/data/EnemyData.gd")
const ItemData = preload("res://scripts/data/ItemData.gd")
const DoorMinigame = preload("res://scripts/systems/DoorMinigame.gd")

static func _get_game_db(run_state: Node) -> Node:
	if run_state != null and run_state.get_tree() != null:
		return run_state.get_tree().root.get_node_or_null("GameDB")
	return null

static func is_free_time_zone(room: RoomData) -> bool:
	if room == null or room.completed:
		return true
	return room.room_type != RoomData.RoomType.ACTION_FIGHT and room.room_type != RoomData.RoomType.BOSS

static func get_room_mode(room: RoomData) -> String:
	if room == null:
		return "*"
	if room.completed:
		return "*"
	match room.room_type:
		RoomData.RoomType.ACTION_FIGHT, RoomData.RoomType.BOSS:
			return "$"
		RoomData.RoomType.ACTION_DIALOG:
			return "#"
		_:
			return "*"

static func describe_room(run_state: Node) -> Array[String]:
	var lines: Array[String] = []
	var room: RoomData = run_state.get_current_room()
	if room == null:
		lines.append("[color=red]No active room.[/color]")
		return lines

	var type_name := _room_type_label(room.room_type)
	lines.append("[color=yellow]== F%d-R%d: %s ==[/color]" % [room.floor_index, room.room_index + 1, type_name])

	if not room.completed:
		match room.room_type:
			RoomData.RoomType.ACTION_FIGHT, RoomData.RoomType.BOSS:
				var db := _get_game_db(run_state)
				var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
				if e != null:
					lines.append("[color=red]ENEMY: %s (%d/%d HP | ATK %d)[/color]" % [e.display_name_key, run_state.enemy_hp, e.max_hp, run_state.get_effective_enemy_atk(e)])
					lines.append("[color=gray]Rule: %s | Mode: $ (e.g. $atk | $foc; then %s)[/color]" % [e.rule_description_key, run_state.end_turn_keyword])
					if e.tactical_rule_id == "wire_cut_lock" and not run_state.boss_wire_order.is_empty():
						lines.append("[color=aqua]WIRE ORDER: %s[/color]" % " - ".join(run_state.boss_wire_order))
					elif e.tactical_rule_id == "forbidden_key" and not run_state.boss_banned_char.is_empty():
						lines.append("[color=red]BANNED CHAR: '%s'[/color]" % run_state.boss_banned_char)
			RoomData.RoomType.ACTION_CHEST:
				lines.append("[color=aqua]CHEST: Unopened supply chest. Type *loot (or *open) to claim.[/color]")
			RoomData.RoomType.SHOP:
				lines.append("[color=aqua]SHOP: Type *buy <1-5|code> (Coins: %d). Type *enter next when done.[/color]" % run_state.money)
				for idx in range(run_state.shop_stock.size()):
					var slot: Dictionary = run_state.shop_stock[idx]
					var tag := "[SOLD]" if bool(slot.get("sold", false)) else "%dc" % int(slot.get("price", 0))
					lines.append("  %d) [b]%s[/b] - %s (%s)" % [idx + 1, str(slot.get("code", "")), str(slot.get("label", "")), tag])
			RoomData.RoomType.ACTION_DIALOG:
				var npc_id: String = room.character_ids[0] if not room.character_ids.is_empty() else "arp"
				var st: Dictionary = run_state.get_npc_state(npc_id)
				var att_label: String = run_state.get_npc_attitude_label(int(st.get("attitude", 0)))
				var mem_tag := ""
				if int(st.get("scene_count", 0)) > 0:
					mem_tag = " [remembers %s]" % str(st.get("last_choice", "prior meeting"))
				lines.append("[color=aqua]ENCOUNTER: %s (%s | Attitude: %s)%s[/color]" % [str(st.get("name", npc_id)), str(st.get("role", "NPC")), att_label, mem_tag])
				lines.append("[color=gray]Free-time zone (unlimited actions). Type #talk, #look, #inspect <target>, or #reply 1-3.[/color]")
			RoomData.RoomType.SPAWN:
				room.completed = true
				lines.append("[color=gray]Entry hall clear (free-time zone). Type *look, *inspect <target>, or *enter next.[/color]")
	else:
		lines.append("[color=green]Room cleared. Type *enter next to advance.[/color]")

	if not room.open_exits.is_empty():
		var exit_labels: Array[String] = []
		for ex in room.open_exits:
			exit_labels.append("R%d" % (ex + 1))
		var lock_note := ""
		if not room.door_minigame_kind.is_empty() and not room.door_minigame_cleared:
			lock_note = " [LOCKED: %s]" % room.door_minigame_kind.replace("_", " ").to_upper()
		lines.append("[color=gray]Exits: %s (*enter next)%s[/color]" % [", ".join(exit_labels), lock_note])
	elif room.room_type == RoomData.RoomType.BOSS and room.completed:
		lines.append("[color=lime]Floor %d cleared! Type *enter next for Floor %d.[/color]" % [room.floor_index, room.floor_index + 1])

	return lines

static func execute_action(run_state: Node, parsed: Dictionary) -> Dictionary:
	var room: RoomData = run_state.get_current_room()
	if room == null:
		return {"ok": false, "bad": true, "lines": ["No active room."]}

	var segs: Array = parsed.get("segments", [])
	if segs.size() > 3:
		return {"ok": false, "bad": true, "lines": ["Max 3 pipe stages allowed."]}

	var mode := get_room_mode(room)
	var free_zone := is_free_time_zone(room)
	var is_sudo: bool = run_state.has_method("has_sudo") and bool(run_state.has_sudo())
	# Validate sigil mode and collect verbs
	for seg in segs:
		var raw_verb: String = str(seg.get("verb", ""))
		var sigil := _extract_sigil(raw_verb)
		var bare := _strip_sigil(raw_verb).to_lower()
		var allow_cross_free := free_zone and sigil in ["*", "#"] and bare in ["look", "inspect", "talk", "reply", "enter", "open"]
		if not is_sudo and not sigil.is_empty() and sigil != mode and sigil != "@" and not allow_cross_free:
			return {"ok": false, "bad": true, "lines": ["Wrong mode sigil '%s' (expected '%s')." % [sigil, mode]]}

	if room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS:
		if not room.completed:
			return _execute_combat_action(run_state, room, segs)

	# World / Dialog / Shop / Exit actions (free-time zones: unlimited actions)
	var first_verb := _strip_sigil(str(segs[0].get("verb", ""))).to_lower()
	var tokens: Array = segs[0].get("tokens", [])

	match first_verb:
		"look", "ls_room":
			return _handle_look(run_state, room)
		"inspect", "examine":
			var target := str(tokens[0]) if not tokens.is_empty() else ""
			return _handle_inspect(run_state, room, target)
		"enter", "open":
			return _handle_enter_next(run_state, room)
		"loot", "rob":
			if room.room_type == RoomData.RoomType.ACTION_CHEST and not room.completed:
				return _handle_loot_chest(run_state, room)
			return {"ok": false, "bad": true, "lines": ["Nothing to loot here."]}
		"buy":
			if room.room_type == RoomData.RoomType.SHOP:
				var arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_shop_buy(run_state, room, arg)
			return {"ok": false, "bad": true, "lines": ["Not in a shop."]}
		"talk":
			return _handle_dialog_talk(run_state, room)
		"reply", "help", "harass":
			var choice_arg := str(tokens[0]) if not tokens.is_empty() else ("1" if first_verb == "help" else ("3" if first_verb == "harass" else ""))
			return _handle_dialog_reply(run_state, room, choice_arg)
		"use":
			var pcode := str(tokens[0]) if not tokens.is_empty() else ""
			var res: Dictionary = run_state.use_pickup(pcode)
			return {"ok": res.get("ok", false), "bad": not res.get("ok", false), "lines": [str(res.get("msg", ""))]}
		_:
			return {"ok": false, "bad": true, "lines": ["Unknown action '%s' for current room." % first_verb]}

static func _execute_combat_action(run_state: Node, room: RoomData, segs: Array) -> Dictionary:
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	if e == null:
		room.completed = true
		return {"ok": true, "lines": ["Enemy missing; room cleared."]}

	# Null Auditor: Forbidden Key check
	if e.tactical_rule_id == "forbidden_key" and not run_state.boss_banned_char.is_empty():
		for seg in segs:
			var full_seg := str(seg.get("verb", "")) + " " + " ".join(seg.get("tokens", []))
			if full_seg.to_lower().find(run_state.boss_banned_char.to_lower()) >= 0:
				run_state.enemy_hp = mini(e.max_hp, run_state.enemy_hp + 10)
				return {"ok": true, "lines": ["[color=red]FORBIDDEN KEY '%s' USED! 0 DMG & Null Auditor heals +10 HP (%d/%d).[/color]" % [run_state.boss_banned_char, run_state.enemy_hp, e.max_hp]]}

	var total_dmg := 0
	var mult := 1.0
	var lines: Array[String] = []
	var is_sudo: bool = run_state.has_method("has_sudo") and bool(run_state.has_sudo())
	var has_1char: bool = is_sudo or run_state.has_passive_tag("unlock_1char_combat")
	var stage_verbs: Array[String] = []
	var stage_targets: Array[String] = []

	for seg in segs:
		var verb := _strip_sigil(str(seg.get("verb", "")))
		var tokens: Array = seg.get("tokens", [])

		# Flag Jammer: Verb Lock check
		if e.tactical_rule_id == "verb_lock" and verb == run_state.last_combat_verb:
			return {"ok": false, "bad": true, "lines": ["[color=red]Flag Jammer blocked repeated verb '%s'![/color]" % verb]}

		# Normalize aliases
		match verb:
			"a":
				if not has_1char:
					return {"ok": false, "bad": true, "lines": ["1-char alias '$a' requires 'alias' item."]}
				verb = "atk"
			"d":
				if not has_1char:
					return {"ok": false, "bad": true, "lines": ["1-char alias '$d' requires 'alias' item."]}
				verb = "def"
			"f":
				if not has_1char:
					return {"ok": false, "bad": true, "lines": ["1-char alias '$f' requires 'alias' item."]}
				verb = "foc"
			"attack", "hit":
				verb = "atk"
			"defend", "block":
				verb = "def"
			"focus":
				verb = "foc"

		stage_verbs.append(verb)

		# Handle active item flag (-i <code>)
		var item_idx := tokens.find("-i")
		if item_idx >= 0 and item_idx + 1 < tokens.size():
			var icode := str(tokens[item_idx + 1]).to_lower()
			var it_res := _apply_active_item(run_state, icode)
			lines.append(it_res["msg"])
			if it_res.get("dmg", 0) > 0:
				total_dmg += int(it_res["dmg"])
			if float(it_res.get("mult", 1.0)) > 1.0:
				mult *= float(it_res["mult"])

		match verb:
			"atk":
				if not tokens.is_empty() and str(tokens[0]) != "-i":
					stage_targets.append(str(tokens[0]).to_lower())
				total_dmg += run_state.base_atk
			"foc":
				var f_mult := 2.0 if run_state.has_passive_tag("focus_2x") else 1.5
				mult *= f_mult
				lines.append("[color=aqua]Focused (%.1fx next/piped DMG)[/color]" % f_mult)
			"def":
				run_state.player_block += 8
				if run_state.char_limit_override > 0:
					run_state.char_limit_override = 0
					lines.append("[color=lime]Defend (+8 block, syntax buffer restored)[/color]")
				else:
					lines.append("[color=lime]Defend (+8 block)[/color]")
			"use":
				var pcode := str(tokens[0]) if not tokens.is_empty() else ""
				var u_res: Dictionary = run_state.use_pickup(pcode)
				lines.append(str(u_res.get("msg", "")))
				if pcode == "bmb" and u_res.get("ok", false):
					total_dmg += 30
			_:
				return {"ok": false, "bad": true, "lines": ["Unknown combat verb '%s'." % verb]}

	if not stage_verbs.is_empty():
		run_state.last_combat_verb = stage_verbs[stage_verbs.size() - 1]

	# 3-stage pipe bonus
	if segs.size() == 3 and run_state.has_passive_tag("pipe_3stage_25"):
		mult *= 1.25

	var final_dmg := int(round(float(total_dmg) * mult))

	# Enemy Tactical Counters
	if e.tactical_rule_id == "bait_and_punish" and segs.size() == 1 and stage_verbs[0] == "atk":
		final_dmg = 0
		run_state.hp = maxi(0, run_state.hp - 4)
		lines.append("[color=red]Fluffy Rabbit countered unpiped $atk! 0 DMG & -4 HP.[/color]")
	elif e.tactical_rule_id == "pipe_armor" and segs.size() < 2 and final_dmg > 0:
		final_dmg = 0
		lines.append("[color=red]Static Hound Pipe Armor! 0 DMG (use 2+ '|' stages).[/color]")
	elif e.tactical_rule_id == "wire_cut_lock" and not run_state.boss_wire_order.is_empty():
		if stage_targets == run_state.boss_wire_order:
			final_dmg += 20
			lines.append("[color=lime]WIRE ORDER CRACKED! +20 bonus DMG![/color]")
			run_state.roll_boss_twist(e)
		else:
			final_dmg = int(floor(float(final_dmg) * 0.5))
			lines.append("[color=yellow]Armor resisted (wrong wire order).[/color]")

	if final_dmg > 0:
		run_state.enemy_hp = maxi(0, run_state.enemy_hp - final_dmg)
		lines.append("[color=aqua]Dealt %d DMG to %s (%d/%d HP).[/color]" % [final_dmg, e.display_name_key, run_state.enemy_hp, e.max_hp])

	if run_state.enemy_hp <= 0:
		_on_enemy_defeated(run_state, room, e, lines)

	return {"ok": true, "lines": lines, "dmg_dealt": final_dmg}

static func end_turn(run_state: Node) -> Array[String]:
	var lines: Array[String] = []
	run_state.turn_action_used = false
	var room: RoomData = run_state.get_current_room()
	if room == null or room.completed:
		lines.append("[color=yellow]Turn ended (%s).[/color]" % run_state.end_turn_keyword)
		return lines

	if room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS:
		var db := _get_game_db(run_state)
		var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
		if e != null and run_state.enemy_hp > 0:
			var incoming: int = run_state.get_effective_enemy_atk(e)
			if run_state.has_passive_tag("flat_dr_2"):
				incoming = maxi(0, incoming - 2)
			if run_state.shield_active:
				incoming = int(floor(float(incoming) * 0.4))
				run_state.shield_active = false
			var blocked := mini(incoming, run_state.player_block)
			run_state.player_block = maxi(0, run_state.player_block - blocked)
			var taken := incoming - blocked
			run_state.hp = maxi(0, run_state.hp - taken)
			lines.append("[color=red]%s attacks for %d DMG (blocked %d) -> HP %d/%d[/color]" % [e.display_name_key, taken, blocked, run_state.hp, run_state.max_hp])

			if run_state.has_passive_tag("reflect_5") and taken > 0:
				run_state.enemy_hp = maxi(0, run_state.enemy_hp - 5)
				lines.append("[color=orange]Rust Thorns reflected 5 DMG (%d/%d HP).[/color]" % [run_state.enemy_hp, e.max_hp])
				if run_state.enemy_hp <= 0:
					_on_enemy_defeated(run_state, room, e, lines)

			if e.tactical_rule_id == "buffer_shrink":
				run_state.char_limit_override = 18
				lines.append("[color=yellow]Syntax Leech shrank char limit to 18! ($def to clear)[/color]")
			elif e.tactical_rule_id == "forbidden_key":
				run_state.roll_boss_twist(e)
				lines.append("[color=yellow]Null Auditor banned char: '%s'[/color]" % run_state.boss_banned_char)

			if run_state.hp <= 0:
				var am := run_state.get_tree().root.get_node_or_null("AudioManager") if run_state.get_tree() != null else null
				if am != null and am.has_method("play_verge_death_finale"):
					am.play_verge_death_finale()
				lines.append("[color=red][DEFEAT] You collapsed in Nowhereland. Resetting run...[/color]")
				run_state.reset_run()
				lines.append_array(describe_room(run_state))
	else:
		lines.append("[color=yellow]Turn ended (%s).[/color]" % run_state.end_turn_keyword)

	return lines

static func _on_enemy_defeated(run_state: Node, room: RoomData, e: EnemyData, lines: Array[String]) -> void:
	room.completed = true
	run_state.char_limit_override = 0
	var coins := e.money_drop + (3 if run_state.has_passive_tag("bonus_coins_3") else 0)
	run_state.add_pickup("coins", coins)
	lines.append("[color=lime]%s defeated! +%d coins.[/color]" % [e.display_name_key, coins])
	if run_state.has_passive_tag("kill_heal_8"):
		run_state.hp = mini(run_state.max_hp, run_state.hp + 8)
		lines.append("[color=lime]Vamp Drain: +8 HP (%d/%d).[/color]" % [run_state.hp, run_state.max_hp])
	lines.append("[color=gray]Type *enter next to advance.[/color]")

static func _apply_active_item(run_state: Node, icode: String) -> Dictionary:
	if not run_state.inventory_codes.has(icode):
		return {"msg": "[color=red]Item '%s' not in inventory.[/color]" % icode}
	if run_state.active_used_in_room.has(icode):
		return {"msg": "[color=yellow]'%s' already used this room.[/color]" % icode}
	run_state.active_used_in_room[icode] = true
	match icode:
		"oil":
			return {"mult": 1.5, "msg": "[color=aqua]Oil Can: 1.5x DMG![/color]"}
		"shld":
			run_state.shield_active = true
			return {"msg": "[color=lime]Scrap Shield: -60% incoming DMG this turn.[/color]"}
		"zap":
			run_state.char_limit_override = 0
			return {"dmg": 12, "msg": "[color=aqua]Static Zapper: 12 DMG & cleared debuffs![/color]"}
		"crowbr":
			return {"dmg": 18, "msg": "[color=aqua]Crowbar: 18 DMG![/color]"}
		"reboot":
			run_state.hp = mini(run_state.max_hp, run_state.hp + 20)
			run_state.turn_action_used = false
			return {"msg": "[color=lime]Hard Reboot: +20 HP & extra action![/color]"}
		_:
			return {"msg": "[color=gray]Used %s.[/color]" % icode}

static func _handle_loot_chest(run_state: Node, room: RoomData) -> Dictionary:
	room.completed = true
	var lines: Array[String] = []
	for item_code in room.reward_item_ids:
		if run_state.add_item(item_code):
			lines.append("[color=lime]Looted item: %s[/color]" % item_code)
	for p_code in room.reward_pickup_ids:
		if run_state.add_pickup(p_code, 1):
			lines.append("[color=lime]Looted pickup: %s[/color]" % p_code)
	run_state.add_pickup("coins", 8)
	lines.append("[color=lime]Looted 8 coins. Type *enter next to advance.[/color]")
	return {"ok": true, "lines": lines}

static func _handle_shop_buy(run_state: Node, room: RoomData, arg: String) -> Dictionary:
	if arg.is_empty():
		return {"ok": false, "bad": true, "lines": ["Usage: *buy <1-5|code>"]}
	var target_idx := -1
	if arg.is_valid_int():
		target_idx = arg.to_int() - 1
	else:
		for i in range(run_state.shop_stock.size()):
			if str(run_state.shop_stock[i].get("code", "")).to_lower() == arg.to_lower():
				target_idx = i
				break
	if target_idx < 0 or target_idx >= run_state.shop_stock.size():
		return {"ok": false, "bad": true, "lines": ["Invalid shop slot '%s'." % arg]}
	var slot: Dictionary = run_state.shop_stock[target_idx]
	if bool(slot.get("sold", false)):
		return {"ok": false, "bad": true, "lines": ["Slot already sold."]}
	var price := int(slot.get("price", 0))
	if run_state.money < price:
		return {"ok": false, "bad": false, "lines": ["[color=red]Need %d coins (have %d).[/color]" % [price, run_state.money]]}
	run_state.money -= price
	slot["sold"] = true
	var kind := str(slot.get("kind", "item"))
	var code := str(slot.get("code", ""))
	if kind == "item":
		run_state.add_item(code)
	elif kind == "pickup":
		run_state.add_pickup(code, 1)
	room.completed = true
	return {"ok": true, "lines": ["[color=lime]Bought %s for %dc! (Coins: %d)[/color]" % [code, price, run_state.money]]}

static func _handle_enter_next(run_state: Node, room: RoomData) -> Dictionary:
	var is_sudo: bool = run_state.has_method("has_sudo") and bool(run_state.has_sudo())
	if not is_sudo and not room.completed and room.room_type != RoomData.RoomType.SHOP and room.room_type != RoomData.RoomType.SPAWN:
		return {"ok": false, "bad": false, "lines": ["[color=red]Finish the current room first![/color]"]}
	if not is_sudo and not room.door_minigame_kind.is_empty() and not room.door_minigame_cleared:
		run_state.active_door_minigame = DoorMinigame.create_state(room.door_minigame_kind, hash("door_%d_%d" % [room.floor_index, room.room_index]))
		return {"ok": true, "free_action": true, "lines": DoorMinigame.format_intro(run_state.active_door_minigame)}
	room.completed = true
	if not room.open_exits.is_empty():
		var next_idx: int = room.open_exits[0]
		run_state.enter_room(next_idx)
		return {"ok": true, "transition": true, "dest_label": "F%d-R%d" % [run_state.current_floor, next_idx + 1], "lines": describe_room(run_state)}
	if room.room_type == RoomData.RoomType.BOSS:
		if run_state.current_floor < 2:
			run_state.generate_floor(run_state.current_floor + 1)
			return {"ok": true, "transition": true, "dest_label": "FLOOR %d" % run_state.current_floor, "lines": describe_room(run_state)}
		return {"ok": true, "lines": ["[color=lime][VICTORY] Demo Floor 2 Boss defeated! Type reset or @quit.[/color]"]}
	return {"ok": false, "bad": false, "lines": ["No exits available."]}

static func _handle_look(run_state: Node, room: RoomData) -> Dictionary:
	var lines: Array[String] = []
	var type_name := _room_type_label(room.room_type)
	lines.append("[color=yellow][LOOK] F%d-R%d (%s)[/color]" % [room.floor_index, room.room_index + 1, type_name])

	var targets: Array[String] = []
	for cid in room.character_ids:
		targets.append(cid)
	var seen_props: Dictionary = {}
	for p in room.prop_placements:
		var pid := str(p.get("prop_id", "")).strip_edges()
		if not pid.is_empty() and not seen_props.has(pid):
			seen_props[pid] = true
			targets.append(pid)
	targets.append("note")

	if not room.character_ids.is_empty():
		var npc_labels: Array[String] = []
		for cid in room.character_ids:
			var st: Dictionary = run_state.get_npc_state(cid)
			npc_labels.append("%s (%s)" % [str(st.get("name", cid)), run_state.get_npc_attitude_label(int(st.get("attitude", 0)))])
		lines.append("[color=aqua]Present: %s[/color]" % ", ".join(npc_labels))

	lines.append("[color=gray]Inspectable: %s[/color]" % ", ".join(targets))
	lines.append("[color=gray]Use *inspect <target> (free action).[/color]")
	return {"ok": true, "free_action": true, "lines": lines}

static func _handle_inspect(run_state: Node, room: RoomData, target: String) -> Dictionary:
	var norm := target.strip_edges().to_lower()
	if norm.is_empty():
		return _handle_look(run_state, room)

	# Check NPCs in this room
	for cid in room.character_ids:
		var st: Dictionary = run_state.get_npc_state(cid)
		if norm == cid.to_lower() or norm == str(st.get("name", "")).to_lower():
			var att_label: String = run_state.get_npc_attitude_label(int(st.get("attitude", 0)))
			var floors: Array = st.get("met_floors", [])
			var hist: Array = st.get("choices_history", [])
			var lines: Array[String] = [
				"[color=aqua][INSPECT %s][/color] %s | Attitude: %s (%d) | Scenes: %d" % [
					str(st.get("name", cid)),
					str(st.get("role", "NPC")),
					att_label,
					int(st.get("attitude", 0)),
					int(st.get("scene_count", 0)),
				]
			]
			if not hist.is_empty():
				lines.append("[color=gray]Memory: met on floors %s | history: %s[/color]" % [str(floors), ", ".join(hist)])
			else:
				lines.append("[color=gray]Memory: first encounter in this loop.[/color]")
			return {"ok": true, "free_action": true, "lines": lines}

	# Check room note or props
	var prop_found := (norm == "note" or norm == "clue" or norm == "wall")
	for p in room.prop_placements:
		if str(p.get("prop_id", "")).to_lower() == norm:
			prop_found = true
			break

	if not prop_found:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=yellow]Nothing matching '%s' to inspect. Try *look.[/color]" % target]}

	var out: Array[String] = []
	if norm == "note" or norm == "clue" or norm == "wall":
		out.append("[color=aqua][INSPECT %s][/color] Scratched beside the doorframe: 'Pipes break armor. Memory stays across floors.'" % norm)
	else:
		out.append("[color=aqua][INSPECT %s][/color] Dusty liminal fixture in F%d-R%d. Faint static hums beneath it." % [norm, room.floor_index, room.room_index + 1])

	if not run_state.has_inspected_target(room, "__bonus__"):
		run_state.mark_inspected_target(room, "__bonus__")
		run_state.add_pickup("coins", 2)
		out.append("[color=lime]Found 2 stray coins tucked behind it! (Coins: %d)[/color]" % run_state.money)
	run_state.mark_inspected_target(room, norm)
	return {"ok": true, "free_action": true, "lines": out}

static func _handle_dialog_talk(run_state: Node, room: RoomData) -> Dictionary:
	if room.character_ids.is_empty():
		return {"ok": false, "bad": false, "free_action": true, "lines": ["No one is here to talk to."]}

	var npc_id: String = room.character_ids[0]
	var st: Dictionary = run_state.get_npc_state(npc_id)
	var npc_name: String = str(st.get("name", npc_id))
	var sc: int = int(st.get("scene_count", 0))
	var att: int = int(st.get("attitude", 0))
	var last_choice: String = str(st.get("last_choice", ""))
	var lines: Array[String] = []

	if room.room_type == RoomData.RoomType.SHOP:
		lines.append("[color=aqua]%s:[/color] 'Browse as long as you like. *buy <1-5|code> or *enter next when ready.'" % npc_name)
		return {"ok": true, "free_action": true, "lines": lines}

	if sc > 0:
		lines.append("[color=aqua]%s:[/color] 'You came back... I still remember you chose [%s] earlier. (Attitude: %s)'" % [npc_name, last_choice, run_state.get_npc_attitude_label(att)])
	else:
		match npc_id:
			"arp":
				lines.append("[color=aqua]Arp:[/color] 'Quiet... she might hear us. Are you looking for the dust too?'")
			"emma":
				lines.append("[color=aqua]Emma:[/color] 'There you are. Why keep wandering these halls when you could come home?'")
			"gio":
				lines.append("[color=aqua]Gio:[/color] 'Keep moving. Stand still too long in Nowhere and it writes over you.'")
			_:
				lines.append("[color=aqua]%s:[/color] 'The halls shift, but people remember.'" % npc_name)

	if room.completed:
		lines.append("[color=gray]You already settled this meetup. Type *look or *enter next.[/color]")
	else:
		lines.append("[color=yellow]Choose a reply (#reply 1-3):[/color]")
		lines.append("  1) [b]Story / Trust[/b] — Listen & share (+1 Attitude)")
		lines.append("  2) [b]Info / Code[/b] — Ask for a battle tip (learns secret hint)")
		lines.append("  3) [b]Supplies[/b] — Ask for coins (+8 coins; may lower Attitude)")
	return {"ok": true, "free_action": true, "lines": lines}

static func _handle_dialog_reply(run_state: Node, room: RoomData, choice_arg: String) -> Dictionary:
	if room.room_type != RoomData.RoomType.ACTION_DIALOG:
		return {"ok": false, "bad": true, "lines": ["No active dialog here."]}
	if room.completed:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=gray]Dialog already settled. Type *enter next.[/color]"]}

	var npc_id: String = room.character_ids[0] if not room.character_ids.is_empty() else "arp"
	var choice := choice_arg.strip_edges().to_lower()
	if choice.is_empty():
		return _handle_dialog_talk(run_state, room)

	var lines: Array[String] = []
	match choice:
		"1", "story", "trust":
			var st: Dictionary = run_state.record_npc_choice(npc_id, "story", 1, "")
			room.completed = true
			lines.append("[color=lime]%s warms up to you. (Attitude: %s | Scenes: %d)[/color]" % [str(st["name"]), run_state.get_npc_attitude_label(int(st["attitude"])), int(st["scene_count"])])
		"2", "info", "code":
			var code_hint := "$foc | $atk" if npc_id == "arp" else ("$def clears shrink" if npc_id == "emma" else "wire_order +20")
			var st: Dictionary = run_state.record_npc_choice(npc_id, "info", 0, code_hint)
			if run_state.has_method("register_discovered_command"):
				run_state.register_discovered_command(code_hint)
			room.completed = true
			lines.append("[color=#ff66cc][NEW CODE][/color] [color=aqua]%s whispers: '[b]%s[/b]' (etched onto tablet back).[/color]" % [str(st["name"]), code_hint])
		"3", "supplies", "coins":
			var att_delta := 0 if npc_id == "arp" else -1
			var st: Dictionary = run_state.record_npc_choice(npc_id, "supplies", att_delta, "")
			run_state.add_pickup("coins", 8)
			room.completed = true
			lines.append("[color=yellow]%s hands over 8 coins. (Attitude: %s | Coins: %d)[/color]" % [str(st["name"]), run_state.get_npc_attitude_label(int(st["attitude"])), run_state.money])
		_:
			return {"ok": false, "bad": false, "free_action": true, "lines": ["Usage: #reply <1|2|3> (or #talk to view options)."]}

	lines.append("[color=gray]Free-time zone: type *look, *inspect <target>, or *enter next.[/color]")
	return {"ok": true, "free_action": true, "lines": lines}

static func _extract_sigil(verb: String) -> String:
	if verb.is_empty():
		return ""
	var c := verb.substr(0, 1)
	if c in ["$", "#", "*", "@"]:
		return c
	return ""

static func _strip_sigil(verb: String) -> String:
	var s := _extract_sigil(verb)
	return verb.substr(1) if not s.is_empty() else verb

static func _room_type_label(rt: int) -> String:
	match rt:
		RoomData.RoomType.SPAWN: return "SPAWN"
		RoomData.RoomType.ACTION_FIGHT: return "COMBAT"
		RoomData.RoomType.ACTION_DIALOG: return "DIALOG"
		RoomData.RoomType.ACTION_CHEST: return "CHEST"
		RoomData.RoomType.SHOP: return "SHOP"
		RoomData.RoomType.BOSS: return "BOSS"
		RoomData.RoomType.LOCKED_BONUS: return "LOCKED BONUS"
		_: return "ROOM"
