class_name GameplayLoop
extends RefCounted

## Core turn, pipe-combat, chest, shop, and room progression engine for Parabolan Dust.
## Designed to run both inside TerminalUI and headlessly in tests/test_consistency.gd.

const RoomData = preload("res://scripts/data/RoomData.gd")
const EnemyData = preload("res://scripts/data/EnemyData.gd")
const ItemData = preload("res://scripts/data/ItemData.gd")
const DoorMinigame = preload("res://scripts/systems/DoorMinigame.gd")
const ParryTiming = preload("res://scripts/systems/ParryTiming.gd")

static func _get_game_db(run_state: Node) -> Node:
	if run_state != null and run_state.get_tree() != null:
		return run_state.get_tree().root.get_node_or_null("GameDB")
	return null

static func clear_verb_lock_on_clear(run_state: Node) -> bool:
	if run_state == null or str(run_state.get("last_combat_verb")).is_empty():
		return false
	var room: RoomData = run_state.get_current_room()
	if room == null or room.completed:
		return false
	var db := _get_game_db(run_state)
	if db == null:
		return false
	var e: EnemyData = db.enemies.get(room.enemy_id, null)
	if _any_alive_with_rule(run_state, db, e, "verb_lock"):
		run_state.last_combat_verb = ""
		return true
	return false

## Tactical rule of one combat_enemies entry (looked up by its own enemy id).
static func _enemy_rule_of(db, ce: Dictionary) -> String:
	if db == null:
		return ""
	var ed = db.enemies.get(str(ce.get("id", "")), null)
	return str(ed.tactical_rule_id) if ed != null else ""

## True if any living enemy in the fight has this rule. Falls back to the
## room's primary enemy for legacy single-enemy fights.
static func _any_alive_with_rule(run_state: Node, db, e: EnemyData, rule: String) -> bool:
	if run_state.combat_enemies.is_empty():
		return e != null and e.tactical_rule_id == rule and int(run_state.enemy_hp) > 0
	for ce in run_state.combat_enemies:
		if int(ce.get("hp", 0)) > 0 and _enemy_rule_of(db, ce) == rule:
			return true
	return false

static func is_free_time_zone(room: RoomData) -> bool:
	if room == null or room.completed:
		return true
	return room.room_type != RoomData.RoomType.ACTION_FIGHT and room.room_type != RoomData.RoomType.BOSS and room.room_type != RoomData.RoomType.FINAL_BOSS

static func get_room_mode(room: RoomData) -> String:
	if room == null:
		return "*"
	if room.completed:
		return "*"
	match room.room_type:
		RoomData.RoomType.ACTION_FIGHT, RoomData.RoomType.BOSS, RoomData.RoomType.FINAL_BOSS:
			return "$"
		RoomData.RoomType.ACTION_DIALOG, RoomData.RoomType.ANSWER_ROOM:
			return "#"
		_:
			return "*"

## Header for floor bosses that are minigames (Door Boss chase, Win95 BSOD).
## The room's stat-boss (Rust Warden / Null Auditor) is only the fallback fight
## after fleeing / aborting, so it must not be shown while the minigame runs.
static func minigame_boss_header(run_state: Node, boss_id: String) -> Array[String]:
	var db := _get_game_db(run_state)
	var be: EnemyData = db.enemies.get(boss_id, null) if db != null else null
	var bname := be.display_name_key if be != null else boss_id
	var out: Array[String] = []
	out.append("[color=red][BOSS] %s[/color]" % bname)
	return out

## Header for the fallback stat-boss after the player fled / aborted a minigame boss.
static func fallback_boss_lines(run_state: Node) -> Array[String]:
	var out: Array[String] = []
	var room: RoomData = run_state.get_current_room()
	if room == null or room.completed or room.room_type != RoomData.RoomType.BOSS:
		return out
	out.append("[color=yellow]The floor guardian blocks the way instead:[/color]")
	out.append_array(describe_room(run_state))
	return out

static func describe_room(run_state: Node, detailed: bool = false) -> Array[String]:
	var lines: Array[String] = []
	var room: RoomData = run_state.get_current_room()
	if room == null:
		lines.append("[color=red]No active room.[/color]")
		return lines

	var type_name := _room_type_label(room.room_type)

	if not room.completed:
		match room.room_type:
			RoomData.RoomType.ACTION_FIGHT, RoomData.RoomType.BOSS, RoomData.RoomType.FINAL_BOSS:
				var db := _get_game_db(run_state)
				var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
				if not run_state.combat_enemies.is_empty():
					for idx in range(run_state.combat_enemies.size()):
						var ce: Dictionary = run_state.combat_enemies[idx]
						var chp: int = int(ce.get("hp", 0))
						if chp <= 0:
							continue
						var code_str := str(ce.get("code", str(idx + 1)))
						var tag := "[%s] " % code_str if run_state.combat_enemies.size() > 1 else ""
						lines.append("[color=red]%s%s (%d/%d HP | ATK %d)[/color]" % [tag, str(ce.get("name", "Unknown")), chp, int(ce.get("max_hp", chp)), int(ce.get("atk", 0))])
				elif e != null:
					var max_hp_shown := e.max_hp + (45 if room.room_type == RoomData.RoomType.FINAL_BOSS else 0)
					lines.append("[color=red]%s (%d/%d HP | ATK %d)[/color]" % [e.display_name_key, run_state.enemy_hp, max_hp_shown, run_state.get_effective_enemy_atk(e)])
				if detailed and e != null:
					lines.append("[color=gray]%s[/color]" % e.rule_description_key)
				# Boss twists must be visible from the first turn, otherwise the
				# player is punished for a rule they could not see yet.
				if e != null and e.tactical_rule_id == "wire_cut_lock" and not run_state.boss_wire_order.is_empty():
					lines.append("[color=aqua]WIRE ORDER: %s[/color]" % " - ".join(run_state.boss_wire_order))
				elif e != null and e.tactical_rule_id == "forbidden_key" and not run_state.boss_banned_char.is_empty():
					lines.append("[color=yellow]%s banned char: '%s' (using it heals the boss)[/color]" % [e.display_name_key, run_state.boss_banned_char])
			RoomData.RoomType.ACTION_CHEST:
				if not room.draft_item_ids.is_empty():
					var opts: Array[String] = []
					for i in range(room.draft_item_ids.size()):
						opts.append("%d:%s" % [i + 1, room.draft_item_ids[i]])
					lines.append("[color=aqua]CHEST: %s[/color]" % " | ".join(opts))
					if detailed:
						lines.append("[color=gray]Type loot <1-3> (or loot).[/color]")
				else:
					lines.append("[color=aqua]CHEST[/color]")
					if detailed:
						lines.append("[color=gray]Type loot (or open) to claim.[/color]")
			RoomData.RoomType.EVENT_GLITCH:
				if detailed:
					lines.append("[color=#ff66cc]TERMINAL GLITCH:[/color]")
					lines.append("  glitch 1 — Bleed 15 HP for +3 permanent char_limit")
					lines.append("  glitch 2 — Pay 10 coins for +2 base ATK")
					lines.append("  glitch 3 — Disconnect safely")
			RoomData.RoomType.EVENT_MYSTERY:
				if detailed:
					lines.append("[color=aqua]MYSTERY OBJECT:[/color]")
					lines.append("  mystery 1 — Inspect carefully")
					lines.append("  mystery 2 — Touch it")
					lines.append("  mystery 3 — Leave it alone")
			RoomData.RoomType.ANSWER_ROOM:
				var clue_count: int = run_state.story_clues.size()
				var ready_tag := "[color=lime]READY[/color]" if run_state.can_unlock_final_boss() else "[color=yellow]CLUES %d/2[/color]" % clue_count
				lines.append("[color=aqua]ANSWER ROOM (%s)[/color]" % ready_tag)
				if detailed:
					lines.append("  answer 1 (or answer truth)")
					lines.append("  answer 2 (or answer leave)")
			RoomData.RoomType.SHOP:
				lines.append_array(format_shop_list(run_state))
			RoomData.RoomType.ACTION_DIALOG:
				var npc_id: String = room.character_ids[0] if not room.character_ids.is_empty() else "arp"
				var st: Dictionary = run_state.get_npc_state(npc_id)
				lines.append("[color=aqua]%s[/color]" % str(st.get("name", npc_id)))
				if detailed:
					lines.append("[color=gray]Commands: talk, look, inspect <target>, reply 1-3.[/color]")
			RoomData.RoomType.SPAWN:
				room.completed = true
				if detailed:
					lines.append("[color=gray]Commands: enter next, look, inspect <target>, st -e, inv[/color]")

	if detailed and not room.door_minigame_kind.is_empty() and not room.door_minigame_cleared:
		lines.append("[color=yellow]Optional Door (%s): type bonus.[/color]" % room.door_minigame_kind.replace("_", " ").to_upper())

	if room.room_type == RoomData.RoomType.BOSS and room.completed:
		var next_dest := "Floor 2" if room.floor_index == 1 else "the Answer Room"
		lines.append("[color=lime]Floor %d cleared! Type enter next for %s.[/color]" % [room.floor_index, next_dest])
	elif room.room_type == RoomData.RoomType.FINAL_BOSS and room.completed:
		lines.append("[color=lime]Path open. Type enter next to return to your Flat.[/color]")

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
	var first_verb := _strip_sigil(str(segs[0].get("verb", ""))).to_lower()
	var tokens: Array = segs[0].get("tokens", [])

	# Validate sigil mode and collect verbs
	for seg in segs:
		var raw_verb: String = str(seg.get("verb", ""))
		var sigil := _extract_sigil(raw_verb)
		var bare := _strip_sigil(raw_verb).to_lower()
		var allow_cross_free := free_zone and sigil in ["*", "#"] and bare in ["look", "inspect", "examine", "check", "read", "view", "scan", "observe", "study", "search", "find", "scavenge", "rummage", "talk", "speak", "chat", "ask", "reply", "enter", "open", "move", "go", "walk", "step", "advance", "proceed", "next", "leave", "loot", "rob", "take", "grab", "collect", "claim", "get", "pick", "steal", "buy", "purchase", "use", "heal", "drink", "consume", "glitch", "mystery", "answer", "bonus"]
		var allow_fight_obs := (not free_zone) and ((sigil == "*" and bare in ["look", "ls_room", "inspect", "examine", "check", "read", "view", "scan", "observe", "study", "search", "find", "scavenge", "rummage"]) or (sigil == "#" and bare in ["talk", "speak", "chat", "ask", "reply"]))
		if not is_sudo and not sigil.is_empty() and sigil != mode and sigil != "@" and not allow_cross_free and not allow_fight_obs:
			return {"ok": false, "bad": true, "lines": ["Wrong mode sigil '%s' (expected '%s')." % [sigil, mode]]}

	if room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS:
		if not room.completed:
			if first_verb in ["look", "ls_room"]:
				return _handle_look(run_state, room)
			if first_verb in ["inspect", "examine", "check", "read", "view", "scan", "observe", "study"]:
				var t_arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_inspect(run_state, room, t_arg)
			if first_verb in ["search", "find", "scavenge", "rummage"]:
				return _handle_search(run_state, room)
			if first_verb in ["talk", "speak", "chat", "ask"]:
				return _handle_fight_talk(run_state, room)
			if first_verb == "reply":
				var r_arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_fight_reply(run_state, room, r_arg)
			return _execute_combat_action(run_state, room, segs)

	match first_verb:
		"look", "ls_room":
			return _handle_look(run_state, room)
		"inspect", "examine", "check", "read", "view", "scan", "observe", "study":
			var target := str(tokens[0]) if not tokens.is_empty() else ""
			return _handle_inspect(run_state, room, target)
		"search", "find", "scavenge", "rummage":
			return _handle_search(run_state, room)
		"open":
			if room.room_type == RoomData.RoomType.ACTION_CHEST and not room.completed:
				var open_pick := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_loot_chest(run_state, room, open_pick)
			return _handle_enter_next(run_state, room)
		"enter", "move", "go", "walk", "step", "advance", "proceed", "next", "leave":
			return _handle_enter_next(run_state, room)
		"bonus":
			if not room.door_minigame_kind.is_empty() and not room.door_minigame_cleared:
				run_state.active_door_minigame = DoorMinigame.create_state(room.door_minigame_kind, hash("door_%d_%d" % [room.floor_index, room.room_index]))
				return {"ok": true, "free_action": true, "lines": DoorMinigame.format_intro(run_state.active_door_minigame)}
			return {"ok": false, "bad": false, "free_action": true, "lines": ["No optional bonus door in this room."]}
		"loot", "rob", "take", "grab", "collect", "claim", "get", "pick", "steal":
			if room.room_type == RoomData.RoomType.ACTION_CHEST and not room.completed:
				var pick_arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_loot_chest(run_state, room, pick_arg)
			return {"ok": false, "bad": true, "lines": ["Nothing to loot here."]}
		"glitch":
			if room.room_type == RoomData.RoomType.EVENT_GLITCH:
				var g_arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_event_glitch(run_state, room, g_arg)
			return {"ok": false, "bad": true, "lines": ["No terminal glitch here."]}
		"mystery":
			if room.room_type == RoomData.RoomType.EVENT_MYSTERY:
				var m_arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_event_mystery(run_state, room, m_arg)
			return {"ok": false, "bad": true, "lines": ["No mystery object here."]}
		"answer":
			if room.room_type == RoomData.RoomType.ANSWER_ROOM:
				var a_arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_answer_room(run_state, room, a_arg)
			return {"ok": false, "bad": true, "lines": ["No ringing phone here."]}
		"buy", "purchase":
			if room.room_type == RoomData.RoomType.SHOP:
				var arg := str(tokens[0]) if not tokens.is_empty() else ""
				return _handle_shop_buy(run_state, room, arg)
			return {"ok": false, "bad": true, "lines": ["Not in a shop."]}
		"talk", "speak", "chat", "ask":
			return _handle_dialog_talk(run_state, room)
		"reply", "help", "harass":
			var choice_arg := str(tokens[0]) if not tokens.is_empty() else ("1" if first_verb == "help" else ("3" if first_verb == "harass" else ""))
			return _handle_dialog_reply(run_state, room, choice_arg)
		"use", "heal", "drink", "consume":
			var pcode := str(tokens[0]) if not tokens.is_empty() else ("med" if first_verb in ["heal", "drink", "consume"] else "")
			var res: Dictionary = run_state.use_pickup(pcode)
			return {"ok": res.get("ok", false), "bad": not res.get("ok", false), "lines": [str(res.get("msg", ""))]}
		_:
			return {"ok": false, "bad": true, "silent": true, "lines": []}

