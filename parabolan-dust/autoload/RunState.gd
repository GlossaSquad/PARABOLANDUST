extends Node

signal tablet_back_changed()

const ItemData = preload("res://scripts/data/ItemData.gd")
const RoomData = preload("res://scripts/data/RoomData.gd")
const PropPlacementGenerator = preload("res://scripts/systems/PropPlacementGenerator.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")
const ParryTiming = preload("res://scripts/systems/ParryTiming.gd")

const SAVE_PATH := "user://save_profile.json"
const TUTORIAL_MARKER_PATH := "user://tutorial_machine.json"
const STANDALONE_SAVE_PATH := "user://parabolan_player_save.json"
const STANDALONE_TUTORIAL_MARKER_PATH := "user://parabolan_player_tutorial.json"
const INSTALL_MANIFEST_NAME := "install_manifest.json"
const SAVE_SCHEMA_VERSION := 2
const TABLET_BREAKER_HP_MULT := 1.5 ## sturdy enough to outlive the player's first turn and strike

var _cached_install_id: String = ""
var _install_id_checked: bool = false

func _get_save_path() -> String:
	return STANDALONE_SAVE_PATH if OS.has_feature("standalone") else SAVE_PATH

func _get_tutorial_marker_path() -> String:
	return STANDALONE_TUTORIAL_MARKER_PATH if OS.has_feature("standalone") else TUTORIAL_MARKER_PATH

func get_install_id() -> String:
	if _install_id_checked:
		return _cached_install_id
	_install_id_checked = true
	var candidates: Array[String] = []
	var exe_dir := OS.get_executable_path().get_base_dir()
	if not exe_dir.is_empty():
		candidates.append(exe_dir.path_join(INSTALL_MANIFEST_NAME))
	candidates.append("user://" + INSTALL_MANIFEST_NAME)
	for path in candidates:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			if f != null:
				var raw := f.get_as_text()
				f.close()
				var parsed = JSON.parse_string(raw)
				if typeof(parsed) == TYPE_DICTIONARY:
					var iid := str((parsed as Dictionary).get("install_id", "")).strip_edges()
					if not iid.is_empty():
						_cached_install_id = iid
						return _cached_install_id
	return ""

func _is_save_owned_by_this_install(pd: Dictionary, cur_machine_id: String = "") -> bool:
	var cur_mid := cur_machine_id.strip_edges() if not cur_machine_id.strip_edges().is_empty() else get_machine_fingerprint()
	var saved_owner := str(pd.get("save_machine_id", "")).strip_edges()
	if not saved_owner.is_empty() and not cur_mid.is_empty() and saved_owner != cur_mid:
		return false
	var cur_iid := get_install_id()
	if not cur_iid.is_empty():
		var saved_iid := str(pd.get("install_id", "")).strip_edges()
		if saved_iid != cur_iid:
			return false
	return true

