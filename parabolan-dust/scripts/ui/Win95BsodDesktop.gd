extends Control

## Authentic Windows 95 Desktop Boss — Multi-App Retro Gauntlet.
## Uses Win95 icons from assets/ui/win95/, beveled 3D chrome, Start taskbar, and 3 playable apps:
## MINESWEEP.EXE, PAINT.EXE, and SOLITAIRE.EXE. Complete all 3 to reboot and defeat the boss.

signal boss_finished(won: bool)

const BG_TEAL := Color(0.0, 0.502, 0.502, 1.0)
const WIN_FACE := Color(0.753, 0.753, 0.753, 1.0)
const WIN_LIGHT := Color(1.0, 1.0, 1.0, 1.0)
const WIN_SHADOW := Color(0.502, 0.502, 0.502, 1.0)
const WIN_DARK := Color(0.0, 0.0, 0.0, 1.0)
const WIN_NAVY := Color(0.0, 0.0, 0.502, 1.0)

var _active: bool = false
var _font: Font = null
var _icons: Dictionary = {}
var _current_app: String = "minesweeper"
var _done_apps: Dictionary = {"minesweeper": false, "paint": false, "solitaire": false}
var _status_msg: String = "FATAL EXCEPTION 0E — Clear Minesweeper, Paint & Solitaire to reboot!"

# Minesweeper 5x5
const MS_W := 5
const MS_H := 5
const MS_MINES := 4
var _ms_mines: Array[bool] = []
var _ms_open: Array[bool] = []
var _ms_flag: Array[bool] = []

# Paint 6x4 VRAM patch
const PT_W := 6
const PT_H := 4
var _pt_corrupt: Array[bool] = []

# Solitaire 6-card ascending click defrag (A..6)
var _sol_cards: Array[int] = []
var _sol_next: int = 1

var _btn_rects: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = load("res://assets/fonts/consolab.ttf") as Font
	_load_win95_icons()

func _load_icon_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			return t
	var abs_p := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null:
			return ImageTexture.create_from_image(img)
	return null

func _load_win95_icons() -> void:
	_icons["start"] = _load_icon_tex("res://assets/ui/win95/Start.png")
	_icons["minesweeper"] = _load_icon_tex("res://assets/ui/win95/Program.png")
	_icons["paint"] = _load_icon_tex("res://assets/ui/win95/Paint.png")
	_icons["solitaire"] = _load_icon_tex("res://assets/ui/win95/MyComputer.png")

func is_boss_active() -> bool:
	return _active

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func _get_rs() -> Node:
	return get_node_or_null("/root/RunState") if is_inside_tree() else null

func _stage3d() -> Node:
	return get_tree().root.find_child("RoomStage3D", true, false) if is_inside_tree() else null

func start_boss() -> void:
	_active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()
	if is_inside_tree():
		var tab := get_tree().root.find_child("Tablet3D", true, false)
		if tab != null:
			if tab.has_method("is_flipped") and bool(tab.is_flipped()) and tab.has_method("toggle_flip"):
				tab.toggle_flip()
			if tab.has_method("is_stowed") and bool(tab.is_stowed()) and tab.has_method("pick_up_tablet"):
				tab.pick_up_tablet(0.25)
	_done_apps = {"minesweeper": false, "paint": false, "solitaire": false}
	_current_app = "minesweeper"
	_status_msg = "Clear MINESWEEP, PAINT, & SOLITAIRE to reboot Windows 95!"
	_init_minesweeper()
	_init_paint()
	_init_solitaire()
	_rebuild_btn_rects()
	var am := _get_am()
	if am and am.has_method("play_music"):
		var track := str(am.pick_bsod_track()) if am.has_method("pick_bsod_track") else "boss_bsod"
		am.play_music(track, 0.35, true)
	queue_redraw()

func finish_boss(won: bool) -> void:
	if not _active:
		return
	_active = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_finished.emit(won)

func _get_mine_target() -> int:
	var rs := _get_rs()
	return MS_MINES + (1 if (rs != null and int(rs.get("loop_count")) >= 2) else 0)