static func _execute_combat_action(run_state: Node, room: RoomData, segs: Array) -> Dictionary:
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	if e == null:
		room.completed = true
		return {"ok": true, "lines": ["Enemy missing; room cleared."]}

	# Null Auditor: Forbidden Key check (*use items safely bypass the ban)
	if e.tactical_rule_id == "forbidden_key" and not run_state.boss_banned_char.is_empty():
		var banned_low: String = str(run_state.boss_banned_char).to_lower()
		var triggered_ban: bool = (banned_low == "|" and segs.size() > 1)
		if not triggered_ban:
			for seg in segs:
				var raw_v := _strip_sigil(str(seg.get("verb", "")))
				if raw_v == "use":
					continue
				var full_seg := str(seg.get("verb", "")) + " " + " ".join(seg.get("tokens", []))
				if full_seg.to_lower().find(banned_low) >= 0:
					triggered_ban = true
					break
		if triggered_ban:
			var heal_hp := 0
			var heal_max := e.max_hp
			var boss_ce: Dictionary = {}
			for ce_fk in run_state.combat_enemies:
				if int(ce_fk.get("hp", 0)) > 0 and _enemy_rule_of(db, ce_fk) == "forbidden_key":
					boss_ce = ce_fk
					break
			if not boss_ce.is_empty():
				boss_ce["hp"] = mini(int(boss_ce.get("max_hp", 0)), int(boss_ce.get("hp", 0)) + 10)
				heal_hp = int(boss_ce["hp"])
				heal_max = int(boss_ce.get("max_hp", heal_max))
				run_state.sync_legacy_enemy_fields()
			else:
				run_state.enemy_hp = mini(e.max_hp, run_state.enemy_hp + 10)
				heal_hp = run_state.enemy_hp
			return {"ok": true, "lines": [
				"[color=red]FORBIDDEN KEY '%s' USED! 0 DMG & %s heals +10 HP (%d/%d).[/color]" % [run_state.boss_banned_char, e.display_name_key, heal_hp, heal_max],
				"[color=gray]Avoid '%s' or use 'use'.[/color]" % run_state.boss_banned_char,
			]}

	var total_dmg := 0
	var aoe_dmg := 0
	var mult := 1.0
	var apply_stun := false
	var apply_hex := false
	var lines: Array[String] = []
	var is_sudo: bool = run_state.has_method("has_sudo") and bool(run_state.has_sudo())
	var has_1char: bool = is_sudo or run_state.has_passive_tag("unlock_1char_combat")
	var stage_verbs: Array[String] = []
	var stage_targets: Array[String] = []
	# Per-stage bookkeeping so each pipe stage hits its own target.
	var stage_target_idx: Array[int] = []
	var stage_dmg: Array[int] = []
	var stage_stun: Array[bool] = []
	var stage_hex: Array[bool] = []
	var any_stun := false
	var any_hex := false
	var jammer_active := _any_alive_with_rule(run_state, db, e, "verb_lock")

	for seg in segs:
		var verb := _strip_sigil(str(seg.get("verb", "")))
		var tokens: Array = seg.get("tokens", [])

		# Normalize aliases BEFORE verb_lock check so aliases (e.g. 'attack' after 'atk') cannot bypass Flag Jammer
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
			"sweep", "aoe":
				verb = "swp"
			"break", "stun":
				verb = "brk"
			"drain":
				verb = "drn"
			"parry":
				verb = "pry"
			"dot":
				verb = "hex"
			"bleed", "sac":
				verb = "bld"
			"overdrive", "nrg":
				verb = "ovd"
			"symheal", "mheal":
				verb = "mhl"

		# Flag Jammer: Verb Lock check (post-normalization)
		if jammer_active and verb == run_state.last_combat_verb:
			return {"ok": false, "bad": true, "lines": ["[color=red]Flag Jammer blocked repeated verb '%s'! (Rotate verbs or type 'clear')[/color]" % verb]}

		stage_verbs.append(verb)

		# Optional target by enemy code (e.g. sl1, fr2) or numeric index (1-3)
		var st_target := -1
		for tk in tokens:
			var ts := str(tk).strip_edges().to_lower()
			if ts == "1" or ts == "2" or ts == "3":
				st_target = int(ts) - 1
				break
			var matched_code := false
			for ci in range(run_state.combat_enemies.size()):
				if str(run_state.combat_enemies[ci].get("code", "")).to_lower() == ts:
					st_target = ci
					matched_code = true
					break
			if matched_code:
				break
		var dmg_before := total_dmg
		apply_stun = false
		apply_hex = false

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
			"swp":
				var swp_bonus := 1.15 if run_state.inventory_codes.has("swpmod") else 0.75
				aoe_dmg += maxi(4, int(round(float(run_state.base_atk) * swp_bonus)))
				lines.append("[color=aqua]Sweep ready (all enemies).[/color]")
			"brk":
				var brk_bonus := 1.0 if run_state.inventory_codes.has("brkmod") else 0.6
				total_dmg += maxi(3, int(round(float(run_state.base_atk) * brk_bonus)))
				apply_stun = true
				lines.append("[color=yellow]Break! Target stunned/weakened.[/color]")
			"drn":
				var drn_bonus := 1.1 if run_state.inventory_codes.has("drnmod") else 0.8
				var heal_amt := 8 if run_state.inventory_codes.has("drnmod") else 5
				total_dmg += maxi(4, int(round(float(run_state.base_atk) * drn_bonus)))
				run_state.hp = mini(run_state.max_hp, run_state.hp + heal_amt)
				lines.append("[color=lime]Drain +%d HP (%d/%d).[/color]" % [heal_amt, run_state.hp, run_state.max_hp])
			"pry":
				var pry_blk := 10 if run_state.inventory_codes.has("prymod") else 6
				run_state.player_block += pry_blk
				run_state.player_parry_active = true
				lines.append("[color=aqua]Parry stance (+%d block, wider F-parry window this turn).[/color]" % pry_blk)
			"hex":
				apply_hex = true
				lines.append("[color=#ff66cc]Hex applied (3-turn glitch DoT).[/color]")
			"bld":
				var sac_hp := mini(12, maxi(0, run_state.hp - 1))
				if sac_hp <= 0:
					return {"ok": false, "bad": true, "lines": ["Not enough HP to bleed!"]}
				run_state.hp -= sac_hp
				var bld_mult := 1.5 if run_state.inventory_codes.has("bldmod") else 1.0
				var sac_dmg := int(round(float(sac_hp) * bld_mult))
				aoe_dmg += sac_dmg
				lines.append("[color=red]Blood Surge: -%d HP -> %d AoE DMG![/color]" % [sac_hp, sac_dmg])
			"ovd":
				var gain := 16 if run_state.inventory_codes.has("ovdmod") else 12
				var debt := 10 if run_state.inventory_codes.has("ovdmod") else 12
				run_state.turn_chars_remaining += gain
				run_state.next_turn_char_debt += debt
				lines.append("[color=yellow]Overdrive: +%d chars now (-%d next turn).[/color]" % [gain, debt])
			"mhl":
				var self_h := 16 if run_state.inventory_codes.has("mhlmod") else 12
				var enemy_h := 6 if run_state.inventory_codes.has("mhlmod") else 8
				run_state.hp = mini(run_state.max_hp, run_state.hp + self_h)
				for ce in run_state.combat_enemies:
					if int(ce.get("hp", 0)) > 0:
						ce["hp"] = mini(int(ce.get("max_hp", 99)), int(ce.get("hp", 0)) + enemy_h)
				run_state.sync_legacy_enemy_fields()
				lines.append("[color=lime]Mutual Heal: +%d HP you, +%d HP all enemies.[/color]" % [self_h, enemy_h])
			"use":
				var pcode := str(tokens[0]) if not tokens.is_empty() else ""
				var u_res: Dictionary = run_state.use_pickup(pcode)
				lines.append(str(u_res.get("msg", "")))
				if pcode == "bmb" and u_res.get("ok", false):
					total_dmg += 30
			_:
				if run_state.has_method("has_run_unique_command") and run_state.has_run_unique_command(verb):
					match verb:
						"pulse":
							total_dmg += maxi(4, int(round(float(run_state.base_atk) * 1.2)))
							run_state.player_block += 4
							lines.append("[color=#ff66cc]Pulse! 1.2x DMG & +4 block.[/color]")
						"siphon":
							total_dmg += maxi(4, int(round(float(run_state.base_atk) * 0.8)))
							run_state.hp = mini(run_state.max_hp, run_state.hp + 6)
							lines.append("[color=#ff66cc]Siphon! 0.8x DMG & +6 HP (%d/%d).[/color]" % [run_state.hp, run_state.max_hp])
						"surge":
							if run_state.hp <= 4:
								return {"ok": false, "bad": true, "lines": ["Not enough HP for $surge!"]}
							run_state.hp -= 4
							total_dmg += maxi(6, int(round(float(run_state.base_atk) * 1.5)))
							lines.append("[color=#ff66cc]Surge! -4 HP -> 1.5x DMG![/color]")
						"mirror":
							run_state.player_block += 12
							run_state.player_parry_active = true
							lines.append("[color=#ff66cc]Mirror! +12 block & wider F-parry window.[/color]")
						"vortex":
							aoe_dmg += maxi(4, int(round(float(run_state.base_atk) * 0.9)))
							lines.append("[color=#ff66cc]Vortex! 0.9x AoE DMG.[/color]")
						"static":
							total_dmg += maxi(4, int(round(float(run_state.base_atk) * 0.9)))
							apply_hex = true
							lines.append("[color=#ff66cc]Static! 0.9x DMG & Hex applied.[/color]")
						"void":
							total_dmg += maxi(5, int(round(float(run_state.base_atk) * 1.25)))
							lines.append("[color=#ff66cc]Void! 1.25x armor-piercing DMG.[/color]")
						"echo":
							total_dmg += run_state.base_atk + 5
							lines.append("[color=#ff66cc]Echo! ATK + 5 DMG.[/color]")
						"flare":
							total_dmg += maxi(5, int(round(float(run_state.base_atk) * 1.15)))
							mult *= 1.25
							lines.append("[color=#ff66cc]Flare! 1.15x DMG & 1.25x chain boost.[/color]")
						"null":
							run_state.player_block += 10
							total_dmg += maxi(3, int(round(float(run_state.base_atk) * 0.7)))
							lines.append("[color=#ff66cc]Null! 0.7x DMG & +10 block.[/color]")
						"rift":
							aoe_dmg += maxi(5, int(round(float(run_state.base_atk) * 1.05)))
							lines.append("[color=#ff66cc]Rift! 1.05x AoE DMG across all foes.[/color]")
						"volt":
							total_dmg += maxi(5, int(round(float(run_state.base_atk) * 1.1)))
							apply_hex = true
							lines.append("[color=#ff66cc]Volt! 1.1x DMG & Hex applied.[/color]")
						"spike":
							total_dmg += maxi(6, int(round(float(run_state.base_atk) * 1.35)))
							lines.append("[color=#ff66cc]Spike! 1.35x piercing DMG.[/color]")
						"mend":
							run_state.hp = mini(run_state.max_hp, run_state.hp + 10)
							run_state.player_block += 4
							lines.append("[color=#ff66cc]Mend! +10 HP (%d/%d) & +4 block.[/color]" % [run_state.hp, run_state.max_hp])
						"arc":
							total_dmg += maxi(4, int(round(float(run_state.base_atk) * 1.1)))
							aoe_dmg += 4
							lines.append("[color=#ff66cc]Arc! 1.1x DMG & +4 AoE splash.[/color]")
						"bash":
							total_dmg += maxi(5, int(round(float(run_state.base_atk) * 1.3)))
							run_state.player_block += 6
							lines.append("[color=#ff66cc]Bash! 1.3x DMG & +6 block.[/color]")
						"lash":
							total_dmg += maxi(3, int(round(float(run_state.base_atk) * 0.85)))
							mult *= 1.2
							lines.append("[color=#ff66cc]Lash! 0.85x DMG & 1.2x chain boost.[/color]")
						"burn":
							total_dmg += run_state.base_atk + 2
							apply_hex = true
							lines.append("[color=#ff66cc]Burn! ATK+2 DMG & Hex applied.[/color]")
						"ward":
							run_state.player_block += 14
							run_state.player_parry_active = true
							lines.append("[color=#ff66cc]Ward! +14 block & wider F-parry window.[/color]")
						"leech":
							total_dmg += maxi(4, int(round(float(run_state.base_atk) * 0.9)))
							run_state.hp = mini(run_state.max_hp, run_state.hp + 8)
							lines.append("[color=#ff66cc]Leech! 0.9x DMG & +8 HP (%d/%d).[/color]" % [run_state.hp, run_state.max_hp])
						"rend":
							if run_state.hp <= 3:
								return {"ok": false, "bad": true, "lines": ["Not enough HP for rend!"]}
							run_state.hp -= 3
							total_dmg += maxi(6, int(round(float(run_state.base_atk) * 1.4)))
							lines.append("[color=#ff66cc]Rend! -3 HP -> 1.4x DMG![/color]")
						"nova":
							aoe_dmg += maxi(6, int(round(float(run_state.base_atk) * 1.2)))
							lines.append("[color=#ff66cc]Nova! 1.2x AoE DMG across all foes.[/color]")
				else:
					return {"ok": false, "bad": true, "silent": true, "lines": []}

		stage_target_idx.append(st_target)
		stage_dmg.append(total_dmg - dmg_before)
		stage_stun.append(apply_stun)
		stage_hex.append(apply_hex)
		any_stun = any_stun or apply_stun
		any_hex = any_hex or apply_hex

	apply_stun = any_stun
	apply_hex = any_hex
	if not stage_verbs.is_empty():
		var last_v: String = stage_verbs[stage_verbs.size() - 1]
		if last_v == str(run_state.last_combat_verb) and last_v != "use":
			run_state.verb_repeat_streak = int(run_state.verb_repeat_streak) + 1
			run_state.command_memory[last_v] = true
			if int(run_state.verb_repeat_streak) >= 2:
				mult *= 0.35
				run_state.hp = maxi(0, int(run_state.hp) - 3)
				lines.append("[color=red]OVERUSED '%s' (-65%% DMG, -3 HP recoil).[/color]" % last_v)
			else:
				mult *= 0.65
				lines.append("[color=orange]STALE '%s' (-35%% DMG, flagged in memory).[/color]" % last_v)
		else:
			run_state.verb_repeat_streak = 0
		run_state.last_combat_verb = last_v

	# 3-stage pipe bonus
	if segs.size() == 3 and run_state.has_passive_tag("pipe_3stage_25"):
		mult *= 1.25

	var final_dmg := int(round(float(total_dmg) * mult))
	var final_aoe := int(round(float(aoe_dmg) * mult))
	var total_dealt := 0

	if not run_state.combat_enemies.is_empty():
		total_dealt = _apply_multi_enemy_damage(run_state, db, e, segs, stage_verbs, stage_targets, stage_target_idx, stage_dmg, stage_stun, stage_hex, mult, final_aoe, lines)
	else:
		# Enemy Tactical Counters
		if e.tactical_rule_id == "bait_and_punish" and segs.size() == 1 and stage_verbs[0] == "atk":
			final_dmg = 0
			run_state.hp = maxi(0, run_state.hp - 4)
			lines.append("[color=red]Fluffy Rabbit countered unpiped atk! 0 DMG & -4 HP.[/color]")
		elif e.tactical_rule_id == "pipe_armor" and final_dmg > 0 and not stage_verbs.has("void"):
			var hardened: bool = int(run_state.enemy_hp) <= int(ceil(float(e.max_hp) * 0.5))
			var req_stages := 3 if hardened else 2
			if segs.size() < req_stages:
				final_dmg = 0
				if hardened:
					lines.append("[color=red]Static Hound Pipe Armor HARDENED (<=50%% HP)! 0 DMG (needs 3 '|' stages or 'void').[/color]")
				else:
					lines.append("[color=red]Static Hound Pipe Armor! 0 DMG (use 2+ '|' stages).[/color]")
		elif e.tactical_rule_id == "wire_cut_lock" and not run_state.boss_wire_order.is_empty():
			if stage_targets == run_state.boss_wire_order:
				final_dmg += 20
				lines.append("[color=lime]WIRE ORDER CRACKED! +20 bonus DMG![/color]")
				run_state.roll_boss_twist(e)
			else:
				final_dmg = int(floor(float(final_dmg) * 0.5))
				lines.append("[color=yellow]Armor resisted (wrong wire order).[/color]")
		var legacy_hit := final_dmg + final_aoe
		if legacy_hit > 0:
			var was_alive_legacy: bool = int(run_state.enemy_hp) > 0
			run_state.enemy_hp = maxi(0, run_state.enemy_hp - legacy_hit)
			total_dealt = legacy_hit
			lines.append("[color=aqua]Dealt %d DMG to %s (%d/%d HP).[/color]" % [legacy_hit, e.display_name_key, run_state.enemy_hp, e.max_hp])
			if was_alive_legacy and run_state.enemy_hp <= 0:
				lines.append("[color=lime][KILLED] %s![/color]" % e.display_name_key)

	if run_state.enemy_hp <= 0:
		_on_enemy_defeated(run_state, room, e, lines)

	return {"ok": true, "lines": lines, "dmg_dealt": total_dealt}

