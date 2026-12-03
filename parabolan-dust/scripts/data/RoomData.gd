class_name RoomData
extends RefCounted

## Pre-spawned Room state generated at floor start.
## Room acts as orchestrator data: Event type, exits, locked status, enemy/character/reward IDs.

enum RoomType { SPAWN, ACTION_FIGHT, ACTION_DIALOG, ACTION_CHEST, SHOP, BOSS, LOCKED_BONUS }

var floor_index: int = 1
var room_index: int = 0 # 0..5 in 6-room flow: Spawn -> A1 -> A2 -> Shop -> A3 -> Boss
var room_type: RoomType = RoomType.SPAWN
var is_locked: bool = false
var door_minigame_kind: String = "" # "", "simon_says", "romance_door"
var door_minigame_cleared: bool = false
var is_luck_circle: bool = false # Rare loop exit allowing revisit until forward-only room chosen
var completed: bool = false

## Forward room indices (1-2 always open, plus optional 50/50 locked room)
var open_exits: Array[int] = []
var locked_exit: int = -1

## Pre-assigned encounter payloads
var enemy_id: String = ""
var character_ids: Array[String] = [] # >1 triggers collaborative shared scene if scene_count matches
var reward_item_ids: Array[String] = []
var reward_pickup_ids: Array[String] = []
var post_combat_spawned: bool = false

## Deterministic random prop placements generated for this room:
## Array of { "prop_id": String, "x": float, "z": float, "rot_y": float, "scale": float }
var prop_placements: Array[Dictionary] = []
