class_name ItemData
extends Resource

## Data model for an in-game Item (25-item demo target: 10 Stat-Up, 5 Active, 10 Passive).
## NOTE: Only "clickbait" is currently confirmed. Other 24 items await the Items Grill-Me session.

enum Category { STAT_UP, ACTIVE, PASSIVE }
enum Rarity { REGULAR, POWERFUL } # Regular = 3-4 char code, Powerful = 5-6 char code

@export var id: String = ""
@export var code: String = "" # Shown in inventar; 3-4 chars (Regular) or 5-6 chars (Powerful)
@export var display_name_key: String = "" # Localization key for full name
@export var description_key: String = "" # Localization key for terminal inspect
@export var category: Category = Category.STAT_UP
@export var rarity: Rarity = Rarity.REGULAR

## Stat deltas (TODO: confirm exact stat list & values in Items/Combat Grill-Me)
@export var hp_delta: int = 0
@export var atk_delta: int = 0
@export var char_limit_delta: int = 0

## Gameplay/synergy tags (e.g. ["nullify_first_mistake_per_room"] for clickbait)
@export var effect_tags: Array[String] = []
@export var drops_pickup_id: String = "" # Optional one-time pickup dropped by this item