## Resolves per-stage targets, applies each enemy's own tactical rule, then
## deals damage / stun / hex to the right enemies. Returns total damage dealt.
static func _apply_multi_enemy_damage(run_state: Node, db, e: EnemyData, segs: Array, stage_verbs: Array[String], stage_targets: Array[String], stage_target_idx: Array[int], stage_dmg: Array[int], stage_stun: Array[bool], stage_hex: Array[bool], mult: float, final_aoe: int, lines: Array[String]) -> int:
	var alive: Array[int] = run_state.get_alive_enemy_indices()
	if alive.is_empty():
		run_state.sync_legacy_enemy_fields()
		return 0
	var n: int = run_state.combat_enemies.size()

	# A stage without its own target inherits the nearest earlier explicit
	# target, else the first explicit target in the pipe, else the first alive enemy.
	var first_explicit := -1
	for t in stage_target_idx:
		if t >= 0:
			first_explicit = t
			break
	var resolved: Array[int] = []
	var last_explicit := -1
	for t in stage_target_idx:
		if t >= 0:
			last_explicit = t
		var pick := t if t >= 0 else (last_explicit if last_explicit >= 0 else first_explicit)
		if pick < 0 or pick >= n or int(run_state.combat_enemies[pick].get("hp", 0)) <= 0:
			pick = alive[0]
		resolved.append(pick)

	var raw_by_target := {}
	var stun_targets := {}
	var hex_targets := {}
	var order: Array[int] = []
	for i in range(resolved.size()):
		var ti: int = resolved[i]
		if not raw_by_target.has(ti):
			raw_by_target[ti] = 0
			order.append(ti)
		raw_by_target[ti] = int(raw_by_target[ti]) + stage_dmg[i]
		if stage_stun[i]:
			stun_targets[ti] = true
		if stage_hex[i]:
			hex_targets[ti] = true

	var final_by_target := {}
	for ti in order:
		final_by_target[ti] = int(round(float(raw_by_target[ti]) * mult))

	# Enemy tactical counters: each rule belongs to the enemy that owns it.
	if segs.size() == 1 and not stage_verbs.is_empty() and stage_verbs[0] == "atk" and not resolved.is_empty():
		var rt: int = resolved[0]
		var rce: Dictionary = run_state.combat_enemies[rt]
		if _enemy_rule_of(db, rce) == "bait_and_punish" and int(rce.get("hp", 0)) > 0 and int(rce.get("stun_turns", 0)) <= 0:
			final_by_target[rt] = 0
			run_state.hp = maxi(0, run_state.hp - 4)
			lines.append("[color=red]%s countered unpiped atk! 0 DMG & -4 HP.[/color]" % str(rce.get("name", "Fluffy Rabbit")))
	for ti in order:
		var tce: Dictionary = run_state.combat_enemies[ti]
		if _enemy_rule_of(db, tce) == "pipe_armor" and int(final_by_target[ti]) > 0 and not stage_verbs.has("void"):
			var hardened: bool = int(tce.get("hp", 0)) <= int(ceil(float(tce.get("max_hp", 1)) * 0.5))
			var req_stages := 3 if hardened else 2
			if segs.size() < req_stages:
				final_by_target[ti] = 0
				if hardened:
					lines.append("[color=red]Static Hound Pipe Armor HARDENED (<=50%% HP)! 0 DMG (needs 3 '|' stages or 'void').[/color]")
				else:
					lines.append("[color=red]Static Hound Pipe Armor! 0 DMG (use 2+ '|' stages).[/color]")
	if e != null and e.tactical_rule_id == "wire_cut_lock" and not run_state.boss_wire_order.is_empty():
		if stage_targets == run_state.boss_wire_order:
			final_by_target[order[0]] = int(final_by_target[order[0]]) + 20
			lines.append("[color=lime]WIRE ORDER CRACKED! +20 bonus DMG![/color]")
			run_state.roll_boss_twist(e)
		else:
			for ti in order:
				final_by_target[ti] = int(floor(float(final_by_target[ti]) * 0.5))
			lines.append("[color=yellow]Armor resisted (wrong wire order).[/color]")

	var cur_room: RoomData = run_state.get_current_room()
	var is_boss_room := cur_room != null and (cur_room.room_type == RoomData.RoomType.BOSS or cur_room.room_type == RoomData.RoomType.FINAL_BOSS)
	var total_dealt := 0
	for ti in order:
		var ce: Dictionary = run_state.combat_enemies[ti]
		var dmg := int(final_by_target[ti])
		var code := str(ce.get("code", str(ti + 1)))
		if dmg > 0 and int(ce.get("hp", 0)) > 0:
			ce["hp"] = maxi(0, int(ce.get("hp", 0)) - dmg)
			total_dealt += dmg
			lines.append("[color=aqua]Dealt %d DMG to [%s] %s (%d/%d HP).[/color]" % [dmg, code, str(ce.get("name", "")), int(ce["hp"]), int(ce.get("max_hp", 0))])
			if int(ce["hp"]) <= 0:
				lines.append("[color=lime][KILLED] [%s] %s![/color]" % [code, str(ce.get("name", ""))])
		if stun_targets.has(ti) and int(ce.get("hp", 0)) > 0:
			if is_boss_room:
				if int(ce.get("stun_turns", 0)) > 0 or int(ce.get("stun_immune_turns", 0)) > 0:
					lines.append("[color=yellow][%s] %s resists stun (recovering)![/color]" % [code, str(ce.get("name", ""))])
				else:
					ce["stun_turns"] = 1
					ce["stun_immune_turns"] = 2
					ce["atk"] = maxi(1, int(ce.get("atk", 1)) - 1)
			else:
				ce["stun_turns"] = int(ce.get("stun_turns", 0)) + 1
				ce["atk"] = maxi(1, int(ce.get("atk", 1)) - 2)
		if hex_targets.has(ti) and int(ce.get("hp", 0)) > 0:
			ce["hex_turns"] = 3
	if final_aoe > 0:
		for idx in run_state.get_alive_enemy_indices():
			var ce2: Dictionary = run_state.combat_enemies[idx]
			ce2["hp"] = maxi(0, int(ce2.get("hp", 0)) - final_aoe)
			total_dealt += final_aoe
			lines.append("[color=aqua]AoE %d DMG to [%s] %s (%d/%d HP).[/color]" % [final_aoe, str(ce2.get("code", str(idx + 1))), str(ce2.get("name", "")), int(ce2["hp"]), int(ce2.get("max_hp", 0))])
			if int(ce2["hp"]) <= 0:
				lines.append("[color=lime][KILLED] [%s] %s![/color]" % [str(ce2.get("code", str(idx + 1))), str(ce2.get("name", ""))])
	run_state.sync_legacy_enemy_fields()
	return total_dealt

