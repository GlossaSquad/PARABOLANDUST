class_name RoomData
extends RefCounted

## Pre-spawned Room state generated at floor start.
## Room acts as orchestrator data: Event type, exits, locked status, enemy/character/reward IDs.

enum RoomType {
	SPAWN,
	ACTION_FIGHT,
	ACTION_DIALOG,
	ACTION_CHEST,
	SHOP,
	BOSS,
	LOCKED_BONUS,
	EVENT_GLITCH,
	EVENT_MYSTERY,
	ANSWER_ROOM,
	FINAL_BOSS,
}

var floor_index: int = 1
var room_index: int = 0 # 0..5 on F1 (6 rooms), 0..6 on F2 (7 rooms), 0..1 on F3 (Answer + Final Boss)
var room_type: RoomType = RoomType.SPAWN
var is_locked: bool = false
var door_minigame_kind: String = "" # "", "simon_says", "depressed_door" (optional bonus door on non-fight rooms)
var door_minigame_cleared: bool = false
var is_luck_circle: bool = false # Rare loop exit allowing revisit until forward-only room chosen
var completed: bool = false
var event_resolved: bool = false

## Forward room indices (1-2 always open, plus optional 50/50 locked room)
var open_exits: Array[int] = []
var locked_exit: int = -1

## Pre-assigned encounter payloads
var enemy_id: String = ""
var enemy_ids: Array[String] = [] # Multi-enemy mixup support (primary + optional support enemy)
var mixup_tag: String = "" # "", "bodyguard_hacker", "rule_stack"
var breaks_tablet: bool = false # One ordinary-looking enemy whose first strike smashes the tablet (see RunState.tablet_broken)
var character_ids: Array[String] = [] # >1 triggers collaborative shared scene if scene_count matches
var reward_item_ids: Array[String] = []
var draft_item_ids: Array[String] = [] # 1-of-3 roguelike chest draft codes
var reward_pickup_ids: Array[String] = []
var post_combat_spawned: bool = false

## Pre-generated 3D room connectivity spec so room transitions never stall
var room_spec: Dictionary = {}

## Deterministic random prop placements generated for this room:
## Array of { "prop_id": String, "x": float, "z": float, "rot_y": float, "scale": float }
var prop_placements: Array[Dictionary] = []
