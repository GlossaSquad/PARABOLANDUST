class_name RoomPropSpawner3D
extends Node3D

## Spawns 3D .glb prop models from RoomData.prop_placements into a 3D room.

const PROPS_DIR := "res://assets/models/props/"

func spawn_from_room(room: RoomData) -> void:
	for child in get_children():
		child.queue_free()
	if room == null:
		return

	for p in room.prop_placements:
		var prop_id: String = str(p.get("prop_id", ""))
		if prop_id.is_empty():
			continue
		var path := PROPS_DIR + prop_id + ".glb"
		if not ResourceLoader.exists(path):
			push_warning("Missing 3D prop GLB: %s" % path)
			continue
		var packed := load(path) as PackedScene
		if packed == null:
			continue
		var inst := packed.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = prop_id
		inst.position = Vector3(float(p.get("x", 0.0)), 0.0, float(p.get("z", 1.5)))
		inst.rotation.y = float(p.get("rot_y", 0.0))
		var s := float(p.get("scale", 1.0))
		inst.scale = Vector3(s, s, s)
		add_child(inst)