## Bomb used as a standalone `use bmb [target]` during a real fight
## (the pickup itself is consumed by RunState.use_pickup before this call).
static func apply_bomb_in_combat(run_state: Node, target_token: String = "") -> Dictionary:
	var room: RoomData = run_state.get_current_room()
	if room == null or room.completed:
		return {"lines": [], "dmg_dealt": 0}
	if not (room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS):
		return {"lines": [], "dmg_dealt": 0}
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	var lines: Array[String] = []
	var dealt := 0
	const BOMB_DMG := 30
	if not run_state.combat_enemies.is_empty():
		var alive: Array[int] = run_state.get_alive_enemy_indices()
		if alive.is_empty():
			return {"lines": [], "dmg_dealt": 0}
		var ti: int = alive[0]
		var tok := target_token.strip_edges().to_lower()
		for ci in range(run_state.combat_enemies.size()):
			var ce0: Dictionary = run_state.combat_enemies[ci]
			if (str(ce0.get("code", "")).to_lower() == tok or tok == str(ci + 1)) and int(ce0.get("hp", 0)) > 0:
				ti = ci
				break
		var ce: Dictionary = run_state.combat_enemies[ti]
		ce["hp"] = maxi(0, int(ce.get("hp", 0)) - BOMB_DMG)
		dealt = BOMB_DMG
		var code := str(ce.get("code", str(ti + 1)))
		lines.append("[color=aqua]Bomb hit [%s] %s for %d DMG (%d/%d HP).[/color]" % [code, str(ce.get("name", "")), BOMB_DMG, int(ce["hp"]), int(ce.get("max_hp", 0))])
		if int(ce["hp"]) <= 0:
			lines.append("[color=lime][KILLED] [%s] %s![/color]" % [code, str(ce.get("name", ""))])
		run_state.sync_legacy_enemy_fields()
	elif e != null and int(run_state.enemy_hp) > 0:
		run_state.enemy_hp = maxi(0, int(run_state.enemy_hp) - BOMB_DMG)
		dealt = BOMB_DMG
		lines.append("[color=aqua]Bomb hit %s for %d DMG (%d/%d HP).[/color]" % [e.display_name_key, BOMB_DMG, run_state.enemy_hp, e.max_hp])
	if e != null and run_state.enemy_hp <= 0 and not room.completed:
		_on_enemy_defeated(run_state, room, e, lines)
	return {"lines": lines, "dmg_dealt": dealt}

## Resolves the whole enemy turn at once: every attack lands as a normal hit.
## The terminal plays the same three phases one attack at a time instead
## (begin_enemy_turn -> resolve_enemy_attack per attacker -> finish_enemy_turn)
## so the player can parry each strike with the tablet.
static func end_turn(run_state: Node) -> Array[String]:
	var lines: Array[String] = []
	var phase := begin_enemy_turn(run_state)
	for l in phase["lines"]:
		lines.append(str(l))
	for idx in phase["attackers"]:
		for l in resolve_enemy_attack(run_state, int(idx), ParryTiming.OUTCOME_HIT)["lines"]:
			lines.append(str(l))
	for l in finish_enemy_turn(run_state, phase):
		lines.append(l)
	return lines

static func _is_fight_room(room: RoomData) -> bool:
	return room != null and (room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS)

## Enemy turn, phase 1: hex ticks and stuns.
## Returns {"mode": "idle"|"noncombat"|"combat", "lines": [...], "attackers": [enemy index...],
## "wide_parry": bool}. Index -1 means the legacy single enemy (no combat_enemies list).
static func begin_enemy_turn(run_state: Node) -> Dictionary:
	var lines: Array[String] = []
	var attackers: Array[int] = []
	var res := {"mode": "combat", "lines": lines, "attackers": attackers, "wide_parry": bool(run_state.player_parry_active)}
	var room: RoomData = run_state.get_current_room()
	if room == null or room.completed:
		res["mode"] = "idle"
		return res
	if not _is_fight_room(room):
		res["mode"] = "noncombat"
		return res
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	if not run_state.combat_enemies.is_empty():
		var hex_dmg := 7 if run_state.inventory_codes.has("hexmod") else 5
		for idx in range(run_state.combat_enemies.size()):
			var ce: Dictionary = run_state.combat_enemies[idx]
			if int(ce.get("hp", 0)) <= 0:
				continue
			if int(ce.get("hex_turns", 0)) > 0:
				ce["hex_turns"] = int(ce["hex_turns"]) - 1
				ce["hp"] = maxi(0, int(ce["hp"]) - hex_dmg)
				lines.append("[color=#ff66cc]Hex dealt %d DMG to %d) %s (%d HP).[/color]" % [hex_dmg, idx + 1, str(ce.get("name", "")), int(ce["hp"])])
				if int(ce["hp"]) <= 0:
					lines.append("[color=lime][KILLED] [%s] %s![/color]" % [str(ce.get("code", str(idx + 1))), str(ce.get("name", ""))])
					continue
			if int(ce.get("stun_immune_turns", 0)) > 0:
				ce["stun_immune_turns"] = int(ce["stun_immune_turns"]) - 1
			if int(ce.get("stun_turns", 0)) > 0:
				ce["stun_turns"] = int(ce["stun_turns"]) - 1
				lines.append("[color=yellow]%d) %s is stunned and skips attack![/color]" % [idx + 1, str(ce.get("name", ""))])
				continue
			attackers.append(idx)
	elif e != null and run_state.enemy_hp > 0:
		attackers.append(-1)
	return res

## Enemy id of attacker `idx` (see begin_enemy_turn), for animation and timing.
static func attacker_enemy_id(run_state: Node, idx: int) -> String:
	if idx >= 0 and idx < run_state.combat_enemies.size():
		return str(run_state.combat_enemies[idx].get("id", ""))
	var room: RoomData = run_state.get_current_room()
	return room.enemy_id if room != null else ""

## Enemy turn, phase 2: one attack. outcome is ParryTiming.OUTCOME_HIT (normal damage) or
## OUTCOME_PARRY (deflected by the tablet, 0 DMG). Returns {"lines", "taken", "killed",
## "broke_tablet": this strike smashed the tablet}.
static func resolve_enemy_attack(run_state: Node, idx: int, outcome: String) -> Dictionary:
	var lines: Array[String] = []
	var res := {"lines": lines, "taken": 0, "killed": false, "broke_tablet": false}
	var room: RoomData = run_state.get_current_room()
	if room == null:
		return res
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	var parried := (outcome == ParryTiming.OUTCOME_PARRY)

	if idx >= 0:
		if idx >= run_state.combat_enemies.size():
			return res
		var ce: Dictionary = run_state.combat_enemies[idx]
		if int(ce.get("hp", 0)) <= 0:
			return res
		var ce_name := str(ce.get("name", ""))
		if parried:
			run_state.parry_char_debt += ParryTiming.PARRY_CHAR_COST
			if run_state.tablet_broken:
				lines.append("[color=aqua]PARRY! %s rips your paper instead of you (0 DMG).[/color]" % ce_name)
			else:
				lines.append("[color=aqua]PARRY! %d) %s's attack bounces off your tablet (0 DMG).[/color]" % [idx + 1, ce_name])
		else:
			var incoming: int = int(ce.get("atk", 5))
			if run_state.has_passive_tag("flat_dr_2"):
				incoming = maxi(0, incoming - 2)
			if run_state.shield_active:
				incoming = int(floor(float(incoming) * 0.4))
				run_state.shield_active = false
			var blocked := mini(incoming, run_state.player_block)
			run_state.player_block = maxi(0, run_state.player_block - blocked)
			var taken := incoming - blocked
			run_state.hp = maxi(0, run_state.hp - taken)
			res["taken"] = taken
			lines.append("[color=red]%d) %s attacks for %d DMG (blocked %d) -> HP %d/%d[/color]" % [idx + 1, ce_name, taken, blocked, run_state.hp, run_state.max_hp])
			if run_state.has_passive_tag("reflect_5") and taken > 0:
				var was_alive_r := int(ce.get("hp", 0)) > 0
				ce["hp"] = maxi(0, int(ce["hp"]) - 5)
				lines.append("[color=orange]Rust Thorns reflected 5 DMG (%d HP).[/color]" % int(ce["hp"]))
				if was_alive_r and int(ce["hp"]) <= 0:
					res["killed"] = true
					lines.append("[color=lime][KILLED] [%s] %s![/color]" % [str(ce.get("code", str(idx + 1))), ce_name])
		_break_tablet_if_trap(run_state, room, ce_name, res)
		run_state.sync_legacy_enemy_fields()
		return res

	# Legacy single enemy (no combat_enemies list)
	if e == null or run_state.enemy_hp <= 0:
		return res
	if parried:
		run_state.parry_char_debt += ParryTiming.PARRY_CHAR_COST
		lines.append("[color=aqua]PARRY! %s's attack bounces off your tablet (0 DMG).[/color]" % e.display_name_key)
		return res
	var incoming_l: int = run_state.get_effective_enemy_atk(e)
	if run_state.has_passive_tag("flat_dr_2"):
		incoming_l = maxi(0, incoming_l - 2)
	if run_state.shield_active:
		incoming_l = int(floor(float(incoming_l) * 0.4))
		run_state.shield_active = false
	var blocked_l := mini(incoming_l, run_state.player_block)
	run_state.player_block = maxi(0, run_state.player_block - blocked_l)
	var taken_l := incoming_l - blocked_l
	run_state.hp = maxi(0, run_state.hp - taken_l)
	res["taken"] = taken_l
	lines.append("[color=red]%s attacks for %d DMG (blocked %d) -> HP %d/%d[/color]" % [e.display_name_key, taken_l, blocked_l, run_state.hp, run_state.max_hp])
	return res

