extends Control

## Active Windows 95 -> 98 -> XP Desktop Boss Gauntlet (PR #16 Parry + Chaos Overhaul).
## Playable apps: MINESWEEP.EXE, PAINT.EXE, and Mini Klondike SOLITAIRE.EXE (with bouncing card waterfall).
## Features: OS visual escalation (95 -> 98 -> XP), hybrid parry barrages via EnemyTurnScale + Tablet3D,
## ambient XP error popups, Clippy heckler mascot, fake RAM/update stall bar, and procedural Windows SFX.

signal boss_finished(won: bool)

const ParryTiming = preload("res://scripts/systems/ParryTiming.gd")
const WinSfxSynth = preload("res://scripts/audio/WinSfxSynth.gd")

enum BossPhase { SOLVING, BARRAGE, COUNTER_WAIT, COUNTER_SWING }

const BG_TEAL := Color(0.0, 0.502, 0.502, 1.0)
const BG_WIN98 := Color(0.0, 0.306, 0.541, 1.0)
const WIN_FACE := Color(0.753, 0.753, 0.753, 1.0)
const WIN_LIGHT := Color(1.0, 1.0, 1.0, 1.0)
const WIN_SHADOW := Color(0.502, 0.502, 0.502, 1.0)
const WIN_DARK := Color(0.0, 0.0, 0.0, 1.0)
const WIN_NAVY := Color(0.0, 0.0, 0.502, 1.0)
const XP_BLUE := Color(0.04, 0.31, 0.84, 1.0)
const XP_TASKBAR := Color(0.14, 0.37, 0.86, 1.0)
const XP_START := Color(0.22, 0.60, 0.22, 1.0)
const XP_CLOSE := Color(0.88, 0.27, 0.16, 1.0)

const ERROR_POPUPS: Array[Dictionary] = [
	{"title": "Windows", "body": "Task Failed Successfully.", "btns": [{"lbl": "OK", "trap": false}, {"lbl": "Also OK", "trap": true}]},
	{"title": "Error 0xDEAD", "body": "Keyboard not found. Press F.", "btns": [{"lbl": "Press F", "trap": false}, {"lbl": "Panic", "trap": true}]},
	{"title": "Policy Violation", "body": "Typing speed violated Windows policy.", "btns": [{"lbl": "Sorry", "trap": false}, {"lbl": "Type Slower", "trap": true}]},
	{"title": "Low Memory", "body": "Not enough RAM to dodge.", "btns": [{"lbl": "Accept Fate", "trap": false}, {"lbl": "Download RAM", "trap": true}]},
	{"title": "Windows Update", "body": "Restart required to continue breathing.", "btns": [{"lbl": "Later (Lie)", "trap": false}, {"lbl": "Cry", "trap": true}]},
	{"title": "Clippy Advice", "body": "Clippy recommends deleting System32.", "btns": [{"lbl": "Ask Nyanbert", "trap": false}, {"lbl": "Sure!", "trap": true}]},
	{"title": "Tablet Driver", "body": "You drew on the back of the tablet?", "btns": [{"lbl": "No", "trap": false}, {"lbl": "Maybe", "trap": true}]},
	{"title": "Kernel Panic", "body": "Mouse cursor fell off the desk.", "btns": [{"lbl": "Catch It", "trap": false}, {"lbl": "Buy New PC", "trap": true}]},
	{"title": "DirectX 0.1", "body": "Parry skill.dll is missing.", "btns": [{"lbl": "Ignore", "trap": false}, {"lbl": "Skill Issue", "trap": true}]},
	{"title": "Illegal Operation", "body": "This boss performed an illegal flex.", "btns": [{"lbl": "Close", "trap": false}, {"lbl": "Details >>", "trap": true}]},
	{"title": "Blue Screen Prep", "body": "Warming up shade #0000AA...", "btns": [{"lbl": "Cancel", "trap": false}, {"lbl": "More Blue", "trap": true}]},
	{"title": "Clippy Premium", "body": "Upgrade Clippy for 999 coins?", "btns": [{"lbl": "No Thanks", "trap": false}, {"lbl": "Pay Now", "trap": true}]},
	{"title": "VRAM Warning", "body": "Paint.exe leaked 4GB of magenta.", "btns": [{"lbl": "Mop It Up", "trap": false}, {"lbl": "Drink It", "trap": true}]},
	{"title": "Solitaire Audit", "body": "IRS wants 30% of your Aces.", "btns": [{"lbl": "File Later", "trap": false}, {"lbl": "Evade", "trap": true}]},
	{"title": "Audio Driver", "body": "Playing 100% legal synth dings.", "btns": [{"lbl": "Nice", "trap": false}, {"lbl": "Sue Me", "trap": true}]},
	{"title": "Win95 Firewall", "body": "Blocked your own courage.", "btns": [{"lbl": "Unblock", "trap": false}, {"lbl": "Fair", "trap": true}]},
	{"title": "System Clock", "body": "It has been 11:59 PM for 3 days.", "btns": [{"lbl": "Sync", "trap": false}, {"lbl": "Embrace", "trap": true}]},
	{"title": "PARABOLAN.SYS", "body": "Dust detected inside motherboard.", "btns": [{"lbl": "Blow On It", "trap": false}, {"lbl": "Add More", "trap": true}]},
]

var _active: bool = false
var _font: Font = null
var _icons: Dictionary = {}
var _current_app: String = "minesweeper"
var _done_apps: Dictionary = {"minesweeper": false, "paint": false, "solitaire": false}
var _status_msg: String = "FATAL EXCEPTION 0E — Clear Minesweeper, Paint & Solitaire to reboot!"

# OS Escalation: 0 = Win95, 1 = Win98, 2 = WinXP
var _os_tier: int = 0
var _elapsed: float = 0.0
var _flash_alpha: float = 0.0
var _flash_col: Color = Color(0.2, 0.6, 1.0, 1.0)
var _shake_t: float = 0.0
var _shake_amp: float = 0.0

# Hybrid Parry State Machine
var _phase: int = BossPhase.SOLVING
var _pending_clear_app: String = ""
var _parry_bonus_count: int = 0
var _barrage_impacts: Array[float] = []
var _barrage_idx: int = 0
var _barrage_t: float = 0.0
var _barrage_in_recover: bool = false
var _barrage_recover_len: float = 0.0
var _barrage_locked_out: bool = false
var _barrage_all_parried: bool = true
var _barrage_done: Array[Dictionary] = []
var _counter_t: float = 0.0
var _counter_hit_done: bool = false

# Ambient XP Error Popup
var _popup_timer: float = 8.5
var _popup: Dictionary = {} # {title, body, btns, rect, btn_rects, strike_t, strike_max, locked_out}
var _toast_text: String = ""
var _toast_timer: float = 0.0

# Fake RAM / Update Stall Bar
var _ram_timer: float = 16.0
var _ram_active: bool = false
var _ram_pct: float = 0.0
var _ram_stall_t: float = 0.0
var _ram_tick_acc: float = 0.0
var _ram_title: String = "Downloading More RAM..."
var _ram_sub: String = "Fetching 64MB from floppy..."
var _ram_rect: Rect2 = Rect2()
var _ram_close_rect: Rect2 = Rect2()

# Clippy Heckler Mascot
var _clippy_text: String = "Hi! I'm Clippy! Looks like you're crashing!"
var _clippy_timer: float = 5.0
var _clippy_mood: String = "smug" # smug, angry, shocked, hype
var _clippy_shake: float = 0.0

# Minesweeper 5x5
const MS_W := 5
const MS_H := 5
const MS_MINES := 4
var _ms_mines: Array[bool] = []
var _ms_open: Array[bool] = []
var _ms_flag: Array[bool] = []

# Paint 24x16 Flower Drawing + Pattern Recognition Rating
const PT_W := 24
const PT_H := 16
const PT_PASS_SCORE := 60
const PT_PALETTE: Array[Color] = [
	Color(1.0, 1.0, 1.0, 1.0),      # 0 = white canvas (eraser)
	Color(0.14, 0.68, 0.22, 1.0),   # 1 = green (stem / leaves)
	Color(0.98, 0.82, 0.12, 1.0),   # 2 = yellow (flower center)
	Color(0.92, 0.16, 0.24, 1.0),   # 3 = red (petals)
	Color(0.96, 0.42, 0.72, 1.0),   # 4 = pink (petals)
	Color(0.62, 0.24, 0.88, 1.0),   # 5 = purple (petals)
	Color(0.98, 0.52, 0.14, 1.0),   # 6 = orange (petals)
]
var _pt_pixels: Array[int] = []
var _pt_color: int = 1
var _pt_dragging: int = 0 # 0=none, 1=paint, 2=erase
var _pt_last_score: int = -1
var _pt_last_feedback: String = "Draw a flower (stem + petals) then click RATE!"
var _pt_btn_rects: Dictionary = {}

# Mini Klondike Solitaire (2 suits: 0=Hearts red, 1=Spades black; ranks 1..5 -> 10 cards)
var _sol_stock: Array[Dictionary] = []
var _sol_waste: Array[Dictionary] = []
var _sol_foundations: Array[int] = [0, 0] # highest rank placed per suit (0..5)
var _sol_tableau: Array = [[], [], []] # Array of Array[Dictionary] {suit, rank, up}
var _sol_waterfall_active: bool = false
var _sol_waterfall_t: float = 0.0
var _sol_waterfall_cards: Array[Dictionary] = []
var _sol_waterfall_trails: Array[Dictionary] = []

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

func get_os_tier() -> int:
	return _os_tier

func get_phase() -> int:
	return _phase

func get_parry_bonus() -> int:
	return _parry_bonus_count * 10

func _get_os_speed_id() -> String:
	match _os_tier:
		1:
			return "bsod_98"
		2:
			return "bsod_xp"
		_:
			return "win95_bsod"

func _get_os_name() -> String:
	match _os_tier:
		1:
			return "Windows 98"
		2:
			return "Windows XP"
		_:
			return "Windows 95"

func _get_am() -> Node:
	return get_node_or_null("/root/AudioManager") if is_inside_tree() else null

func _get_rs() -> Node:
	return get_node_or_null("/root/RunState") if is_inside_tree() else null

