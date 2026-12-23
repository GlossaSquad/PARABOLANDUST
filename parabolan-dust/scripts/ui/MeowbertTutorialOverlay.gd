extends Control

## Wake-Up + Meowbert Training Intro Overlay:
## 1) Eyelids blink open while 3D camera rises from the floor (y=0.25 -> 1.52)
## 2) Meowbert (close.png / open.png) speaks with floating text ABOVE him
## 3) Meowbert extends paw.png with the 3D tablet on his paw -> flies into player's hands
## 4) Meowbert watches above the tablet while his placeholder tutorial lines appear ON the tablet.

signal tablet_handed_over()
signal tutorial_finished(skipped: bool)

enum Stage { INACTIVE, WAKE_UP, MEOWBERT_INTRO, PAW_HANDOFF, WATCHING_TABLET }

const TEX_CLOSE := "res://assets/pngs/nyanbert/close.png"
const TEX_OPEN := "res://assets/pngs/nyanbert/open.png"
const TEX_PAW := "res://assets/pngs/nyanbert/paw.png"

const INTRO_LINES: Array[String] = [
	"Hey. You've been out cold on the linoleum for a while.",
	"I'm Meowbert. Down here, if you can't type it on this slab, it doesn't happen.",
	"Catch. Let's make sure you can actually use the thing before you walk out that door."
]

var _stage: int = Stage.INACTIVE
var _allow_skip: bool = false
var _tex_close: Texture2D = null
var _tex_open: Texture2D = null
var _tex_paw: Texture2D = null

var _top_lid: ColorRect = null
var _bot_lid: ColorRect = null
var _meow_rect: TextureRect = null
var _paw_rect: TextureRect = null
var _speech_panel: PanelContainer = null
var _speech_lbl: RichTextLabel = null
var _hint_lbl: Label = null

var _line_idx: int = 0
var _live_text: String = ""
var _shown_chars: float = 0.0
var _typing: bool = false
var _flap_timer: float = 0.0
var _mouth_open: bool = false
var _sfx_cooldown: float = 0.0
var _watch_flap_left: float = 0.0
var _active_tween: Tween = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_tex_close = _load_tex_safe(TEX_CLOSE)
	_tex_open = _load_tex_safe(TEX_OPEN)
	_tex_paw = _load_tex_safe(TEX_PAW)
	_build_ui()

func _load_tex_safe(res_path: String) -> Texture2D:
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

func _get_stage3d() -> Node:
	return get_tree().root.find_child("RoomStage3D", true, false) if is_inside_tree() else null

func _set_room_meowbert(state: String) -> void:
	var s3d := _get_stage3d()
	if s3d != null and s3d.has_method("set_meowbert_state"):
		s3d.set_meowbert_state(state)