## The trap room: the first strike smashes the tablet, parried or not.
static func _break_tablet_if_trap(run_state: Node, room: RoomData, enemy_name: String, res: Dictionary) -> void:
	if not room.breaks_tablet or run_state.tablet_broken:
		return
	run_state.tablet_broken = true
	res["broke_tablet"] = true
	res["lines"].append("[color=red]CRACK! %s smashed your tablet to pieces![/color]" % enemy_name)

## The reward for parrying every attack of the enemy turn: one two-handed tablet smash that
## hits every living enemy (stunned ones too) for ParryTiming.counter_damage.
## Returns {"lines", "dmg": damage per enemy, "hits": number of enemies hit}.
static func resolve_group_counter(run_state: Node) -> Dictionary:
	var lines: Array[String] = []
	var dmg := ParryTiming.counter_damage(run_state.base_atk)
	var res := {"lines": lines, "dmg": dmg, "hits": 0}
	var room: RoomData = run_state.get_current_room()
	if room == null:
		return res
	if run_state.combat_enemies.is_empty():
		# Legacy single enemy (no combat_enemies list)
		var db := _get_game_db(run_state)
		var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
		if e == null or run_state.enemy_hp <= 0:
			return res
		run_state.enemy_hp = maxi(0, run_state.enemy_hp - dmg)
		res["hits"] = 1
		lines.append("[color=aqua]COUNTER! Tablet smash hits %s for %d DMG (%d HP).[/color]" % [e.display_name_key, dmg, run_state.enemy_hp])
		return res
	for idx in range(run_state.combat_enemies.size()):
		var ce: Dictionary = run_state.combat_enemies[idx]
		if int(ce.get("hp", 0)) <= 0:
			continue
		ce["hp"] = maxi(0, int(ce["hp"]) - dmg)
		res["hits"] = int(res["hits"]) + 1
		lines.append("[color=aqua]COUNTER! Tablet smash hits %d) %s for %d DMG (%d HP).[/color]" % [idx + 1, str(ce.get("name", "")), dmg, int(ce["hp"])])
		if int(ce["hp"]) <= 0:
			lines.append("[color=lime][KILLED] [%s] %s![/color]" % [str(ce.get("code", str(idx + 1))), str(ce.get("name", ""))])
	run_state.sync_legacy_enemy_fields()
	return res

## Enemy turn, phase 3: deaths, end-of-turn enemy rules and the next player turn.
static func finish_enemy_turn(run_state: Node, phase: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var mode := str(phase.get("mode", "combat"))
	if mode == "idle":
		for n in run_state.begin_player_turn():
			lines.append(n)
		lines.append("[color=yellow]Turn ended (%s).[/color]" % run_state.end_turn_keyword)
		return lines
	if mode == "noncombat":
		lines.append("[color=yellow]Turn ended (%s).[/color]" % run_state.end_turn_keyword)
		for n in run_state.begin_player_turn():
			lines.append(n)
		return lines

	var room: RoomData = run_state.get_current_room()
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if (db != null and room != null) else null
	run_state.player_parry_active = false
	if not run_state.combat_enemies.is_empty():
		run_state.sync_legacy_enemy_fields()
	if run_state.enemy_hp <= 0 and e != null and room != null and not room.completed:
		_on_enemy_defeated(run_state, room, e, lines)

	if e != null and run_state.enemy_hp > 0:
		if _any_alive_with_rule(run_state, db, e, "buffer_shrink"):
			run_state.char_limit_override = 18
			lines.append("[color=yellow]Syntax Leech shrank char limit to 18! (def to clear)[/color]")
		if e.tactical_rule_id == "forbidden_key":
			run_state.roll_boss_twist(e)
			lines.append("[color=yellow]Null Auditor banned char: '%s'[/color]" % run_state.boss_banned_char)

	if run_state.hp <= 0:
		run_state.last_loop_outcome = "defeat"
		lines.append("[color=red][SIGNAL LOST][/color]")
		return lines

	if room != null and room.completed:
		run_state.parry_char_debt = 0 # the fight is over, nothing to pay for
	for n in run_state.begin_player_turn():
		lines.append(n)
	return lines

static func _on_enemy_defeated(run_state: Node, room: RoomData, e: EnemyData, lines: Array[String]) -> void:
	room.completed = true
	run_state.char_limit_override = 0
	if run_state.tablet_broken:
		run_state.tablet_broken = false
		lines.append("[color=aqua]You tape the tablet back together. It boots. Barely.[/color]")
	var base_coins := e.money_drop
	if not run_state.combat_enemies.is_empty():
		base_coins = 0
		for ce in run_state.combat_enemies:
			base_coins += int(ce.get("coins", 5))
	var coins := base_coins + (3 if run_state.has_passive_tag("bonus_coins_3") else 0)
	run_state.add_pickup("coins", coins)
	lines.append("[color=lime]Victory! +%d coins.[/color]" % coins)
	if run_state.has_passive_tag("kill_heal_8"):
		run_state.hp = mini(run_state.max_hp, run_state.hp + 8)
		lines.append("[color=lime]Vamp Drain: +8 HP (%d/%d).[/color]" % [run_state.hp, run_state.max_hp])
	# Command module drop from enemies
	var drop_chance := 1.0 if (room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS) else 0.55
	if randf() < drop_chance:
		var cmd_mods := ["swpmod", "brkmod", "drnmod", "prymod", "hexmod", "bldmod", "ovdmod", "mhlmod"]
		var missing: Array[String] = []
		for cm in cmd_mods:
			if not run_state.inventory_codes.has(cm):
				missing.append(cm)
		if not missing.is_empty():
			var picked: String = missing[randi() % missing.size()]
			run_state.add_item(picked)
			lines.append("[color=magenta]+dropped item: %s[/color]" % picked)
	if not run_state.has_method("mark_info_shown_once") or run_state.mark_info_shown_once("hint_enter_next"):
		lines.append("[color=gray]Type enter next to advance.[/color]")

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

static func _handle_loot_chest(run_state: Node, room: RoomData, pick_arg: String = "") -> Dictionary:
	room.completed = true
	room.event_resolved = true
	var lines: Array[String] = []
	var chosen_code := ""
	if not room.draft_item_ids.is_empty():
		var idx := 0
		if pick_arg.is_valid_int():
			idx = clampi(pick_arg.to_int() - 1, 0, room.draft_item_ids.size() - 1)
		elif not pick_arg.is_empty():
			for i in range(room.draft_item_ids.size()):
				if room.draft_item_ids[i].to_lower() == pick_arg.to_lower():
					idx = i
					break
		chosen_code = room.draft_item_ids[idx]
		if run_state.add_item(chosen_code):
			lines.append("[color=lime]Drafted item (%d/3): %s[/color]" % [idx + 1, chosen_code])
	else:
		for item_code in room.reward_item_ids:
			if run_state.add_item(item_code):
				lines.append("[color=lime]Looted item: %s[/color]" % item_code)
	for p_code in room.reward_pickup_ids:
		if run_state.add_pickup(p_code, 1):
			lines.append("[color=lime]Looted pickup: %s[/color]" % p_code)
	run_state.add_pickup("coins", 8)
	if not run_state.has_method("mark_info_shown_once") or run_state.mark_info_shown_once("hint_enter_next"):
		lines.append("[color=lime]Looted 8 coins. Type enter next to advance.[/color]")
	else:
		lines.append("[color=lime]Looted 8 coins.[/color]")
	return {"ok": true, "free_action": true, "lines": lines}

static func _handle_event_glitch(run_state: Node, room: RoomData, arg: String) -> Dictionary:
	if room.completed:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=gray]Terminal glitch already resolved. Type enter next.[/color]"]}
	match arg.strip_edges().to_lower():
		"1", "hp", "limit":
			if run_state.hp <= 15:
				return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=red]Not enough HP to bleed safely (need >15 HP).[/color]"]}
			run_state.hp -= 15
			run_state.char_limit += 3
			room.completed = true
			room.event_resolved = true
			return {"ok": true, "free_action": true, "lines": ["[color=#ff66cc]GLITCH ACCEPTED: -15 HP -> char_limit permanently increased to %d![/color]" % run_state.char_limit, "[color=gray]Type enter next to advance.[/color]"]}
		"2", "coins", "atk":
			if run_state.money < 10:
				return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=red]Need 10 coins (have %d).[/color]" % run_state.money]}
			run_state.money -= 10
			run_state.base_atk += 2
			room.completed = true
			room.event_resolved = true
			return {"ok": true, "free_action": true, "lines": ["[color=#ff66cc]GLITCH ACCEPTED: -10 coins -> base ATK permanently increased to %d![/color]" % run_state.base_atk, "[color=gray]Type enter next to advance.[/color]"]}
		"3", "skip", "leave":
			room.completed = true
			room.event_resolved = true
			return {"ok": true, "free_action": true, "lines": ["[color=gray]You unplug safely. Type enter next to advance.[/color]"]}
		_:
			return {"ok": false, "bad": false, "free_action": true, "lines": ["Usage: glitch <1|2|3> (1=-15HP/+3 char_limit, 2=-10c/+2 ATK, 3=skip)."]}

static func _handle_event_mystery(run_state: Node, room: RoomData, arg: String) -> Dictionary:
	if room.completed:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=gray]Mystery object already resolved. Type enter next.[/color]"]}
	match arg.strip_edges().to_lower():
		"1", "inspect":
			var clue_key := "mystery_f%d_r%d" % [room.floor_index, room.room_index]
			run_state.record_story_clue(clue_key)
			room.completed = true
			room.event_resolved = true
			return {"ok": true, "free_action": true, "lines": ["[color=aqua]INSPECTED: You decode a serial number etched inside the casing. [CLUE SAVED: %s] (Total clues: %d)[/color]" % [clue_key, run_state.story_clues.size()], "[color=gray]Type enter next to advance.[/color]"]}
		"2", "touch":
			room.completed = true
			room.event_resolved = true
			if (room.floor_index + room.room_index + run_state.loop_count) % 2 == 0:
				run_state.hp = mini(run_state.max_hp, run_state.hp + 20)
				run_state.add_pickup("coins", 6)
				return {"ok": true, "free_action": true, "lines": ["[color=lime]WARM PULSE: +20 HP and +6 coins! Type enter next to advance.[/color]"]}
			run_state.hp = maxi(1, run_state.hp - 8)
			run_state.base_atk += 1
			return {"ok": true, "free_action": true, "lines": ["[color=yellow]STATIC SHOCK: -8 HP, but your terminal hums (+1 base ATK). Type enter next.[/color]"]}
		"3", "ignore", "leave":
			room.completed = true
			room.event_resolved = true
			return {"ok": true, "free_action": true, "lines": ["[color=gray]You leave the casing untouched. Type enter next to advance.[/color]"]}
		_:
			return {"ok": false, "bad": false, "free_action": true, "lines": ["Usage: mystery <1|2|3> (1=inspect for clue, 2=touch, 3=ignore)."]}