func _stage3d() -> Node:
	return get_tree().root.find_child("RoomStage3D", true, false) if is_inside_tree() else null

func _tablet3d() -> Node:
	return get_tree().root.find_child("Tablet3D", true, false) if is_inside_tree() else null

func _play_win_sfx(sound_id: String, pitch_jitter: float = 0.04, volume_scale: float = 0.72) -> void:
	var am := _get_am()
	if am == null:
		return
	var stream := WinSfxSynth.get_stream(sound_id)
	if stream != null and am.has_method("play_stream"):
		am.play_stream(stream, pitch_jitter, volume_scale)

func _say_clippy(msg: String, mood: String = "smug", dur: float = 4.0) -> void:
	_clippy_text = msg
	_clippy_mood = mood
	_clippy_timer = dur
	_clippy_shake = 0.25 if mood in ["angry", "shocked", "hype"] else 0.08
	_play_win_sfx("xp_balloon", 0.08, 0.45)

func _trigger_flash(col: Color, alpha: float = 0.45) -> void:
	_flash_col = col
	_flash_alpha = maxf(_flash_alpha, alpha)

func _trigger_shake(amp: float = 4.0, dur: float = 0.22) -> void:
	_shake_amp = maxf(_shake_amp, amp)
	_shake_t = maxf(_shake_t, dur)

func start_boss() -> void:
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
	_done_apps = {"minesweeper": false, "paint": false, "solitaire": false}
	_current_app = "minesweeper"
	_os_tier = 0
	_elapsed = 0.0
	_flash_alpha = 0.0
	_shake_t = 0.0
	_phase = BossPhase.SOLVING
	_pending_clear_app = ""
	_parry_bonus_count = 0
	_barrage_impacts.clear()
	_barrage_done.clear()
	_popup.clear()
	_popup_timer = 9.5
	_toast_text = ""
	_toast_timer = 0.0
	_ram_active = false
	_ram_timer = 18.0
	_status_msg = "Clear MINESWEEP, PAINT & SOLITAIRE! Press F to parry incoming errors!"
	_init_minesweeper()
	_init_paint()
	_init_solitaire()
	_rebuild_btn_rects()
	var am := _get_am()
	if am and am.has_method("play_music"):
		var track := str(am.pick_bsod_track()) if am.has_method("pick_bsod_track") else "boss_bsod"
		am.play_music(track, 0.35, true)
	_play_win_sfx("xp_startup", 0.02, 0.65)
	_say_clippy("Looks like you're fighting Win95! Need help losing?", "smug", 4.5)
	queue_redraw()

func finish_boss(won: bool) -> void:
	if not _active:
		return
	_active = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase = BossPhase.SOLVING
	_popup.clear()
	_ram_active = false
	var tab := _tablet3d()
	if tab != null:
		if tab.has_method("release_finger_hijack"):
			tab.release_finger_hijack()
		if tab.has_method("reset_combat_pose"):
			tab.reset_combat_pose()
	boss_finished.emit(won)

func _process(delta: float) -> void:
	if not _active:
		return
	step_boss(delta)
	queue_redraw()

## Deterministic tick helper so headless tests can advance BSOD boss logic without frames.
func step_boss(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.2)
	if _shake_t > 0.0:
		_shake_t = maxf(0.0, _shake_t - delta)
		if _shake_t <= 0.0:
			_shake_amp = 0.0
	if _clippy_timer > 0.0:
		_clippy_timer = maxf(0.0, _clippy_timer - delta)
	if _clippy_shake > 0.0:
		_clippy_shake = maxf(0.0, _clippy_shake - delta)
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_text = ""

	# Solitaire bouncing card waterfall celebration before barrage
	if _sol_waterfall_active:
		_step_solitaire_waterfall(delta)
		return

	match _phase:
		BossPhase.SOLVING:
			_step_solving(delta)
		BossPhase.BARRAGE:
			_step_barrage(delta)
		BossPhase.COUNTER_WAIT:
			_counter_t += delta
			if _counter_t >= ParryTiming.COUNTER_WINDOW:
				var tab := _tablet3d()
				if tab != null and tab.has_method("play_parry_release"):
					tab.play_parry_release()
				_say_clippy("Too slow on the smash! Classic.", "smug", 3.0)
				_commit_app_clear(_pending_clear_app)
		BossPhase.COUNTER_SWING:
			_counter_t += delta
			if not _counter_hit_done and _counter_t >= ParryTiming.SWING_HIT_TIME:
				_counter_hit_done = true
				var am := _get_am()
				if am and am.has_method("play_sfx"):
					am.play_sfx("tablet_smash", 0.05)
				_play_win_sfx("xp_unplug", 0.04, 0.8)
				_trigger_flash(Color(0.25, 0.72, 1.0, 1.0), 0.72)
				_trigger_shake(8.0, 0.32)
				var s3d := _stage3d()
				if s3d and s3d.has_method("play_enemy_hit_flash"):
					s3d.play_enemy_hit_flash()
				_say_clippy("MY MOTHERBOARD!! STOP SMASHING IT!!", "shocked", 3.2)
			if _counter_t >= ParryTiming.SWING_TOTAL:
				_commit_app_clear(_pending_clear_app)

func _step_solving(delta: float) -> void:
	# Ambient XP error popup cadence: 10.5s (Win95), 8.0s (Win98), 6.0s (WinXP)
	if _popup.is_empty():
		_popup_timer -= delta
		if _popup_timer <= 0.0:
			_spawn_error_popup()
	else:
		var st: float = float(_popup.get("strike_t", 4.0)) - delta
		_popup["strike_t"] = st
		if st <= 1.85 and not bool(_popup.get("nudged_late", false)):
			_popup["nudged_late"] = true
			var tab_n := _tablet3d()
			if tab_n != null and tab_n.has_method("nudge_finger_to_screen"):
				tab_n.nudge_finger_to_screen(_get_popup_trap_center(), 0.42, true)
			_say_clippy("Let me click that for you!", "hype", 2.4)
		var win := ParryTiming.window(false)
		if st < -win.y:
			# Popup strike expired -> deals light damage (can be lethal)
			var rs := _get_rs()
			if rs:
				rs.hp = maxi(0, int(rs.hp) - 4)
			_play_win_sfx("xp_crit", 0.05, 0.75)
			var tab := _tablet3d()
			if tab and tab.has_method("play_hit_recoil"):
				tab.play_hit_recoil()
			var s3d := _stage3d()
			if s3d and s3d.has_method("play_enemy_attack"):
				s3d.play_enemy_attack()
			_trigger_flash(Color(0.9, 0.15, 0.25, 1.0), 0.45)
			_trigger_shake(5.0, 0.22)
			if rs != null and int(rs.hp) <= 0:
				finish_boss(false)
				return
			_status_msg = "POPUP CRASHED INTO YOU (-4 HP)! Press F or click to dismiss!"
			_say_clippy("Ignored a critical dialog! Bold strategy.", "angry", 3.5)
			_dismiss_popup()

	# Fake RAM / Update stall bar
	if not _ram_active:
		_ram_timer -= delta
		if _ram_timer <= 0.0:
			_spawn_ram_bar()
	else:
		if _ram_pct < 99.0:
			_ram_pct = minf(99.0, _ram_pct + delta * 38.0)
			_ram_tick_acc += delta
			if _ram_tick_acc >= 0.28:
				_ram_tick_acc = 0.0
				_play_win_sfx("ram_tick", 0.08, 0.28)
		else:
			_ram_stall_t += delta
			_ram_sub = "Almost there... (14 years remaining)"
			if _ram_stall_t >= 2.0:
				_ram_stall_t = 0.0
				_ram_pct = 98.0
				_ram_sub = "Recalculating... (99 centuries left)"
				_play_win_sfx("xp_error", 0.08, 0.4)

func _spawn_error_popup() -> void:
	var pick: Dictionary = ERROR_POPUPS[randi() % ERROR_POPUPS.size()]
	var wr := _get_window_rect()
	var pw := minf(228.0, maxf(180.0, wr.size.x * 0.54))
	var ph := 88.0
	var px := wr.position.x + randf_range(12.0, maxf(16.0, wr.size.x - pw - 12.0))
	var py := wr.position.y + randf_range(40.0, maxf(44.0, wr.size.y - ph - 26.0))
	var strike_max := 4.4 if _os_tier == 0 else (3.8 if _os_tier == 1 else 3.2)
	_popup = {
		"title": str(pick["title"]),
		"body": str(pick["body"]),
		"btns": pick["btns"],
		"rect": Rect2(px, py, pw, ph),
		"strike_t": strike_max,
		"strike_max": strike_max,
		"locked_out": false,
		"nudged_late": false,
	}
	_play_win_sfx("xp_error", 0.05, 0.72)
	var tab_p := _tablet3d()
	if tab_p != null and tab_p.has_method("nudge_finger_to_screen"):
		tab_p.nudge_finger_to_screen(_get_popup_trap_center(), 0.44, false)
	_say_clippy("Error popup! Click it or press F at the strike line!", "smug", 3.0)

func _get_popup_trap_center() -> Vector2:
	if _popup.is_empty():
		return size * 0.5
	var pr: Rect2 = _popup["rect"]
	var btns: Array = _popup["btns"]
	var bw := (pr.size.x - 24.0) / float(maxi(1, btns.size()))
	for i in range(btns.size()):
		if bool(btns[i].get("trap", false)):
			var br := Rect2(pr.position.x + 8.0 + float(i) * (bw + 8.0), pr.end.y - 26.0, bw - 4.0, 20.0)
			return br.get_center()
	return pr.get_center()

func _dismiss_popup() -> void:
	_popup.clear()
	_popup_timer = 10.5 if _os_tier == 0 else (8.0 if _os_tier == 1 else 6.0)

func _spawn_ram_bar() -> void:
	_ram_active = true
	_ram_pct = 12.0
	_ram_stall_t = 0.0
	_ram_tick_acc = 0.0
	if _os_tier >= 2:
		_ram_title = "Installing XP Updates (1 of 999)..."
		_ram_sub = "Do not turn off your tablet..."
	else:
		_ram_title = "Downloading More RAM..."
		_ram_sub = "Fetching 64MB from floppy..."
	_play_win_sfx("xp_balloon", 0.05, 0.55)
	_say_clippy("Hold on, downloading more RAM for me!", "smug", 3.2)

