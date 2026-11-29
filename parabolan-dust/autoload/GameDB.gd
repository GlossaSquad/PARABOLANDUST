extends Node

const ItemData = preload("res://scripts/data/ItemData.gd")
const PickupData = preload("res://scripts/data/PickupData.gd")
const EnemyData = preload("res://scripts/data/EnemyData.gd")
const CharacterData = preload("res://scripts/data/CharacterData.gd")

## Central in-game Database (BD) storing Items, Pickups, Enemies, and Characters.
## Strictly populated ONLY with confirmed spec entries; unknown content is explicitly marked OPEN_SPEC.

var items: Dictionary = {} # id -> ItemData
var items_by_code: Dictionary = {} # cli_code -> ItemData
var pickups: Dictionary = {} # id -> PickupData
var enemies: Dictionary = {} # id -> EnemyData
var characters: Dictionary = {} # id -> CharacterData
var shared_scenes: Array[Dictionary] = [] # 5 collaborative scenes (TODO: author in Characters Grill-Me)

func _ready() -> void:
	_register_confirmed_items()
	_register_confirmed_pickups()
	_register_confirmed_enemies()
	_register_confirmed_characters()

func _register_confirmed_items() -> void:
	# Confirmed Item #1: "clickbait" (Passive, nullifies first mistake per room, 1/room)
	var clickbait := ItemData.new()
	clickbait.id = "clickbait"
	clickbait.code = "clkb" # TODO: confirm exact 3-4 vs 5-6 char code in Items Grill-Me
	clickbait.display_name_key = "ITEM_CLICKBAIT_NAME"
	clickbait.description_key = "ITEM_CLICKBAIT_DESC"
	clickbait.category = ItemData.Category.PASSIVE
	clickbait.rarity = ItemData.Rarity.REGULAR
	clickbait.effect_tags = ["nullify_first_mistake_per_room"]
	items[clickbait.id] = clickbait
	items_by_code[clickbait.code] = clickbait
	# TODO (OPEN_SPEC): Register remaining 24 items (10 Stat-Up, 5 Active, 9 Passive) after Items Grill-Me.

func _register_confirmed_pickups() -> void:
	# Confirmed pickup categories: heal, key, lockpick, bomb, money (exact values/codes OPEN_SPEC)
	var defs := [
		["heal_pickup", "med", PickupData.PickupType.HEAL, 0],
		["key", "key", PickupData.PickupType.KEY, 1],
		["lockpick", "pick", PickupData.PickupType.LOCKPICK, 1],
		["bomb", "bomb", PickupData.PickupType.BOMB, 0],
		["money", "coin", PickupData.PickupType.MONEY, 0],
	]
	for d in defs:
		var p := PickupData.new()
		p.id = d[0]
		p.code = d[1]
		p.display_name_key = "PICKUP_" + d[0].to_upper()
		p.pickup_type = d[2]
		p.value = d[3] # TODO: confirm exact heal/bomb/money amounts in Pickups Grill-Me
		pickups[p.id] = p

func _register_confirmed_enemies() -> void:
	# TODO (OPEN_SPEC): Replace placeholder enemy stats/names after Enemies Grill-Me.
	# Confirmed structure: 4 regular enemies with non-numerical terminal counters + 2 floor bosses + Motherly Figure.
	var placeholder_enemy := EnemyData.new()
	placeholder_enemy.id = "enemy_placeholder_1"
	placeholder_enemy.target_tag = "e1"
	placeholder_enemy.display_name_key = "ENEMY_PLACEHOLDER_1"
	placeholder_enemy.max_hp = 0 # OPEN_SPEC
	placeholder_enemy.base_atk = 0 # OPEN_SPEC
	placeholder_enemy.tactical_rule_id = "OPEN_SPEC"
	enemies[placeholder_enemy.id] = placeholder_enemy

func _register_confirmed_characters() -> void:
	# Confirmed Demo Cast: 2 characters (Lost Pair + Motherly Figure), 10 scenes each + 5 shared scenes.
	var pair := CharacterData.new()
	pair.id = "lost_pair"
	pair.display_name_key = "CHAR_LOST_PAIR"
	pair.attitude = 1 # Neutral
	pair.scene_count = 0
	characters[pair.id] = pair

	var mother := CharacterData.new()
	mother.id = "motherly_figure"
	mother.display_name_key = "CHAR_MOTHERLY_FIGURE"
	mother.attitude = 1 # Neutral
	mother.scene_count = 0
	characters[mother.id] = mother
	# TODO (OPEN_SPEC): Populate 10 scenes per character + 5 collaborative scenes after Characters Grill-Me.

func get_item_by_code(code: String) -> ItemData:
	return items_by_code.get(code, null)
