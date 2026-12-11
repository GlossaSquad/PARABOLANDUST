extends Control

## No-Tablet / Pencil-on-Paper Boss overlay.
## Hides the 3D tablet; player draws commands by hand with a pencil on lined paper.
## Drawn strokes are recognized by HandwritingCommandParser and transferred into CommandParser.

signal boss_finished(won: bool)

const HandwritingCommandParser = preload("res://scripts/systems/HandwritingCommandParser.gd")

var _active: bool = false
var _font: Font = null
var _boss_hp: int = 60
var _boss_max_hp: int = 60
var _strokes: Array = [] # Array of Array[Vector2]
var _drawing: bool = false
var _command_buf: String = ""
var _status_line: String = "Tablet stolen! Draw a letter on the pad, click ADD CHAR, then RUN CODE (e.g. $atk)."
var _btn_rects: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = load("res://assets/fonts/consolab.ttf") as Font

func is_boss_active() -> bool:
	return _active

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func _get_rs() -> Node:
	return get_node_or_null("/root/RunState") if is_inside_tree() else null

func _stage3d() -> Node:
	return get_tree().root.find_child("RoomStage3D", true, false) if is_inside_tree() else null

func _set_tablet_visible(v: bool) -> void:
	if not is_inside_tree():
		return
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null:
		if v and tab.has_method("play_bring_back"):
			tab.play_bring_back(0.32)
			return
		elif not v and tab.has_method("play_put_away"):
			tab.play_put_away(0.30)
			return
	var tab_cont := get_tree().root.find_child("Tablet3DContainer", true, false) as Control
	if tab_cont:
		tab_cont.visible = v

func start_boss() -> void:
	_active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var rs := _get_rs()
	var repeat_bonus := 15 if (rs != null and int(rs.get("loop_count")) >= 2) else 0
	_boss_max_hp = 60 + repeat_bonus
	_boss_hp = _boss_max_hp
	_strokes.clear()
	_drawing = false
	_command_buf = ""
	_status_line = "Tablet stolen! Draw letters on paper -> ADD CHAR -> RUN CODE (transfers to CommandParser)."
	_set_tablet_visible(false)
	var am := _get_am()
	if am and am.has_method("play_music"):
		am.play_music("boss_pencil", 0.35, true)
	queue_redraw()

func finish_boss(won: bool) -> void:
	if not _active:
		return
	_active = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set_tablet_visible(true)
	boss_finished.emit(won)

func _get_paper_rect() -> Rect2:
	var pw := minf(620.0, size.x - 48.0)
	var ph := minf(310.0, size.y - 60.0)
	return Rect2((size.x - pw) * 0.5, size.y - ph - 20.0, pw, ph)

func _get_pad_rect() -> Rect2:
	var pr := _get_paper_rect()
	return Rect2(pr.position.x + 18.0, pr.position.y + 72.0, pr.size.x - 160.0, pr.size.y - 110.0)

func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				for k in _btn_rects.keys():
					if (_btn_rects[k] as Rect2).has_point(mb.position):
						_on_button(str(k))
						accept_event()
						return
				var pad := _get_pad_rect()
				if pad.has_point(mb.position):
					_drawing = true
					_strokes.append([mb.position - pad.position])
					var am := _get_am()
					if am: am.play_sfx("key_type", 0.08, 0.08)
					queue_redraw()
					accept_event()
			else:
				_drawing = false
	elif event is InputEventMouseMotion and _drawing:
		var mm := event as InputEventMouseMotion
		var pad := _get_pad_rect()
		if pad.has_point(mm.position) and not _strokes.is_empty():
			var cur: Array = _strokes[_strokes.size() - 1]
			cur.append(mm.position - pad.position)
			queue_redraw()
			accept_event()

func _on_button(btn: String) -> void:
	var am := _get_am()
	var rs := _get_rs()
	match btn:
		"add":
			var ch := HandwritingCommandParser.recognize_glyph(_strokes)
			if ch.is_empty():
				_status_line = "Draw a letter on the paper pad first!"
			else:
				_command_buf += ch
				_strokes.clear()
				_status_line = "Recognized '%s' -> buffer: '%s'" % [ch, _command_buf]
				if am: am.play_sfx("menu_select", 0.04, 0.08)
		"space":
			_command_buf += " "
			_strokes.clear()
		"bksp":
			if _command_buf.length() > 0:
				_command_buf = _command_buf.substr(0, _command_buf.length() - 1)
		"clear":
			_strokes.clear()
		"run":
			if not _strokes.is_empty():
				var extra := HandwritingCommandParser.recognize_glyph(_strokes)
				if not extra.is_empty():
					_command_buf += extra
				_strokes.clear()
			_execute_handwritten_command(rs, am)
		"leave":
			finish_boss(false)
			return
	queue_redraw()