func _dismiss_ram_bar() -> void:
	_ram_active = false
	_ram_timer = 15.0 if _os_tier >= 1 else 22.0

# --- Hybrid Parry Barrage ----------------------------------------------------

func start_barrage(app_id: String, deterministic_jitter: float = -1.0) -> void:
	_pending_clear_app = app_id
	_phase = BossPhase.BARRAGE
	_popup.clear()
	_ram_active = false
	var tab_b := _tablet3d()
	if tab_b != null and tab_b.has_method("release_finger_hijack"):
		tab_b.release_finger_hijack()
	var hits := 2 + _os_tier # 2 on Win95, 3 on Win98, 4 on WinXP
	_barrage_impacts.clear()
	var spd_id := _get_os_speed_id()
	for i in range(hits):
		var j := deterministic_jitter if deterministic_jitter >= 0.0 else randf()
		_barrage_impacts.append(ParryTiming.impact_time(spd_id, j))
	_barrage_idx = 0
	_barrage_t = 0.0
	_barrage_in_recover = false
	_barrage_recover_len = 0.0
	_barrage_locked_out = false
	_barrage_all_parried = true
	_barrage_done.clear()
	_status_msg = "BSOD COUNTER-ATTACK! Press F as each icon crosses the parry zone!"
	_play_win_sfx("xp_crit", 0.04, 0.72)
	_say_clippy("INCOMING! PRESS F TO PARRY!", "hype", 3.5)

func _step_barrage(delta: float) -> void:
	_barrage_t += delta
	if _barrage_in_recover:
		if _barrage_t >= _barrage_recover_len:
			_barrage_in_recover = false
			_barrage_t = 0.0
			_barrage_locked_out = false
			_barrage_idx += 1
			if _barrage_idx >= _barrage_impacts.size():
				_finish_barrage_without_smash()
		return
	if _barrage_idx >= _barrage_impacts.size():
		_finish_barrage_without_smash()
		return
	var imp := _barrage_impacts[_barrage_idx]
	var win := ParryTiming.window(false)
	if _barrage_t > imp + win.y:
		# Missed this hit (can be lethal)
		var dmg := 6 + _os_tier
		var rs := _get_rs()
		if rs:
			rs.hp = maxi(0, int(rs.hp) - dmg)
		var am := _get_am()
		if am and am.has_method("play_sfx"):
			am.play_sfx("take_damage", 0.05)
		_play_win_sfx("xp_crit", 0.05, 0.78)
		var tab := _tablet3d()
		if tab and tab.has_method("play_hit_recoil"):
			tab.play_hit_recoil()
		var s3d := _stage3d()
		if s3d and s3d.has_method("play_enemy_attack"):
			s3d.play_enemy_attack()
		_trigger_flash(Color(0.95, 0.14, 0.28, 1.0), 0.55)
		_trigger_shake(6.0, 0.25)
		if rs != null and int(rs.hp) <= 0:
			finish_boss(false)
			return
		_barrage_all_parried = false
		_barrage_done.append(_make_scale_item(_barrage_idx, 0.0, true, false))
		_say_clippy("Missed! (-%d HP) My grandma parries faster!" % dmg, "angry", 2.8)
		if _barrage_idx + 1 >= _barrage_impacts.size():
			_finish_barrage_without_smash()
		else:
			_barrage_in_recover = true
			_barrage_recover_len = ParryTiming.RECOVER_TIME
			_barrage_t = 0.0

func _finish_barrage_without_smash() -> void:
	_commit_app_clear(_pending_clear_app)

func press_parry_key() -> bool:
	if not _active:
		return false
	# 1. During BARRAGE
	if _phase == BossPhase.BARRAGE:
		if _barrage_in_recover or _barrage_locked_out or _barrage_idx >= _barrage_impacts.size():
			return true
		var imp := _barrage_impacts[_barrage_idx]
		var verdict := ParryTiming.judge_press(_barrage_t, imp, false)
		var am := _get_am()
		var tab := _tablet3d()
		var s3d := _stage3d()
		if verdict == ParryTiming.PRESS_EARLY:
			_barrage_locked_out = true
			if am and am.has_method("play_sfx"):
				am.play_sfx("parry_whiff", 0.08)
			if tab and tab.has_method("play_parry_whiff"):
				tab.play_parry_whiff()
			_say_clippy("Way too early! Jumpy fingers?", "smug", 2.2)
			return true
		elif verdict == ParryTiming.PRESS_PARRY:
			if am and am.has_method("play_sfx"):
				am.play_sfx("parry", 0.05)
			_play_win_sfx("parry_clang", 0.05, 0.72)
			if s3d and s3d.has_method("play_enemy_parried"):
				s3d.play_enemy_parried()
			_trigger_flash(Color(0.25, 0.85, 1.0, 1.0), 0.35)
			_trigger_shake(3.5, 0.14)
			_barrage_done.append(_make_scale_item(_barrage_idx, 0.0, true, true))
			var is_last := (_barrage_idx + 1 >= _barrage_impacts.size())
			var smash_open := is_last and _barrage_all_parried
			if tab and tab.has_method("play_parry_block"):
				tab.play_parry_block(smash_open)
			if smash_open:
				_phase = BossPhase.COUNTER_WAIT
				_counter_t = 0.0
				_status_msg = "ALL PARRIED! PRESS F NOW TO SMASH THE BSOD!"
				_say_clippy("WAIT NO— DON'T PRESS F AGAIN!!", "shocked", 2.0)
			elif is_last:
				_finish_barrage_without_smash()
			else:
				_barrage_in_recover = true
				_barrage_recover_len = maxf(0.05, imp - _barrage_t + ParryTiming.gap(false))
				_barrage_t = 0.0
				_say_clippy("PARRIED! Keep going!", "hype", 1.8)
			return true
		return true

	# 2. During COUNTER_WAIT -> launch two-handed tablet smash!
	if _phase == BossPhase.COUNTER_WAIT:
		_phase = BossPhase.COUNTER_SWING
		_counter_t = 0.0
		_counter_hit_done = false
		_parry_bonus_count += 1
		var tab := _tablet3d()
		if tab and tab.has_method("play_counter_swing"):
			tab.play_counter_swing(ParryTiming.SWING_HIT_TIME, ParryTiming.SWING_TOTAL, false)
		return true

	# 3. During SOLVING -> deflect ambient XP error popup or dismiss fake RAM bar
	if _phase == BossPhase.SOLVING:
		if not _popup.is_empty():
			var st: float = float(_popup.get("strike_t", 4.0))
			var win := ParryTiming.window(true)
			var tab := _tablet3d()
			if st <= win.x + 0.35 and st >= -win.y:
				var am := _get_am()
				if am and am.has_method("play_sfx"):
					am.play_sfx("parry", 0.06)
				_play_win_sfx("xp_ding", 0.04, 0.72)
				_play_win_sfx("parry_clang", 0.05, 0.55)
				if tab and tab.has_method("play_parry_block"):
					tab.play_parry_block(false)
				_trigger_flash(Color(0.25, 0.85, 1.0, 1.0), 0.32)
				_trigger_shake(3.0, 0.14)
				_status_msg = "DEFLECTED XP ERROR POPUP! (0 DMG)"
				_say_clippy("Clean popup parry! Respect.", "shocked", 2.6)
				_dismiss_popup()
			else:
				# Even outside tight strike window, F cleanly dismisses with xp_ding
				_play_win_sfx("xp_ding", 0.05, 0.65)
				_dismiss_popup()
				_status_msg = "Dismissed popup with F!"
			return true
		if _ram_active:
			_play_win_sfx("xp_ding", 0.04, 0.65)
			_dismiss_ram_bar()
			_status_msg = "Killed fake RAM updater with F!"
			_say_clippy("Hey! I needed that virtual RAM!", "angry", 2.6)
			return true
	return false

func _make_scale_item(idx: int, t: float, include_parried: bool = false, parried: bool = false) -> Dictionary:
	var item := {
		"n": idx + 1,
		"id": _get_os_speed_id(),
		"t": t,
		"name": _get_os_name(),
		"atk": 6 + _os_tier,
	}
	if include_parried:
		item["parried"] = parried
	return item

## Drives EnemyTurnScale.gd during barrages, counter-smash, or imminent ambient popup strikes.
func get_turn_scale_override() -> Dictionary:
	if not _active:
		return {}
	if _phase == BossPhase.BARRAGE:
		var items: Array[Dictionary] = []
		var win := ParryTiming.window(false)
		var lead := 0.0
		var next_start := _barrage_idx
		if _barrage_in_recover:
			lead = maxf(0.0, _barrage_recover_len - _barrage_t)
			next_start = _barrage_idx + 1
		elif _barrage_idx < _barrage_impacts.size():
			var cur_rem := _barrage_impacts[_barrage_idx] - _barrage_t
			items.append(_make_scale_item(_barrage_idx, cur_rem))
			lead = cur_rem + ParryTiming.gap(false)
			next_start = _barrage_idx + 1
		var rest_impacts: Array[float] = []
		for i in range(next_start, _barrage_impacts.size()):
			rest_impacts.append(_barrage_impacts[i])
		var times := ParryTiming.schedule(rest_impacts, false, lead)
		for j in range(rest_impacts.size()):
			items.append(_make_scale_item(next_start + j, times[j]))
		return {
			"live": true,
			"items": items,
			"done": _barrage_done.duplicate(),
			"window": win,
			"all_parried": _barrage_all_parried,
			"smash": -1.0,
			"swing": false,
		}
	elif _phase == BossPhase.COUNTER_WAIT:
		return {
			"live": true,
			"items": [],
			"done": _barrage_done.duplicate(),
			"window": ParryTiming.window(false),
			"all_parried": true,
			"smash": clampf(1.0 - _counter_t / ParryTiming.COUNTER_WINDOW, 0.0, 1.0),
			"swing": false,
		}
	elif _phase == BossPhase.COUNTER_SWING:
		return {
			"live": true,
			"items": [],
			"done": _barrage_done.duplicate(),
			"window": ParryTiming.window(false),
			"all_parried": true,
			"smash": -1.0,
			"swing": true,
		}
	elif _phase == BossPhase.SOLVING and not _popup.is_empty():
		var st: float = float(_popup.get("strike_t", 4.0))
		if st <= 1.35:
			return {
				"live": true,
				"items": [{"n": 1, "id": _get_os_speed_id(), "t": st, "name": "XP POPUP", "atk": 4}],
				"done": [],
				"window": ParryTiming.window(true),
				"all_parried": true,
				"smash": -1.0,
				"swing": false,
			}
	return {}

