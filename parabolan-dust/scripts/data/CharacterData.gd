class_name CharacterData
extends Resource

## Data model for Demo Characters (Lost Pair, Motherly Figure).
## Locked: 5-state attitude (-2..+2, 1 = Neutral), scene_count, 10 individual + 5 shared scenes.
## NOTE: Exact attitude thresholds, scene skipping rules, and scripts await the Characters Grill-Me.

@export var id: String = ""
@export var display_name_key: String = ""
@export var attitude: int = 1 # 1 = Neutral, -2 = Bad (5 states total; exact labels TODO)
@export var scene_count: int = 0 # Current index in the character's 10-scene array
@export var sprite_path: String = "" # 2D pixelated Danganronpa/DOOM billboard sprite

## Each entry: { "id": int, "text_key": String, "skip_if_attitude_lte": int, "choices": Array }
## Choices support tradeoffs: item vs. info vs. story (story can lock out pickups).
@export var scenes: Array[Dictionary] = []