func _init_minesweeper() -> void:
	_ms_mines.clear()
	_ms_open.clear()
	_ms_flag.clear()
	for _i in range(MS_W * MS_H):
		_ms_mines.append(false)
		_ms_open.append(false)
		_ms_flag.append(false)
	var placed := 0
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var mine_target := _get_mine_target()
	while placed < mine_target:
		var idx := rng.randi_range(0, MS_W * MS_H - 1)
		if not _ms_mines[idx]:
			_ms_mines[idx] = true
			placed += 1

func _init_paint() -> void:
	_pt_corrupt.clear()
	for _i in range(PT_W * PT_H):
		_pt_corrupt.append(false)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var placed := 0
	var rs_p := _get_rs()
	var corrupt_target := 7 if (rs_p != null and int(rs_p.get("loop_count")) >= 2) else 5
	while placed < corrupt_target:
		var idx := rng.randi_range(0, PT_W * PT_H - 1)
		if not _pt_corrupt[idx]:
			_pt_corrupt[idx] = true
			placed += 1

func _init_solitaire() -> void:
	_sol_cards = [1, 2, 3, 4, 5, 6]
	_sol_cards.shuffle()
	_sol_next = 1

func _ms_adj_mines(x: int, y: int) -> int:
	var c := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0: continue
			var nx := x + dx
			var ny := y + dy
			if nx >= 0 and nx < MS_W and ny >= 0 and ny < MS_H:
				if _ms_mines[ny * MS_W + nx]:
					c += 1
	return c

func _ms_reveal(x: int, y: int) -> void:
	if x < 0 or x >= MS_W or y < 0 or y >= MS_H:
		return
	var idx := y * MS_W + x
	if _ms_open[idx] or _ms_flag[idx]:
		return
	_ms_open[idx] = true
	if _ms_adj_mines(x, y) == 0:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx != 0 or dy != 0:
					_ms_reveal(x + dx, y + dy)

func _check_all_done() -> void:
	if _done_apps["minesweeper"] and _done_apps["paint"] and _done_apps["solitaire"]:
		var am := _get_am()
		if am and am.has_method("play_sfx"):
			am.play_sfx("item_attained")
		finish_boss(true)

func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
			_handle_click(mb.position, mb.button_index == MOUSE_BUTTON_RIGHT)
			accept_event()

func _input(event: InputEvent) -> void:
	if not _active or not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo or k.ctrl_pressed or k.alt_pressed:
		return
	var next_app := ""
	match k.keycode:
		KEY_1:
			next_app = "minesweeper"
		KEY_2:
			next_app = "paint"
		KEY_3:
			next_app = "solitaire"
	if not next_app.is_empty():
		_current_app = next_app
		var am := _get_am()
		if am:
			am.play_sfx("menu_select", 0.04, 0.08)
		queue_redraw()
		get_viewport().set_input_as_handled()

func _get_window_rect() -> Rect2:
	return Rect2(106.0, 8.0, size.x - 116.0, size.y - 42.0)

func _rebuild_btn_rects() -> void:
	_btn_rects.clear()
	var apps := ["minesweeper", "paint", "solitaire"]
	for i in range(apps.size()):
		_btn_rects[apps[i]] = Rect2(8.0, 10.0 + float(i) * 76.0, 88.0, 66.0)
	var wr := _get_window_rect()
	var tb := Rect2(wr.position.x + 4.0, wr.position.y + 4.0, wr.size.x - 8.0, 24.0)
	_btn_rects["win_close"] = Rect2(tb.end.x - 20.0, tb.position.y + 3.0, 17.0, 17.0)
	_btn_rects["abort"] = Rect2(4.0, size.y - 28.0, 72.0, 24.0)

func _get_solitaire_layout(wr: Rect2) -> Dictionary:
	var felt_rect := Rect2(wr.position.x + 10.0, wr.position.y + 44.0, wr.size.x - 20.0, wr.size.y - 76.0)
	var card_w := minf(56.0, (wr.size.x - 64.0) / 6.0)
	var card_h := card_w * 1.4
	var gap := 8.0
	var total_w := card_w * 6.0 + gap * 5.0
	var sx := wr.position.x + (wr.size.x - total_w) * 0.5
	var sy := felt_rect.position.y + (felt_rect.size.y - card_h) * 0.5
	return {
		"felt_rect": felt_rect,
		"card_w": card_w,
		"card_h": card_h,
		"gap": gap,
		"sx": sx,
		"sy": sy,
	}