func _commit_app_clear(app_id: String) -> void:
	if not app_id.is_empty():
		_done_apps[app_id] = true
	_pending_clear_app = ""
	_phase = BossPhase.SOLVING
	_barrage_impacts.clear()
	_barrage_done.clear()

	var cleared_n := _cleared_count()
	if cleared_n >= 3:
		_play_win_sfx("xp_tada", 0.0, 0.85)
		var am := _get_am()
		if am and am.has_method("play_sfx"):
			am.play_sfx("item_attained")
		finish_boss(true)
		return

	# Escalate OS tier: 0 (Win95) -> 1 (Win98) -> 2 (WinXP)
	var next_tier := mini(2, cleared_n)
	if next_tier > _os_tier:
		_os_tier = next_tier
		_play_win_sfx("xp_startup", 0.02, 0.78)
		_trigger_flash(Color(0.85, 0.94, 1.0, 1.0), 0.6)
		_ram_timer = 4.5 # Trigger fake RAM/Update bar soon after OS upgrade
		if _os_tier == 1:
			_status_msg = "UPGRADED TO WINDOWS 98! Faster popups & 3-hit parry barrage!"
			_say_clippy("Welcome to Windows 98! Twice the bugs, zero drivers!", "hype", 4.5)
		else:
			_status_msg = "UPGRADED TO WINDOWS XP! Bliss hills & 4-hit parry barrage!"
			_say_clippy("WINDOWS XP MODE! Bliss hills can't save you now!", "angry", 4.5)

	# Auto-focus next unfinished app
	for aid in ["minesweeper", "paint", "solitaire"]:
		if not bool(_done_apps.get(aid, false)):
			_current_app = aid
			break

func _cleared_count() -> int:
	return (1 if _done_apps["minesweeper"] else 0) + (1 if _done_apps["paint"] else 0) + (1 if _done_apps["solitaire"] else 0)

# --- Minesweeper & Paint -----------------------------------------------------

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
	_pt_pixels.clear()
	_pt_pixels.resize(PT_W * PT_H)
	_pt_pixels.fill(0)
	_pt_color = 3 # Start with red petals selected (green/yellow right beside it)
	_pt_dragging = 0
	_pt_last_score = -1
	_pt_last_feedback = "Draw a flower (green stem + petals) then hit RATE!"

## Pure static pattern-recognition flower scorer (0..100, passes at >= 60).
## Detects radial petal distribution, downward stem geometry, bloom/stem color contrast & center.
static func evaluate_flower_drawing(grid: Array[int], w: int = PT_W, h: int = PT_H) -> Dictionary:
	var all_pts: Array[Vector2] = []
	var green_pts: Array[Vector2] = []
	var bloom_pts: Array[Vector2] = []
	var yellow_pts: Array[Vector2] = []
	var bloom_colors: Dictionary = {}
	for y in range(h):
		for x in range(w):
			var idx := y * w + x
			if idx >= grid.size():
				continue
			var c := grid[idx]
			if c <= 0:
				continue
			var p := Vector2(float(x), float(y))
			all_pts.append(p)
			if c == 1:
				green_pts.append(p)
			else:
				bloom_pts.append(p)
				bloom_colors[c] = true
				if c == 2:
					yellow_pts.append(p)

	var total := all_pts.size()
	if total < 8:
		return {"score": 0, "passed": false, "feedback": "Blank canvas isn't modern art! Draw a flower."}
	if total > int(float(w * h) * 0.72):
		return {"score": 15, "passed": false, "feedback": "You just painted the whole wall! Draw an actual flower."}

	# Determine bloom centroid: prefer non-green pixels; fallback to top half of monochrome drawing
	var head_pts: Array[Vector2] = bloom_pts
	if head_pts.is_empty():
		var min_y := float(h)
		var max_y := 0.0
		for p in all_pts:
			min_y = minf(min_y, p.y)
			max_y = maxf(max_y, p.y)
		var split_y := lerpf(min_y, max_y, 0.55)
		for p in all_pts:
			if p.y <= split_y:
				head_pts.append(p)

	var bx := 0.0
	var by := 0.0
	for p in head_pts:
		bx += p.x
		by += p.y
	if not head_pts.is_empty():
		bx /= float(head_pts.size())
		by /= float(head_pts.size())

	# 1. Petal / radial symmetry around bloom centroid (0..40 pts)
	var sectors: Dictionary = {}
	var far_bloom := 0
	for p in head_pts:
		var dv := p - Vector2(bx, by)
		if dv.length() >= 0.9:
			far_bloom += 1
			var ang := fposmod(atan2(dv.y, dv.x) + PI, TAU)
			var sec := int(floor(ang / (TAU / 8.0))) % 8
			sectors[sec] = true
	var sec_n := sectors.size()
	var petal_pts := 0
	if sec_n >= 6 and far_bloom >= 8:
		petal_pts = 40
	elif sec_n >= 5 and far_bloom >= 6:
		petal_pts = 34
	elif sec_n >= 4 and far_bloom >= 5:
		petal_pts = 26
	elif sec_n >= 3:
		petal_pts = 16
	else:
		petal_pts = 6

	# 2. Stem geometry below bloom centroid (0..35 pts)
	var stem_candidates: Array[Vector2] = green_pts if not green_pts.is_empty() else all_pts
	var stem_below := 0
	var stem_min_y := float(h)
	var stem_max_y := -1.0
	var leaf_pts := 0
	for p in stem_candidates:
		if p.y > by + 0.8:
			var dx := absf(p.x - bx)
			if dx <= maxf(3.5, float(w) * 0.22):
				stem_below += 1
				stem_min_y = minf(stem_min_y, p.y)
				stem_max_y = maxf(stem_max_y, p.y)
			elif p.y > by + 1.5 and dx <= maxf(6.5, float(w) * 0.35):
				leaf_pts += 1
	var stem_span := (stem_max_y - stem_min_y + 1.0) if stem_below > 0 else 0.0
	var stem_score := 0
	if stem_span >= 4.0 and stem_below >= 4:
		stem_score = 35
	elif stem_span >= 3.0 and stem_below >= 3:
		stem_score = 26
	elif stem_span >= 2.0 and stem_below >= 2:
		stem_score = 16
	elif stem_below >= 1:
		stem_score = 8

	# 3. Color contrast, distinct center & leaves (0..25 pts)
	var style_pts := 0
	if not green_pts.is_empty() and not bloom_pts.is_empty():
		style_pts += 12
	var has_center := false
	if bloom_colors.size() >= 2:
		has_center = true
		style_pts += 10
	elif not yellow_pts.is_empty() and bloom_pts.size() >= 6:
		has_center = true
		style_pts += 6
	if leaf_pts >= 2:
		style_pts += 3

	var score := clampi(petal_pts + stem_score + style_pts, 0, 100)
	var passed := score >= PT_PASS_SCORE
	var fb := ""
	if passed:
		if score >= 88:
			fb = "Botanical masterpiece! (%d/100 PASS)" % score
		elif score >= 75:
			fb = "Nice flower! Clippy approves. (%d/100 PASS)" % score
		else:
			fb = "Barely passes as a flower... (%d/100 PASS)" % score
	else:
		if stem_score < 16:
			fb = "Needs a green stem underneath! (%d/100)" % score
		elif petal_pts < 26:
			fb = "Needs rounder petals around the top! (%d/100)" % score
		elif not has_center and green_pts.is_empty():
			fb = "Add green stem + colorful petals! (%d/100)" % score
		else:
			fb = "Close! Add fuller petals/stem to hit 60+ (%d/100)" % score
	return {
		"score": score,
		"passed": passed,
		"feedback": fb,
		"petal_pts": petal_pts,
		"stem_score": stem_score,
		"style_pts": style_pts,
	}

func submit_paint_flower() -> Dictionary:
	var res := evaluate_flower_drawing(_pt_pixels, PT_W, PT_H)
	_pt_last_score = int(res["score"])
	_pt_last_feedback = str(res["feedback"])
	if bool(res["passed"]):
		_play_win_sfx("xp_tada", 0.04, 0.65)
		_say_clippy("WHOA! %d/100 flower! Fine, PASS!" % _pt_last_score, "shocked", 3.2)
		start_barrage("paint")
	else:
		_play_win_sfx("xp_error", 0.06, 0.65)
		_say_clippy(_pt_last_feedback, "smug", 3.4)
	queue_redraw()
	return res

func _ms_adj_mines(x: int, y: int) -> int:
	var c := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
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

# --- Mini Klondike Solitaire (2 suits x ranks 1..5) + Card Waterfall ---------

func _init_solitaire() -> void:
	_sol_foundations = [0, 0]
	_sol_waste.clear()
	_sol_stock.clear()
	_sol_tableau = [[], [], []]
	_sol_waterfall_active = false
	_sol_waterfall_t = 0.0
	_sol_waterfall_cards.clear()
	_sol_waterfall_trails.clear()

	# Build guaranteed-solvable 10-card 2-suit deal (Hearts=0 red, Spades=1 black, ranks 1..5).
	# Keep Aces accessible (either on top of a tableau pile or in stock) so zero deadlocks occur.
	var low_cards: Array[Dictionary] = []
	var high_cards: Array[Dictionary] = []
	for s in range(2):
		for r in range(1, 6):
			var c := {"suit": s, "rank": r, "up": true}
			if r <= 2:
				low_cards.append(c)
			else:
				high_cards.append(c)
	low_cards.shuffle()
	high_cards.shuffle()
	# 3 tableau columns of 2 cards each: bottom = higher cards (face-down), top = accessible mix (face-up)
	for col in range(3):
		var bot: Dictionary = high_cards.pop_back()
		bot["up"] = false
		var top: Dictionary = low_cards.pop_back() if col < 2 else high_cards.pop_back()
		top["up"] = true
		_sol_tableau[col] = [bot, top]
	# Remaining 4 cards go into Stock
	for c in low_cards:
		_sol_stock.append(c)
	for c in high_cards:
		_sol_stock.append(c)
	_sol_stock.shuffle()

