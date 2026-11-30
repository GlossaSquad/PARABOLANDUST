extends SceneTree

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")
const RoomData = preload("res://scripts/data/RoomData.gd")
const PropPlacementGenerator = preload("res://scripts/systems/PropPlacementGenerator.gd")
const Tablet3DScript = preload("res://scripts/ui/Tablet3D.gd")
const RoomConnectivityGraph = preload("res://scripts/systems/RoomConnectivityGraph.gd")

## Headless Consistency Check Suite (CHK-CODE-01..06) for Parabolan Dust.
## Run with: godot --headless --path D:\PARABOLANDUST\parabolan-dust -s res://tests/test_consistency.gd

func _init() -> void:
	var failures: Array[String] = []

	# CHK-CODE-01: Non-space character counter & over-limit block
	var c1 := CommandParser.count_non_space("attack r | heal")
	if c1 != 12:
		failures.append("CHK-CODE-01 failed: expected 12 non-space chars, got %d" % c1)

	var over := CommandParser.parse_command("aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa", 30, ";")
	if over["ok"] or over["type"] != "over_limit" or over["excess"] != 1:
		failures.append("CHK-CODE-01 failed: 31-char string must be blocked as over_limit with excess=1")

	# CHK-CODE-02: Free commands (s, st, inv) & ";" end-turn exempt
	var free_s := CommandParser.parse_command("s", 30, ";")
	if not free_s["ok"] or free_s["type"] != "free":
		failures.append("CHK-CODE-02 failed: 's' must parse as free command")

	var end_t := CommandParser.parse_command(";", 30, ";")
	if not end_t["ok"] or end_t["type"] != "end_turn":
		failures.append("CHK-CODE-02 failed: ';' must parse as end_turn")

	# CHK-CODE-03: Pipe parsing
	var piped := CommandParser.parse_command("attack r | defend", 30, ";")
	if not piped["ok"] or piped["segments"].size() != 2:
		failures.append("CHK-CODE-03 failed: valid 2-stage pipe must parse 2 segments")

	# CHK-CODE-04: Multi-pipe non-space count
	var c4 := CommandParser.count_non_space("s | inv")
	if c4 != 5:
		failures.append("CHK-CODE-04 failed: expected 5 non-space chars, got %d" % c4)

	# CHK-CODE-05: Deterministic non-overlapping room prop placement
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var props := PropPlacementGenerator.generate_for_room(RoomData.RoomType.SHOP, rng, 5)
	if props.size() != 5:
		failures.append("CHK-CODE-05 failed: expected 5 prop placements, got %d" % props.size())
	for i in range(props.size()):
		if absf(float(props[i]["x"])) < 0.95:
			failures.append("CHK-CODE-05 failed: prop %s entered center clear zone" % props[i]["prop_id"])
		for j in range(i + 1, props.size()):
			var dx := float(props[i]["x"]) - float(props[j]["x"])
			var dz := float(props[i]["z"]) - float(props[j]["z"])
			if sqrt(dx * dx + dz * dz) < 1.04:
				failures.append("CHK-CODE-05 failed: props %d and %d overlap" % [i, j])

	# CHK-CODE-06: @testroom parses as free command
	var tr := CommandParser.parse_command("@testroom", 30, ";")
	if not tr["ok"] or tr["type"] != "free" or tr["verb"] != "@testroom":
		failures.append("CHK-CODE-06 failed: '@testroom' must parse as free command")

	# CHK-CODE-07: Tablet zoom clamp
	var tab := Tablet3DScript.new()
	tab.adjust_zoom(5.0)
	if tab._zoom_offset > Tablet3DScript.ZOOM_MAX + 0.001:
		failures.append("CHK-CODE-07 failed: tablet zoom exceeded ZOOM_MAX")
	tab.free()

	# CHK-CODE-08: Connectivity graph generates themed liminal 3D room with zones & nature
	var g_rng := RandomNumberGenerator.new()
	g_rng.seed = 777
	var spec := RoomConnectivityGraph.generate_connected_room(g_rng, "shop")
	if spec["theme_id"] != "overgrown_shop" or spec["placements"].size() < 8:
		failures.append("CHK-CODE-08 failed: invalid connected room spec")
	var has_tabletop := false
	var has_nature := false
	for p in spec["placements"]:
		if p.get("zone") == "tabletop" and float(p.get("y", 0.0)) > 0.4:
			has_tabletop = true
		if p.get("zone") == "nature_intrusion" and bool(p.get("allow_wall_clip", false)):
			has_nature = true
	if not has_tabletop or not has_nature:
		failures.append("CHK-CODE-08 failed: missing tabletop socket or wall-clipping nature zone")

	if failures.is_empty():
		print("ALL CONSISTENCY CHECKS PASSED (CHK-CODE-01..03)")
		quit(0)
	else:
		for f in failures:
			push_error(f)
		quit(1)
