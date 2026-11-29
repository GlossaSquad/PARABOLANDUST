class_name EnemyData
extends Resource

## Data model for Demo Enemies (4 regular) and Bosses (2 floor bosses + Motherly Figure).
## NOTE: Exact HP, ATK, money drops, and final tactical counter rules await the Enemies Grill-Me.

@export var id: String = ""
@export var target_tag: String = "" # Short ASCII target ID used in terminal (e.g. "r", "e1")
@export var display_name_key: String = ""
@export var max_hp: int = 0 # TODO: confirm in Enemies Grill-Me
@export var base_atk: int = 0 # TODO: confirm in Enemies Grill-Me
@export var money_drop: int = 0 # TODO: confirm in Enemies/Shop Grill-Me
@export var is_boss: bool = false

## Non-numerical terminal counter rule ID (GLOS-106), e.g. "flag_jammer", "pipe_armor", "buffer_shrink", "verb_lock"
@export var tactical_rule_id: String = ""
@export var rule_description_key: String = ""
@export var sprite_path: String = "" # 2D pixelated billboard sprite path