func solitaire_get_state() -> Dictionary:
	return {
		"stock": _sol_stock,
		"waste": _sol_waste,
		"foundations": _sol_foundations,
		"tableau": _sol_tableau,
		"waterfall": _sol_waterfall_active,
	}

func solitaire_click_stock() -> void:
	if _sol_waterfall_active or _done_apps["solitaire"]:
		return
	if not _sol_stock.is_empty():
		var c: Dictionary = _sol_stock.pop_back()
		c["up"] = true
		_sol_waste.append(c)
		_play_win_sfx("ram_tick", 0.08, 0.5)
	elif not _sol_waste.is_empty():
		while not _sol_waste.is_empty():
			_sol_stock.append(_sol_waste.pop_back())
		_play_win_sfx("xp_ding", 0.08, 0.4)

func _sol_can_foundation(card: Dictionary) -> bool:
	var s := int(card["suit"])
	return int(card["rank"]) == _sol_foundations[s] + 1

func _sol_can_tableau(card: Dictionary, col_idx: int) -> bool:
	var pile: Array = _sol_tableau[col_idx]
	if pile.is_empty():
		return true
	var top: Dictionary = pile[-1]
	if not bool(top.get("up", true)):
		return false
	return int(top["suit"]) != int(card["suit"]) and int(top["rank"]) == int(card["rank"]) + 1

func _sol_try_auto_move(from_type: String, col_idx: int = -1) -> bool:
	if _sol_waterfall_active or _done_apps["solitaire"]:
		return false
	var card: Dictionary = {}
	if from_type == "waste":
		if _sol_waste.is_empty():
			return false
		card = _sol_waste[-1]
	elif from_type == "tableau":
		if col_idx < 0 or col_idx >= 3 or (_sol_tableau[col_idx] as Array).is_empty():
			return false
		card = (_sol_tableau[col_idx] as Array)[-1]
	else:
		return false

	# 1. Try Foundation first
	if _sol_can_foundation(card):
		if from_type == "waste":
			_sol_waste.pop_back()
		else:
			(_sol_tableau[col_idx] as Array).pop_back()
			if not (_sol_tableau[col_idx] as Array).is_empty():
				(_sol_tableau[col_idx] as Array)[-1]["up"] = true
		_sol_foundations[int(card["suit"])] += 1
		_play_win_sfx("xp_ding", 0.05, 0.58)
		_check_solitaire_win()
		return true

	# 2. Try moving onto another Tableau column (prefer non-empty alternating stack, then empty)
	for prefer_non_empty in [true, false]:
		for target_col in range(3):
			if from_type == "tableau" and target_col == col_idx:
				continue
			var pile: Array = _sol_tableau[target_col]
			if prefer_non_empty and pile.is_empty():
				continue
			if not prefer_non_empty and not pile.is_empty():
				continue
			if _sol_can_tableau(card, target_col):
				if from_type == "waste":
					_sol_waste.pop_back()
				else:
					(_sol_tableau[col_idx] as Array).pop_back()
					if not (_sol_tableau[col_idx] as Array).is_empty():
						(_sol_tableau[col_idx] as Array)[-1]["up"] = true
				pile.append(card)
				var am := _get_am()
				if am and am.has_method("play_sfx"):
					am.play_sfx("menu_select", 0.04, 0.08)
				return true

	# Illegal move -> funny Clippy roast, no unfair HP loss
	_play_win_sfx("xp_error", 0.08, 0.45)
	_say_clippy("That's a %s %s — nowhere legal to stack it!" % ["red" if int(card["suit"]) == 0 else "black", _card_rank_str(int(card["rank"]))], "smug", 2.8)
	return false

func _check_solitaire_win() -> void:
	if _sol_foundations[0] >= 5 and _sol_foundations[1] >= 5:
		_start_solitaire_waterfall()

func _start_solitaire_waterfall() -> void:
	_sol_waterfall_active = true
	_sol_waterfall_t = 0.0
	_sol_waterfall_cards.clear()
	_sol_waterfall_trails.clear()
	_play_win_sfx("xp_tada", 0.03, 0.65)
	_say_clippy("OH NO! THE BOUNCING CARDS!!", "shocked", 2.6)
	var wr := _get_window_rect()
	var f0_pos := Vector2(wr.position.x + wr.size.x - 118.0, wr.position.y + 52.0)
	var f1_pos := Vector2(wr.position.x + wr.size.x - 62.0, wr.position.y + 52.0)
	for i in range(6):
		var suit := i % 2
		var origin := f0_pos if suit == 0 else f1_pos
		_sol_waterfall_cards.append({
			"pos": origin,
			"vel": Vector2(-75.0 - float(i) * 18.0, -40.0 - float(i % 3) * 28.0),
			"suit": suit,
			"rank": 5 - (i / 2),
			"delay": float(i) * 0.12,
		})

func _step_solitaire_waterfall(delta: float) -> void:
	_sol_waterfall_t += delta
	var wr := _get_window_rect()
	var floor_y := wr.end.y - 68.0
	for c in _sol_waterfall_cards:
		if _sol_waterfall_t < float(c["delay"]):
			continue
		var pos: Vector2 = c["pos"]
		var vel: Vector2 = c["vel"]
		vel.y += 420.0 * delta
		pos += vel * delta
		if pos.y > floor_y:
			pos.y = floor_y
			vel.y = -absf(vel.y) * 0.72
			_play_win_sfx("ram_tick", 0.12, 0.25)
		c["pos"] = pos
		c["vel"] = vel
		_sol_waterfall_trails.append({"pos": pos, "suit": c["suit"], "rank": c["rank"]})
		if _sol_waterfall_trails.size() > 75:
			_sol_waterfall_trails.pop_front()
	if _sol_waterfall_t >= 1.55:
		_sol_waterfall_active = false
		start_barrage("solitaire")

func _card_rank_str(r: int) -> String:
	return "A" if r == 1 else str(r)

func _card_suit_str(s: int) -> String:
	return "H" if s == 0 else "S"

# --- Input Handling ----------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if not _active:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
				if _current_app == "paint" and not _done_apps["paint"] and _phase == BossPhase.SOLVING and _popup.is_empty():
					if _paint_flower_at(mb.position, mb.button_index == MOUSE_BUTTON_RIGHT):
						_pt_dragging = 2 if mb.button_index == MOUSE_BUTTON_RIGHT else 1
						var tab_p := _tablet3d()
						if tab_p != null and tab_p.has_method("point_finger_at_screen"):
							tab_p.point_finger_at_screen(mb.position, true)
						accept_event()
						return
				_handle_click(mb.position, mb.button_index == MOUSE_BUTTON_RIGHT)
				accept_event()
		else:
			_pt_dragging = 0
	elif event is InputEventMouseMotion and _pt_dragging != 0:
		if _current_app == "paint" and not _done_apps["paint"] and _phase == BossPhase.SOLVING and _popup.is_empty():
			var mm := event as InputEventMouseMotion
			_paint_flower_at(mm.position, _pt_dragging == 2)
			var tab_m := _tablet3d()
			if tab_m != null and tab_m.has_method("point_finger_at_screen"):
				tab_m.point_finger_at_screen(mm.position, true)
			accept_event()

func _input(event: InputEvent) -> void:
	if not _active or not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo or k.ctrl_pressed or k.alt_pressed:
		return
	if k.keycode == KEY_F:
		if press_parry_key():
			queue_redraw()
			get_viewport().set_input_as_handled()
		return
	if _phase != BossPhase.SOLVING:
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
	return Rect2(106.0, 8.0, maxf(240.0, size.x - 116.0), maxf(180.0, size.y - 42.0))

func _rebuild_btn_rects() -> void:
	_btn_rects.clear()
	var apps := ["minesweeper", "paint", "solitaire"]
	for i in range(apps.size()):
		_btn_rects[apps[i]] = Rect2(8.0, 10.0 + float(i) * 76.0, 88.0, 66.0)
	var wr := _get_window_rect()
	var tb := Rect2(wr.position.x + 4.0, wr.position.y + 4.0, wr.size.x - 8.0, 24.0)
	_btn_rects["win_close"] = Rect2(tb.end.x - 20.0, tb.position.y + 3.0, 17.0, 17.0)
	_btn_rects["abort"] = Rect2(4.0, size.y - 28.0, 72.0, 24.0)
	_ram_rect = Rect2(wr.position.x + 12.0, wr.position.y + 42.0, 206.0, 56.0)
	_ram_close_rect = Rect2(_ram_rect.end.x - 19.0, _ram_rect.position.y + 4.0, 15.0, 15.0)

func _get_paint_layout(wr: Rect2) -> Dictionary:
	var cell := clampf(minf((wr.size.x - 134.0) / float(PT_W), (wr.size.y - 78.0) / float(PT_H)), 6.0, 11.0)
	var cw := cell * float(PT_W)
	var ch := cell * float(PT_H)
	var canvas_r := Rect2(wr.position.x + 12.0, wr.position.y + 48.0, cw, ch)
	var side_x := canvas_r.end.x + 10.0
	var side_w := maxf(88.0, wr.end.x - side_x - 10.0)
	return {"cell": cell, "canvas_r": canvas_r, "side_x": side_x, "side_w": side_w}

func _paint_flower_at(pos: Vector2, erase: bool) -> bool:
	var wr := _get_window_rect()
	var pl := _get_paint_layout(wr)
	var cr: Rect2 = pl["canvas_r"]
	if not cr.has_point(pos):
		return false
	var cell: float = float(pl["cell"])
	var cx := clampi(int(floor((pos.x - cr.position.x) / cell)), 0, PT_W - 1)
	var cy := clampi(int(floor((pos.y - cr.position.y) / cell)), 0, PT_H - 1)
	var col := 0 if erase else _pt_color
	var idx := cy * PT_W + cx
	if _pt_pixels[idx] != col:
		_pt_pixels[idx] = col
		queue_redraw()
	return true