static func _handle_answer_room(run_state: Node, room: RoomData, arg: String) -> Dictionary:
	var choice := arg.strip_edges().to_lower()
	match choice:
		"1", "truth", "boss", "fight":
			# Check BEFORE recording this answer, otherwise the call itself counts
			# toward the clue requirement and 1 clue always unlocks the boss.
			if run_state.can_unlock_final_boss():
				run_state.record_phone_answer("endgame_call", "truth")
				room.completed = true
				room.event_resolved = true
				run_state.enter_room(1)
				var out: Array[String] = ["[color=lime]PHONE ACCEPTED: Your gathered clues unlock the final lock![/color]"]
				out.append_array(describe_room(run_state))
				return {"ok": true, "transition": true, "dest_label": "FINAL FINAL BOSS", "lines": out}
			return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=yellow]STATIC ON THE LINE: You need at least 2 persistent clues from NPC meetups/mystery objects (have %d). Type #answer leave to return to your Flat and loop stronger.[/color]" % run_state.story_clues.size()]}
		"2", "leave", "flat", "home":
			run_state.record_phone_answer("endgame_call", "leave")
			run_state.last_loop_outcome = "left_stronger"
			run_state.base_atk += 1
			room.completed = true
			return {"ok": true, "open_flat": true, "lines": ["[color=aqua]You hang up and step back into your Flat (+1 persistent ATK).[/color]"]}
		_:
			return {"ok": false, "bad": false, "free_action": true, "lines": ["Usage: #answer <1/truth | 2/leave>"]}

static func _handle_shop_buy(run_state: Node, room: RoomData, arg: String) -> Dictionary:
	if arg.is_empty():
		var shop_lines := format_shop_list(run_state)
		shop_lines.append("[color=yellow]Usage: buy <1-%d|code>[/color]" % maxi(1, run_state.shop_stock.size()))
		return {"ok": false, "bad": true, "lines": shop_lines}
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
	room.completed = true
	if room.room_type == RoomData.RoomType.ANSWER_ROOM and not room.event_resolved:
		return {"ok": false, "bad": false, "lines": ["[color=yellow]Answer the phone first: #answer truth or #answer leave.[/color]"]}
	if not room.open_exits.is_empty():
		var next_idx: int = room.open_exits[0]
		run_state.enter_room(next_idx)
		var next_room: RoomData = run_state.get_current_room()
		var launch_door_boss := (next_room != null and next_room.room_type == RoomData.RoomType.BOSS and next_room.floor_index == 1 and not next_room.completed)
		var launch_bsod := (next_room != null and next_room.room_type == RoomData.RoomType.BOSS and next_room.floor_index == 2 and not next_room.completed)
		var launch_emma_boss := (next_room != null and next_room.room_type == RoomData.RoomType.FINAL_BOSS and not next_room.completed and run_state.has_method("should_trigger_emma_final_boss") and bool(run_state.should_trigger_emma_final_boss()))
		var launch_ed_merge := false
		if next_room != null and next_room.room_type == RoomData.RoomType.ACTION_DIALOG and not next_room.completed:
			if not bool(run_state.get("ed_reunited")) and not bool(run_state.get("ed_merge_ruined")):
				var has_pair_clues: bool = run_state.story_clues.has("meetup_arp") and run_state.story_clues.has("meetup_gio")
				if has_pair_clues and (next_room.character_ids.has("arp") or next_room.character_ids.has("gio")):
					next_room.character_ids = ["arp", "gio"]
					launch_ed_merge = true
		var entry_lines: Array[String] = describe_room(run_state)
		if launch_door_boss:
			entry_lines = minigame_boss_header(run_state, "door_boss")
		elif launch_bsod:
			entry_lines = minigame_boss_header(run_state, "win95_bsod")
		return {"ok": true, "transition": true, "launch_door_boss": launch_door_boss, "launch_bsod": launch_bsod, "launch_emma_boss": launch_emma_boss, "launch_ed_merge": launch_ed_merge, "dest_label": "F%d-R%d" % [run_state.current_floor, next_idx + 1], "lines": entry_lines}
	if room.room_type == RoomData.RoomType.BOSS:
		if run_state.current_floor == 1:
			run_state.generate_floor(2)
			return {"ok": true, "transition": true, "dest_label": "FLOOR 2", "lines": describe_room(run_state)}
		if run_state.current_floor == 2:
			run_state.generate_floor(3)
			return {"ok": true, "transition": true, "dest_label": "ANSWER ROOM", "lines": describe_room(run_state)}
	if room.room_type == RoomData.RoomType.FINAL_BOSS:
		run_state.last_loop_outcome = "final_boss_victory"
		return {
			"ok": true,
			"open_flat": true,
			"lines": [
				"[color=lime]  DEMO COMPLETE — PARABOLAN DUST v0.1.1 [/color]",
				"[color=aqua]You cleared the Final Boss! Wishlist & share if you enjoyed the demo.[/color]",
				"[color=yellow]Returning to your Small Flat — step out the Front Door when you're ready.[/color]"
			]
		}
	return {"ok": false, "bad": false, "lines": ["No exits available."]}

const PROP_INSPECT_CATALOG: Dictionary = {
	"classic_laptop": {"name": "laptop", "desc": "Warm plastic shell. The fan whirs softly, cursor blinking on a blank prompt."},
	"binder_notebook": {"name": "binder", "desc": "Dog-eared ringed binder. Half the pages are covered in crossed-out commands."},
	"korean_fire_extinguisher_01": {"name": "extinguisher", "desc": "Dented red cylinder. The inspection tag expired years ago."},
	"wetfloorsign_01": {"name": "sign", "desc": "Yellow caution A-frame. The floor around it is bone dry."},
	"barrel_01": {"name": "barrel", "desc": "Rusted oil drum. Something sloshes inside when you tap the rim."},
	"korean_public_payphone_01": {"name": "payphone", "desc": "Wall-mounted payphone. Lifting the receiver plays a slow dial tone."},
	"desk_lamp_arm_01": {"name": "lamp", "desc": "Gooseneck desk lamp. Its bulb buzzes at the edge of hearing."},
	"cashregister_01": {"name": "register", "desc": "Old mechanical register. The drawer is jammed shut with yellowed receipts."},
	"treasure_chest": {"name": "chest", "desc": "Heavy banded chest. Someone already pried the brass clasp loose."},
	"brass_blowtorch": {"name": "torch", "desc": "Tarnished brass blowtorch. Still smells faintly of kerosene."},
	"medical_box": {"name": "medbox", "desc": "White tin first-aid box. Mostly empty gauze wrappers inside."},
	"metal_toolbox": {"name": "toolbox", "desc": "Scratched red toolbox. Rattles with bent wrenches and loose screws."},
	"vintage_radio_transceiver": {"name": "radio", "desc": "Steel transceiver. The needle drifts between static and a muffled voice."},
	"old_gas_mask": {"name": "mask", "desc": "Cracked rubber gas mask. One glass lens is fogged from the inside."},
	"stick_grenade": {"name": "grenade", "desc": "Inert wooden-handled grenade. The cap is rusted solid."},
	"crowbar_01": {"name": "crowbar", "desc": "Chipped iron crowbar leaning against the wall. Paint flakes on the tip."},
	"security_camera_01": {"name": "camera", "desc": "Swivel ceiling camera. Its tiny red LED blinks once when you look up."},
	"can_rusted": {"name": "can", "desc": "Label-less tin can. Edges orange with rust."},
	"television_01": {"name": "tv", "desc": "Boxy CRT television. Faint snow drifts across the curved glass."},
	"russian_food_cans_01": {"name": "tins", "desc": "Stacked ration tins. The printed dates have rubbed completely off."},
	"metal_office_desk": {"name": "desk", "desc": "Cold steel office desk. Keys and coffee rings scarred into the laminate."},
	"woodentable_01": {"name": "table", "desc": "Wobbly wooden table. One leg is shimmed with a folded flyer."},
	"schoolchair_01": {"name": "chair", "desc": "Scuffed plastic chair. Someone scratched tally marks under the seat."},
	"woodenchair_01": {"name": "stool", "desc": "Creaky wooden chair tucked slightly askew."},
	"potted_plant_01": {"name": "fern", "desc": "Dusty potted fern. The soil is dry, yet the leaves are bright green."},
	"potted_plant_02": {"name": "plant", "desc": "Overgrown corner plant pushing against the baseboard."},
	"steel_frame_shelves_01": {"name": "shelves", "desc": "Wire shelving rack lined with unlabeled cardboard boxes."},
	"standing_chalkboard_01": {"name": "chalkboard", "desc": "Chalkboard wiped almost clean. Only half a diagram remains."},
	"wall_clock": {"name": "clock", "desc": "Plastic wall clock. The second hand twitches in place without advancing."},
	"trashbag": {"name": "trashbag", "desc": "Tied black garbage bag. Light as paper when nudged."},
	"wooden_bookshelf_worn": {"name": "bookshelf", "desc": "Sagging wooden bookshelf packed with blank-spined manuals."},
	"wooden_crate_01": {"name": "crate", "desc": "Slatted shipping crate stamped with a faded floor number."},
	"fern_02": {"name": "fronds", "desc": "Wild indoor fern thriving in fluorescent hum."},
	"moss_01": {"name": "moss", "desc": "Damp patch of moss creeping across the floorboards."},
	"rock_moss_set_01": {"name": "stone", "desc": "Moss-crusted chunk of concrete wedged against the wall."},
	"root_cluster_01": {"name": "roots", "desc": "Tangled dry roots pushing up from beneath the tile."},
	"weed_plant_02": {"name": "weed", "desc": "Stubborn little weed sprouting out of a floor crack."},
	"mounted_fluorescent_lights": {"name": "tube", "desc": "Flickering fluorescent fixture humming at 60Hz."},
	"flat/alarm_clock_01": {"name": "alarm", "desc": "Plastic alarm clock frozen at 03:17. No batteries inside."},
	"flat/classicnightstand_01": {"name": "nightstand", "desc": "Scuffed bedside stand. Its single drawer slides with a dry scrape."},
	"flat/drawer_cabinet": {"name": "cabinet", "desc": "Tall drawer cabinet smelling faintly of dust and rubbing alcohol."},
	"flat/electric_stove": {"name": "stove", "desc": "Unplugged electric stove. One coil is still slightly warm."},
	"flat/hanging_picture_frame_01": {"name": "frame", "desc": "Crooked picture frame holding a sun-bleached blank photo."},
	"flat/metal_trash_can": {"name": "bin", "desc": "Dented steel trash can stuffed with crumpled receipts."},
	"flat/modern_ceiling_lamp_01": {"name": "ceilinglamp", "desc": "Low-hanging dome lamp casting a pale circle below."},
	"flat/modern_coffee_table_01": {"name": "coffeetable", "desc": "Low glass-and-wood table covered in faint ring stains."},
	"flat/painted_wooden_cabinet": {"name": "cupboard", "desc": "Chipped painted cupboard with a loose brass latch."},
	"flat/pot_enamel_01": {"name": "pot", "desc": "Chipped enamel pot sitting empty on its side."},
	"flat/power_box_01": {"name": "breaker", "desc": "Steel breaker box. A hand-written sticker reads 'DO NOT FLIP'."},
	"flat/sofa_02": {"name": "sofa", "desc": "Sagged fabric sofa with a spring poking through the cushion."},
	"flat/vintage_day_bed": {"name": "daybed", "desc": "Narrow iron daybed stripped down to bare ticking."},
	"kaykit_dungeon/banner_red": {"name": "banner", "desc": "Faded crimson banner hanging stiffly from an iron rod."},
	"kaykit_dungeon/bottle_a_labeled_green": {"name": "greenbottle", "desc": "Thick green glass bottle with a smudged apothecary label."},
	"kaykit_dungeon/bottle_b_brown": {"name": "brownbottle", "desc": "Amber glass bottle. Something bitter still coats the bottom."},
	"kaykit_dungeon/candle_lit": {"name": "candle", "desc": "Stubby wax candle burning with a steady, smokeless flame."},
	"kaykit_dungeon/candle_triple": {"name": "candelabra", "desc": "Three-branched candle holder dripping tallow onto the floor."},
	"kaykit_dungeon/crates_stacked": {"name": "crates", "desc": "Stacked supply crates bound with frayed twine."},
	"kaykit_dungeon/keg_decorated": {"name": "keg", "desc": "Iron-hooped wooden keg stenciled with a faded cross."},
	"kaykit_dungeon/rubble_half": {"name": "rubble", "desc": "Broken plaster and brick chunks from a collapsed partition."},
	"kaykit_dungeon/table_medium_broken": {"name": "brokentable", "desc": "Split wooden table held together by old duct tape."},
	"kaykit_dungeon/torch_mounted": {"name": "torchwall", "desc": "Wall-mounted iron sconce smelling of old pitch."},
}