func _build_ui() -> void:
	var font := load("res://assets/fonts/consolab.ttf") as Font

	# Floating speech text anchored directly above Meowbert's 3D head
	_speech_panel = PanelContainer.new()
	_speech_panel.name = "MeowbertSpeech"
	_speech_panel.anchor_left = 0.0
	_speech_panel.anchor_top = 0.0
	_speech_panel.anchor_right = 0.0
	_speech_panel.anchor_bottom = 0.0
	_speech_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill := StyleBoxFlat.new()
	pill.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	pill.set_corner_radius_all(0)
	pill.content_margin_left = 10.0
	pill.content_margin_right = 10.0
	pill.content_margin_top = 6.0
	pill.content_margin_bottom = 6.0
	_speech_panel.add_theme_stylebox_override("panel", pill)
	_speech_panel.visible = false
	add_child(_speech_panel)

	_speech_lbl = RichTextLabel.new()
	_speech_lbl.bbcode_enabled = true
	_speech_lbl.fit_content = true
	_speech_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech_lbl.scroll_active = false
	_speech_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		_speech_lbl.add_theme_font_override("normal_font", font)
		_speech_lbl.add_theme_font_override("bold_font", font)
	_speech_lbl.add_theme_font_size_override("normal_font_size", 16)
	_speech_lbl.add_theme_font_size_override("bold_font_size", 16)
	_speech_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_speech_lbl.add_theme_constant_override("shadow_offset_x", 2)
	_speech_lbl.add_theme_constant_override("shadow_offset_y", 2)
	_speech_lbl.add_theme_constant_override("shadow_outline_size", 3)
	_speech_panel.add_child(_speech_lbl)

	# Prompt hint at bottom while waiting for advance
	_hint_lbl = Label.new()
	_hint_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_lbl.offset_top = -34.0
	_hint_lbl.offset_bottom = -8.0
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font != null:
		_hint_lbl.add_theme_font_override("font", font)
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Color(0.85, 0.95, 0.85, 0.9))
	_hint_lbl.visible = false
	add_child(_hint_lbl)

	# Top & bottom blinking eyelids for wake-up sequence
	_top_lid = ColorRect.new()
	_top_lid.color = Color(0.0, 0.0, 0.0, 1.0)
	_top_lid.anchor_left = 0.0
	_top_lid.anchor_top = 0.0
	_top_lid.anchor_right = 1.0
	_top_lid.anchor_bottom = 0.52
	_top_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_lid.visible = false
	add_child(_top_lid)

	_bot_lid = ColorRect.new()
	_bot_lid.color = Color(0.0, 0.0, 0.0, 1.0)
	_bot_lid.anchor_left = 0.0
	_bot_lid.anchor_top = 0.48
	_bot_lid.anchor_right = 1.0
	_bot_lid.anchor_bottom = 1.0
	_bot_lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bot_lid.visible = false
	add_child(_bot_lid)

func is_tutorial_blocking_input() -> bool:
	return _stage in [Stage.WAKE_UP, Stage.MEOWBERT_INTRO, Stage.PAW_HANDOFF]

func is_tutorial_active() -> bool:
	return _stage != Stage.INACTIVE

func flap_talk(duration: float = 0.75) -> void:
	_watch_flap_left = maxf(_watch_flap_left, duration)
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am != null and am.has_method("play_sfx"):
		am.play_sfx("voice_nyanbert", 0.06, 0.14)

func say(text: String) -> void:
	_live_text = text
	_shown_chars = 0.0
	_typing = true
	_flap_timer = 0.0
	_mouth_open = true
	_watch_flap_left = 0.0
	_speech_panel.visible = true
	_set_room_meowbert("open")
	_update_speech_text()
	_position_speech_above_meowbert()

func clear_speech() -> void:
	_live_text = ""
	_typing = false
	if _speech_panel != null:
		_speech_panel.visible = false

func _position_speech_above_meowbert() -> void:
	if _speech_panel == null or size.x < 10.0 or size.y < 10.0:
		return
	var uv := Vector2(0.5, 0.30)
	var s3d := _get_stage3d()
	if s3d != null and s3d.has_method("get_meowbert_head_uv"):
		uv = s3d.get_meowbert_head_uv()
	var panel_w := clampf(size.x * 0.58, 260.0, 540.0)
	_speech_panel.size.x = panel_w
	var panel_h := maxf(_speech_panel.get_combined_minimum_size().y, 40.0)
	_speech_panel.size.y = panel_h
	var head_px := Vector2(uv.x * size.x, uv.y * size.y)
	var px := clampf(head_px.x - panel_w * 0.5, 14.0, maxf(14.0, size.x - panel_w - 14.0))
	var top := 8.0
	var turn_scale := get_parent().get_node_or_null("EnemyTurnScale")
	if turn_scale != null:
		top = maxf(top, float(turn_scale.bottom_edge()) + 2.0)
	var py := clampf(head_px.y - panel_h - 8.0, top, maxf(top, size.y * 0.48))
	_speech_panel.position = Vector2(px, py)