func _get_solitaire_layout(wr: Rect2) -> Dictionary:
	var felt_rect := Rect2(wr.position.x + 10.0, wr.position.y + 44.0, wr.size.x - 20.0, wr.size.y - 68.0)
	var card_w := clampf((felt_rect.size.x - 56.0) / 5.0, 38.0, 52.0)
	var card_h := clampf(card_w * 1.18, 42.0, 56.0)
	var top_y := felt_rect.position.y + 6.0
	var stock_r := Rect2(felt_rect.position.x + 10.0, top_y, card_w, card_h)
	var waste_r := Rect2(stock_r.end.x + 10.0, top_y, card_w, card_h)
	var f1_r := Rect2(felt_rect.end.x - card_w - 10.0, top_y, card_w, card_h)
	var f0_r := Rect2(f1_r.position.x - card_w - 10.0, top_y, card_w, card_h)
	var tab_y := top_y + card_h + 10.0
	var tab_gap := 18.0
	var tab_total := card_w * 3.0 + tab_gap * 2.0
	var tab_sx := felt_rect.position.x + (felt_rect.size.x - tab_total) * 0.5
	return {
		"felt_rect": felt_rect,
		"card_w": card_w,
		"card_h": card_h,
		"stock_r": stock_r,
		"waste_r": waste_r,
		"f0_r": f0_r,
		"f1_r": f1_r,
		"tab_sx": tab_sx,
		"tab_y": tab_y,
		"tab_gap": tab_gap,
	}

func _handle_click(pos: Vector2, is_right: bool) -> void:
	var am := _get_am()
	var rs := _get_rs()
	var tab_c := _tablet3d()
	if tab_c != null and tab_c.has_method("point_finger_at_screen"):
		tab_c.point_finger_at_screen(pos, true)
	if _btn_rects.is_empty():
		_rebuild_btn_rects()

	# 1. Active XP Error Popup intercepts clicks first
	if not _popup.is_empty():
		var pr: Rect2 = _popup["rect"]
		if pr.has_point(pos):
			var btns: Array = _popup["btns"]
			var bw := (pr.size.x - 24.0) / float(maxi(1, btns.size()))
			for i in range(btns.size()):
				var br := Rect2(pr.position.x + 8.0 + float(i) * (bw + 8.0), pr.end.y - 26.0, bw - 4.0, 20.0)
				if br.has_point(pos):
					if bool(btns[i].get("trap", false)):
						_play_win_sfx("xp_crit", 0.06, 0.78)
						_trigger_shake(5.0, 0.22)
						if tab_c != null and tab_c.has_method("nudge_finger_to_screen"):
							tab_c.nudge_finger_to_screen(pos + Vector2(randf_range(-70.0, 70.0), randf_range(-45.0, 45.0)), 0.36, false)
						_toast_text = "BAIT BUTTON! Clippy is laughing at you."
						_toast_timer = 2.6
						_say_clippy("You actually clicked '%s'?! LMAO!" % str(btns[i]["lbl"]), "hype", 3.5)
					else:
						_play_win_sfx("xp_ding", 0.04, 0.68)
						_dismiss_popup()
					queue_redraw()
					return
			# Clicking popup X also dismisses
			var pclose := Rect2(pr.end.x - 19.0, pr.position.y + 4.0, 15.0, 15.0)
			if pclose.has_point(pos):
				_play_win_sfx("xp_ding", 0.04, 0.65)
				_dismiss_popup()
				queue_redraw()
			return

	# 2. Fake RAM / Update stall bar close button
	if _ram_active and _ram_close_rect.has_point(pos):
		_play_win_sfx("xp_ding", 0.04, 0.65)
		_dismiss_ram_bar()
		queue_redraw()
		return

	# 3. Desktop icons / Exit / Close
	for k in _btn_rects.keys():
		var r: Rect2 = _btn_rects[k]
		if r.has_point(pos):
			if k == "abort" or k == "win_close":
				finish_boss(false)
				return
			if _phase == BossPhase.SOLVING:
				_current_app = str(k)
				if am:
					am.play_sfx("menu_select", 0.04, 0.08)
				queue_redraw()
			return

	if _phase != BossPhase.SOLVING or _sol_waterfall_active:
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
					if rs:
						rs.hp = maxi(0, int(rs.hp) - 8)
					if am:
						am.play_sfx("bomb_explode", 0.04, 0.25)
					_play_win_sfx("xp_crit", 0.04, 0.72)
					var s3d := _stage3d()
					if s3d and s3d.has_method("play_enemy_attack"):
						s3d.play_enemy_attack()
					_trigger_flash(Color(0.95, 0.2, 0.15, 1.0), 0.5)
					_trigger_shake(6.0, 0.25)
					if tab_c != null and tab_c.has_method("nudge_finger_to_screen"):
						tab_c.nudge_finger_to_screen(pos + Vector2(randf_range(-80.0, 80.0), randf_range(-50.0, 50.0)), 0.38, false)
					if rs != null and int(rs.hp) <= 0:
						finish_boss(false)
						return
					_status_msg = "BOOM! Hit a mine (-8 HP)! Board reset."
					_say_clippy("Stepped right on a mine! Classic.", "angry", 3.0)
					_init_minesweeper()
				else:
					_ms_reveal(cx, cy)
					if am:
						am.play_sfx("menu_select", 0.04, 0.08)
					var safe_left := 0
					for i in range(MS_W * MS_H):
						if not _ms_mines[i] and not _ms_open[i]:
							safe_left += 1
					if safe_left == 0:
						start_barrage("minesweeper")
			queue_redraw()

	elif _current_app == "paint" and not _done_apps["paint"]:
		if _paint_flower_at(pos, is_right):
			return
		for pk in _pt_btn_rects.keys():
			var pr_btn: Rect2 = _pt_btn_rects[pk]
			if not pr_btn.has_point(pos):
				continue
			var key_s := str(pk)
			if key_s.begins_with("col_"):
				_pt_color = int(key_s.substr(4))
				if am:
					am.play_sfx("menu_select", 0.05, 0.08)
				queue_redraw()
				return
			elif key_s == "clear":
				_pt_pixels.fill(0)
				_pt_last_score = -1
				_pt_last_feedback = "Canvas cleared! Draw a flower & hit RATE!"
				_play_win_sfx("ram_tick", 0.08, 0.45)
				queue_redraw()
				return
			elif key_s == "rate":
				submit_paint_flower()
				return

	elif _current_app == "solitaire" and not _done_apps["solitaire"]:
		var sol := _get_solitaire_layout(wr)
		if (sol["stock_r"] as Rect2).has_point(pos):
			solitaire_click_stock()
			queue_redraw()
			return
		if (sol["waste_r"] as Rect2).has_point(pos):
			_sol_try_auto_move("waste")
			queue_redraw()
			return
		var card_w: float = float(sol["card_w"])
		var card_h: float = float(sol["card_h"])
		var tab_sx: float = float(sol["tab_sx"])
		var tab_y: float = float(sol["tab_y"])
		var tab_gap: float = float(sol["tab_gap"])
		for col in range(3):
			var pile: Array = _sol_tableau[col]
			if pile.is_empty():
				continue
			var top_y := tab_y + float(pile.size() - 1) * 14.0
			var cr := Rect2(tab_sx + float(col) * (card_w + tab_gap), top_y, card_w, card_h)
			if cr.has_point(pos):
				_sol_try_auto_move("tableau", col)
				queue_redraw()
				return

# --- Drawing -----------------------------------------------------------------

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

func _draw_desktop_bg(sz: Vector2) -> void:
	if _os_tier == 0:
		draw_rect(Rect2(Vector2.ZERO, sz), BG_TEAL, true)
	elif _os_tier == 1:
		draw_rect(Rect2(Vector2.ZERO, sz), BG_WIN98, true)
		# Subtle Win98 glitch scanlines
		for y in range(0, int(sz.y), 6):
			draw_line(Vector2(0.0, float(y)), Vector2(sz.x, float(y)), Color(0.0, 0.85, 0.95, 0.06), 1.0)
	else:
		# WinXP Bliss-inspired sky + green rolling hills
		draw_rect(Rect2(0.0, 0.0, sz.x, sz.y * 0.58), Color(0.23, 0.45, 0.72, 1.0), true)
		draw_rect(Rect2(0.0, sz.y * 0.34, sz.x, sz.y * 0.26), Color(0.42, 0.68, 0.92, 0.65), true)
		draw_circle(Vector2(sz.x * 0.25, sz.y * 1.15), sz.x * 0.55, Color(0.24, 0.56, 0.20, 1.0))
		draw_circle(Vector2(sz.x * 0.78, sz.y * 1.08), sz.x * 0.52, Color(0.29, 0.64, 0.24, 1.0))

func _draw_titlebar(tb: Rect2) -> void:
	if _os_tier == 0:
		draw_rect(tb, WIN_NAVY, true)
	elif _os_tier == 1:
		var steps := 6
		var sw := tb.size.x / float(steps)
		for i in range(steps):
			var c := Color(0.0, 0.05, 0.52).lerp(Color(0.06, 0.52, 0.82), float(i) / float(steps - 1))
			draw_rect(Rect2(tb.position.x + float(i) * sw, tb.position.y, sw + 1.0, tb.size.y), c, true)
	else:
		draw_rect(tb, XP_BLUE, true)
		draw_rect(Rect2(tb.position.x, tb.position.y, tb.size.x, 5.0), Color(0.28, 0.56, 1.0, 0.85), true)

