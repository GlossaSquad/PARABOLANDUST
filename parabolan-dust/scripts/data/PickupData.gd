class_name PickupData
extends Resource

## Data model for one-time-use Pickups (heal, key, lockpick, bomb, money).
## NOTE: Exact codes, heal values, and drop amounts await the Items/Pickups Grill-Me.

enum PickupType { HEAL, KEY, LOCKPICK, BOMB, POINTER, MONEY }

@export var id: String = ""
@export var code: String = "" # Short ASCII code for terminal use
@export var display_name_key: String = ""
@export var pickup_type: PickupType = PickupType.HEAL
@export var value: int = 0 # TODO: confirm heal/damage/money amounts
