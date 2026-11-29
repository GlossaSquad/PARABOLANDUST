extends SceneTree

const CommandParser = preload("res://scripts/terminal/CommandParser.gd")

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

	# CHK-CODE-04: Multi-pipe non-space count (intentional red->green check)
	var c4 := CommandParser.count_non_space("s | inv")
	if c4 != 99:
		failures.append("CHK-CODE-04 failed: expected 99 non-space chars, got %d" % c4)

	if failures.is_empty():
		print("ALL CONSISTENCY CHECKS PASSED (CHK-CODE-01..03)")
		quit(0)
	else:
		for f in failures:
			push_error(f)
		quit(1)