func _handle_click(pos: Vector2, is_right: bool) -> void:
	var am := _get_am()
	var rs := _get_rs()
	if _btn_rects.is_empty():
		_rebuild_btn_rects()

	for k in _btn_rects.keys():
		var r: Rect2 = _btn_rects[k]
		if r.has_point(pos):
			if k == "abort" or k == "win_close":
				finish_boss(false)
				return
			_current_app = str(k)
			if am: am.play_sfx("menu_select", 0.04, 0.08)
			queue_redraw()
			return

	var wr := _get_window_rect()
	if not wr.has_point(pos):
		return

	if _current_app == "minesweeper" and not _done_apps["minesweeper"]:
		var cell := minf(40.0, (wr.size.y - 96.0) / float(MS_H))
		var gx := wr.position.x + (wr.size.x - cell * MS_W) * 0.5
		var gy := wr.position.y + 46.0
		var cx := int(floor((pos.x - gx) / cell))
		var cy := int(floor((pos.y - gy) / cell))
		if cx >= 0 and cx < MS_W and cy >= 0 and cy < MS_H:
			var idx := cy * MS_W + cx
			if is_right:
				if not _ms_open[idx]:
					_ms_flag[idx] = not _ms_flag[idx]
			else:
				if _ms_flag[idx]:
					return
				if _ms_mines[idx]:
					if rs: rs.hp = maxi(1, int(rs.hp) - 8)
					if am: am.play_sfx("bomb_explode", 0.04, 0.25)
					var s3d := _stage3d()
					if s3d and s3d.has_method("play_enemy_attack"):
						s3d.play_enemy_attack()
					_status_msg = "BOOM! Hit a mine (-8 HP)! Board reset."
					_init_minesweeper()
				else:
					_ms_reveal(cx, cy)
					if am: am.play_sfx("menu_select", 0.04, 0.08)
					var safe_left := 0
					for i in range(MS_W * MS_H):
						if not _ms_mines[i] and not _ms_open[i]:
							safe_left += 1
					if safe_left == 0:
						_done_apps["minesweeper"] = true
						_status_msg = "MINESWEEP.EXE CLEARED! -33% BOSS INTEGRITY! Open PAINT or SOLITAIRE."
						if am: am.play_sfx("item_attained")
						var s3d_ok := _stage3d()
						if s3d_ok and s3d_ok.has_method("play_enemy_hit_flash"):
							s3d_ok.play_enemy_hit_flash()
						_check_all_done()
			queue_redraw()

	elif _current_app == "paint" and not _done_apps["paint"]:
		var cell := minf(44.0, (wr.size.y - 96.0) / float(PT_H))
		var gx := wr.position.x + (wr.size.x - cell * PT_W) * 0.5
		var gy := wr.position.y + 52.0
		var cx := int(floor((pos.x - gx) / cell))
		var cy := int(floor((pos.y - gy) / cell))
		if cx >= 0 and cx < PT_W and cy >= 0 and cy < PT_H:
			var idx := cy * PT_W + cx
			if _pt_corrupt[idx]:
				_pt_corrupt[idx] = false
				if am: am.play_sfx("menu_select", 0.05, 0.08)
				var rem := 0
				for b in _pt_corrupt:
					if b: rem += 1
				if rem == 0:
					_done_apps["paint"] = true
					_status_msg = "PAINT.EXE VRAM PATCHED! -33% BOSS INTEGRITY! Complete remaining apps."
					if am: am.play_sfx("item_attained")
					var s3d := _stage3d()
					if s3d and s3d.has_method("play_enemy_hit_flash"):
						s3d.play_enemy_hit_flash()
					_check_all_done()
			queue_redraw()

	elif _current_app == "solitaire" and not _done_apps["solitaire"]:
		var sol := _get_solitaire_layout(wr)
		var card_w: float = float(sol["card_w"])
		var card_h: float = float(sol["card_h"])
		var gap: float = float(sol["gap"])
		var sx: float = float(sol["sx"])
		var sy: float = float(sol["sy"])
		for i in range(_sol_cards.size()):
			var cr := Rect2(sx + float(i) * (card_w + gap), sy, card_w, card_h)
			if cr.has_point(pos):
				var val := _sol_cards[i]
				if val < _sol_next:
					return
				if val == _sol_next:
					_sol_next += 1
					if am: am.play_sfx("menu_select", 0.04, 0.08)
					if _sol_next > 6:
						_done_apps["solitaire"] = true
						_status_msg = "SOLITAIRE.EXE DEFRAGGED! -34% BOSS INTEGRITY!"
						if am: am.play_sfx("item_attained")
						var s3d := _stage3d()
						if s3d and s3d.has_method("play_enemy_hit_flash"):
							s3d.play_enemy_hit_flash()
						_check_all_done()
				else:
					if rs: rs.hp = maxi(1, int(rs.hp) - 4)
					if am: am.play_sfx("bad_command")
					var s3d_bad := _stage3d()
					if s3d_bad and s3d_bad.has_method("play_enemy_attack"):
						s3d_bad.play_enemy_attack()
					_status_msg = "Wrong card! Click in order A -> 2 -> 3 -> 4 -> 5 -> 6 (-4 HP)."
				queue_redraw()
				return

