extends Control

## "Make Your Own Game (It Sucks Anyway)" — Nyanbert / Meowbert Terminal Minigame.
## Styled to match Parabolan Dust's monochrome phosphor-green Unix terminal aesthetic.
## 6 stages inside the 560x280 tablet viewport:
##   1. MUSIC (forever looping 4x16 tracker: L-click/drag adds note, R-click/drag deletes, DONE advances)
##   2. HERO (16x16) -> 3. SWORD (16x16) -> 4. WORLD (BFS-guaranteed reachable 9x6 map) ->
##   5. PLAYTEST (WASD/Arrows + live beat + pick up custom sword) ->
##   6. ROAST ("The game sucks anyway.") + Rare Story Relic reward.

signal minigame_finished(result: Dictionary)

const MiniBeatSynth = preload("res://scripts/audio/MiniBeatSynth.gd")
const WinSfxSynth = preload("res://scripts/audio/WinSfxSynth.gd")

enum Stage { MUSIC, HERO, SWORD, WORLD, PLAYTEST, ROAST }

const GRID_SZ := 16
const MAP_W := 9
const MAP_H := 6
const TILE_EMPTY := 0
const TILE_TREE := 1
const TILE_ROCK := 2
const TILE_WATER := 3

# Terminal palette (minimal, cohesive CRT green + dim green + crisp white + sparse amber)
const TERM_BG := Color(0.03, 0.045, 0.04, 1.0)
const TERM_PANEL := Color(0.055, 0.085, 0.07, 1.0)
const TERM_BORDER := Color(0.18, 0.44, 0.28, 1.0)
const TERM_DIM := Color(0.32, 0.54, 0.40, 1.0)
const TERM_TEXT := Color(0.56, 0.88, 0.66, 1.0)
const TERM_BRIGHT := Color(0.84, 0.98, 0.88, 1.0)
const TERM_AMBER := Color(0.92, 0.78, 0.34, 1.0)

# Pixel-art swatch palette (used ONLY inside 16x16 Hero & Sword drawing canvas)
const PALETTE: Array[Color] = [
	Color(0.0, 0.0, 0.0, 0.0),      # 0 = transparent (eraser)
	Color(0.95, 0.95, 0.96, 1.0),   # 1 = white
	Color(0.12, 0.14, 0.18, 1.0),   # 2 = charcoal
	Color(0.92, 0.22, 0.26, 1.0),   # 3 = red
	Color(0.98, 0.78, 0.18, 1.0),   # 4 = gold
	Color(0.24, 0.80, 0.36, 1.0),   # 5 = green
	Color(0.20, 0.66, 0.96, 1.0),   # 6 = cyan/blue
	Color(0.76, 0.32, 0.92, 1.0),   # 7 = purple
	Color(0.96, 0.56, 0.34, 1.0),   # 8 = peach/orange
]

const BPM_OPTIONS: Array[int] = [110, 135, 160]

var _active: bool = false
var _font: Font = null
var _nyan_tex: Texture2D = null
var _stage: int = Stage.MUSIC

# Stage 1: Music (forever loop while composing until DONE)
var _beat_grid: Array = []
var _bpm_idx: int = 1
var _playing: bool = true
var _step_idx: int = 0
var _step_acc: float = 0.0
var _music_dragging: int = 0 # 0=none, 1=add (LMB), 2=delete (RMB)

# Stage 2 & 3: 16x16 Pixel Editors (flat Array[int] of length 256 storing palette index 0..8)
var _hero_pixels: Array[int] = []
var _sword_pixels: Array[int] = []
var _sel_color: int = 1
var _hero_preset_idx: int = 0
var _sword_preset_idx: int = 0
var _mouse_painting: int = 0 # 0=none, 1=paint, 2=erase

# Stage 4 & 5: World & Playtest
var _trees: int = 3
var _rocks: int = 2
var _water: int = 2
var _map_grid: Array = [] # Array[Array[int]] [y][x]
var _spawn_pos: Vector2i = Vector2i(0, 2)
var _sword_pos: Vector2i = Vector2i(8, 3)
var _player_pos: Vector2i = Vector2i(0, 2)
var _sword_picked: bool = false
var _pickup_freeze_t: float = 0.0
var _bump_t: float = 0.0
var _bump_dir: Vector2 = Vector2.ZERO

# Stage 6: Roast
var _roast_line: String = ""
var _reward_item_id: String = "story_indie_flop"

var _btn_rects: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_font = load("res://assets/fonts/consolab.ttf") as Font
	_load_nyan_tex()
	_reset_state()

func _load_nyan_tex() -> void:
	var p := "res://assets/pngs/nyanbert/close.png"
	if ResourceLoader.exists(p):
		_nyan_tex = load(p) as Texture2D
	else:
		var abs_p := ProjectSettings.globalize_path(p)
		if FileAccess.file_exists(abs_p):
			var img := Image.load_from_file(abs_p)
			if img != null:
				_nyan_tex = ImageTexture.create_from_image(img)