func _write_json_atomic(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := abs_path + ".bak"
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(abs_path, abs_bak)
	return DirAccess.rename_absolute(abs_tmp, abs_path) == OK

func _read_json_with_backup(path: String) -> Dictionary:
	for p in [path, path + ".bak"]:
		if FileAccess.file_exists(p):
			var f := FileAccess.open(p, FileAccess.READ)
			if f != null:
				var raw := f.get_as_text()
				f.close()
				var parsed = JSON.parse_string(raw)
				if typeof(parsed) == TYPE_DICTIONARY:
					return parsed as Dictionary
	return {}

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
var coffee: int = 100 # 0..100; drains per room, <=30 reduces char limit by 4 until you brew coffee in the flat
var loop_count: int = 1
var last_loop_outcome: String = "first_boot"

# Run inventory & resources
var inventory_codes: Array[String] = [] # Passive/Active/Stat items held by code
var pickup_counts: Dictionary = {} # pickup_id -> int
var money: int = 0
var custom_game_record: Dictionary = {} # Persisted "Make Your Own Game" relic, 16x16 hero/sword & beat

# Turn & Room state
var turn_action_used: bool = false
var turn_chars_remaining: int = 30
var next_turn_char_debt: int = 0
var parry_char_debt: int = 0 # chars the next turn loses for tablet parries
var turn_verb_counts: Dictionary = {} # verb -> count this turn
var command_memory: Dictionary = {} # verb -> true if repeated (triggers next-turn penalty roll)
var turn_locked_verbs: Dictionary = {} # verb -> true ("command not found" this turn)
var turn_double_cost_verbs: Dictionary = {} # verb -> true (2x char cost this turn)
var clickbait_used_in_room: bool = false
var current_floor: int = 1
var current_room_idx: int = 0
var floor_rooms: Array[RoomData] = [] # Active floor's rooms (slice from all_floors)
var all_floors: Dictionary = {} # floor_idx (1, 2, 3) -> Array[RoomData] pre-generated up front
var run_seed: int = 0
var active_test_room: RoomData = null
var fast_tablet_mode: bool = false
var tutorial_completed: bool = false
var tutorial_machine_id: String = ""

# Active combat / room encounter state
var enemy_hp: int = 0
var enemy_atk_override: int = -1
var support_enemy_id: String = ""
var support_enemy_hp: int = 0
var player_block: int = 0
var shield_active: bool = false
var last_combat_verb: String = ""
var verb_repeat_streak: int = 0
var char_limit_override: int = 0
var active_used_in_room: Dictionary = {}
var fs_edits_in_room: int = 0
var inspect_bonus_used_in_room: bool = false
var boss_wire_order: Array[String] = []
var boss_banned_char: String = ""
var combat_enemies: Array[Dictionary] = []
var player_parry_active: bool = false
var tablet_broken: bool = false ## smashed in this fight: no parry, commands are written on paper (TerminalUI, PaperTerminal)
var shop_stock: Array[Dictionary] = []
var active_door_minigame: Dictionary = {}
var active_door_boss: Dictionary = {}

# Persistent story clues, phone answers & read dialogue (profile-scoped across loops)
var story_clues: Dictionary = {} # clue_id -> true
var phone_answers: Dictionary = {} # question_id -> answer_key
var read_dialogue_ids: Array[String] = []
var ed_reunited: bool = false
var ed_merge_ruined: bool = false
var emma_rejections: int = 0
var emma_calls_declined: int = 0
var emma_boss_losses: int = 0

func should_trigger_emma_final_boss() -> bool:
	return emma_rejections >= 2 or (emma_rejections >= 1 and emma_calls_declined >= 1) or ed_reunited

# Free-time zone inspection & persistent cross-floor NPC state
var inspected_rooms: Dictionary = {} # "F1-R0" -> Array[String] of inspected targets
var shown_info_keys: Dictionary = {} # info_key -> true (shown once per run)
var npc_states: Dictionary = {} # npc_id -> { name, role, attitude (-2..2), scene_count, met_floors, last_choice, choices_history, taught_codes }
var taught_battle_codes: Array[String] = []

# Per-run tablet back scratchpad & discovered commands (current writings archive at 20% opacity on new runs)
var discovered_commands: Array[String] = []
var run_unique_commands: Array[Dictionary] = []
const HELP_LIMIT_PER_RUN: int = 3
var help_uses_in_run: int = 0
var help_given_cmds: Array[String] = []
var tip_index: int = 0

const GAMEPLAY_TIPS: Array[String] = [
	"Pipe verbs with '|' (e.g. foc | atk) to multiply DMG and crack armor.",
	"Target a foe by code: brk fj1 | drn sl1.",
	"Type clear to reset Flag Jammer's verb lock.",
	"Press Alt or type @flip to check or write on the tablet back.",
	"Use 'use bmb [target]' for 30 DMG, or 'use med' to heal.",
	"Inspecting a room during combat grants +3 chars once per room.",
	"Type 'st -e' for enemy stats, 'inv' for gear, 'bios' for settings.",
]

const UNIQUE_RUN_COMMAND_POOL: Array[Dictionary] = [
	{"verb": "pulse", "cmd": "pulse", "desc": "feels like a shockwave that steadies your guard"},
	{"verb": "siphon", "cmd": "siphon", "desc": "seems to pull a little warmth back out of a hit"},
	{"verb": "surge", "cmd": "surge", "desc": "burns hot and reckless — might sting to use"},
	{"verb": "mirror", "cmd": "mirror", "desc": "shimmers like glass ready to throw a blow back"},
	{"verb": "vortex", "cmd": "vortex", "desc": "whirls wide — might catch everything in the room"},
	{"verb": "static", "cmd": "static", "desc": "crackles with a static that lingers"},
	{"verb": "void", "cmd": "void", "desc": "feels sharp enough to slip right past heavy armor"},
	{"verb": "echo", "cmd": "echo", "desc": "leaves a second strike ringing behind it"},
	{"verb": "flare", "cmd": "flare", "desc": "sears the target and boosts your next focus"},
	{"verb": "null", "cmd": "null", "desc": "erases enemy momentum and shields you slightly"},
	{"verb": "rift", "cmd": "rift", "desc": "tears across all foes in the room"},
	{"verb": "volt", "cmd": "volt", "desc": "zaps hard and shocks the target with static"},
	{"verb": "spike", "cmd": "spike", "desc": "jabs forward with heavy piercing force"},
	{"verb": "mend", "cmd": "mend", "desc": "knits your shell back together mid-fight"},
	{"verb": "arc", "cmd": "arc", "desc": "jumps between targets with a crackling spark"},
	{"verb": "bash", "cmd": "bash", "desc": "slams forward while raising your guard"},
	{"verb": "lash", "cmd": "lash", "desc": "snaps fast to amplify your next piped move"},
	{"verb": "burn", "cmd": "burn", "desc": "scorches the target with lingering heat"},
	{"verb": "ward", "cmd": "ward", "desc": "throws up a reflective barrier"},
	{"verb": "leech", "cmd": "leech", "desc": "drains vitality straight out of the target"},
	{"verb": "rend", "cmd": "rend", "desc": "tears deep at a small cost of your own blood"},
	{"verb": "nova", "cmd": "nova", "desc": "detonates across every foe in the room"},
]
var tablet_back_notes: Array[String] = [""]
var tablet_back_strokes: Array = [] # Array of Array[Vector2] freehand scratches on back of tablet
var tablet_back_archived_notes: Array[String] = []
var tablet_back_archived_strokes: Array = [] # Array of Array[Vector2] from all prior runs (rendered at 20% opacity)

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
	var am := get_tree().root.get_node_or_null("AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("info_attained")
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

func archive_current_tablet_back() -> void:
	for line in tablet_back_notes:
		var clean := str(line).strip_edges()
		if not clean.is_empty():
			tablet_back_archived_notes.append(clean)
	for st in tablet_back_strokes:
		if st is Array and not st.is_empty():
			tablet_back_archived_strokes.append(st.duplicate())
	tablet_back_notes = [""]
	tablet_back_strokes.clear()

func has_current_tablet_back_writing() -> bool:
	if not tablet_back_strokes.is_empty():
		return true
	for line in tablet_back_notes:
		if not str(line).strip_edges().is_empty():
			return true
	return false

func _apply_tablet_back_dict(d: Dictionary) -> void:
	var loaded_notes: Array = d.get("tablet_back_notes", [])
	if not loaded_notes.is_empty():
		tablet_back_notes.clear()
		for ln in loaded_notes:
			tablet_back_notes.append(str(ln))
	else:
		tablet_back_notes = [""]
	tablet_back_strokes = _deserialize_tablet_strokes(d.get("tablet_back_strokes", []))
	tablet_back_archived_notes.clear()
	for aln in d.get("tablet_back_archived_notes", []):
		var clean := str(aln).strip_edges()
		if not clean.is_empty():
			tablet_back_archived_notes.append(clean)
	tablet_back_archived_strokes = _deserialize_tablet_strokes(d.get("tablet_back_archived_strokes", []))

static func get_machine_fingerprint() -> String:
	var uid := OS.get_unique_id().strip_edges()
	if not uid.is_empty():
		return ("uid:" + uid).sha256_text()
	var parts := [
		OS.get_name(),
		OS.get_environment("COMPUTERNAME"),
		OS.get_environment("HOSTNAME"),
		OS.get_environment("USERNAME"),
		OS.get_environment("USER"),
		OS.get_processor_name(),
		str(OS.get_processor_count()),
	]
	return ("env:" + "|".join(parts)).sha256_text()

func _write_tutorial_marker(machine_id: String) -> bool:
	return _write_json_atomic(_get_tutorial_marker_path(), {
		"version": SAVE_SCHEMA_VERSION,
		"completed": true,
		"machine_id": machine_id,
		"install_id": get_install_id(),
	})

func _read_tutorial_marker() -> Dictionary:
	return _read_json_with_backup(_get_tutorial_marker_path())

func mark_tutorial_completed(machine_id: String = "", persist: bool = true) -> void:
	var mid := machine_id.strip_edges() if not machine_id.strip_edges().is_empty() else get_machine_fingerprint()
	tutorial_completed = true
	tutorial_machine_id = mid
	if persist:
		_write_tutorial_marker(mid)

func is_tutorial_completed_on_this_machine(current_machine_id: String = "") -> bool:
	var override_id := current_machine_id.strip_edges()
	var cur_id := override_id if not override_id.is_empty() else get_machine_fingerprint()
	if cur_id.is_empty():
		return false
	if tutorial_completed and tutorial_machine_id == cur_id:
		return true
	if override_id.is_empty():
		var m := _read_tutorial_marker()
		var cur_iid := get_install_id()
		var marker_iid := str(m.get("install_id", "")).strip_edges()
		var iid_ok := cur_iid.is_empty() or marker_iid == cur_iid
		if bool(m.get("completed", false)) and str(m.get("machine_id", "")) == cur_id and iid_ok:
			tutorial_completed = true
			tutorial_machine_id = cur_id
			return true
	return false

func _load_persistent_tablet_back() -> void:
	var cur_id := get_machine_fingerprint()
	var cur_iid := get_install_id()
	var marker := _read_tutorial_marker()
	var marker_iid_ok := cur_iid.is_empty() or str(marker.get("install_id", "")).strip_edges() == cur_iid
	var marker_matched := bool(marker.get("completed", false)) and str(marker.get("machine_id", "")) == cur_id and marker_iid_ok
	if marker_matched:
		tutorial_completed = true
		tutorial_machine_id = cur_id
	var pd := _read_json_with_backup(_get_save_path())
	if pd.is_empty():
		return
	if not _is_save_owned_by_this_install(pd, cur_id):
		return
	_apply_tablet_back_dict(pd)
	if not marker_matched:
		var saved_mid := str(pd.get("tutorial_machine_id", "")).strip_edges()
		var saved_done := bool(pd.get("tutorial_completed", false))
		if not saved_mid.is_empty():
			tutorial_machine_id = saved_mid
			tutorial_completed = saved_done
		elif saved_done and not cur_id.is_empty():
			tutorial_completed = true
			tutorial_machine_id = cur_id
			_write_tutorial_marker(cur_id)
	tablet_back_changed.emit()

func has_sudo() -> bool:
	var st := get_node_or_null("/root/Settings")
	if st != null and st.has_method("is_dev_sudo_unlocked") and bool(st.is_dev_sudo_unlocked()):
		return true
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
	_load_persistent_tablet_back()
	pregenerate_whole_run(hash("initial_boot_run"))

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
	coffee = 100
	char_limit = 30
	char_limit_override = 0
	inventory_codes.clear()
	pickup_counts.clear()
	money = 0
	turn_action_used = false
	turn_chars_remaining = char_limit
	next_turn_char_debt = 0
	parry_char_debt = 0
	turn_verb_counts.clear()
	command_memory.clear()
	turn_locked_verbs.clear()
	turn_double_cost_verbs.clear()
	clickbait_used_in_room = false
	shop_stock.clear()
	inspected_rooms.clear()
	shown_info_keys.clear()
	enemy_atk_override = -1
	support_enemy_id = ""
	support_enemy_hp = 0
	combat_enemies.clear()
	player_parry_active = false
	fs_edits_in_room = 0
	inspect_bonus_used_in_room = false
	if not ed_reunited:
		ed_merge_ruined = false
	active_door_minigame.clear()
	active_door_boss.clear()
	discovered_commands.clear()
	help_uses_in_run = 0
	help_given_cmds.clear()
	tip_index = 0
	if clear_npc_memory:
		tablet_back_notes = [""]
		tablet_back_strokes.clear()
		tablet_back_archived_notes.clear()
		tablet_back_archived_strokes.clear()
		npc_states.clear()
		taught_battle_codes.clear()
		story_clues.clear()
		phone_answers.clear()
		read_dialogue_ids.clear()
		loop_count = 1
		last_loop_outcome = "first_boot"
	else:
		archive_current_tablet_back()
	_ensure_npc_states()
	pregenerate_whole_run(-1)
	tablet_back_changed.emit()

func record_story_clue(clue_id: String) -> void:
	if not clue_id.is_empty():
		story_clues[clue_id] = true

func has_story_clue(clue_id: String) -> bool:
	return bool(story_clues.get(clue_id, false))

func record_phone_answer(question_id: String, answer_key: String) -> void:
	if not question_id.is_empty():
		phone_answers[question_id] = answer_key

func can_unlock_final_boss() -> bool:
	# Requires at least 2 persistent clues from NPC meetups/mystery objects OR phone answers
	return story_clues.size() >= 2 or (story_clues.size() >= 1 and phone_answers.size() >= 1)

func mark_dialogue_read(dlg_id: String) -> bool:
	if dlg_id.is_empty():
		return false
	if read_dialogue_ids.has(dlg_id):
		return false
	read_dialogue_ids.append(dlg_id)
	return true

func has_save_profile() -> bool:
	var pd := _read_json_with_backup(_get_save_path())
	if pd.is_empty():
		return false
	return _is_save_owned_by_this_install(pd)

func delete_save_profile() -> void:
	var spath := _get_save_path()
	for p in [spath, spath + ".bak", spath + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))

func save_profile() -> bool:
	var data := {
		"version": SAVE_SCHEMA_VERSION,
		"save_machine_id": get_machine_fingerprint(),
		"install_id": get_install_id(),
		"run_seed": run_seed,
		"loop_count": loop_count,
		"last_loop_outcome": last_loop_outcome,
		"current_floor": current_floor,
		"current_room_idx": current_room_idx,
		"hp": hp,
		"max_hp": max_hp,
		"base_atk": base_atk,
		"char_limit": char_limit,
		"end_turn_keyword": end_turn_keyword,
		"money": money,
		"inventory_codes": inventory_codes,
		"pickup_counts": pickup_counts,
		"npc_states": npc_states,
		"taught_battle_codes": taught_battle_codes,
		"story_clues": story_clues,
		"phone_answers": phone_answers,
		"read_dialogue_ids": read_dialogue_ids,
		"discovered_commands": discovered_commands,
		"tablet_back_notes": tablet_back_notes,
		"tablet_back_strokes": _serialize_stroke_list(tablet_back_strokes),
		"tablet_back_archived_notes": tablet_back_archived_notes,
		"tablet_back_archived_strokes": _serialize_stroke_list(tablet_back_archived_strokes),
		"fast_tablet_mode": fast_tablet_mode,
		"tutorial_completed": tutorial_completed,
		"tutorial_machine_id": tutorial_machine_id,
		"ed_reunited": ed_reunited,
		"ed_merge_ruined": ed_merge_ruined,
		"emma_rejections": emma_rejections,
		"emma_calls_declined": emma_calls_declined,
		"emma_boss_losses": emma_boss_losses,
		"custom_game_record": custom_game_record,
		"completed_rooms": _serialize_completed_rooms(),
	}
	return _write_json_atomic(_get_save_path(), data)

func load_profile() -> bool:
	var d := _read_json_with_backup(_get_save_path())
	if d.is_empty() or not _is_save_owned_by_this_install(d):
		return false
	run_seed = int(d.get("run_seed", hash("loaded_run")))
	loop_count = maxi(1, int(d.get("loop_count", 1)))
	last_loop_outcome = str(d.get("last_loop_outcome", "continue"))
	hp = clampi(int(d.get("hp", max_hp)), 1, maxi(1, int(d.get("max_hp", max_hp))))
	max_hp = maxi(1, int(d.get("max_hp", 100)))
	base_atk = maxi(1, int(d.get("base_atk", 10)))
	char_limit = maxi(10, int(d.get("char_limit", 30)))
	end_turn_keyword = str(d.get("end_turn_keyword", ";"))
	money = maxi(0, int(d.get("money", 0)))
	inventory_codes.clear()
	for c in d.get("inventory_codes", []):
		inventory_codes.append(str(c))
	pickup_counts = d.get("pickup_counts", {}).duplicate(true)
	if d.has("npc_states") and typeof(d["npc_states"]) == TYPE_DICTIONARY and not d["npc_states"].is_empty():
		npc_states = d["npc_states"].duplicate(true)
	_ensure_npc_states()
	taught_battle_codes.clear()
	for tc in d.get("taught_battle_codes", []):
		taught_battle_codes.append(str(tc))
	story_clues = d.get("story_clues", {}).duplicate(true)
	phone_answers = d.get("phone_answers", {}).duplicate(true)
	read_dialogue_ids.clear()
	for rid in d.get("read_dialogue_ids", []):
		read_dialogue_ids.append(str(rid))
	discovered_commands.clear()
	help_uses_in_run = 0
	help_given_cmds.clear()
	tip_index = 0
	for dc in d.get("discovered_commands", []):
		var sdc := str(dc).strip_edges()
		if not sdc.is_empty() and not discovered_commands.has(sdc):
			discovered_commands.append(sdc)
	_apply_tablet_back_dict(d)
	fast_tablet_mode = bool(d.get("fast_tablet_mode", false))
	ed_reunited = bool(d.get("ed_reunited", false))
	ed_merge_ruined = bool(d.get("ed_merge_ruined", false))
	if d.has("custom_game_record") and typeof(d["custom_game_record"]) == TYPE_DICTIONARY:
		custom_game_record = (d["custom_game_record"] as Dictionary).duplicate(true)
	emma_rejections = int(d.get("emma_rejections", 0))
	emma_calls_declined = int(d.get("emma_calls_declined", 0))
	emma_boss_losses = int(d.get("emma_boss_losses", 0))
	tutorial_completed = bool(d.get("tutorial_completed", false))
	tutorial_machine_id = str(d.get("tutorial_machine_id", tutorial_machine_id)).strip_edges()
	if tutorial_completed and tutorial_machine_id.is_empty():
		var cur_fp := get_machine_fingerprint()
		if not cur_fp.is_empty():
			tutorial_machine_id = cur_fp
			_write_tutorial_marker(cur_fp)
	tablet_back_changed.emit()

	pregenerate_whole_run(run_seed)
	var comp_map: Dictionary = d.get("completed_rooms", {})
	for fk in all_floors.keys():
		var rooms: Array = all_floors[fk]
		for r in rooms:
			var rkey := "F%d-R%d" % [r.floor_index, r.room_index]
			if bool(comp_map.get(rkey, false)):
				r.completed = true
				r.event_resolved = true

	var target_floor := clampi(int(d.get("current_floor", 1)), 1, 3)
	generate_floor(target_floor)
	var target_room := clampi(int(d.get("current_room_idx", 0)), 0, maxi(0, floor_rooms.size() - 1))
	enter_room(target_room)
	return true

func _serialize_completed_rooms() -> Dictionary:
	var out: Dictionary = {}
	for fk in all_floors.keys():
		for r in all_floors[fk]:
			if r.completed:
				out["F%d-R%d" % [r.floor_index, r.room_index]] = true
	return out

func _serialize_stroke_list(stroke_list: Array) -> Array:
	var out: Array = []
	for st in stroke_list:
		if st is Array:
			var pts: Array = []
			for p in st:
				if p is Vector2:
					pts.append([snappedf(p.x, 0.1), snappedf(p.y, 0.1)])
			if not pts.is_empty():
				out.append(pts)
	return out

func _serialize_tablet_strokes() -> Array:
	return _serialize_stroke_list(tablet_back_strokes)

func _deserialize_tablet_strokes(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for st in raw:
		if typeof(st) == TYPE_ARRAY:
			var pts: Array = []
			for pair in st:
				if typeof(pair) == TYPE_ARRAY and pair.size() >= 2:
					pts.append(Vector2(float(pair[0]), float(pair[1])))
			if not pts.is_empty():
				out.append(pts)
	return out

## Pre-generates ALL rooms for the entire run up front (F1: 6 rooms, F2: 7 rooms, F3: Answer + Final Boss)
## so room transitions never stall on generation.
func pregenerate_whole_run(seed_override: int = -1) -> void:
	all_floors.clear()
	var rng := RandomNumberGenerator.new()
	if seed_override >= 0:
		run_seed = seed_override
		rng.seed = run_seed
	else:
		rng.randomize()
		run_seed = int(rng.randi())
		rng.seed = run_seed

	all_floors[1] = _build_floor_rooms(1, 6, rng)
	all_floors[2] = _build_floor_rooms(2, 7, rng)
	all_floors[3] = _build_endgame_rooms(rng)
	_generate_run_unique_commands(rng)
	generate_floor(1)

func _generate_run_unique_commands(rng: RandomNumberGenerator) -> void:
	run_unique_commands.clear()
	var pool := UNIQUE_RUN_COMMAND_POOL.duplicate()
	for i in range(mini(10, pool.size())):
		var pick_idx := rng.randi_range(0, pool.size() - 1)
		run_unique_commands.append(pool[pick_idx])
		pool.remove_at(pick_idx)

func has_run_unique_command(cmd_verb: String) -> bool:
	var v := cmd_verb.strip_edges().to_lower()
	for uc in run_unique_commands:
		if str(uc.get("verb", "")) == v:
			return true
	return discovered_commands.has(v)

func get_run_unique_command_def(cmd_verb: String) -> Dictionary:
	var v := cmd_verb.strip_edges().to_lower()
	for uc in run_unique_commands:
		if str(uc.get("verb", "")) == v:
			return uc
	return {}

func get_next_undiscovered_command(extra_pool: Array[Dictionary] = []) -> Dictionary:
	for uc in run_unique_commands:
		var c := str(uc.get("cmd", "")).strip_edges()
		if not c.is_empty() and not discovered_commands.has(c):
			return {"cmd": c, "desc": str(uc.get("desc", ""))}
	for item in extra_pool:
		var c := str(item.get("cmd", "")).strip_edges()
		if not c.is_empty() and not discovered_commands.has(c):
			return {"cmd": c, "desc": str(item.get("desc", item.get("sense", "")))}
	for uc in UNIQUE_RUN_COMMAND_POOL:
		var c := str(uc.get("cmd", "")).strip_edges()
		if not c.is_empty() and not discovered_commands.has(c):
			return {"cmd": c, "desc": str(uc.get("desc", ""))}
	return {}

func consume_next_help_hint(pool: Array[Dictionary]) -> Dictionary:
	if help_uses_in_run >= HELP_LIMIT_PER_RUN:
		return {"status": "limit", "used": help_uses_in_run, "limit": HELP_LIMIT_PER_RUN}
	for item in pool:
		var c := str(item.get("cmd", "")).strip_edges()
		if c.is_empty() or discovered_commands.has(c) or help_given_cmds.has(c):
			continue
		help_given_cmds.append(c)
		help_uses_in_run += 1
		return {
			"status": "ok",
			"cmd": c,
			"desc": str(item.get("desc", "")),
			"used": help_uses_in_run,
			"limit": HELP_LIMIT_PER_RUN,
		}
	return {"status": "empty", "used": help_uses_in_run, "limit": HELP_LIMIT_PER_RUN}

func next_tip_line() -> String:
	if GAMEPLAY_TIPS.is_empty():
		return ""
	var line: String = GAMEPLAY_TIPS[tip_index % GAMEPLAY_TIPS.size()]
	tip_index += 1
	return line

func mark_info_shown_once(key: String) -> bool:
	if key.is_empty():
		return true
	if shown_info_keys.has(key):
		return false
	shown_info_keys[key] = true
	return true

func get_prop_unique_command(room: RoomData, prop_id: String) -> Dictionary:
	if room == null or run_unique_commands.is_empty():
		return {}
	var pid := prop_id.strip_edges().to_lower()
	if pid.is_empty() or pid == "note" or pid == "clue" or pid == "wall":
		return {}
	var props: Array[String] = []
	for p in room.prop_placements:
		var p_name := str(p.get("prop_id", "")).strip_edges().to_lower()
		if not p_name.is_empty() and not props.has(p_name):
			props.append(p_name)
	var idx := props.find(pid)
	if idx < 0:
		return {}
	# Guarantee commands in SPAWN (first 2 props) and pre-fight/non-combat rooms (first prop), plus 50% on other props.
	var candidate: Dictionary = {}
	var is_pre_fight_room := (
		room.room_type == RoomData.RoomType.SPAWN
		or room.room_type == RoomData.RoomType.ACTION_CHEST
		or room.room_type == RoomData.RoomType.ACTION_DIALOG
		or room.room_type == RoomData.RoomType.SHOP
		or room.room_type == RoomData.RoomType.EVENT_GLITCH
		or room.room_type == RoomData.RoomType.EVENT_MYSTERY
		or room.room_type == RoomData.RoomType.LOCKED_BONUS
	)
	if room.room_type == RoomData.RoomType.SPAWN and idx < 2:
		candidate = run_unique_commands[idx % run_unique_commands.size()]
	elif is_pre_fight_room and idx == 0:
		var h0 := absi(hash("%d_%d_%s" % [run_seed, room.room_index, pid]))
		candidate = run_unique_commands[h0 % run_unique_commands.size()]
	else:
		var h := absi(hash("%d_%d_%s" % [run_seed, room.room_index, pid]))
		if (h % 2) == 0:
			candidate = run_unique_commands[h % run_unique_commands.size()]
	if candidate.is_empty():
		return {}
	var cand_cmd := str(candidate.get("cmd", "")).strip_edges()
	if not discovered_commands.has(cand_cmd):
		return candidate
	for uc in run_unique_commands:
		var c := str(uc.get("cmd", "")).strip_edges()
		if not c.is_empty() and not discovered_commands.has(c):
			return uc
	var fallback_cmds: Array[Dictionary] = [
		{"cmd": "brk", "desc": "stuns target"},
		{"cmd": "pry", "desc": "counters next hit"},
		{"cmd": "drn", "desc": "drains HP on hit"},
		{"cmd": "hex", "desc": "lingering DoT"},
		{"cmd": "swp", "desc": "hits all enemies"},
	]
	for fc in fallback_cmds:
		var fcmd := str(fc.get("cmd", ""))
		if not discovered_commands.has(fcmd):
			return fc
	return {}

func get_next_fight_note_hint(room: RoomData) -> Dictionary:
	var floor_rooms: Array = all_floors.get(current_floor, [])
	var start_idx: int = room.room_index + 1 if room != null else current_room_idx + 1
	for i in range(start_idx, floor_rooms.size()):
		var r: RoomData = floor_rooms[i] as RoomData
		if r != null and not r.completed and (r.room_type == RoomData.RoomType.ACTION_FIGHT or r.room_type == RoomData.RoomType.BOSS or r.room_type == RoomData.RoomType.FINAL_BOSS):
			match r.enemy_id:
				"fluffy_rabbit":
					return {"cmd": "foc | atk", "text": "You sense something jumpy ahead — a plain swing feels risky. Chaining 'foc | atk' might break its poise, or maybe 'talk' could calm it."}
				"static_hound":
					return {"cmd": "foc | atk", "text": "Something heavy waits ahead; a lone strike might bounce off. Chaining with 'foc | atk' feels right — or try 'talk'."}
				"syntax_leech":
					return {"cmd": "def", "text": "The air ahead feels cramped, like something gnaws at your words. Guarding with 'def' might clear your head, or try 'talk'."}
				"flag_jammer":
					return {"cmd": "brk", "text": "Something ahead seems to mimic and jam repeated words. Mixing in 'brk' or clearing the buffer with 'clear' might slip past it."}
				"rhythm_phantom":
					return {"cmd": "fnf", "text": "You hear a faint beat down the hall... 'fnf' might match its rhythm."}
				"rust_warden":
					return {"cmd": "atk | foc | def", "text": "Heavy iron hums ahead — you sense a specific chained order like 'atk | foc | def' could crack it."}
				"null_auditor":
					return {"cmd": "swp", "text": "Something ahead hates certain letters. Watch your keys, and maybe try 'swp'."}
				_:
					return {"cmd": "foc | atk", "text": "You sense chaining commands with '|' like 'foc | atk' hits much harder."}
	return {"cmd": "foc | atk", "text": "You sense some foes are weak to chained moves like 'foc | atk' or 'brk'."}

func _theme_hint_for_room(rtype: int) -> String:
	match rtype:
		RoomData.RoomType.SHOP:
			return "shop"
		RoomData.RoomType.BOSS, RoomData.RoomType.FINAL_BOSS:
			return "boss"
		RoomData.RoomType.ACTION_FIGHT:
			return "bunker"
		RoomData.RoomType.EVENT_GLITCH, RoomData.RoomType.EVENT_MYSTERY, RoomData.RoomType.ANSWER_ROOM:
			return "corridor"
		_:
			return "office"

func _build_floor_rooms(floor_idx: int, room_count: int, rng: RandomNumberGenerator) -> Array[RoomData]:
	# F1 (6 rooms): 0=SPAWN, 1=FIGHT#1, 2..3=(FIGHT#2 + 1 Non-Fight), 4=SHOP, 5=BOSS
	# F2 (7 rooms): 0=SPAWN, 1=FIGHT#1, 2..4=(FIGHT#2 + 2 Non-Fights), 5=SHOP, 6=BOSS
	var flow: Array[int] = []
	flow.resize(room_count)
	flow[0] = RoomData.RoomType.SPAWN
	flow[1] = RoomData.RoomType.ACTION_FIGHT
	flow[room_count - 2] = RoomData.RoomType.SHOP
	flow[room_count - 1] = RoomData.RoomType.BOSS

	var mid_start := 2
	var mid_end := room_count - 3 # 3 on F1, 4 on F2
	# Never place two ACTION_FIGHT rooms back-to-back; index 2 is always a non-fight/event slot.
	var second_fight_idx := rng.randi_range(mini(mid_end, mid_start + 1), mid_end)
	var non_fight_pool := [
		RoomData.RoomType.ACTION_CHEST,
		RoomData.RoomType.ACTION_DIALOG,
		RoomData.RoomType.EVENT_GLITCH,
		RoomData.RoomType.EVENT_MYSTERY,
	]
	var used_non_fights: Array[int] = []
	var guaranteed_dialog_placed := false

	for idx in range(mid_start, mid_end + 1):
		if idx == second_fight_idx:
			flow[idx] = RoomData.RoomType.ACTION_FIGHT
		else:
			var prev_has_char := (idx > 0 and (flow[idx - 1] == RoomData.RoomType.ACTION_DIALOG or flow[idx - 1] == RoomData.RoomType.SHOP))
			var next_is_shop := (idx == room_count - 3) # room_count - 2 is SHOP (has meowbert)
			var allow_dialog := (not prev_has_char) and (not next_is_shop)
			var pick: int
			if floor_idx == 1 and not guaranteed_dialog_placed and allow_dialog:
				pick = RoomData.RoomType.ACTION_DIALOG
				guaranteed_dialog_placed = true
			else:
				var candidates: Array[int] = []
				for cand in non_fight_pool:
					if cand == RoomData.RoomType.ACTION_DIALOG and not allow_dialog:
						continue
					if not used_non_fights.has(cand):
						candidates.append(cand)
				if candidates.is_empty():
					for cand in non_fight_pool:
						if cand == RoomData.RoomType.ACTION_DIALOG and not allow_dialog:
							continue
						candidates.append(cand)
				pick = candidates[rng.randi_range(0, candidates.size() - 1)]
			used_non_fights.append(pick)
			flow[idx] = pick

	var reg_enemies := ["fluffy_rabbit", "static_hound", "syntax_leech", "flag_jammer"]
	var item_codes := GameDB.items_by_code.keys()
	var npc_rotation := ["arp", "emma", "gio"]
	var rooms: Array[RoomData] = []

	for i in range(room_count):
		var r := RoomData.new()
		r.floor_index = floor_idx
		r.room_index = i
		r.room_type = flow[i]
		r.prop_placements = PropPlacementGenerator.generate_for_room(r.room_type, rng)
		r.room_spec = RoomConnectivityGraph.generate_connected_room(rng, _theme_hint_for_room(r.room_type))

		if r.room_type == RoomData.RoomType.ACTION_FIGHT:
			var primary_e: String = reg_enemies[rng.randi_range(0, reg_enemies.size() - 1)]
			r.enemy_id = primary_e
			r.enemy_ids = [primary_e]
			# Roll 1-3 enemies (max 3) for regular encounters
			var extra_count := 0
			if i > 1 or floor_idx >= 2:
				extra_count = rng.randi_range(1, 2)
			elif rng.randf() < 0.45:
				extra_count = 1
			for _ei in range(extra_count):
				if r.enemy_ids.size() >= 3:
					break
				var pick_e: String = reg_enemies[rng.randi_range(0, reg_enemies.size() - 1)]
				r.enemy_ids.append(pick_e)
			if r.enemy_ids.size() > 1 and i > 1:
				r.mixup_tag = "bodyguard_hacker" if floor_idx == 1 else "rule_stack"
			# The first fight of floor 2 is a trap: a lone ordinary enemy that breaks the tablet.
			# Set after all the rolls, so the rest of a seeded (saved) run stays the same.
			if floor_idx == 2 and i == 1:
				_make_tablet_breaker_room(r, primary_e)
		elif r.room_type == RoomData.RoomType.BOSS:
			r.enemy_id = "rust_warden" if floor_idx == 1 else "null_auditor"
			r.enemy_ids = [r.enemy_id]
		elif r.room_type == RoomData.RoomType.ACTION_CHEST:
			var draft: Array[String] = []
			if not item_codes.is_empty():
				var pool := item_codes.duplicate()
				for _d in range(mini(3, pool.size())):
					var pick_i := rng.randi_range(0, pool.size() - 1)
					draft.append(str(pool[pick_i]))
					pool.remove_at(pick_i)
			r.draft_item_ids = draft
			if not draft.is_empty():
				r.reward_item_ids.append(draft[0])
			r.reward_pickup_ids.append("med")
			r.reward_pickup_ids.append("med")
			r.door_minigame_kind = "simon_says" if floor_idx % 2 == 1 else "depressed_door"
		elif r.room_type == RoomData.RoomType.ACTION_DIALOG:
			r.character_ids.append(npc_rotation[(floor_idx + i) % npc_rotation.size()])
			r.door_minigame_kind = "depressed_door" if floor_idx % 2 == 1 else "simon_says"
		elif r.room_type == RoomData.RoomType.EVENT_GLITCH or r.room_type == RoomData.RoomType.EVENT_MYSTERY:
			r.door_minigame_kind = "simon_says" if (i % 2 == 0) else "depressed_door"
		elif r.room_type == RoomData.RoomType.SHOP:
			r.character_ids.append("meowbert")

		if i < room_count - 1:
			r.open_exits = [i + 1] # Always at least 1 open exit (no softlock)
		rooms.append(r)

	return rooms

func _make_tablet_breaker_room(r: RoomData, enemy_id: String) -> void:
	r.room_type = RoomData.RoomType.ACTION_FIGHT
	r.breaks_tablet = true
	r.mixup_tag = ""
	r.enemy_id = enemy_id
	r.enemy_ids = [enemy_id]

## True once the tablet was smashed and taped back together in this run.
func is_tablet_taped() -> bool:
	for rooms in all_floors.values():
		for r in rooms:
			if r.breaks_tablet and r.completed:
				return true
	return false

func _build_endgame_rooms(rng: RandomNumberGenerator) -> Array[RoomData]:
	var rooms: Array[RoomData] = []
	var ans := RoomData.new()
	ans.floor_index = 3
	ans.room_index = 0
	ans.room_type = RoomData.RoomType.ANSWER_ROOM
	ans.prop_placements = PropPlacementGenerator.generate_for_room(RoomData.RoomType.ACTION_DIALOG, rng)
	ans.room_spec = RoomConnectivityGraph.generate_connected_room(rng, "corridor")
	ans.open_exits = [1]
	rooms.append(ans)

	var fb := RoomData.new()
	fb.floor_index = 3
	fb.room_index = 1
	fb.room_type = RoomData.RoomType.FINAL_BOSS
	fb.enemy_id = "null_auditor"
	fb.enemy_ids = ["null_auditor"]
	fb.prop_placements = PropPlacementGenerator.generate_for_room(RoomData.RoomType.BOSS, rng)
	fb.room_spec = RoomConnectivityGraph.generate_connected_room(rng, "boss")
	rooms.append(fb)
	return rooms

## Switches active floor to the pre-generated floor array (generates whole run if empty).
func generate_floor(floor_idx: int) -> void:
	if not all_floors.has(floor_idx):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("floor_%d_%d" % [floor_idx, run_seed])
		if floor_idx == 1:
			all_floors[1] = _build_floor_rooms(1, 6, rng)
		elif floor_idx == 2:
			all_floors[2] = _build_floor_rooms(2, 7, rng)
		else:
			all_floors[floor_idx] = _build_endgame_rooms(rng)

	current_floor = floor_idx
	current_room_idx = 0
	floor_rooms = all_floors[floor_idx]
	shop_stock.clear()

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
	var base_lim := char_limit_override if char_limit_override > 0 else char_limit
	if coffee <= 30:
		return maxi(12, base_lim - 4)
	return base_lim

func begin_player_turn() -> Array[String]:
	var notes: Array[String] = []
	var budget := maxi(0, get_effective_char_limit() - next_turn_char_debt)
	var parry_cut := mini(parry_char_debt, maxi(0, budget - ParryTiming.PARRY_MIN_CHARS))
	budget -= parry_cut
	if next_turn_char_debt > 0:
		notes.append("[color=yellow]OVERDRIVE DEBT: -%d chars this turn (%d available).[/color]" % [next_turn_char_debt, budget])
	if parry_cut > 0:
		notes.append("[color=yellow]PARRY FATIGUE: -%d chars this turn (%d available).[/color]" % [parry_cut, budget])
	next_turn_char_debt = 0
	parry_char_debt = 0
	turn_chars_remaining = budget
	turn_action_used = (turn_chars_remaining <= 0)
	turn_verb_counts.clear()
	turn_locked_verbs.clear()
	turn_double_cost_verbs.clear()
	for v in command_memory.keys():
		var r := randf()
		if r < 0.65:
			turn_locked_verbs[v] = true
			notes.append("[color=red]MEMORY FAULT: '%s' locked this turn.[/color]" % str(v))
		else:
			turn_double_cost_verbs[v] = true
			notes.append("[color=orange]MEMORY TAX: '%s' costs 3x chars this turn.[/color]" % str(v))
	command_memory.clear()
	return notes

func get_unique_cmd_char_surcharge(verb: String) -> int:
	var v := verb.strip_edges().to_lower()
	const HEAVY_UNIQUE := ["nova", "rift", "vortex", "mend", "leech", "siphon", "rend", "surge", "ward", "mirror"]
	if v in HEAVY_UNIQUE:
		return 4
	for uc in UNIQUE_RUN_COMMAND_POOL:
		if str(uc.get("verb", "")) == v:
			return 3
	return 0

func get_command_char_cost(segs: Array, base_chars: int) -> int:
	var mult := 1
	var extra_chars := 0
	for seg in segs:
		var v := str(seg.get("verb", "")).to_lower().trim_prefix("$").trim_prefix("*").trim_prefix("#").trim_prefix("@")
		extra_chars += get_unique_cmd_char_surcharge(v)
		if turn_double_cost_verbs.has(v):
			mult = 3
		elif int(turn_verb_counts.get(v, 0)) >= 1:
			mult = maxi(mult, 2)
	return (base_chars + extra_chars) * mult

func record_turn_verbs(segs: Array) -> Array[String]:
	var notes: Array[String] = []
	for seg in segs:
		var v := str(seg.get("verb", "")).to_lower().trim_prefix("$").trim_prefix("*").trim_prefix("#").trim_prefix("@")
		var cnt := int(turn_verb_counts.get(v, 0)) + 1
		turn_verb_counts[v] = cnt
		if cnt >= 2 and not command_memory.has(v):
			command_memory[v] = true
			notes.append("[color=yellow]MEMORY: '%s' flagged (locked or 3x cost next turn).[/color]" % v)
	return notes

func enter_room(room_idx: int) -> void:
	active_test_room = null
	current_room_idx = room_idx
	turn_action_used = false
	turn_chars_remaining = char_limit
	next_turn_char_debt = 0
	parry_char_debt = 0
	turn_verb_counts.clear()
	command_memory.clear()
	turn_locked_verbs.clear()
	turn_double_cost_verbs.clear()
	clickbait_used_in_room = false
	# Drain coffee need as you push deeper through rooms (brew coffee in the flat to restore)
	coffee = maxi(0, coffee - 14)
	var room := get_current_room()
	if room != null:
		_init_room_state(room)

func _init_room_state(room: RoomData) -> void:
	tablet_broken = false
	enemy_hp = 0
	enemy_atk_override = -1
	support_enemy_id = ""
	support_enemy_hp = 0
	combat_enemies.clear()
	player_parry_active = false
	player_block = 0
	shield_active = false
	last_combat_verb = ""
	verb_repeat_streak = 0
	char_limit_override = 0
	turn_action_used = false
	turn_chars_remaining = get_effective_char_limit()
	next_turn_char_debt = 0
	parry_char_debt = 0
	turn_verb_counts.clear()
	command_memory.clear()
	turn_locked_verbs.clear()
	turn_double_cost_verbs.clear()
	active_used_in_room.clear()
	fs_edits_in_room = 0
	inspect_bonus_used_in_room = false
	active_door_minigame.clear()
	boss_wire_order.clear()
	boss_banned_char = ""
	if room.room_type == RoomData.RoomType.ACTION_FIGHT or room.room_type == RoomData.RoomType.BOSS or room.room_type == RoomData.RoomType.FINAL_BOSS:
		combat_enemies.clear()
		player_parry_active = false
		var ids_to_spawn: Array[String] = []
		for eid in room.enemy_ids:
			if ids_to_spawn.size() >= 3:
				break
			ids_to_spawn.append(str(eid))
		if ids_to_spawn.is_empty() and not room.enemy_id.is_empty():
			ids_to_spawn.append(room.enemy_id)
		var is_final := (room.room_type == RoomData.RoomType.FINAL_BOSS)
		var code_counts: Dictionary = {}
		for idx in range(ids_to_spawn.size()):
			var eid: String = ids_to_spawn[idx]
			var e = GameDB.enemies.get(eid, null)
			if e != null:
				var words: PackedStringArray = str(e.display_name_key).strip_edges().to_lower().split(" ", false)
				var prefix := ""
				for w in words:
					if not w.is_empty():
						prefix += w.substr(0, 1)
				if prefix.length() < 2:
					prefix = eid.substr(0, mini(2, eid.length())).to_lower()
				var cnum: int = int(code_counts.get(prefix, 0)) + 1
				code_counts[prefix] = cnum
				var target_code := "%s%d" % [prefix, cnum]
				# Rebalanced HP (+60% for multi-action turns) & final boss scaling
				var scaled_hp := int(round(float(e.max_hp) * 1.6)) + (45 if is_final and idx == 0 else 0)
				if room.breaks_tablet:
					scaled_hp = int(round(float(scaled_hp) * TABLET_BREAKER_HP_MULT))
				var scaled_atk: int = int(e.base_atk) + (4 if is_final and idx == 0 else 0)
				combat_enemies.append({
					"id": eid,
					"code": target_code,
					"name": e.display_name_key,
					"hp": scaled_hp,
					"max_hp": scaled_hp,
					"atk": scaled_atk,
					"coins": e.money_drop,
					"stun_turns": 0,
					"atk_debuff": 0,
					"hex_turns": 0,
				})
				if idx == 0:
					roll_boss_twist(e)
		if room.mixup_tag == "rule_stack" and combat_enemies.size() > 1:
			char_limit_override = maxi(16, char_limit - 5)
		sync_legacy_enemy_fields()
	elif room.room_type == RoomData.RoomType.SHOP and shop_stock.is_empty():
		_generate_shop_stock(room.floor_index)
	turn_chars_remaining = get_effective_char_limit()
	turn_action_used = false

func get_effective_enemy_atk(e) -> int:
	if enemy_atk_override >= 0:
		return enemy_atk_override
	return e.base_atk if e != null else 0

func sync_legacy_enemy_fields() -> void:
	enemy_hp = 0
	enemy_atk_override = -1
	support_enemy_id = ""
	support_enemy_hp = 0
	for i in range(combat_enemies.size()):
		var ce: Dictionary = combat_enemies[i]
		var hp_val: int = int(ce.get("hp", 0))
		if hp_val > 0 and enemy_hp <= 0:
			enemy_hp = hp_val
			enemy_atk_override = int(ce.get("atk", 0))
		elif hp_val > 0 and support_enemy_hp <= 0:
			support_enemy_id = str(ce.get("id", ""))
			support_enemy_hp = hp_val

func get_alive_enemy_indices() -> Array[int]:
	var out: Array[int] = []
	for i in range(combat_enemies.size()):
		if int(combat_enemies[i].get("hp", 0)) > 0:
			out.append(i)
	return out

func roll_boss_twist(e) -> void:
	if e == null:
		return
	if e.tactical_rule_id == "wire_cut_lock":
		var pool := ["c1", "a2", "b3", "d4"]
		pool.shuffle()
		boss_wire_order = [pool[0], pool[1], pool[2]]
	elif e.tactical_rule_id == "forbidden_key":
		var chars := ["a", "e", "t", "f", "|"]
		var candidates: Array[String] = []
		for ch in chars:
			if ch != boss_banned_char:
				candidates.append(ch)
		if candidates.is_empty():
			candidates = chars
		boss_banned_char = candidates[randi() % candidates.size()]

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
		var it := GameDB.get_item_by_code(c)
		if it != null:
			if not inventory_codes.has(c):
				return {"ok": false, "msg": "you don't own item '%s'" % c}
			if it.category == ItemData.Category.ACTIVE:
				return {"ok": false, "msg": "'%s' (%s) is a combat active item — use '-i %s' in battle (e.g. atk -i %s)" % [it.code, it.display_name_key, it.code, it.code]}
			return {"ok": false, "msg": "'%s' (%s) is a passive/stat item — already active (use 'examine %s' to inspect)" % [it.code, it.display_name_key, it.code]}
		return {"ok": false, "msg": "unknown item or pickup '%s'" % code}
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

## Turns the current room into the broken-tablet level (@boss tablet).
func debug_spawn_tablet_breaker(enemy_key: String = "") -> Dictionary:
	var e = GameDB.get_enemy_by_id_or_tag(enemy_key if not enemy_key.is_empty() else "fluffy_rabbit")
	if e == null or e.is_boss:
		return {"ok": false, "msg": "need a regular enemy, e.g. fluffy_rabbit or static_hound"}
	var room := get_current_room()
	if room == null:
		return {"ok": false, "msg": "no active room"}
	_make_tablet_breaker_room(room, e.id)
	room.completed = false
	_init_room_state(room)
	return {"ok": true}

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

func debug_spawn_dialog(npc_id: String = "") -> Dictionary:
	var room := get_current_room()
	if room == null:
		return {"ok": false, "msg": "no active room"}
	room.room_type = RoomData.RoomType.ACTION_DIALOG
	room.completed = false
	room.character_ids.clear()
	room.character_ids.append(npc_id.to_lower() if not npc_id.is_empty() else "arp")
	turn_action_used = false
	_init_room_state(room)
	return {"ok": true, "msg": "spawned dialog encounter (%s)" % str(room.character_ids[0])}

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