func _draw_bevel_box(r: Rect2, raised: bool, fill_col: Color = WIN_FACE) -> void:
	draw_rect(r, fill_col, true)
	var tl := WIN_LIGHT if raised else WIN_SHADOW
	var br := WIN_DARK if raised else WIN_LIGHT
	var br_in := WIN_SHADOW if raised else WIN_FACE
	draw_line(r.position, Vector2(r.end.x, r.position.y), tl, 2.0)
	draw_line(r.position, Vector2(r.position.x, r.end.y), tl, 2.0)
	draw_line(Vector2(r.position.x, r.end.y), r.end, br, 2.0)
	draw_line(Vector2(r.end.x, r.position.y), r.end, br, 2.0)
	draw_line(Vector2(r.position.x + 1.0, r.end.y - 1.0), Vector2(r.end.x - 1.0, r.end.y - 1.0), br_in, 1.0)
	draw_line(Vector2(r.end.x - 1.0, r.position.y + 1.0), Vector2(r.end.x - 1.0, r.end.y - 1.0), br_in, 1.0)

func _draw() -> void:
	if not _active:
		return
	var sz := size
	_rebuild_btn_rects()

	# Authentic Win95 teal desktop
	draw_rect(Rect2(Vector2.ZERO, sz), BG_TEAL, true)

	# Desktop shortcut icons on the left (scaled cleanly for 560x280 tablet screen)
	var apps := [
		["minesweeper", "Minesweep"],
		["paint", "Paint.exe"],
		["solitaire", "Solitaire"],
	]
	for i in range(apps.size()):
		var aid: String = apps[i][0]
		var lbl: String = apps[i][1]
		var ir := Rect2(8.0, 10.0 + float(i) * 76.0, 88.0, 66.0)
		_btn_rects[aid] = ir
		if _current_app == aid:
			draw_rect(ir, Color(0.0, 0.0, 0.5, 0.45), true)
		var tex: Texture2D = _icons.get(aid, null)
		if tex != null:
			draw_texture_rect(tex, Rect2(ir.position.x + 28.0, ir.position.y + 4.0, 32.0, 32.0), false)
		else:
			_draw_bevel_box(Rect2(ir.position.x + 28.0, ir.position.y + 4.0, 32.0, 32.0), true)
		if _font:
			var tag := lbl + (" [OK]" if _done_apps[aid] else "")
			draw_string(_font, Vector2(ir.position.x, ir.position.y + 52.0), tag, HORIZONTAL_ALIGNMENT_CENTER, ir.size.x, 10, Color.YELLOW if _done_apps[aid] else Color.WHITE)

	# Active Win95 Window with classic beveled chrome + BOSS INTEGRITY PURGE BAR + X button
	var wr := _get_window_rect()
	_draw_bevel_box(wr, true, WIN_FACE)
	var tb := Rect2(wr.position.x + 4.0, wr.position.y + 4.0, wr.size.x - 8.0, 24.0)
	draw_rect(tb, WIN_NAVY, true)
	var close_r := Rect2(tb.end.x - 20.0, tb.position.y + 3.0, 17.0, 17.0)
	_btn_rects["win_close"] = close_r
	_draw_bevel_box(close_r, true, WIN_FACE)
	var cleared_n := (1 if _done_apps["minesweeper"] else 0) + (1 if _done_apps["paint"] else 0) + (1 if _done_apps["solitaire"] else 0)
	var boss_hp_pct := maxi(0, 100 - cleared_n * 33 - (1 if cleared_n == 3 else 0))
	if _font:
		draw_string(_font, tb.position + Vector2(8.0, 17.0), "%s.EXE | BSOD BOSS HP: %d%% (%d/3 PURGED)" % [_current_app.to_upper(), boss_hp_pct, cleared_n], HORIZONTAL_ALIGNMENT_LEFT, tb.size.x - 36.0, 11, Color.YELLOW if cleared_n > 0 else Color.WHITE)
		draw_string(_font, close_r.position + Vector2(4.0, 13.0), "X", HORIZONTAL_ALIGNMENT_LEFT, 14.0, 12, Color.BLACK)
	# Visual Boss Integrity HP bar right under the titlebar
	var hp_bg := Rect2(wr.position.x + 8.0, wr.position.y + 30.0, wr.size.x - 16.0, 10.0)
	_draw_bevel_box(hp_bg, false, Color(0.15, 0.05, 0.08))
	var fill_w := maxf(0.0, (hp_bg.size.x - 4.0) * (float(boss_hp_pct) / 100.0))
	if fill_w > 0.5:
		draw_rect(Rect2(hp_bg.position.x + 2.0, hp_bg.position.y + 2.0, fill_w, hp_bg.size.y - 4.0), Color(0.88, 0.16, 0.22), true)

	# Render active app body
	if _current_app == "minesweeper":
		var cell := minf(40.0, (wr.size.y - 96.0) / float(MS_H))
		var gx := wr.position.x + (wr.size.x - cell * MS_W) * 0.5
		var gy := wr.position.y + 46.0
		_draw_bevel_box(Rect2(gx - 4.0, gy - 4.0, cell * MS_W + 8.0, cell * MS_H + 8.0), false, WIN_FACE)
		for y in range(MS_H):
			for x in range(MS_W):
				var idx := y * MS_W + x
				var cr := Rect2(gx + x * cell, gy + y * cell, cell - 1.0, cell - 1.0)
				_draw_bevel_box(cr, not _ms_open[idx], Color(0.82, 0.82, 0.82) if _ms_open[idx] else WIN_FACE)
				if _font:
					if _ms_open[idx]:
						var n := _ms_adj_mines(x, y)
						if n > 0:
							draw_string(_font, cr.position + Vector2(cell * 0.34, cell * 0.68), str(n), HORIZONTAL_ALIGNMENT_LEFT, cell, 15, Color.BLUE if n == 1 else Color.RED)
					elif _ms_flag[idx]:
						draw_string(_font, cr.position + Vector2(cell * 0.32, cell * 0.68), "F", HORIZONTAL_ALIGNMENT_LEFT, cell, 15, Color.RED)
		if _font:
			draw_string(_font, Vector2(wr.position.x + 12.0, wr.end.y - 12.0), "L-Click: Reveal | R-Click: Flag (%d mines)" % _get_mine_target(), HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 24.0, 11, Color.BLACK)

	elif _current_app == "paint":
		var cell := minf(44.0, (wr.size.y - 96.0) / float(PT_H))
		var gx := wr.position.x + (wr.size.x - cell * PT_W) * 0.5
		var gy := wr.position.y + 52.0
		_draw_bevel_box(Rect2(gx - 4.0, gy - 4.0, cell * PT_W + 8.0, cell * PT_H + 8.0), false, Color.WHITE)
		for y in range(PT_H):
			for x in range(PT_W):
				var idx := y * PT_W + x
				var cr := Rect2(gx + x * cell, gy + y * cell, cell - 2.0, cell - 2.0)
				draw_rect(cr, Color(0.95, 0.12, 0.45) if _pt_corrupt[idx] else Color.WHITE, true)
				draw_rect(cr, WIN_SHADOW, false, 1.0)
		if _font:
			draw_string(_font, Vector2(wr.position.x + 12.0, wr.end.y - 12.0), "Click all magenta VRAM glitch blocks to paint them clean!", HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 24.0, 11, Color.BLACK)

	elif _current_app == "solitaire":
		var sol := _get_solitaire_layout(wr)
		var felt_rect: Rect2 = sol["felt_rect"]
		var card_w: float = float(sol["card_w"])
		var card_h: float = float(sol["card_h"])
		var gap: float = float(sol["gap"])
		var sx: float = float(sol["sx"])
		var sy: float = float(sol["sy"])
		_draw_bevel_box(felt_rect, false, Color(0.0, 0.45, 0.16))
		for i in range(_sol_cards.size()):
			var val := _sol_cards[i]
			var cleared := val < _sol_next
			var cr := Rect2(sx + float(i) * (card_w + gap), sy, card_w, card_h)
			_draw_bevel_box(cr, not cleared, Color(0.45, 0.88, 0.52) if cleared else Color.WHITE)
			if _font:
				var txt := "A" if val == 1 else str(val)
				draw_string(_font, cr.position + Vector2(card_w * 0.34, card_h * 0.62), txt, HORIZONTAL_ALIGNMENT_LEFT, card_w, 22, Color.BLACK if cleared else Color.RED)
		if _font:
			draw_string(_font, Vector2(wr.position.x + 12.0, wr.end.y - 12.0), "Click cards in order: A -> 2 -> 3 -> 4 -> 5 -> 6", HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 24.0, 11, Color.BLACK)

	if bool(_done_apps.get(_current_app, false)):
		var badge_w := minf(260.0, wr.size.x - 24.0)
		var badge_h := 36.0
		var badge_r := Rect2(wr.position.x + (wr.size.x - badge_w) * 0.5, wr.position.y + (wr.size.y - badge_h) * 0.5, badge_w, badge_h)
		_draw_bevel_box(badge_r, true, Color(0.08, 0.36, 0.14))
		if _font:
			draw_string(_font, Vector2(badge_r.position.x + 8.0, badge_r.position.y + 23.0), "PURGED! Select next app on left", HORIZONTAL_ALIGNMENT_CENTER, badge_r.size.x - 16.0, 11, Color.YELLOW)

	# Classic Win95 Bottom Taskbar + Start Button + Clock
	var bar_r := Rect2(0.0, sz.y - 32.0, sz.x, 32.0)
	_draw_bevel_box(bar_r, true, WIN_FACE)
	var start_r := Rect2(4.0, sz.y - 28.0, 72.0, 24.0)
	_btn_rects["abort"] = start_r
	_draw_bevel_box(start_r, true, WIN_FACE)
	var start_tex: Texture2D = _icons.get("start", null)
	if start_tex != null:
		draw_texture_rect(start_tex, Rect2(start_r.position.x + 4.0, start_r.position.y + 4.0, 16.0, 16.0), false)
	if _font:
		draw_string(_font, start_r.position + Vector2(24.0, 17.0), "Exit", HORIZONTAL_ALIGNMENT_LEFT, 44.0, 12, Color.BLACK)
		draw_string(_font, Vector2(86.0, sz.y - 11.0), _status_msg, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 165.0, 11, Color.BLACK)
	var clock_r := Rect2(sz.x - 72.0, sz.y - 27.0, 66.0, 22.0)
	_draw_bevel_box(clock_r, false, WIN_FACE)
	if _font:
		draw_string(_font, clock_r.position + Vector2(10.0, 15.0), "11:59 PM", HORIZONTAL_ALIGNMENT_LEFT, 56.0, 11, Color.BLACK)