func is_minigame_active() -> bool:
	return _active

func is_music_looping() -> bool:
	return _active and _stage == Stage.MUSIC and _playing

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func _tablet3d() -> Node:
	return get_tree().root.find_child("Tablet3D", true, false) if is_inside_tree() else null

func _play_stream(stream: AudioStream, pitch_jitter: float = 0.02, vol: float = 0.65) -> void:
	var am := _get_am()
	if am != null and stream != null and am.has_method("play_stream"):
		am.play_stream(stream, pitch_jitter, vol)

func _reset_state() -> void:
	_stage = Stage.MUSIC
	_beat_grid = MiniBeatSynth.create_empty_grid()
	_bpm_idx = 1
	_playing = true # Forever loop immediately while making music until user presses DONE
	_step_idx = 0
	_step_acc = 0.0
	_music_dragging = 0
	_hero_pixels.resize(GRID_SZ * GRID_SZ)
	_hero_pixels.fill(0)
	_sword_pixels.resize(GRID_SZ * GRID_SZ)
	_sword_pixels.fill(0)
	_sel_color = 1
	_hero_preset_idx = 0
	_sword_preset_idx = 0
	_mouse_painting = 0
	_trees = 3
	_rocks = 2
	_water = 2
	_reroll_map()
	_sword_picked = false
	_pickup_freeze_t = 0.0
	_bump_t = 0.0

func start_minigame() -> void:
	_reset_state()
	_active = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	move_to_front()
	if is_inside_tree():
		var tab := _tablet3d()
		if tab != null:
			if tab.has_method("is_flipped") and bool(tab.is_flipped()) and tab.has_method("toggle_flip"):
				tab.toggle_flip()
			if tab.has_method("is_stowed") and bool(tab.is_stowed()) and tab.has_method("pick_up_tablet"):
				tab.pick_up_tablet(0.25)
	_play_stream(WinSfxSynth.get_stream("xp_balloon"), 0.04, 0.45)
	queue_redraw()

func abort_minigame() -> void:
	if not _active:
		return
	_active = false
	_playing = false
	_music_dragging = 0
	_mouse_painting = 0
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# --- Pure Static & Testable Helpers ------------------------------------------

static func count_drawn_pixels(pixels: Array[int]) -> int:
	var n := 0
	for p in pixels:
		if p != 0:
			n += 1
	return n

static func classify_reward(notes_count: int, sword_pixels: int) -> String:
	if notes_count < 4 or sword_pixels < 6:
		return "story_vaporware"
	if notes_count >= 20:
		return "story_mixtape"
	if sword_pixels >= 40:
		return "story_sketch_blade"
	return "story_indie_flop"

static func build_roast_line(notes_count: int, hero_pixels: int, sword_pixels: int, trees: int, rocks: int, water: int) -> String:
	if notes_count == 0 and sword_pixels < 6:
		return "Zero music AND an invisible sword? Peak vaporware."
	if notes_count == 0:
		return "Forgot the audio? Bold artistic choice."
	if sword_pixels < 6:
		return "That's barely %d pixels, not a legendary sword." % sword_pixels
	if hero_pixels < 6:
		return "Your hero is basically a stray speck of dust."
	if water >= 5 and water >= trees and water >= rocks:
		return "7.8/10 too much water."
	if notes_count >= 24:
		return "My ears are bleeding from that %d-note chaos." % notes_count
	if sword_pixels >= 40:
		return "I refuse to describe whatever giant thing you drew."
	return "Nice %d-tree map. Very indie. Very derivative." % trees

static func is_reachable(grid: Array, start: Vector2i, goal: Vector2i) -> bool:
	var h := grid.size()
	if h == 0:
		return false
	var w := (grid[0] as Array).size()
	var visited: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == goal:
			return true
		for d in dirs:
			var nx := cur.x + d.x
			var ny := cur.y + d.y
			if nx < 0 or nx >= w or ny < 0 or ny >= h:
				continue
			var np := Vector2i(nx, ny)
			if visited.has(np):
				continue
			if int((grid[ny] as Array)[nx]) == TILE_EMPTY:
				visited[np] = true
				queue.append(np)
	return false

