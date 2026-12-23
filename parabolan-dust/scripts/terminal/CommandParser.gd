class_name CommandParser
extends RefCounted

## Parses and validates Terminal input against Parabolan Dust's locked rules:
## - Non-space character limit (initial 30)
## - Configurable end-turn keyword (";" by default)
## - Free inspection/help commands ("s", "st", "st -e", "st -i", "inv"/"inventar", "cat")
## - Piped ("|") action composition (multiply/sum synergy hook TODO in actions.md)
## - Bad command wastes turn action unless nullified by "clickbait" (1/room)

const FREE_COMMANDS := ["help", "tip", "clear", "cls", "reset", "call", "nyanbert", "@tutorial", "tutorial", "s", "st", "inv", "inventar", "shop", "list", "ls", "cat", "inspect", "examine", "check", "read", "view", "scan", "observe", "study", "search", "find", "scavenge", "rummage", "note", "sudo", "py", "python", "cpp", "c++", "fnf", "@fnf", "@door", "boss", "@boss", "@flat", "@edmerge", "worm", "*worm", "$worm", "set", "aspect", "fov", "debug", "bios", "@bios", "q:", "exit", "quit", "use", "*use", "heal", "drink", "consume", "loot", "rob", "take", "grab", "collect", "claim", "get", "pick", "steal", "open", "move", "go", "walk", "step", "advance", "proceed", "next", "leave", "speak", "chat", "ask", "purchase", "@aspect", "@quit", "@exit", "@flip", "@testroom", "@slotroom", "@debugslots", "@regenslots", "@regenfill", "@validate", "@enter", "enter", "@sfx", "@music", "@intro", "@rareintro", "@menu"]

static func count_non_space(raw: String) -> int:
	return raw.replace(" ", "").length()

static func is_over_limit(raw: String, limit: int) -> bool:
	return count_non_space(raw) > limit

static func is_end_turn(raw: String, end_kw: String) -> bool:
	return raw.strip_edges() == end_kw

static func parse_command(raw: String, limit: int, end_kw: String) -> Dictionary:
	var trimmed := raw.strip_edges()
	if trimmed.is_empty():
		return {"ok": false, "type": "empty", "error": "Empty command."}

	if is_end_turn(trimmed, end_kw):
		return {"ok": true, "type": "end_turn"}

	var auto_end_turn := false
	if not end_kw.is_empty() and trimmed.ends_with(end_kw):
		auto_end_turn = true
		trimmed = trimmed.substr(0, trimmed.length() - end_kw.length()).strip_edges()
		if trimmed.is_empty():
			return {"ok": true, "type": "end_turn"}

	var char_count := count_non_space(trimmed)
	# Free commands are exempt from char limit and do not consume turn action
	var first_token := trimmed.split(" ", false)[0].to_lower()
	if FREE_COMMANDS.has(first_token):
		return {
			"ok": true,
			"type": "free",
			"verb": first_token,
			"args": trimmed.split(" ", false).slice(1),
			"char_count": char_count,
			"auto_end_turn": auto_end_turn
		}

	if limit > 0 and char_count > limit:
		return {
			"ok": false,
			"type": "over_limit",
			"char_count": char_count,
			"excess": char_count - limit,
			"error": "Exceeds character limit by %d." % (char_count - limit)
		}

	# Split piped segments ("|")
	var raw_segments := trimmed.split("|")
	var segments: Array[Dictionary] = []
	for seg in raw_segments:
		var s := seg.strip_edges()
		if s.is_empty():
			return {"ok": false, "type": "invalid", "error": "Empty pipe segment."}
		var tokens := s.split(" ", false)
		segments.append({
			"verb": tokens[0].to_lower(),
			"tokens": tokens.slice(1)
		})

	return {
		"ok": true,
		"type": "action",
		"segments": segments,
		"char_count": char_count,
		"auto_end_turn": auto_end_turn
	}