static func get_prop_display_name(prop_id: String) -> String:
	var key := prop_id.strip_edges().to_lower()
	if PROP_INSPECT_CATALOG.has(key):
		return str(PROP_INSPECT_CATALOG[key]["name"])
	var tail := key.get_file()
	for suffix in ["_01", "_02", "_03", "_decorated", "_medium", "_large", "_small", "_a", "_b"]:
		if tail.ends_with(suffix):
			tail = tail.left(tail.length() - suffix.length())
	var parts := tail.split("_", false)
	if not parts.is_empty():
		return parts[0]
	return key if not key.is_empty() else "object"

static func get_prop_description(prop_id: String) -> String:
	var key := prop_id.strip_edges().to_lower()
	if PROP_INSPECT_CATALOG.has(key):
		return str(PROP_INSPECT_CATALOG[key]["desc"])
	return "Quiet fixture left behind in the hall. Faint static hums near it."

static func _make_inspect_code(dname: String, used_codes: Dictionary) -> String:
	var clean := dname.strip_edges().to_lower()
	if clean.is_empty():
		clean = "obj"
	for ln in range(2, clean.length() + 1):
		var cand := clean.left(ln)
		if not used_codes.has(cand):
			used_codes[cand] = true
			return cand
	var suffix := 2
	while used_codes.has("%s%d" % [clean.left(2), suffix]):
		suffix += 1
	var fallback := "%s%d" % [clean.left(2), suffix]
	used_codes[fallback] = true
	return fallback

static func get_room_inspect_entries(room: RoomData) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var used_names: Dictionary = {}
	var used_codes: Dictionary = {"n": true}
	for cid in room.character_ids:
		var cname := str(cid).strip_edges().to_lower()
		used_names[cname] = 1
		var code := _make_inspect_code(cname, used_codes)
		entries.append({"code": code, "id": str(cid), "name": cname, "kind": "npc"})
	var seen_props: Dictionary = {}
	for p in room.prop_placements:
		var pid := str(p.get("prop_id", "")).strip_edges()
		if not pid.is_empty() and not seen_props.has(pid):
			seen_props[pid] = true
			var base_name := get_prop_display_name(pid)
			var unique_name := base_name
			if used_names.has(base_name):
				var n := int(used_names[base_name]) + 1
				used_names[base_name] = n
				unique_name = "%s%d" % [base_name, n]
			else:
				used_names[base_name] = 1
			var pcode := _make_inspect_code(unique_name, used_codes)
			entries.append({"code": pcode, "id": pid, "name": unique_name, "kind": "prop"})
	if room.completed and not room.enemy_id.is_empty():
		var bcode := _make_inspect_code("body", used_codes)
		entries.append({"code": bcode, "id": room.enemy_id, "name": "body", "kind": "corpse"})
	entries.append({"code": "n", "id": "note", "name": "note", "kind": "note"})
	return entries

static func format_shop_list(run_state: Node) -> Array[String]:
	var out: Array[String] = []
	out.append("[color=aqua]SHOP (Coins: %d)[/color]" % run_state.money)
	out.append("[color=gray]buy <1-%d|code> | examine <code> | enter next[/color]" % maxi(1, run_state.shop_stock.size()))
	for idx in range(run_state.shop_stock.size()):
		var slot: Dictionary = run_state.shop_stock[idx]
		var tag := "[color=gray][SOLD][/color]" if bool(slot.get("sold", false)) else "[color=#ffd54f]%dc[/color]" % int(slot.get("price", 0))
		out.append("  %d) [b]%s[/b] - %s (%s)" % [idx + 1, str(slot.get("code", "")), str(slot.get("label", "")), tag])
	return out

static func _handle_look(run_state: Node, room: RoomData) -> Dictionary:
	var lines: Array[String] = []
	var entries := get_room_inspect_entries(room)
	if room != null and room.room_type == RoomData.RoomType.SHOP:
		lines.append_array(format_shop_list(run_state))

	if not room.character_ids.is_empty():
		var npc_labels: Array[String] = []
		for cid in room.character_ids:
			var st: Dictionary = run_state.get_npc_state(cid)
			npc_labels.append(str(st.get("name", cid)))
		lines.append("[color=aqua]Present: %s[/color]" % ", ".join(npc_labels))

	var colored_targets: Array[String] = []
	for e in entries:
		var code := str(e["code"])
		var tid := str(e["id"])
		var dname := str(e.get("name", tid))
		var label := "[%s] %s" % [code, dname]
		if run_state.has_inspected_target(room, tid):
			colored_targets.append("[color=#6ee7b7]%s[/color]" % label)
		else:
			colored_targets.append("[color=#ffd54f]%s[/color]" % label)
	lines.append("[color=gray]Inspectable:[/color] %s" % ", ".join(colored_targets))
	return {"ok": true, "free_action": true, "lines": lines}

static func _handle_inspect(run_state: Node, room: RoomData, target: String) -> Dictionary:
	var norm := target.strip_edges().to_lower()
	if norm.is_empty():
		return _handle_look(run_state, room)

	var entries := get_room_inspect_entries(room)
	var resolved_id := ""
	var resolved_name := ""
	for e in entries:
		if norm == str(e["code"]).to_lower() or norm == str(e.get("name", "")).to_lower() or norm == str(e["id"]).to_lower():
			resolved_id = str(e["id"])
			resolved_name = str(e.get("name", resolved_id))
			break
	if resolved_id.is_empty():
		for e in entries:
			var ename := str(e.get("name", "")).to_lower()
			var eid := str(e["id"]).to_lower()
			if ename.begins_with(norm) or eid.begins_with(norm):
				resolved_id = str(e["id"])
				resolved_name = str(e.get("name", resolved_id))
				break
	if not resolved_id.is_empty():
		norm = resolved_id.to_lower()

	# Check defeated enemy body in cleared fight/boss rooms
	if room.completed and not room.enemy_id.is_empty() and norm in ["body", "corpse", room.enemy_id.to_lower()]:
		var gdb := run_state.get_tree().root.get_node_or_null("GameDB") if run_state != null and run_state.is_inside_tree() else null
		var en: EnemyData = gdb.get_enemy_by_id_or_tag(room.enemy_id) if gdb != null else null
		var ename: String = en.display_name_key if en != null else room.enemy_id
		var erule: String = en.rule_description_key if en != null else "Fallen combatant."
		run_state.mark_inspected_target(room, room.enemy_id)
		return {"ok": true, "free_action": true, "lines": [
			"[color=aqua][INSPECT body][/color] %s (Defeated) — %s" % [ename, erule],
			"[color=gray]Its motionless remains lie on the floor.[/color]",
		]}

	# Check NPCs in this room
	for cid in room.character_ids:
		var st: Dictionary = run_state.get_npc_state(cid)
		if norm == cid.to_lower() or norm == str(st.get("name", "")).to_lower():
			var npc_desc := "Standing quietly in the room."
			match cid.to_lower():
				"arp":
					npc_desc = "Worn coat, eyes on the doorway."
				"gio":
					npc_desc = "Hands in pockets, watching every latch."
				"emma":
					npc_desc = "Holding a folded note, staring at your screen."
				"meowbert", "nyanbert":
					npc_desc = "Leaning over the counter, claws tapping the glass."
			var att_val := int(st.get("attitude", 0))
			var mood_line := ""
			if att_val <= -1:
				mood_line = " Looks tense around you."
			elif att_val >= 2:
				mood_line = " Seems to trust you."
			return {"ok": true, "free_action": true, "lines": [
				"[color=aqua][INSPECT %s][/color] %s%s" % [str(st.get("name", cid)), npc_desc, mood_line]
			]}

	# Check room note or props
	var prop_found := (norm == "note" or norm == "clue" or norm == "wall")
	for p in room.prop_placements:
		if str(p.get("prop_id", "")).to_lower() == norm:
			prop_found = true
			break

	if not prop_found:
		return {"ok": false, "bad": false, "free_action": true, "silent": true, "lines": []}

	var out: Array[String] = []
	if norm == "note" or norm == "clue" or norm == "wall":
		if run_state.has_inspected_target(room, "note"):
			return {"ok": true, "free_action": true, "lines": ["[color=gray]You already read this note.[/color]"]}
		var hint: Dictionary = run_state.get_next_fight_note_hint(room) if run_state.has_method("get_next_fight_note_hint") else {"cmd": "$foc | $atk", "text": "Pipes break armor."}
		var hint_cmd := str(hint.get("cmd", ""))
		var hint_text := str(hint.get("text", ""))
		if not hint_cmd.is_empty() and run_state.has_method("register_discovered_command"):
			run_state.register_discovered_command(hint_cmd)
		if run_state.has_method("mark_info_shown_once") and not run_state.mark_info_shown_once("note:" + hint_text):
			out.append("[color=gray]Nothing new on the note.[/color]")
		else:
			out.append("[color=aqua][INSPECT note][/color] \"%s\"" % hint_text)
		run_state.mark_inspected_target(room, "note")
	else:
		var shown_name := resolved_name if not resolved_name.is_empty() else get_prop_display_name(norm)
		out.append("[color=aqua][INSPECT %s][/color] %s" % [shown_name, get_prop_description(norm)])
		if run_state.has_method("get_prop_unique_command"):
			var uc: Dictionary = run_state.get_prop_unique_command(room, norm)
			if not uc.is_empty():
				var ucmd := str(uc.get("cmd", ""))
				if not ucmd.is_empty() and run_state.has_method("register_discovered_command"):
					run_state.register_discovered_command(ucmd)
				out.append("[color=#ff66cc][b]%s[/b][/color] — %s" % [ucmd, str(uc.get("desc", ""))])

	if not run_state.has_inspected_target(room, norm):
		var med_props := ["medical_box", "flat/drawer_cabinet", "flat/painted_wooden_cabinet", "flat/classicnightstand_01", "kaykit_dungeon/crates_stacked", "treasure_chest"]
		if norm in med_props:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("med_%d_%d_%s" % [room.floor_index, room.room_index, norm])
			if norm == "medical_box" or rng.randf() < 0.6:
				run_state.add_pickup("med", 1)
				out.append("[color=lime]Found a Medkit (+25 HP) inside! (use med)[/color]")
	if not run_state.has_inspected_target(room, "__bonus__"):
		run_state.mark_inspected_target(room, "__bonus__")
		run_state.add_pickup("coins", 2)
		out.append("[color=lime]Found 2 stray coins tucked behind it! (Coins: %d)[/color]" % run_state.money)
	var is_active_fight := (not room.completed and (room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS))
	if is_active_fight and not bool(run_state.get("inspect_bonus_used_in_room")):
		run_state.inspect_bonus_used_in_room = true
		run_state.turn_chars_remaining += 3
		out.append("[color=lime]+3 chars this turn.[/color]")
	run_state.mark_inspected_target(room, norm)
	return {"ok": true, "free_action": true, "lines": out}

static func _handle_search(run_state: Node, room: RoomData) -> Dictionary:
	if room == null:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["Nothing to search here."]}
	if run_state.has_inspected_target(room, "__search__"):
		return {"ok": true, "free_action": true, "lines": ["[color=gray]You already searched this room. Nothing else turns up.[/color]"]}
	run_state.mark_inspected_target(room, "__search__")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("search_%d_%d" % [room.floor_index, room.room_index])
	var has_medbox := false
	for p in room.prop_placements:
		if str(p.get("prop_id", "")).to_lower() == "medical_box":
			has_medbox = true
			break
	var med_qty := 2 if (has_medbox or room.room_type == RoomData.RoomType.ACTION_CHEST or room.room_type == RoomData.RoomType.BOSS) else 1
	run_state.add_pickup("med", med_qty)
	var coins := rng.randi_range(2, 5)
	run_state.add_pickup("coins", coins)
	var search_lines: Array[String] = [
		"[color=lime][SEARCH] Scoured the corners: +%dx Medkit (+25 HP) and +%d coins![/color]" % [med_qty, coins],
	]
	if not run_state.has_method("mark_info_shown_once") or run_state.mark_info_shown_once("hint_use_med"):
		search_lines.append("[color=gray]Type use med to heal anytime.[/color]")
	return {"ok": true, "free_action": true, "lines": search_lines}