func _execute_handwritten_command(rs: Node, am: Node) -> void:
	var limit := int(rs.get_effective_char_limit()) if rs != null else 30
	var end_kw := str(rs.end_turn_keyword) if rs != null else ";"
	var parsed := HandwritingCommandParser.transfer_to_command_parser(_command_buf, limit, end_kw)
	var raw_cmd := str(parsed.get("raw_handwritten", _command_buf))
	_command_buf = ""

	if not bool(parsed.get("ok", false)):
		_status_line = "Parser rejected '%s': %s" % [raw_cmd, str(parsed.get("error", "invalid"))]
		if am: am.play_sfx("bad_command")
		return

	if str(parsed.get("type", "")) == "action":
		var segs: Array = parsed.get("segments", [])
		var dmg := 0
		var mult := 1.0
		var blocked := false
		for seg in segs:
			var v := str(seg.get("verb", "")).trim_prefix("$").to_lower()
			if v in ["atk", "attack", "a", "hit"]:
				dmg += int(rs.base_atk) if rs != null else 10
			elif v in ["foc", "focus", "f"]:
				mult *= 1.5
			elif v in ["def", "defend", "d"]:
				blocked = true
		var final_dmg := int(round(float(dmg) * mult))
		if final_dmg > 0:
			_boss_hp = maxi(0, _boss_hp - final_dmg)
			if am: am.play_sfx("attack_pipe" if segs.size() > 1 else "attack")
			var s3d_hit := _stage3d()
			if s3d_hit and s3d_hit.has_method("play_enemy_hit_flash"):
				s3d_hit.play_enemy_hit_flash()
			_status_line = "Parsed '%s' -> Dealt %d DMG! (Boss %d/%d HP)" % [raw_cmd, final_dmg, _boss_hp, _boss_max_hp]
			if _boss_hp <= 0:
				if rs: rs.add_pickup("coins", 40)
				if am: am.play_sfx("item_attained")
				finish_boss(true)
				return
		elif blocked:
			_status_line = "Parsed '%s' -> Braced! Reduced counterattack." % raw_cmd
		else:
			_status_line = "Parsed '%s' (no combat verb like $atk / $foc / $def)." % raw_cmd

		# Boss counterattack
		var inc := 4 if blocked else 10
		var s3d_atk := _stage3d()
		if s3d_atk and s3d_atk.has_method("play_enemy_attack"):
			s3d_atk.play_enemy_attack()
		if rs != null:
			rs.hp = maxi(0, int(rs.hp) - inc)
			if int(rs.hp) <= 0:
				if am and am.has_method("play_verge_death_finale"):
					am.play_verge_death_finale()
				finish_boss(false)
	else:
		_status_line = "Parsed '%s' (%s)." % [raw_cmd, str(parsed.get("type", ""))]

func _draw() -> void:
	if not _active:
		return
	var pr := _get_paper_rect()
	var pad := _get_pad_rect()
	_btn_rects.clear()

	# Warm cream lined notebook paper
	draw_rect(pr, Color(0.95, 0.92, 0.82, 0.98), true)
	draw_rect(pr, Color(0.32, 0.28, 0.22, 1.0), false, 3.0)
	var y := pr.position.y + 32.0
	while y < pr.position.y + pr.size.y - 8.0:
		draw_line(Vector2(pr.position.x + 8.0, y), Vector2(pr.position.x + pr.size.x - 8.0, y), Color(0.72, 0.80, 0.90, 0.55), 1.0)
		y += 22.0
	draw_line(Vector2(pr.position.x + 34.0, pr.position.y + 4.0), Vector2(pr.position.x + 34.0, pr.position.y + pr.size.y - 4.0), Color(0.88, 0.42, 0.42, 0.55), 1.5)

	# Drawing box
	draw_rect(pad, Color(1.0, 0.99, 0.94, 0.95), true)
	draw_rect(pad, Color(0.25, 0.25, 0.28, 0.9), false, 2.0)

	# Render graphite pencil strokes
	for st in _strokes:
		if st is Array and st.size() >= 2:
			var pts := PackedVector2Array()
			for pt in st:
				pts.append(pad.position + (pt as Vector2))
			draw_polyline(pts, Color(0.14, 0.14, 0.16, 0.95), 3.2)

	# Right-side paper buttons
	var bx := pad.position.x + pad.size.x + 12.0
	var bw := pr.position.x + pr.size.x - bx - 12.0
	var btns := [
		["add", "ADD CHAR", Color(0.22, 0.52, 0.82)],
		["space", "SPACE", Color(0.45, 0.48, 0.52)],
		["bksp", "BKSP", Color(0.65, 0.42, 0.25)],
		["clear", "CLEAR", Color(0.55, 0.55, 0.55)],
		["run", "RUN CODE", Color(0.18, 0.65, 0.30)],
		["leave", "LEAVE", Color(0.72, 0.22, 0.22)],
	]
	for i in range(btns.size()):
		var bid: String = btns[i][0]
		var blbl: String = btns[i][1]
		var bcol: Color = btns[i][2]
		var br := Rect2(bx, pad.position.y + float(i) * 33.0, bw, 28.0)
		_btn_rects[bid] = br
		draw_rect(br, bcol, true)
		draw_rect(br, Color(0.12, 0.12, 0.14), false, 1.5)
		if _font:
			draw_string(_font, br.position + Vector2(8.0, 19.0), blbl, HORIZONTAL_ALIGNMENT_LEFT, bw - 12.0, 12, Color.WHITE)

	if _font:
		var rs := _get_rs()
		var php := int(rs.hp) if rs else 100
		draw_string(_font, pr.position + Vector2(42.0, 22.0), "PENCIL-ON-PAPER BOSS  |  BOSS HP: %d/%d  |  YOUR HP: %d" % [_boss_hp, _boss_max_hp, php], HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 52.0, 13, Color(0.15, 0.12, 0.10))
		draw_string(_font, pr.position + Vector2(42.0, 46.0), "CODE BUFFER: > %s_" % _command_buf, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 52.0, 15, Color(0.10, 0.20, 0.55))
		draw_string(_font, pr.position + Vector2(42.0, pr.size.y - 12.0), _status_line, HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 52.0, 11, Color(0.25, 0.22, 0.18))