static func generate_map(trees: int, rocks: int, water: int, seed_val: int = -1) -> Dictionary:
	var t_n := clampi(trees, 0, 6)
	var r_n := clampi(rocks, 0, 6)
	var w_n := clampi(water, 0, 6)
	var spawn := Vector2i(0, 2)
	var sword := Vector2i(MAP_W - 1, 3)
	var rng := RandomNumberGenerator.new()
	if seed_val >= 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var best_grid: Array = []
	for _attempt in range(20):
		var g: Array = []
		for _y in range(MAP_H):
			var row: Array[int] = []
			row.resize(MAP_W)
			row.fill(TILE_EMPTY)
			g.append(row)
		var candidates: Array[Vector2i] = []
		for y in range(MAP_H):
			for x in range(MAP_W):
				var p := Vector2i(x, y)
				if p != spawn and p != sword:
					candidates.append(p)
		for i in range(candidates.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp := candidates[i]
			candidates[i] = candidates[j]
			candidates[j] = tmp
		var idx := 0
		for _i in range(t_n):
			if idx < candidates.size():
				var p := candidates[idx]
				(g[p.y] as Array)[p.x] = TILE_TREE
				idx += 1
		for _i in range(r_n):
			if idx < candidates.size():
				var p := candidates[idx]
				(g[p.y] as Array)[p.x] = TILE_ROCK
				idx += 1
		for _i in range(w_n):
			if idx < candidates.size():
				var p := candidates[idx]
				(g[p.y] as Array)[p.x] = TILE_WATER
				idx += 1
		best_grid = g
		if is_reachable(g, spawn, sword):
			return {"grid": g, "spawn": spawn, "sword": sword}

	for x in range(spawn.x, sword.x + 1):
		(best_grid[spawn.y] as Array)[x] = TILE_EMPTY
	for y in range(mini(spawn.y, sword.y), maxi(spawn.y, sword.y) + 1):
		(best_grid[y] as Array)[sword.x] = TILE_EMPTY
	return {"grid": best_grid, "spawn": spawn, "sword": sword}

func music_set_note(row: int, step: int, enabled: bool) -> bool:
	if row < 0 or row >= MiniBeatSynth.NUM_ROWS or step < 0 or step >= MiniBeatSynth.NUM_STEPS:
		return false
	var cur := bool((_beat_grid[row] as Array)[step])
	if cur != enabled:
		(_beat_grid[row] as Array)[step] = enabled
		if enabled:
			_play_stream(MiniBeatSynth.get_voice_stream(MiniBeatSynth.VOICE_IDS[row], step), 0.01, 0.5)
		queue_redraw()
		return true
	return false

func _reroll_map() -> void:
	var res := generate_map(_trees, _rocks, _water)
	_map_grid = res["grid"]
	_spawn_pos = res["spawn"]
	_sword_pos = res["sword"]
	_player_pos = _spawn_pos

# --- Presets -----------------------------------------------------------------

func _apply_hero_preset() -> void:
	_hero_pixels.fill(0)
	var art: Array[String] = []
	match _hero_preset_idx % 3:
		0:
			art = [
				"......1111......",
				".....112121.....",
				".....111111.....",
				"......1111......",
				".......66.......",
				"....66666666....",
				".......66.......",
				".......66.......",
				"......6666......",
				".....66..66.....",
				".....66..66.....",
				"....22....22....",
			]
		1:
			art = [
				"...88......88...",
				"...888....888...",
				"...8888888888...",
				"..888288882888..",
				"..888883388888..",
				"...8888888888...",
				"....88888888....",
				"...8888888888...",
				"...8888888888..8",
				"....88888888..8.",
				"....88....88....",
				"....11....11....",
			]
		_:
			art = [
				"..55........55..",
				"...5555555555...",
				"..555445544555..",
				"..555245524555..",
				"...5555335555...",
				"....55555555....",
				"...7777777777...",
				"...77.7777.77...",
				"......7777......",
				".....55..55.....",
				"....55....55....",
				"................",
			]
	_hero_preset_idx += 1
	_stamp_ascii(_hero_pixels, art, 0, 2)

func _apply_sword_preset() -> void:
	_sword_pixels.fill(0)
	var art: Array[String] = []
	match _sword_preset_idx % 3:
		0:
			art = [
				"............11..",
				"...........161..",
				"..........161...",
				".........161....",
				"........161.....",
				".......161......",
				"......161.......",
				".....161........",
				"...4411.........",
				"....444.........",
				"...88.44........",
				"..88............",
			]
		1:
			art = [
				"......4444......",
				".....4424433....",
				".....4444433....",
				"......444.......",
				"......444.......",
				".....44444......",
				"....4444444.....",
				"....4444444.....",
				".....44444......",
				"......3.3.......",
				".....33.33......",
				"................",
			]
		_:
			art = [
				".......88.......",
				".......88.......",
				"......88........",
				"......888.......",
				".......88.......",
				".......88.......",
				"......88........",
				"......88........",
				"......88........",
				".....88.........",
				".....88.........",
				"................",
			]
	_sword_preset_idx += 1
	_stamp_ascii(_sword_pixels, art, 0, 2)

func _stamp_ascii(dst: Array[int], rows: Array[String], ox: int, oy: int) -> void:
	for y in range(rows.size()):
		var row := rows[y]
		for x in range(row.length()):
			var ch := row.substr(x, 1)
			if ch >= "1" and ch <= "8":
				var px := ox + x
				var py := oy + y
				if px >= 0 and px < GRID_SZ and py >= 0 and py < GRID_SZ:
					dst[py * GRID_SZ + px] = int(ch)

# --- Process & Playtest Loop -------------------------------------------------

func _process(delta: float) -> void:
	if not _active:
		return
	var should_play := (_stage == Stage.MUSIC and _playing) or (_stage == Stage.PLAYTEST and not _sword_picked)
	if should_play:
		var bpm := float(BPM_OPTIONS[_bpm_idx])
		var step_dur := 60.0 / bpm / 4.0
		_step_acc += delta
		if _step_acc >= step_dur:
			_step_acc -= step_dur
			_trigger_step(_step_idx)
			_step_idx = (_step_idx + 1) % MiniBeatSynth.NUM_STEPS
			queue_redraw()
	if _bump_t > 0.0:
		_bump_t = maxf(0.0, _bump_t - delta)
		queue_redraw()
	if _stage == Stage.PLAYTEST and _sword_picked:
		_pickup_freeze_t += delta
		queue_redraw()
		if _pickup_freeze_t >= 1.2:
			_enter_roast()

func _trigger_step(s: int) -> void:
	for r in range(MiniBeatSynth.NUM_ROWS):
		if bool((_beat_grid[r] as Array)[s]):
			var vid := MiniBeatSynth.VOICE_IDS[r]
			var wav := MiniBeatSynth.get_voice_stream(vid, s)
			_play_stream(wav, 0.01, 0.45)

func _enter_playtest() -> void:
	_stage = Stage.PLAYTEST
	_player_pos = _spawn_pos
	_sword_picked = false
	_pickup_freeze_t = 0.0
	_step_idx = 0
	_step_acc = 0.0
	_playing = true
	_play_stream(WinSfxSynth.get_stream("xp_startup"), 0.03, 0.55)
	queue_redraw()

func _enter_roast() -> void:
	_stage = Stage.ROAST
	_playing = false
	var notes_n := MiniBeatSynth.count_notes(_beat_grid)
	var hero_n := count_drawn_pixels(_hero_pixels)
	var sword_n := count_drawn_pixels(_sword_pixels)
	_reward_item_id = classify_reward(notes_n, sword_n)
	_roast_line = build_roast_line(notes_n, hero_n, sword_n, _trees, _rocks, _water)
	_play_stream(WinSfxSynth.get_stream("xp_crit"), 0.04, 0.68)
	queue_redraw()

func _finish_and_emit() -> void:
	var result := {
		"notes_count": MiniBeatSynth.count_notes(_beat_grid),
		"hero_pixels": count_drawn_pixels(_hero_pixels),
		"sword_pixels": count_drawn_pixels(_sword_pixels),
		"trees": _trees,
		"rocks": _rocks,
		"water": _water,
		"reward_item_id": _reward_item_id,
		"roast_line": _roast_line,
		"hero_grid": _hero_pixels.duplicate(),
		"sword_grid": _sword_pixels.duplicate(),
		"beat_grid": _beat_grid.duplicate(true),
		"bpm": BPM_OPTIONS[_bpm_idx],
	}
	_active = false
	_playing = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	minigame_finished.emit(result)

# --- Input -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not _active or not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.ctrl_pressed or k.alt_pressed:
		return
	if k.keycode == KEY_ESCAPE:
		abort_minigame()
		get_viewport().set_input_as_handled()
		return
	if _stage == Stage.PLAYTEST and not _sword_picked:
		var delta_p := Vector2i.ZERO
		match k.keycode:
			KEY_W, KEY_UP:
				delta_p = Vector2i(0, -1)
			KEY_S, KEY_DOWN:
				delta_p = Vector2i(0, 1)
			KEY_A, KEY_LEFT:
				delta_p = Vector2i(-1, 0)
			KEY_D, KEY_RIGHT:
				delta_p = Vector2i(1, 0)
		if delta_p != Vector2i.ZERO:
			_try_move_player(delta_p)
			get_viewport().set_input_as_handled()
	elif _stage == Stage.ROAST and (k.keycode == KEY_ENTER or k.keycode == KEY_SPACE):
		_finish_and_emit()
		get_viewport().set_input_as_handled()

func _try_move_player(d: Vector2i) -> void:
	var np := _player_pos + d
	if np.x < 0 or np.x >= MAP_W or np.y < 0 or np.y >= MAP_H or int((_map_grid[np.y] as Array)[np.x]) != TILE_EMPTY:
		_bump_t = 0.14
		_bump_dir = Vector2(d) * 4.0
		_play_stream(WinSfxSynth.get_stream("xp_error"), 0.1, 0.35)
		queue_redraw()
		return
	_player_pos = np
	_play_stream(WinSfxSynth.get_stream("ram_tick"), 0.1, 0.3)
	if _player_pos == _sword_pos:
		_sword_picked = true
		_pickup_freeze_t = 0.0
		_play_stream(WinSfxSynth.get_stream("xp_tada"), 0.02, 0.72)
	queue_redraw()

func _music_cell_at(pos: Vector2, is_delete: bool) -> bool:
	var gx := 76.0
	var gy := 56.0
	var cw := 28.0
	var ch := 34.0
	for row in range(MiniBeatSynth.NUM_ROWS):
		for s in range(MiniBeatSynth.NUM_STEPS):
			var cr := Rect2(gx + float(s) * cw, gy + float(row) * ch, cw - 3.0, ch - 4.0)
			if cr.has_point(pos):
				music_set_note(row, s, not is_delete)
				return true
	return false

func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if _stage == Stage.MUSIC and (mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT):
				var is_del := (mb.button_index == MOUSE_BUTTON_RIGHT)
				if _music_cell_at(mb.position, is_del):
					_music_dragging = 2 if is_del else 1
					accept_event()
					return
			if _stage == Stage.HERO or _stage == Stage.SWORD:
				if _paint_canvas_at(mb.position, mb.button_index == MOUSE_BUTTON_RIGHT):
					_mouse_painting = 2 if mb.button_index == MOUSE_BUTTON_RIGHT else 1
					accept_event()
					return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_handle_click(mb.position)
				accept_event()
		else:
			_mouse_painting = 0
			_music_dragging = 0
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _stage == Stage.MUSIC and _music_dragging != 0:
			_music_cell_at(mm.position, _music_dragging == 2)
			accept_event()
		elif (_stage == Stage.HERO or _stage == Stage.SWORD) and _mouse_painting != 0:
			_paint_canvas_at(mm.position, _mouse_painting == 2)
			accept_event()

func _get_canvas_rect() -> Rect2:
	return Rect2(24.0, 44.0, 192.0, 192.0)

func _paint_canvas_at(pos: Vector2, erase: bool) -> bool:
	var cr := _get_canvas_rect()
	if not cr.has_point(pos):
		return false
	var cell := cr.size.x / float(GRID_SZ)
	var cx := clampi(int(floor((pos.x - cr.position.x) / cell)), 0, GRID_SZ - 1)
	var cy := clampi(int(floor((pos.y - cr.position.y) / cell)), 0, GRID_SZ - 1)
	var arr := _hero_pixels if _stage == Stage.HERO else _sword_pixels
	var col := 0 if erase else _sel_color
	if arr[cy * GRID_SZ + cx] != col:
		arr[cy * GRID_SZ + cx] = col
		queue_redraw()
	return true

func _handle_click(pos: Vector2) -> void:
	for k in _btn_rects.keys():
		var r: Rect2 = _btn_rects[k]
		if not r.has_point(pos):
			continue
		match str(k):
			"close":
				abort_minigame()
				return
			"bpm":
				_bpm_idx = (_bpm_idx + 1) % BPM_OPTIONS.size()
			"rand_beat":
				_beat_grid = MiniBeatSynth.randomize_grid()
			"clear_beat":
				_beat_grid = MiniBeatSynth.create_empty_grid()
			"next":
				_playing = false
				if _stage == Stage.MUSIC:
					_stage = Stage.HERO
				elif _stage == Stage.HERO:
					_stage = Stage.SWORD
				elif _stage == Stage.SWORD:
					_reroll_map()
					_stage = Stage.WORLD
				elif _stage == Stage.WORLD:
					_enter_playtest()
				_play_stream(WinSfxSynth.get_stream("xp_ding"), 0.04, 0.45)
			"back":
				if _stage > Stage.MUSIC and _stage <= Stage.WORLD:
					_stage -= 1
					_playing = (_stage == Stage.MUSIC)
			"preset":
				if _stage == Stage.HERO:
					_apply_hero_preset()
				else:
					_apply_sword_preset()
				_play_stream(WinSfxSynth.get_stream("xp_balloon"), 0.06, 0.45)
			"clear_art":
				if _stage == Stage.HERO:
					_hero_pixels.fill(0)
				else:
					_sword_pixels.fill(0)
			"tree_m":
				_trees = maxi(0, _trees - 1)
				_reroll_map()
			"tree_p":
				_trees = mini(6, _trees + 1)
				_reroll_map()
			"rock_m":
				_rocks = maxi(0, _rocks - 1)
				_reroll_map()
			"rock_p":
				_rocks = mini(6, _rocks + 1)
				_reroll_map()
			"water_m":
				_water = maxi(0, _water - 1)
				_reroll_map()
			"water_p":
				_water = mini(6, _water + 1)
				_reroll_map()
			"reroll":
				_reroll_map()
				_play_stream(WinSfxSynth.get_stream("ram_tick"), 0.08, 0.45)
			"claim":
				_finish_and_emit()
				return
			_:
				if str(k).begins_with("pal_"):
					_sel_color = int(str(k).substr(4))
		queue_redraw()
		return

# --- Drawing (Terminal CRT Look) ---------------------------------------------

func _draw_btn(id: String, r: Rect2, label: String, emphasize: bool = false) -> void:
	_btn_rects[id] = r
	draw_rect(r, Color(0.08, 0.16, 0.11) if emphasize else TERM_PANEL, true)
	draw_rect(r, TERM_TEXT if emphasize else TERM_BORDER, false, 1.0)
	if _font:
		draw_string(_font, r.position + Vector2(0.0, r.size.y * 0.68), "[ %s ]" % label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, TERM_BRIGHT if emphasize else TERM_TEXT)

func _draw_sprite_pixels(pixels: Array[int], r: Rect2) -> void:
	var cw := r.size.x / float(GRID_SZ)
	var ch := r.size.y / float(GRID_SZ)
	for y in range(GRID_SZ):
		for x in range(GRID_SZ):
			var ci := pixels[y * GRID_SZ + x]
			if ci > 0 and ci < PALETTE.size():
				draw_rect(Rect2(r.position.x + float(x) * cw, r.position.y + float(y) * ch, cw + 0.5, ch + 0.5), PALETTE[ci], true)

func _draw_tile_map(mr: Rect2, show_player: bool) -> void:
	draw_rect(mr, Color(0.05, 0.11, 0.07), true)
	draw_rect(mr, TERM_BORDER, false, 1.0)
	var tw := mr.size.x / float(MAP_W)
	var th := mr.size.y / float(MAP_H)
	for y in range(MAP_H):
		for x in range(MAP_W):
			var tr := Rect2(mr.position.x + float(x) * tw, mr.position.y + float(y) * th, tw, th)
			draw_rect(tr, Color(0.09, 0.20, 0.12), false, 1.0)
			var t := int((_map_grid[y] as Array)[x])
			if t == TILE_TREE:
				draw_rect(Rect2(tr.position.x + tw * 0.40, tr.position.y + th * 0.58, tw * 0.20, th * 0.34), Color(0.28, 0.22, 0.14), true)
				draw_circle(tr.position + Vector2(tw * 0.5, th * 0.42), minf(tw, th) * 0.32, Color(0.18, 0.52, 0.28))
			elif t == TILE_ROCK:
				draw_circle(tr.position + Vector2(tw * 0.5, th * 0.56), minf(tw, th) * 0.30, Color(0.42, 0.48, 0.45))
			elif t == TILE_WATER:
				draw_rect(tr.grow(-2.0), Color(0.10, 0.30, 0.44), true)
				draw_line(tr.position + Vector2(4.0, th * 0.5), tr.position + Vector2(tw - 4.0, th * 0.5), Color(0.32, 0.68, 0.78), 1.0)
	if not _sword_picked:
		var sr := Rect2(mr.position.x + float(_sword_pos.x) * tw, mr.position.y + float(_sword_pos.y) * th, tw, th)
		draw_rect(sr.grow(-2.0), Color(0.92, 0.78, 0.34, 0.20), true)
		if count_drawn_pixels(_sword_pixels) > 0:
			_draw_sprite_pixels(_sword_pixels, sr.grow(-2.0))
		elif _font:
			draw_string(_font, sr.position + Vector2(0.0, th * 0.68), "?", HORIZONTAL_ALIGNMENT_CENTER, tw, 13, TERM_AMBER)
	var hp := _player_pos if show_player else _spawn_pos
	var off := _bump_dir if (_bump_t > 0.0 and show_player) else Vector2.ZERO
	var pr := Rect2(mr.position.x + float(hp.x) * tw + off.x, mr.position.y + float(hp.y) * th + off.y, tw, th)
	if count_drawn_pixels(_hero_pixels) > 0:
		_draw_sprite_pixels(_hero_pixels, pr.grow(-1.0))
	else:
		draw_circle(pr.position + Vector2(tw * 0.5, th * 0.5), minf(tw, th) * 0.28, TERM_BRIGHT)
	if show_player and _sword_picked:
		var over := Rect2(pr.position.x, pr.position.y - th * 0.85, tw, th)
		if count_drawn_pixels(_sword_pixels) > 0:
			_draw_sprite_pixels(_sword_pixels, over)
		elif _font:
			draw_string(_font, over.position + Vector2(0.0, th * 0.65), "SWORD", HORIZONTAL_ALIGNMENT_CENTER, tw, 9, TERM_AMBER)

func _draw() -> void:
	if not _active:
		return
	_btn_rects.clear()
	var sz := size
	draw_rect(Rect2(Vector2.ZERO, sz), TERM_BG, true)
	draw_rect(Rect2(2.0, 2.0, sz.x - 4.0, sz.y - 4.0), TERM_BORDER, false, 1.0)

	# Terminal command header bar
	draw_rect(Rect2(2.0, 2.0, sz.x - 4.0, 26.0), TERM_PANEL, true)
	draw_line(Vector2(2.0, 28.0), Vector2(sz.x - 2.0, 28.0), TERM_BORDER, 1.0)
	var stage_names := ["01/05 TRACKER.LOOP", "02/05 HERO.16x16", "03/05 SWORD.16x16", "04/05 MAP.GEN", "05/05 RUN.PLAYTEST", "VERDICT.LOG"]
	if _font:
		draw_string(_font, Vector2(10.0, 19.0), "user@maker> %s" % stage_names[_stage], HORIZONTAL_ALIGNMENT_LEFT, sz.x - 62.0, 11, TERM_BRIGHT)
	_draw_btn("close", Rect2(sz.x - 44.0, 5.0, 38.0, 20.0), "X")

	match _stage:
		Stage.MUSIC:
			var labels := ["KICK", "SNARE", "LEAD", "BASS"]
			var gx := 76.0
			var gy := 56.0
			var cw := 28.0
			var ch := 34.0
			if _font:
				draw_string(_font, Vector2(12.0, 46.0), "LOOP ACTIVE :: L-CLICK/DRAG ADD | R-CLICK/DRAG DELETE | PRESS DONE WHEN READY", HORIZONTAL_ALIGNMENT_LEFT, sz.x - 24.0, 10, TERM_DIM)
			for row in range(MiniBeatSynth.NUM_ROWS):
				if _font:
					draw_string(_font, Vector2(12.0, gy + float(row) * ch + 21.0), labels[row], HORIZONTAL_ALIGNMENT_LEFT, 58.0, 11, TERM_TEXT)
				for s in range(MiniBeatSynth.NUM_STEPS):
					var cr := Rect2(gx + float(s) * cw, gy + float(row) * ch, cw - 3.0, ch - 4.0)
					var on := bool((_beat_grid[row] as Array)[s])
					var bar_bg := Color(0.075, 0.115, 0.09) if (s / 4) % 2 == 0 else Color(0.05, 0.08, 0.065)
					var on_col := Color(0.34, 0.78, 0.46) if (row < 2) else Color(0.56, 0.90, 0.66)
					draw_rect(cr, on_col if on else bar_bg, true)
					draw_rect(cr, TERM_AMBER if (_playing and s == _step_idx) else TERM_BORDER, false, 1.5 if (_playing and s == _step_idx) else 1.0)
			_draw_btn("bpm", Rect2(14.0, 216.0, 108.0, 28.0), "BPM:%d" % BPM_OPTIONS[_bpm_idx])
			_draw_btn("rand_beat", Rect2(130.0, 216.0, 96.0, 28.0), "RANDOM")
			_draw_btn("clear_beat", Rect2(234.0, 216.0, 86.0, 28.0), "CLEAR")
			_draw_btn("next", Rect2(sz.x - 122.0, 216.0, 108.0, 28.0), "DONE ->", true)

		Stage.HERO, Stage.SWORD:
			var cr := _get_canvas_rect()
			draw_rect(cr, TERM_PANEL, true)
			_draw_sprite_pixels(_hero_pixels if _stage == Stage.HERO else _sword_pixels, cr)
			var cell := cr.size.x / float(GRID_SZ)
			for i in range(GRID_SZ + 1):
				draw_line(Vector2(cr.position.x + float(i) * cell, cr.position.y), Vector2(cr.position.x + float(i) * cell, cr.end.y), Color(0.35, 0.70, 0.45, 0.12), 1.0)
				draw_line(Vector2(cr.position.x, cr.position.y + float(i) * cell), Vector2(cr.end.x, cr.position.y + float(i) * cell), Color(0.35, 0.70, 0.45, 0.12), 1.0)
			draw_rect(cr, TERM_BORDER, false, 1.0)
			var prompt := "DRAW 16x16 HERO (L:PAINT | R:ERASE)" if _stage == Stage.HERO else "DRAW 16x16 'SWORD' (PLEASE BEHAVE)"
			if _font:
				draw_string(_font, Vector2(236.0, 58.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 248.0, 10, TERM_BRIGHT)
			for ci in range(1, PALETTE.size()):
				var col_idx := (ci - 1) % 4
				var row_idx := (ci - 1) / 4
				var pr := Rect2(236.0 + float(col_idx) * 44.0, 74.0 + float(row_idx) * 38.0, 36.0, 30.0)
				_btn_rects["pal_%d" % ci] = pr
				draw_rect(pr, PALETTE[ci], true)
				draw_rect(pr, TERM_AMBER if _sel_color == ci else TERM_BORDER, false, 2.0 if _sel_color == ci else 1.0)
			_draw_btn("preset", Rect2(236.0, 162.0, 102.0, 28.0), "PRESET")
			_draw_btn("clear_art", Rect2(348.0, 162.0, 94.0, 28.0), "CLEAR")
			_draw_btn("back", Rect2(236.0, 206.0, 102.0, 28.0), "<- BACK")
			_draw_btn("next", Rect2(348.0, 206.0, 114.0, 28.0), "NEXT ->", true)

		Stage.WORLD:
			var rows := [["TREES", _trees, "tree"], ["ROCKS", _rocks, "rock"], ["WATER", _water, "water"]]
			for i in range(rows.size()):
				var y := 54.0 + float(i) * 42.0
				if _font:
					draw_string(_font, Vector2(18.0, y + 19.0), "%s: %d" % [rows[i][0], rows[i][1]], HORIZONTAL_ALIGNMENT_LEFT, 90.0, 11, TERM_TEXT)
				_draw_btn("%s_m" % rows[i][2], Rect2(110.0, y, 38.0, 26.0), "-")
				_draw_btn("%s_p" % rows[i][2], Rect2(154.0, y, 38.0, 26.0), "+")
			_draw_btn("reroll", Rect2(18.0, 184.0, 174.0, 26.0), "REROLL MAP")
			_draw_btn("back", Rect2(18.0, 222.0, 82.0, 28.0), "BACK")
			_draw_btn("next", Rect2(106.0, 222.0, 106.0, 28.0), "RUN ->", true)
			_draw_tile_map(Rect2(224.0, 44.0, 316.0, 210.0), false)

		Stage.PLAYTEST:
			_draw_tile_map(Rect2(24.0, 38.0, sz.x - 48.0, sz.y - 76.0), true)
			var msg := ">> ACQUIRED CUSTOM SWORD <<" if _sword_picked else "WASD / ARROWS :: REACH YOUR SWORD"
			if _font:
				draw_string(_font, Vector2(24.0, sz.y - 14.0), msg, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 48.0, 11, TERM_AMBER if _sword_picked else TERM_TEXT)

		Stage.ROAST:
			var hr := Rect2(44.0, 106.0, 68.0, 68.0)
			var sr := Rect2(44.0, 42.0, 68.0, 68.0)
			if count_drawn_pixels(_hero_pixels) > 0:
				_draw_sprite_pixels(_hero_pixels, hr)
			else:
				draw_circle(hr.position + Vector2(34.0, 34.0), 20.0, TERM_BRIGHT)
			if count_drawn_pixels(_sword_pixels) > 0:
				_draw_sprite_pixels(_sword_pixels, sr)
			var nr := Rect2(sz.x - 122.0, 46.0, 96.0, 96.0)
			if _nyan_tex != null:
				draw_texture_rect(_nyan_tex, nr, false)
			else:
				draw_rect(nr, TERM_PANEL, true)
				draw_rect(nr, TERM_BORDER, false, 1.0)
				if _font:
					draw_string(_font, nr.position + Vector2(0.0, 54.0), "NYANBERT", HORIZONTAL_ALIGNMENT_CENTER, nr.size.x, 11, TERM_TEXT)
			var rb := Rect2(132.0, 48.0, sz.x - 270.0, 134.0)
			draw_rect(rb, TERM_PANEL, true)
			draw_rect(rb, TERM_BORDER, false, 1.0)
			if _font:
				draw_string(_font, rb.position + Vector2(10.0, 26.0), "NYANBERT@REVIEW>", HORIZONTAL_ALIGNMENT_LEFT, rb.size.x - 20.0, 11, TERM_DIM)
				draw_string(_font, rb.position + Vector2(10.0, 54.0), _roast_line, HORIZONTAL_ALIGNMENT_LEFT, rb.size.x - 20.0, 11, TERM_TEXT)
				draw_string(_font, rb.position + Vector2(10.0, 86.0), "\"Cool effort. The game sucks anyway.\"", HORIZONTAL_ALIGNMENT_LEFT, rb.size.x - 20.0, 11, TERM_AMBER)
				draw_string(_font, rb.position + Vector2(10.0, 116.0), "RELIC: %s" % _reward_item_id, HORIZONTAL_ALIGNMENT_LEFT, rb.size.x - 20.0, 11, TERM_BRIGHT)
			_draw_btn("claim", Rect2((sz.x - 196.0) * 0.5, 204.0, 196.0, 34.0), "CLAIM RELIC", true)