func start_tutorial(allow_skip: bool = false) -> void:
	_allow_skip = allow_skip
	_stage = Stage.WAKE_UP
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_line_idx = 0
	_typing = false
	_mouth_open = false
	_watch_flap_left = 0.0

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()

	# Stow 3D tablet instantly out of view while waking up on the floor
	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("put_down_tablet"):
		tab.put_down_tablet(0.01)

	# Make sure 3D room is visible and starts camera lying on the floor looking up
	var r3d_cont := get_tree().root.find_child("Room3DContainer", true, false) as Control
	var stage2d := get_tree().root.find_child("RoomStage2D", true, false) as Control
	if stage2d != null:
		stage2d.visible = false
	if r3d_cont != null:
		r3d_cont.visible = true
	var stage3d := get_tree().root.find_child("RoomStage3D", true, false)
	if stage3d != null and stage3d.has_method("play_wakeup_from_floor"):
		stage3d.play_wakeup_from_floor(2.2)

	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play_music"):
		am.play_music("shop_nyanbert", 0.9, true)

	# Spawn Meowbert as a pixelated 3D DOOM-style billboard inside RoomStage3D
	if stage3d != null and stage3d.has_method("show_meowbert_in_room"):
		stage3d.show_meowbert_in_room("close")
	_speech_panel.visible = false
	_hint_lbl.visible = false
	_hint_lbl.text = ""

	# Eyelid blink animation: closed -> cracked -> blink shut -> wide open
	_top_lid.visible = true
	_bot_lid.visible = true
	_top_lid.anchor_bottom = 0.52
	_bot_lid.anchor_top = 0.48
	_active_tween = create_tween()
	_active_tween.tween_interval(0.35)
	_active_tween.tween_property(_top_lid, "anchor_bottom", 0.34, 0.35).set_trans(Tween.TRANS_SINE)
	_active_tween.parallel().tween_property(_bot_lid, "anchor_top", 0.66, 0.35).set_trans(Tween.TRANS_SINE)
	_active_tween.tween_property(_top_lid, "anchor_bottom", 0.51, 0.18).set_trans(Tween.TRANS_SINE)
	_active_tween.parallel().tween_property(_bot_lid, "anchor_top", 0.49, 0.18).set_trans(Tween.TRANS_SINE)
	_active_tween.tween_property(_top_lid, "anchor_bottom", 0.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.parallel().tween_property(_bot_lid, "anchor_top", 1.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_active_tween.tween_callback(_begin_meowbert_intro)

func _begin_meowbert_intro() -> void:
	_top_lid.visible = false
	_bot_lid.visible = false
	_stage = Stage.MEOWBERT_INTRO
	_speech_panel.visible = true
	_show_intro_line(0)

func _show_intro_line(idx: int) -> void:
	_line_idx = idx
	if _line_idx >= INTRO_LINES.size():
		_begin_paw_handoff()
		return
	_shown_chars = 0.0
	_typing = true
	_flap_timer = 0.0
	_mouth_open = true
	_set_room_meowbert("open")
	_hint_lbl.visible = false
	_hint_lbl.text = ""
	_update_speech_text()

func _update_speech_text() -> void:
	if _speech_lbl == null:
		return
	var full := ""
	if _stage == Stage.MEOWBERT_INTRO:
		if _line_idx < 0 or _line_idx >= INTRO_LINES.size():
			return
		full = INTRO_LINES[_line_idx]
	elif _stage == Stage.WATCHING_TABLET:
		full = _live_text
	else:
		return
	var shown := full.substr(0, mini(int(_shown_chars), full.length()))
	_speech_lbl.text = "[center][color=#ffd54f][b]MEOWBERT:[/b][/color]  [color=white]%s[/color][/center]" % shown

func _begin_paw_handoff() -> void:
	_stage = Stage.PAW_HANDOFF
	_typing = false
	_set_room_meowbert("paw")
	_speech_panel.visible = false
	_hint_lbl.visible = false
	_hint_lbl.text = ""

	var tab := get_tree().root.find_child("Tablet3D", true, false)
	if tab != null and tab.has_method("play_receive_from_paw"):
		tab.play_receive_from_paw(1.15)
	elif tab != null and tab.has_method("pick_up_tablet"):
		tab.pick_up_tablet(0.6)

	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_interval(0.95)
	_active_tween.tween_callback(func() -> void:
		_set_room_meowbert("close")
		_enter_watching_tablet()
	)

func _enter_watching_tablet() -> void:
	_hint_lbl.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = Stage.WATCHING_TABLET
	tablet_handed_over.emit()

## Takes the cat, his speech and the overlay away without ending the run (no tutorial_finished).
func close_tutorial() -> void:
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()
	_stage = Stage.INACTIVE
	_typing = false
	_top_lid.visible = false
	_bot_lid.visible = false
	_speech_panel.visible = false
	_hint_lbl.visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s3d := _get_stage3d()
	if s3d != null and s3d.has_method("hide_meowbert_in_room"):
		s3d.hide_meowbert_in_room()
	visible = false

func finish_tutorial(skipped: bool = false) -> void:
	if _stage == Stage.INACTIVE:
		return
	close_tutorial()
	if skipped:
		var tab := get_tree().root.find_child("Tablet3D", true, false)
		if tab != null and tab.has_method("pick_up_tablet"):
			tab.pick_up_tablet(0.25)
	tutorial_finished.emit(skipped)

func _process(delta: float) -> void:
	if _speech_panel != null and _speech_panel.visible:
		_position_speech_above_meowbert()
	if (_stage == Stage.MEOWBERT_INTRO or _stage == Stage.WATCHING_TABLET) and _typing:
		var full := _live_text if _stage == Stage.WATCHING_TABLET else INTRO_LINES[_line_idx]
		_shown_chars += delta * 42.0
		_flap_timer += delta
		_sfx_cooldown = maxf(0.0, _sfx_cooldown - delta)
		if _flap_timer >= 0.075:
			_flap_timer = 0.0
			_mouth_open = not _mouth_open
			_set_room_meowbert("open" if _mouth_open else "close")
			if _mouth_open and _sfx_cooldown <= 0.0:
				_sfx_cooldown = 0.14
				var am := get_node_or_null("/root/AudioManager")
				if am != null and am.has_method("play_sfx"):
					am.play_sfx("voice_nyanbert", 0.08, 0.16)
		if int(_shown_chars) >= full.length():
			_shown_chars = float(full.length())
			_typing = false
			_mouth_open = false
			_set_room_meowbert("close")
		_update_speech_text()
	elif _stage == Stage.WATCHING_TABLET and _watch_flap_left > 0.0:
		_watch_flap_left = maxf(0.0, _watch_flap_left - delta)
		_flap_timer += delta
		if _flap_timer >= 0.08:
			_flap_timer = 0.0
			_mouth_open = not _mouth_open
			_set_room_meowbert("open" if _mouth_open else "close")
		if _watch_flap_left <= 0.0:
			_mouth_open = false
			_set_room_meowbert("close")

func _gui_input(event: InputEvent) -> void:
	if not is_tutorial_blocking_input():
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_on_advance_pressed()
		accept_event()

func _input(event: InputEvent) -> void:
	if not is_tutorial_blocking_input():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if _allow_skip and k.keycode == KEY_ESCAPE:
			finish_tutorial(true)
			get_viewport().set_input_as_handled()
			return
		if k.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			_on_advance_pressed()
			get_viewport().set_input_as_handled()

func _on_advance_pressed() -> void:
	if _stage != Stage.MEOWBERT_INTRO:
		return
	if _typing:
		_shown_chars = float(INTRO_LINES[_line_idx].length())
		_typing = false
		_mouth_open = false
		_set_room_meowbert("close")
		_update_speech_text()
	else:
		_show_intro_line(_line_idx + 1)
