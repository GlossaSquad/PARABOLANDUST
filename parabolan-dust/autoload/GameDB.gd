extends Node

const ItemData = preload("res://scripts/data/ItemData.gd")
const PickupData = preload("res://scripts/data/PickupData.gd")
const EnemyData = preload("res://scripts/data/EnemyData.gd")
const CharacterData = preload("res://scripts/data/CharacterData.gd")

## Central in-game Database (BD) storing all locked Demo Items (25), Pickups (6),
## Enemies & Bosses (8), and Characters (2) per docs/specs/*.md.

var items: Dictionary = {} # id -> ItemData
var items_by_code: Dictionary = {} # cli_code -> ItemData
var pickups: Dictionary = {} # id -> PickupData
var pickups_by_code: Dictionary = {} # cli_code -> PickupData
var enemies: Dictionary = {} # id -> EnemyData
var characters: Dictionary = {} # id -> CharacterData
var shared_scenes: Array[Dictionary] = []

func _ready() -> void:
	_register_confirmed_items()
	_register_confirmed_pickups()
	_register_confirmed_enemies()
	_register_confirmed_characters()

func _add_item(
	code: String,
	display_name: String,
	desc: String,
	cat: int,
	rarity: int,
	hp_d: int = 0,
	atk_d: int = 0,
	lim_d: int = 0,
	tags: Array[String] = []
) -> void:
	var it := ItemData.new()
	it.id = code
	it.code = code
	it.display_name_key = display_name
	it.description_key = desc
	it.category = cat
	it.rarity = rarity
	it.hp_delta = hp_d
	it.atk_delta = atk_d
	it.char_limit_delta = lim_d
	it.effect_tags = tags
	items[it.id] = it
	items_by_code[it.code] = it