static func get_npc_dialog_choices(npc_id: String) -> Array[Dictionary]:
	match npc_id:
		"arp":
			return [
				{"id": "1", "label": "Yeah. I'm looking for it too."},
				{"id": "2", "label": "Anything I should watch out for ahead?"},
				{"id": "3", "label": "Do you have anything to spare?"},
			]
		"emma":
			return [
				{"id": "1", "label": "Go away. I'm not coming home."},
				{"id": "2", "label": "Tell me how to survive these halls."},
				{"id": "3", "label": "Do you have any supplies?"},
			]
		"gio":
			return [
				{"id": "1", "label": "I hear you. Stay a second."},
				{"id": "2", "label": "Got any advice for what's ahead?"},
				{"id": "3", "label": "Can you spare anything?"},
			]
		_:
			return [
				{"id": "1", "label": "Tell me more."},
				{"id": "2", "label": "What's ahead?"},
				{"id": "3", "label": "Can you spare anything?"},
			]

static func _is_talkable_enemy(enemy_id: String) -> bool:
	return enemy_id in ["fluffy_rabbit", "static_hound", "syntax_leech"]

static func _handle_fight_talk(run_state: Node, room: RoomData) -> Dictionary:
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	if e == null:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["No one here to talk to."]}
	if room.breaks_tablet:
		var why := "%s can't read your handwriting." if run_state.tablet_broken else "%s isn't listening. It's staring at your tablet."
		return {"ok": true, "free_action": true, "lines": ["[color=yellow]%s[/color]" % (why % e.display_name_key)]}
	if e.is_boss or not _is_talkable_enemy(e.id):
		return {"ok": true, "free_action": true, "lines": ["[color=yellow]%s refuses to listen.[/color]" % e.display_name]}
	var lines: Array[String] = [
		"[color=aqua]%s pauses, watching you...[/color]" % e.display_name,
		"  1) Step back and let %s leave." % e.display_name,
		"  2) Stay ready.",
	]
	return {"ok": true, "free_action": true, "lines": lines}

static func _handle_fight_reply(run_state: Node, room: RoomData, choice_arg: String) -> Dictionary:
	var db := _get_game_db(run_state)
	var e: EnemyData = db.enemies.get(room.enemy_id, null) if db != null else null
	if e == null or e.is_boss or room.breaks_tablet or not _is_talkable_enemy(e.id):
		return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=yellow]It won't listen.[/color]"]}
	var ch := choice_arg.strip_edges().to_lower()
	if ch == "1" or ch == "spare" or ch == "leave":
		room.completed = true
		run_state.char_limit_override = 0
		run_state.enemy_hp = 0
		run_state.combat_enemies.clear()
		var reward := maxi(2, e.reward_coins / 2)
		run_state.add_pickup("coins", reward)
		run_state.record_story_clue("spared_" + e.id)
		return {"ok": true, "free_action": true, "lines": [
			"[color=lime]%s lowers its guard and slips away into the corridor.[/color]" % e.display_name,
			"[color=yellow]+%d coins | Type enter next[/color]" % reward,
		]}
	elif ch == "2" or ch == "fight" or ch == "hold":
		return {"ok": true, "free_action": true, "lines": ["[color=yellow]You keep your guard up.[/color]"]}
	return _handle_fight_talk(run_state, room)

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
		var max_slot := maxi(1, run_state.shop_stock.size())
		if int(run_state.loop_count) >= 2:
			lines.append("[color=aqua]%s:[/color] 'Back on the slab again? That chalky static behind the glass smells nice, sure, but there's actual air outside. buy <1-%d|code> or enter next.'" % [npc_name, max_slot])
		else:
			lines.append("[color=aqua]%s:[/color] 'Everything down here runs on thirty characters at a time. Stock up with buy <1-%d|code>, or enter next.'" % [npc_name, max_slot])
		lines.append_array(format_shop_list(run_state))
		return {"ok": true, "free_action": true, "lines": lines}

	if sc >= 2:
		match npc_id:
			"arp":
				lines.append("[color=aqua]Arp:[/color] 'I found a boot print in the dust that fits my left shoe, except the heel isn't worn down from pacing. He's close. Please don't tell her.'")
			"emma":
				lines.append("[color=aqua]Emma:[/color] 'You're just like him. Running down corridors that loop back on themselves so nobody can knock on your door.'")
			"gio":
				lines.append("[color=aqua]Gio:[/color] 'If you run into a guy who looks like me and flinches when latches click, that's the half that stayed polite. Tell him I'm sorry I left him holding the coat.'")
			_:
				lines.append("[color=aqua]%s:[/color] 'You keep coming back.'" % npc_name)
	elif sc == 1:
		match npc_id:
			"arp":
				lines.append("[color=aqua]Arp:[/color] 'She packed me a thermos before sending me down here. Lukewarm tap water. I still drank it so she wouldn't ask why it was still heavy.'")
			"emma":
				lines.append("[color=aqua]Emma:[/color] 'I left three notes on the kitchen table and you didn't even flip the hallway switch. You think this dusty maze is safer than talking to me?'")
			"gio":
				lines.append("[color=aqua]Gio:[/color] 'Every time I step through a doorway I check my pocket for keys to a house I don't live in anymore. That's on me. Should've walked out ten years ago.'")
			_:
				lines.append("[color=aqua]%s:[/color] 'You came back.'" % npc_name)
	else:
		match npc_id:
			"arp":
				lines.append("[color=aqua]Arp:[/color] 'Shh. Don't type so loud, the ceiling vents carry keystrokes. Have you seen a guy in my exact coat? Faster than me. Doesn't apologize to furniture.'")
			"emma":
				lines.append("[color=aqua]Emma:[/color] 'There you are. Your fingers are freezing from that little green screen. Come home. Dinner's still in the microwave.'")
			"gio":
				lines.append("[color=aqua]Gio:[/color] 'Keep your cursor moving. Stand still in Nowhere for ten seconds and the wallpaper starts remembering your real name.'")
			_:
				lines.append("[color=aqua]%s:[/color] 'The halls shift, but people remember.'" % npc_name)

	if room.completed:
		lines.append("[color=gray]Type look or enter next.[/color]")
	else:
		for ch_opt in get_npc_dialog_choices(npc_id):
			lines.append("  %s) %s" % [str(ch_opt["id"]), str(ch_opt["label"])])
	return {"ok": true, "free_action": true, "lines": lines}

static func _handle_dialog_reply(run_state: Node, room: RoomData, choice_arg: String) -> Dictionary:
	if room.room_type != RoomData.RoomType.ACTION_DIALOG:
		return {"ok": false, "bad": true, "lines": ["No active dialog here."]}
	if room.completed:
		return {"ok": false, "bad": false, "free_action": true, "lines": ["[color=gray]Dialog already settled. Type enter next.[/color]"]}

	var npc_id: String = room.character_ids[0] if not room.character_ids.is_empty() else "arp"
	var choice := choice_arg.strip_edges().to_lower()
	if choice.is_empty():
		return _handle_dialog_talk(run_state, room)

	var lines: Array[String] = []
	match choice:
		"1", "story", "trust":
			var st: Dictionary = run_state.record_npc_choice(npc_id, "story", 1, "")
			run_state.record_story_clue("meetup_" + npc_id)
			run_state.mark_dialogue_read("dlg_%s_story" % npc_id)
			room.completed = true
			match npc_id:
				"arp":
					lines.append("[color=aqua]Arp:[/color] 'People think Parabolan Dust erases you from others. It doesn't. It just shaves a few letters off your own memory until thirty characters is all you can hold.'")
					if run_state.story_clues.has("meetup_gio") and not bool(run_state.get("ed_reunited")):
						lines.append("[color=#5a7a62](That coat matches Gio's. If they end up in the same hall, maybe let them talk...)[/color]")
				"emma":
					run_state.emma_rejections += 1
					lines.append("[color=aqua]Emma:[/color] 'Fine. Lock the screen between us again. I'll wait until the battery dies.'")
					lines.append("[color=gray]Emma turns and leaves the room.[/color]")
				"gio":
					lines.append("[color=aqua]Gio:[/color] 'Yeah, well, tell Arp to stop apologizing for her. Every time you swallow a word to keep the peace, Nowhere prints another hallway.'")
					if run_state.story_clues.has("meetup_arp") and not bool(run_state.get("ed_reunited")):
						lines.append("[color=#5a7a62](Arp was looking for him. Next hall they share, stay quiet and watch...)[/color]")
			lines.append("[color=lime]%s remembers that.[/color]" % str(st["name"]))
		"2", "info", "code":
			var code_hint := ""
			var code_sense := ""
			var pool: Array[Dictionary] = []
			for uc in run_state.run_unique_commands:
				pool.append({"cmd": str(uc.get("cmd", "")), "sense": str(uc.get("desc", ""))})
			pool.append_array([
				{"cmd": "pry", "sense": "throws a hit right back"},
				{"cmd": "drn", "sense": "pulls a little warmth back from a strike"},
				{"cmd": "hex", "sense": "leaves static clinging to whatever it touches"},
				{"cmd": "ovd", "sense": "borrows extra typing space now, squeezes next turn"},
				{"cmd": "bld", "sense": "trades your own health to hit the whole room"},
				{"cmd": "mhl", "sense": "patches you up, though anything nearby might feel it too"},
			])
			var picked_cmd: Dictionary = run_state.get_next_undiscovered_command(pool)
			if not picked_cmd.is_empty():
				code_hint = str(picked_cmd.get("cmd", ""))
				code_sense = str(picked_cmd.get("desc", ""))
			if code_hint.is_empty():
				code_hint = "help"
				code_sense = "you've already uncovered every trick I know — check help if you need a refresher"
			var st: Dictionary = run_state.record_npc_choice(npc_id, "info", 0, code_hint)
			run_state.record_story_clue("code_" + npc_id)
			run_state.mark_dialogue_read("dlg_%s_info" % npc_id)
			if run_state.has_method("register_discovered_command"):
				run_state.register_discovered_command(code_hint)
			room.completed = true
			lines.append("[color=aqua]%s:[/color] 'Try [color=#ff66cc][b]%s[/b][/color] — it %s.'" % [str(st["name"]), code_hint, code_sense])
		"3", "supplies", "coins":
			var att_delta := 0 if npc_id == "arp" else -1
			var st: Dictionary = run_state.record_npc_choice(npc_id, "supplies", att_delta, "")
			run_state.add_pickup("coins", 8)
			room.completed = true
			match npc_id:
				"arp":
					lines.append("[color=aqua]Arp:[/color] 'Here, take these. I don't need much anyway.'")
				"emma":
					lines.append("[color=aqua]Emma:[/color] 'Always taking, never staying. Fine. Spend it well.'")
				"gio":
					lines.append("[color=aqua]Gio:[/color] 'Yeah, sure, empty my pockets. Just don't waste it.'")
			lines.append("[color=yellow]+8 coins (Total: %d)[/color]" % run_state.money)
		_:
			return {"ok": false, "bad": false, "free_action": true, "lines": ["Usage: reply <1|2|3> (or talk)."]}

	lines.append("[color=gray]Type look, inspect <target>, or enter next.[/color]")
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
		RoomData.RoomType.EVENT_GLITCH: return "TERMINAL GLITCH"
		RoomData.RoomType.EVENT_MYSTERY: return "MYSTERY OBJECT"
		RoomData.RoomType.ANSWER_ROOM: return "ANSWER ROOM"
		RoomData.RoomType.FINAL_BOSS: return "FINAL FINAL BOSS"
		_: return "ROOM"