func _draw_card(r: Rect2, card: Dictionary, face_up: bool = true) -> void:
	if not face_up:
		_draw_bevel_box(r, true, Color(0.12, 0.22, 0.62))
		draw_rect(r.grow(-4.0), Color(0.32, 0.48, 0.88), false, 1.0)
		return
	_draw_bevel_box(r, true, Color.WHITE)
	var suit := int(card["suit"])
	var rank := int(card["rank"])
	var col := Color(0.84, 0.08, 0.12) if suit == 0 else Color(0.08, 0.08, 0.12)
	var lbl := _card_rank_str(rank) + _card_suit_str(suit)
	if _font:
		draw_string(_font, r.position + Vector2(5.0, 14.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 8.0, 12, col)
		draw_string(_font, r.position + Vector2(0.0, r.size.y * 0.72), _card_rank_str(rank), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, col)

func _draw_clippy(sz: Vector2) -> void:
	var bob := sin(_elapsed * 3.5) * 2.5
	var jx := (randf_range(-2.0, 2.0) if _clippy_shake > 0.0 else 0.0)
	var base := Vector2(sz.x - 36.0 + jx, sz.y - 58.0 + bob)
	# Paperclip wire silhouette
	var wire_col := Color(0.86, 0.88, 0.92)
	var out_col := Color(0.15, 0.18, 0.22)
	var pts := PackedVector2Array([
		base + Vector2(-9.0, 10.0),
		base + Vector2(-9.0, -14.0),
		base + Vector2(-3.0, -20.0),
		base + Vector2(6.0, -20.0),
		base + Vector2(10.0, -13.0),
		base + Vector2(10.0, 12.0),
		base + Vector2(3.0, 18.0),
		base + Vector2(-4.0, 18.0),
		base + Vector2(-4.0, -10.0),
		base + Vector2(4.0, -10.0),
		base + Vector2(4.0, 8.0),
	])
	draw_polyline(pts, out_col, 5.0)
	draw_polyline(pts, wire_col, 2.5)
	# Eyes
	draw_circle(base + Vector2(-3.0, -8.0), 4.0, Color.WHITE)
	draw_circle(base + Vector2(5.0, -8.0), 4.0, Color.WHITE)
	draw_circle(base + Vector2(-2.5, -8.0), 1.8, Color.BLACK)
	draw_circle(base + Vector2(5.5, -8.0), 1.8, Color.BLACK)
	# Expressive eyebrows
	if _clippy_mood == "angry":
		draw_line(base + Vector2(-7.0, -14.0), base + Vector2(0.0, -11.0), Color.BLACK, 2.0)
		draw_line(base + Vector2(9.0, -14.0), base + Vector2(2.0, -11.0), Color.BLACK, 2.0)
	elif _clippy_mood == "shocked":
		draw_line(base + Vector2(-7.0, -15.0), base + Vector2(0.0, -16.0), Color.BLACK, 2.0)
		draw_line(base + Vector2(2.0, -16.0), base + Vector2(9.0, -15.0), Color.BLACK, 2.0)
	else:
		draw_line(base + Vector2(-7.0, -13.0), base + Vector2(0.0, -14.0), Color.BLACK, 1.5)
		draw_line(base + Vector2(2.0, -14.0), base + Vector2(9.0, -13.0), Color.BLACK, 1.5)

	# Speech bubble
	if _clippy_timer > 0.0 and not _clippy_text.is_empty() and _font != null:
		var bw := minf(240.0, maxf(135.0, float(_clippy_text.length()) * 6.2 + 16.0))
		var br := Rect2(base.x - bw - 12.0, base.y - 30.0, bw, 30.0)
		draw_rect(br, Color(1.0, 0.99, 0.80, 0.96), true)
		draw_rect(br, Color.BLACK, false, 1.5)
		draw_string(_font, br.position + Vector2(6.0, 19.0), _clippy_text, HORIZONTAL_ALIGNMENT_LEFT, br.size.x - 12.0, 10, Color.BLACK)

func _draw() -> void:
	if not _active:
		return
	var sz := size
	_rebuild_btn_rects()

	if _shake_t > 0.0 and _shake_amp > 0.1:
		draw_set_transform(Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp)), 0.0, Vector2.ONE)
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	_draw_desktop_bg(sz)

	# Desktop shortcut icons on the left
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

	# Active Window
	var wr := _get_window_rect()
	_draw_bevel_box(wr, true, WIN_FACE)
	var tb := Rect2(wr.position.x + 4.0, wr.position.y + 4.0, wr.size.x - 8.0, 24.0)
	_draw_titlebar(tb)
	var close_r := Rect2(tb.end.x - 20.0, tb.position.y + 3.0, 17.0, 17.0)
	_btn_rects["win_close"] = close_r
	_draw_bevel_box(close_r, true, XP_CLOSE if _os_tier >= 2 else WIN_FACE)
	var cleared_n := _cleared_count()
	var boss_hp_pct := maxi(0, 100 - cleared_n * 33 - (1 if cleared_n == 3 else 0))
	if _font:
		draw_string(_font, tb.position + Vector2(8.0, 17.0), "%s | %s.EXE | BOSS HP: %d%% (%d/3)" % [_get_os_name().to_upper(), _current_app.to_upper(), boss_hp_pct, cleared_n], HORIZONTAL_ALIGNMENT_LEFT, tb.size.x - 36.0, 10, Color.YELLOW if cleared_n > 0 else Color.WHITE)
		draw_string(_font, close_r.position + Vector2(4.0, 13.0), "X", HORIZONTAL_ALIGNMENT_LEFT, 14.0, 12, Color.WHITE if _os_tier >= 2 else Color.BLACK)

	# Boss Integrity HP bar
	var hp_bg := Rect2(wr.position.x + 8.0, wr.position.y + 30.0, wr.size.x - 16.0, 10.0)
	_draw_bevel_box(hp_bg, false, Color(0.15, 0.05, 0.08))
	var fill_w := maxf(0.0, (hp_bg.size.x - 4.0) * (float(boss_hp_pct) / 100.0))
	if fill_w > 0.5:
		draw_rect(Rect2(hp_bg.position.x + 2.0, hp_bg.position.y + 2.0, fill_w, hp_bg.size.y - 4.0), Color(0.88, 0.16, 0.22), true)

	# Active app body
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
			draw_string(_font, Vector2(wr.position.x + 12.0, wr.end.y - 10.0), "L-Click: Reveal | R-Click: Flag (%d mines) | F: Parry" % _get_mine_target(), HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 24.0, 10, Color.BLACK)

	elif _current_app == "paint":
		_pt_btn_rects.clear()
		var pl := _get_paint_layout(wr)
		var cell: float = float(pl["cell"])
		var cr: Rect2 = pl["canvas_r"]
		var sx: float = float(pl["side_x"])
		var sw: float = float(pl["side_w"])
		_draw_bevel_box(cr.grow(3.0), false, Color.WHITE)
		for y in range(PT_H):
			for x in range(PT_W):
				var ci := _pt_pixels[y * PT_W + x]
				var px_r := Rect2(cr.position.x + float(x) * cell, cr.position.y + float(y) * cell, cell, cell)
				if ci > 0 and ci < PT_PALETTE.size():
					draw_rect(px_r, PT_PALETTE[ci], true)
				else:
					draw_rect(px_r, Color.WHITE, true)
					draw_rect(px_r, Color(0.90, 0.90, 0.92), false, 0.5)
		# Right sidebar: retro color palette + CLEAR + RATE!
		if _font:
			draw_string(_font, Vector2(sx, cr.position.y + 10.0), "DRAW A FLOWER", HORIZONTAL_ALIGNMENT_LEFT, sw, 10, Color.BLACK)
		for ci in range(1, PT_PALETTE.size()):
			var col_i := (ci - 1) % 3
			var row_i := (ci - 1) / 3
			var sr := Rect2(sx + float(col_i) * 28.0, cr.position.y + 18.0 + float(row_i) * 26.0, 24.0, 22.0)
			_pt_btn_rects["col_%d" % ci] = sr
			_draw_bevel_box(sr, _pt_color != ci, PT_PALETTE[ci])
			if _pt_color == ci:
				draw_rect(sr.grow(1.0), Color.BLACK, false, 2.0)
		var rate_r := Rect2(sx, cr.position.y + 78.0, sw, 26.0)
		_pt_btn_rects["rate"] = rate_r
		_draw_bevel_box(rate_r, true, Color(0.76, 0.92, 0.76))
		var clr_r := Rect2(sx, cr.position.y + 108.0, sw, 22.0)
		_pt_btn_rects["clear"] = clr_r
		_draw_bevel_box(clr_r, true, WIN_FACE)
		if _font:
			draw_string(_font, rate_r.position + Vector2(0.0, 17.0), "RATE FLOWER!", HORIZONTAL_ALIGNMENT_CENTER, rate_r.size.x, 10, Color.BLACK)
			draw_string(_font, clr_r.position + Vector2(0.0, 15.0), "CLEAR", HORIZONTAL_ALIGNMENT_CENTER, clr_r.size.x, 10, Color.BLACK)
			var score_txt := ("SCORE: %d/100" % _pt_last_score) if _pt_last_score >= 0 else "PASS: >= 60"
			draw_string(_font, Vector2(sx, cr.position.y + 148.0), score_txt, HORIZONTAL_ALIGNMENT_LEFT, sw, 10, Color(0.05, 0.45, 0.12) if _pt_last_score >= PT_PASS_SCORE else Color(0.55, 0.08, 0.12))
			draw_string(_font, Vector2(wr.position.x + 12.0, wr.end.y - 10.0), _pt_last_feedback, HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 24.0, 10, Color.BLACK)

	elif _current_app == "solitaire":
		var sol := _get_solitaire_layout(wr)
		var felt_rect: Rect2 = sol["felt_rect"]
		var card_w: float = float(sol["card_w"])
		var card_h: float = float(sol["card_h"])
		_draw_bevel_box(felt_rect, false, Color(0.0, 0.45, 0.16))
		# Stock & Waste
		var stock_r: Rect2 = sol["stock_r"]
		if _sol_stock.is_empty():
			draw_rect(stock_r, Color(0.0, 0.34, 0.12), true)
			draw_rect(stock_r, Color(0.3, 0.7, 0.4), false, 1.0)
			if _font:
				draw_string(_font, stock_r.position + Vector2(0.0, card_h * 0.58), "REDO", HORIZONTAL_ALIGNMENT_CENTER, card_w, 10, Color.WHITE)
		else:
			_draw_card(stock_r, {}, false)
			if _font:
				draw_string(_font, stock_r.position + Vector2(0.0, card_h * 0.58), str(_sol_stock.size()), HORIZONTAL_ALIGNMENT_CENTER, card_w, 14, Color.YELLOW)
		var waste_r: Rect2 = sol["waste_r"]
		draw_rect(waste_r, Color(0.0, 0.34, 0.12), true)
		if not _sol_waste.is_empty():
			_draw_card(waste_r, _sol_waste[-1], true)
		# Foundations (Hearts & Spades)
		for f_idx in range(2):
			var fr: Rect2 = sol["f0_r"] if f_idx == 0 else sol["f1_r"]
			draw_rect(fr, Color(0.0, 0.32, 0.12), true)
			draw_rect(fr, Color(0.6, 0.9, 0.6), false, 1.0)
			if _sol_foundations[f_idx] > 0:
				_draw_card(fr, {"suit": f_idx, "rank": _sol_foundations[f_idx]}, true)
			elif _font:
				draw_string(_font, fr.position + Vector2(0.0, card_h * 0.60), "A" + _card_suit_str(f_idx), HORIZONTAL_ALIGNMENT_CENTER, card_w, 13, Color(1.0, 0.65, 0.65) if f_idx == 0 else Color(0.75, 0.85, 0.95))
		# Tableau columns
		var tab_sx: float = float(sol["tab_sx"])
		var tab_y: float = float(sol["tab_y"])
		var tab_gap: float = float(sol["tab_gap"])
		for col in range(3):
			var pile: Array = _sol_tableau[col]
			var cx := tab_sx + float(col) * (card_w + tab_gap)
			if pile.is_empty():
				draw_rect(Rect2(cx, tab_y, card_w, card_h), Color(0.0, 0.34, 0.12), true)
			else:
				for ci in range(pile.size()):
					var cr := Rect2(cx, tab_y + float(ci) * 14.0, card_w, card_h)
					_draw_card(cr, pile[ci], bool(pile[ci].get("up", true)))
		# Iconic Win95 Bouncing Card Waterfall
		if _sol_waterfall_active:
			for tr in _sol_waterfall_trails:
				_draw_card(Rect2(tr["pos"], Vector2(card_w * 0.85, card_h * 0.85)), tr, true)
		if _font:
			draw_string(_font, Vector2(wr.position.x + 12.0, wr.end.y - 10.0), "Mini Klondike: Click Stock/Cards to auto-stack A->5 on H & S!", HORIZONTAL_ALIGNMENT_LEFT, wr.size.x - 24.0, 10, Color.BLACK)

	if bool(_done_apps.get(_current_app, false)) and _phase == BossPhase.SOLVING:
		var badge_w := minf(260.0, wr.size.x - 24.0)
		var badge_h := 36.0
		var badge_r := Rect2(wr.position.x + (wr.size.x - badge_w) * 0.5, wr.position.y + (wr.size.y - badge_h) * 0.5, badge_w, badge_h)
		_draw_bevel_box(badge_r, true, Color(0.08, 0.36, 0.14))
		if _font:
			draw_string(_font, Vector2(badge_r.position.x + 8.0, badge_r.position.y + 23.0), "PURGED! Select next app on left", HORIZONTAL_ALIGNMENT_CENTER, badge_r.size.x - 16.0, 11, Color.YELLOW)

	# Fake RAM / Update Stall Bar
	if _ram_active:
		_draw_bevel_box(_ram_rect, true, WIN_FACE)
		_draw_titlebar(Rect2(_ram_rect.position.x + 3.0, _ram_rect.position.y + 3.0, _ram_rect.size.x - 6.0, 17.0))
		_draw_bevel_box(_ram_close_rect, true, XP_CLOSE if _os_tier >= 2 else WIN_FACE)
		if _font:
			draw_string(_font, _ram_rect.position + Vector2(6.0, 15.0), _ram_title, HORIZONTAL_ALIGNMENT_LEFT, _ram_rect.size.x - 28.0, 9, Color.WHITE)
			draw_string(_font, _ram_close_rect.position + Vector2(3.0, 12.0), "X", HORIZONTAL_ALIGNMENT_LEFT, 12.0, 10, Color.WHITE if _os_tier >= 2 else Color.BLACK)
		var pbar := Rect2(_ram_rect.position.x + 8.0, _ram_rect.position.y + 25.0, _ram_rect.size.x - 16.0, 12.0)
		_draw_bevel_box(pbar, false, Color.WHITE)
		draw_rect(Rect2(pbar.position.x + 2.0, pbar.position.y + 2.0, (pbar.size.x - 4.0) * (_ram_pct / 100.0), pbar.size.y - 4.0), Color(0.08, 0.58, 0.18) if _os_tier >= 2 else WIN_NAVY, true)
		if _font:
			draw_string(_font, _ram_rect.position + Vector2(8.0, 50.0), "%d%% — %s" % [int(_ram_pct), _ram_sub], HORIZONTAL_ALIGNMENT_LEFT, _ram_rect.size.x - 16.0, 9, Color.BLACK)

	# Ambient XP Error Popup
	if not _popup.is_empty():
		var pr: Rect2 = _popup["rect"]
		_draw_bevel_box(pr, true, WIN_FACE)
		_draw_titlebar(Rect2(pr.position.x + 3.0, pr.position.y + 3.0, pr.size.x - 6.0, 18.0))
		var pclose := Rect2(pr.end.x - 19.0, pr.position.y + 4.0, 15.0, 15.0)
		_draw_bevel_box(pclose, true, XP_CLOSE if _os_tier >= 2 else WIN_FACE)
		if _font:
			draw_string(_font, pr.position + Vector2(7.0, 16.0), str(_popup["title"]), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 32.0, 10, Color.WHITE)
			draw_string(_font, pclose.position + Vector2(3.0, 12.0), "X", HORIZONTAL_ALIGNMENT_LEFT, 12.0, 10, Color.WHITE if _os_tier >= 2 else Color.BLACK)
		# Red critical icon
		draw_circle(pr.position + Vector2(20.0, 42.0), 10.0, Color(0.86, 0.12, 0.14))
		if _font:
			draw_string(_font, pr.position + Vector2(16.0, 47.0), "X", HORIZONTAL_ALIGNMENT_LEFT, 14.0, 13, Color.WHITE)
			draw_string(_font, pr.position + Vector2(36.0, 45.0), str(_popup["body"]), HORIZONTAL_ALIGNMENT_LEFT, pr.size.x - 42.0, 10, Color.BLACK)
		var btns: Array = _popup["btns"]
		var bw := (pr.size.x - 24.0) / float(maxi(1, btns.size()))
		for i in range(btns.size()):
			var br := Rect2(pr.position.x + 8.0 + float(i) * (bw + 8.0), pr.end.y - 26.0, bw - 4.0, 20.0)
			_draw_bevel_box(br, true, WIN_FACE)
			if _font:
				draw_string(_font, br.position + Vector2(0.0, 14.0), str(btns[i]["lbl"]), HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 10, Color.BLACK)

	# Barrage / Counter banner inside tablet
	if _phase != BossPhase.SOLVING and _font != null:
		var ban_r := Rect2(wr.position.x + 24.0, wr.position.y + wr.size.y * 0.42, wr.size.x - 48.0, 40.0)
		var ban_col := Color(0.05, 0.35, 0.55, 0.94) if _phase != BossPhase.BARRAGE else Color(0.55, 0.08, 0.14, 0.92)
		_draw_bevel_box(ban_r, true, ban_col)
		var btxt := "PRESS F TO PARRY! (%d/%d)" % [mini(_barrage_idx + 1, _barrage_impacts.size()), _barrage_impacts.size()]
		if _phase == BossPhase.COUNTER_WAIT:
			btxt = "PERFECT PARRY! PRESS F TO SMASH!"
		elif _phase == BossPhase.COUNTER_SWING:
			btxt = "TABLET SMASH!!"
		draw_string(_font, ban_r.position + Vector2(8.0, 25.0), btxt, HORIZONTAL_ALIGNMENT_CENTER, ban_r.size.x - 16.0, 13, Color.YELLOW)

	# Toast message
	if _toast_timer > 0.0 and not _toast_text.is_empty() and _font != null:
		var tr := Rect2(wr.position.x + 30.0, wr.position.y + 46.0, wr.size.x - 60.0, 22.0)
		draw_rect(tr, Color(0.12, 0.04, 0.06, 0.92), true)
		draw_rect(tr, Color.YELLOW, false, 1.0)
		draw_string(_font, tr.position + Vector2(6.0, 15.0), _toast_text, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x - 12.0, 10, Color.YELLOW)

	# Clippy Mascot
	_draw_clippy(sz)

	# Bottom Taskbar + Start Button + Clock
	var bar_r := Rect2(0.0, sz.y - 32.0, sz.x, 32.0)
	_draw_bevel_box(bar_r, true, XP_TASKBAR if _os_tier >= 2 else WIN_FACE)
	var start_r := Rect2(4.0, sz.y - 28.0, 72.0, 24.0)
	_btn_rects["abort"] = start_r
	_draw_bevel_box(start_r, true, XP_START if _os_tier >= 2 else WIN_FACE)
	var start_tex: Texture2D = _icons.get("start", null)
	if start_tex != null:
		draw_texture_rect(start_tex, Rect2(start_r.position.x + 4.0, start_r.position.y + 4.0, 16.0, 16.0), false)
	var clk_txt := "11:59 PM" if _os_tier == 0 else ("12:00 AM" if _os_tier == 1 else "99:99 PM")
	if _font:
		draw_string(_font, start_r.position + Vector2(24.0, 17.0), "Exit", HORIZONTAL_ALIGNMENT_LEFT, 44.0, 12, Color.WHITE if _os_tier >= 2 else Color.BLACK)
		draw_string(_font, Vector2(86.0, sz.y - 11.0), _status_msg, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 165.0, 10, Color.WHITE if _os_tier >= 2 else Color.BLACK)
	var clock_r := Rect2(sz.x - 72.0, sz.y - 27.0, 66.0, 22.0)
	_draw_bevel_box(clock_r, false, Color(0.08, 0.45, 0.90) if _os_tier >= 2 else WIN_FACE)
	if _font:
		draw_string(_font, clock_r.position + Vector2(10.0, 15.0), clk_txt, HORIZONTAL_ALIGNMENT_LEFT, 56.0, 11, Color.WHITE if _os_tier >= 2 else Color.BLACK)

	# Blue CRT / Hit screen flash overlay
	if _flash_alpha > 0.01:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(_flash_col.r, _flash_col.g, _flash_col.b, _flash_alpha), true)