func _register_confirmed_items() -> void:
	# 1. Stat-Up Passives (10)
	_add_item("pill", "Rusty Pill", "+15 Max HP", ItemData.Category.STAT_UP, ItemData.Rarity.REGULAR, 15, 0, 0)
	_add_item("nail", "Bent Nail", "+3 ATK", ItemData.Category.STAT_UP, ItemData.Rarity.REGULAR, 0, 3, 0)
	_add_item("wire", "Copper Wire", "+4 Char Limit", ItemData.Category.STAT_UP, ItemData.Rarity.REGULAR, 0, 0, 4)
	_add_item("rust", "Rust Shard", "+2 ATK, +10 Max HP", ItemData.Category.STAT_UP, ItemData.Rarity.REGULAR, 10, 2, 0)
	_add_item("tape", "Duct Tape", "+20 Max HP", ItemData.Category.STAT_UP, ItemData.Rarity.REGULAR, 20, 0, 0)
	_add_item("overcl", "Overclock Chip", "+8 ATK, -15 Max HP", ItemData.Category.STAT_UP, ItemData.Rarity.POWERFUL, -15, 8, 0)
	_add_item("ramext", "RAM Extender", "+10 Char Limit", ItemData.Category.STAT_UP, ItemData.Rarity.POWERFUL, 0, 0, 10)
	_add_item("jacket", "Heavy Jacket", "+35 Max HP, -2 ATK", ItemData.Category.STAT_UP, ItemData.Rarity.POWERFUL, 35, -2, 0)
	_add_item("copper", "Copper Coil", "+6 ATK, +4 Char Limit", ItemData.Category.STAT_UP, ItemData.Rarity.POWERFUL, 0, 6, 4)
	_add_item("heartx", "Heart Core", "+40 Max HP", ItemData.Category.STAT_UP, ItemData.Rarity.POWERFUL, 40, 0, 0)

	# 2. Active Items (5, -i <code>, 1/room cooldown)
	_add_item("oil", "Oil Can", "Coats target; next piped/follow-up hit deals 1.5x DMG.", ItemData.Category.ACTIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["active_oil_1_5x"])
	_add_item("shld", "Scrap Shield", "Reduces incoming enemy damage by 60% this turn.", ItemData.Category.ACTIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["active_shield_60"])
	_add_item("zap", "Static Zapper", "Deals 12 DMG and clears enemy syntax debuffs.", ItemData.Category.ACTIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["active_zap_12"])
	_add_item("crowbr", "Crowbar", "Deals 18 DMG in combat OR pries open 1 locked door/chest.", ItemData.Category.ACTIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["active_crowbar_18", "unlock_door"])
	_add_item("reboot", "Hard Reboot", "Restores +20 HP and grants 1 extra action this turn (1/room).", ItemData.Category.ACTIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["active_reboot"])
	_add_item("worm", "FS Worm", "Shifts a writable /room/* or /inv/* file value by ±1..3 (1/room).", ItemData.Category.ACTIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["fs_worm"])

	# 3. Mechanics Passives (10)
	_add_item("clickbait", "Clickbait", "Nullifies first mistake in a room (1/room).", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["nullify_first_mistake_per_room"])
	_add_item("alias", "Alias Table", "Unlocks 1-char combat shortcuts ($a, $d, $f).", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["unlock_1char_combat"])
	_add_item("magnet", "Coin Magnet", "Enemies drop +3 bonus coins on defeat.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["bonus_coins_3"])
	_add_item("looter", "Looter Script", "35% chance to spawn a bonus pickup on room entry.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["room_entry_bonus_pickup"])
	_add_item("bypass", "Lock Bypass", "Lockpicks (pick) have 100% success and do not break.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["lockpick_100"])
	_add_item("pipe2x", "Double Pipe", "3-stage pipe combos deal +25% bonus DMG.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["pipe_3stage_25"])
	_add_item("cache", "Focus Cache", "focus multiplier increases from 1.5x to 2.0x.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["focus_2x"])
	_add_item("thorns", "Rust Thorns", "Reflects 5 DMG back to attackers.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["reflect_5"])
	_add_item("vamp", "Vamp Drain", "Defeating an enemy heals +8 HP.", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["kill_heal_8"])
	_add_item("patch", "Armor Patch", "Flat -2 incoming damage from all hits.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["flat_dr_2"])
	_add_item("sudo", "Root Sudo", "Superuser override: allows doing anything (bypasses FS locks, limits, sigils, and rules).", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["sudo_all"])

	# 4. Command Modules (8, drop from enemies & rooms)
	_add_item("swpmod", "Sweep Module", "Boosts swp AoE damage from 0.75x to 1.15x ATK.", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["cmd_swp"])
	_add_item("brkmod", "Break Module", "Boosts brk damage from 0.6x to 1.0x ATK.", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["cmd_brk"])
	_add_item("drnmod", "Drain Module", "Boosts drn heal (+8 HP) and damage (1.1x ATK).", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["cmd_drn"])
	_add_item("prymod", "Parry Module", "Boosts pry block from +6 to +10.", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["cmd_pry"])
	_add_item("hexmod", "Hex Module", "Boosts hex DoT from 5 to 7 DMG/turn.", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["cmd_hex"])
	_add_item("bldmod", "Blood Module", "Boosts bld AoE damage from 1.0x to 1.5x sacrificed HP.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["cmd_bld"])
	_add_item("ovdmod", "Overdrive Module", "ovd grants +16 chars this turn for only -10 next turn.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["cmd_ovd"])
	_add_item("mhlmod", "Symbiosis Module", "mhl heals you +16 HP and enemies only +6 HP.", ItemData.Category.PASSIVE, ItemData.Rarity.REGULAR, 0, 0, 0, ["cmd_mhl"])

	# 5. Rare Story Relics (from Nyanbert's "Make Your Own Game" minigame)
	_add_item("story_vaporware", "Unfinished Vaporware", "25% chance first enemy attack fails to load (misses); unlocks Nyanbert vaporware dialogue.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["story_relic", "gm_vaporware"])
	_add_item("story_mixtape", "Cursed Chiptune Cart", "Plays 1 bar of your custom beat on crit for +4 bonus DMG; unlocks Nyanbert audio roast.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["story_relic", "gm_mixtape"])
	_add_item("story_sketch_blade", "Questionable Relic", "Flashes your custom 16x16 'sword' on attack/counter for +5 DMG; Nyanbert refuses to describe it.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 0, 0, ["story_relic", "gm_sketch_blade"])
	_add_item("story_indie_flop", "0/10 Indie Masterpiece", "+2 ATK, +2 Char Limit, flashes your custom 16x16 'sword' on counter; unlocks secret ending credit.", ItemData.Category.PASSIVE, ItemData.Rarity.POWERFUL, 0, 2, 2, ["story_relic", "gm_indie_flop"])

func _register_confirmed_pickups() -> void:
	var defs := [
		["med", "med", "Medkit (+25 HP)", PickupData.PickupType.HEAL, 25],
		["key", "key", "Key (100% unlock)", PickupData.PickupType.KEY, 1],
		["pick", "pick", "Lockpick (70% unlock)", PickupData.PickupType.LOCKPICK, 70],
		["bmb", "bmb", "Bomb (break wall/door or 30 DMG)", PickupData.PickupType.BOMB, 30],
		["ptr", "ptr", "Pointer (+7 char limit)", PickupData.PickupType.POINTER, 7],
		["coins", "coins", "Coins (Shop currency)", PickupData.PickupType.MONEY, 1],
		["food", "food", "Ration Pack (+35 Hunger, +5 HP)", PickupData.PickupType.HEAL, 35],
		["water", "water", "Water Bottle (+40 Thirst)", PickupData.PickupType.HEAL, 40],
	]
	for d in defs:
		var p := PickupData.new()
		p.id = d[0]
		p.code = d[1]
		p.display_name_key = d[2]
		p.pickup_type = d[3]
		p.value = d[4]
		pickups[p.id] = p
		pickups_by_code[p.code] = p

func _add_enemy(id: String, tag: String, display_name: String, hp: int, atk: int, coins: int, boss: bool, rule_id: String, rule_desc: String) -> void:
	var e := EnemyData.new()
	e.id = id
	e.target_tag = tag
	e.display_name_key = display_name
	e.max_hp = hp
	e.base_atk = atk
	e.money_drop = coins
	e.is_boss = boss
	e.tactical_rule_id = rule_id
	e.rule_description_key = rule_desc
	enemies[e.id] = e

func _register_confirmed_enemies() -> void:
	# 4 Regular Enemies
	_add_enemy("fluffy_rabbit", "r", "Fluffy Rabbit", 35, 8, 6, false, "bait_and_punish", "Counters single unpiped atk (0 DMG or riposte).")
	_add_enemy("static_hound", "h", "Static Hound", 45, 10, 8, false, "pipe_armor", "Takes 0 DMG from 1-stage commands; vulnerable to 2+ piped stages.")
	_add_enemy("syntax_leech", "l", "Syntax Leech", 30, 7, 7, false, "buffer_shrink", "Cuts 30-char limit to 18 until def or use -i clears it.")
	_add_enemy("flag_jammer", "j", "Flag Jammer", 40, 9, 10, false, "verb_lock", "Blocks repeating last turn's verb.")
	_add_enemy("rhythm_phantom", "rp", "Rhythm Phantom", 60, 12, 20, false, "fnf_rhythm", "FNF 4-lane rhythm battle: hit arrows on beat with Arrows/WASD (@fnf).")
	# 4 Bosses (2 Floor Bosses + Final Boss + Secret Boss)
	_add_enemy("rust_warden", "rw", "Rust Warden", 90, 14, 30, true, "wire_cut_lock", "Pipe matching 3-token order in 1 turn to crack armor.")
	_add_enemy("null_auditor", "na", "Null Auditor", 120, 18, 40, true, "forbidden_key", "Bans 1 char or sigil per turn; using it heals the boss.")
	_add_enemy("motherly_figure", "mf", "Motherly Figure", 160, 20, 0, true, "memory_quiz", "Mixes combat with 3 mid-fight #reply prompts about Lost Pair.")
	_add_enemy("win95_bsod", "bsod", "Win95 BSOD", 100, 16, 40, true, "crash_recovery", "Win95 desktop gauntlet: clear Minesweeper, Paint & Solitaire (@boss bsod).")
	_add_enemy("door_boss", "db", "The Door Boss", 110, 20, 35, true, "door_chase", "4-room survival chase: read clues, seal locks, pick safe exits (@boss door).")
	_add_enemy("pencil_boss", "pb", "Paper Warden", 60, 10, 40, true, "pencil_paper", "Steals your 3D tablet: handwrite commands on paper (@boss pencil).")

func _register_confirmed_characters() -> void:
	var pair := CharacterData.new()
	pair.id = "lost_pair"
	pair.display_name_key = "Lost Pair"
	pair.attitude = 1
	pair.scene_count = 0
	characters[pair.id] = pair

	var mother := CharacterData.new()
	mother.id = "motherly_figure"
	mother.display_name_key = "Motherly Figure"
	mother.attitude = 1
	mother.scene_count = 0
	characters[mother.id] = mother

func get_item_by_code(code: String) -> ItemData:
	return items_by_code.get(code.to_lower(), null)

func get_pickup_by_code(code: String) -> PickupData:
	return pickups_by_code.get(code.to_lower(), null)

func get_enemy_by_id_or_tag(key: String) -> EnemyData:
	var k := key.to_lower()
	if enemies.has(k):
		return enemies[k]
	for e in enemies.values():
		if str(e.target_tag).to_lower() == k:
			return e
	return null
