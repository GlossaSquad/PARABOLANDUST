extends Control

## Retro BIOS-style Setup Utility overlay (toggled with Esc or @settings).
## Keyboard (Up/Down/Left/Right/Tab/Esc) AND Mouse sliders for Aspect Ratio,
## Music Volume, SFX Volume, Controls (End-Turn Key), and Aliases.

const FONT_PATH := "res://assets/fonts/consolab.ttf"
const TABS: Array[String] = ["DISPLAY & AUDIO", "CONTROLS", "ALIASES", "CREDITS"]

var _font: Font
var _tab_idx: int = 0
var _row_idx: int = 0
var _secret_buf: String = ""

var _bios_root: PanelContainer
var _tab_bar: HBoxContainer
var _body_box: VBoxContainer
var _footer_lbl: Label
var _tab_buttons: Array[Button] = []

# Live controls for visual sliders
var _music_slider: HSlider
var _sfx_slider: HSlider
var _music_bar_lbl: Label
var _sfx_bar_lbl: Label
var _aspect_lbl: Label
var _endturn_lbl: Label
var _row_panels: Array[Control] = []


func _ready() -> void:
	visible = false
	_font = load(FONT_PATH) as Font if ResourceLoader.exists(FONT_PATH) else ThemeDB.fallback_font
	# Hide legacy minimal box if present
	var old_box := get_node_or_null("Box")
	if old_box:
		old_box.visible = false
	_build_bios_ui()
	_rebuild_tab()


func toggle_open() -> void:
	visible = not visible
	_secret_buf = ""
	if visible:
		_rebuild_tab()


func _digit_from_key(k: InputEventKey) -> String:
	if k.keycode >= KEY_0 and k.keycode <= KEY_9:
		return str(k.keycode - KEY_0)
	if k.keycode >= KEY_KP_0 and k.keycode <= KEY_KP_9:
		return str(k.keycode - KEY_KP_0)
	return ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	var k := event as InputEventKey
	if k.keycode == KEY_ESCAPE and not k.echo:
		toggle_open()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if not k.echo:
		var d := _digit_from_key(k)
		if not d.is_empty():
			_secret_buf = (_secret_buf + d).right(Settings.DEV_SUDO_CODE.length())
			if _secret_buf == Settings.DEV_SUDO_CODE:
				_secret_buf = ""
				Settings.unlock_dev_sudo()
				AudioManager.play_sfx("info_attained", 0.0)
				if _footer_lbl != null:
					_footer_lbl.text = "[SUDO RIGHTS GRANTED] Full test & debug access unlocked."
				get_viewport().set_input_as_handled()
				return

	match k.keycode:
		KEY_F10:
			visible = false
			get_viewport().set_input_as_handled()
		KEY_TAB:
			_tab_idx = (_tab_idx + (2 if k.shift_pressed else 1)) % TABS.size()
			_row_idx = 0
			_rebuild_tab()
			get_viewport().set_input_as_handled()
		KEY_UP:
			if _row_panels.size() > 0:
				_row_idx = (_row_idx - 1 + _row_panels.size()) % _row_panels.size()
				_highlight_rows()
			get_viewport().set_input_as_handled()
		KEY_DOWN:
			if _row_panels.size() > 0:
				_row_idx = (_row_idx + 1) % _row_panels.size()
				_highlight_rows()
			get_viewport().set_input_as_handled()
		KEY_LEFT:
			_adjust_current_row(-1)
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER:
			_adjust_current_row(1)
			get_viewport().set_input_as_handled()


func _build_bios_ui() -> void:
	_bios_root = PanelContainer.new()
	_bios_root.name = "BiosWindow"
	_bios_root.set_anchors_preset(Control.PRESET_CENTER)
	_bios_root.offset_left = -310.0
	_bios_root.offset_top = -195.0
	_bios_root.offset_right = 310.0
	_bios_root.offset_bottom = 195.0

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.05, 0.07, 0.055, 0.97)
	bg_style.border_color = Color(0.25, 0.95, 0.35, 1.0)
	bg_style.set_border_width_all(2)
	bg_style.set_content_margin_all(12)
	_bios_root.add_theme_stylebox_override("panel", bg_style)
	add_child(_bios_root)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 8)
	_bios_root.add_child(main_v)

	# BIOS Header
	var hdr := _make_label("PARABOLAN BIOS SETUP UTILITY  v2.0", 17, Color(1.0, 0.94, 0.35), HORIZONTAL_ALIGNMENT_CENTER)
	main_v.add_child(hdr)

	var sep1 := ColorRect.new()
	sep1.custom_minimum_size = Vector2(0, 2)
	sep1.color = Color(0.22, 0.72, 0.32)
	main_v.add_child(sep1)

	# Tab Bar
	_tab_bar = HBoxContainer.new()
	_tab_bar.add_theme_constant_override("separation", 8)
	main_v.add_child(_tab_bar)
	for i in range(TABS.size()):
		var b := Button.new()
		b.text = " %s " % TABS[i]
		b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", 14)
		var idx := i
		b.pressed.connect(func():
			_tab_idx = idx
			_row_idx = 0
			_rebuild_tab()
		)
		_tab_bar.add_child(b)
		_tab_buttons.append(b)

	var sep2 := ColorRect.new()
	sep2.custom_minimum_size = Vector2(0, 2)
	sep2.color = Color(0.45, 0.58, 0.82)
	main_v.add_child(sep2)

	# Body
	_body_box = VBoxContainer.new()
	_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_box.add_theme_constant_override("separation", 10)
	main_v.add_child(_body_box)


func _rebuild_tab() -> void:
	for ch in _body_box.get_children():
		ch.queue_free()
	_row_panels.clear()
	_music_slider = null
	_sfx_slider = null
	_music_bar_lbl = null
	_sfx_bar_lbl = null
	_aspect_lbl = null
	_endturn_lbl = null

	for i in range(_tab_buttons.size()):
		var b := _tab_buttons[i]
		var st := StyleBoxFlat.new()
		if i == _tab_idx:
			st.bg_color = Color(0.85, 0.88, 0.94)
			b.add_theme_color_override("font_color", Color(0.05, 0.11, 0.36))
		else:
			st.bg_color = Color(0.08, 0.16, 0.46)
			b.add_theme_color_override("font_color", Color(0.85, 0.90, 0.96))
		st.set_content_margin_all(4)
		b.add_theme_stylebox_override("normal", st)
		b.add_theme_stylebox_override("hover", st)
		b.add_theme_stylebox_override("pressed", st)

	match _tab_idx:
		0:
			_build_display_audio_tab()
		1:
			_build_controls_tab()
		2:
			_build_aliases_tab()
		3:
			_build_credits_tab()

	_highlight_rows()


func _build_display_audio_tab() -> void:
	# Row 0: Aspect Ratio
	var r0 := _make_row("Aspect Ratio")
	_aspect_lbl = _make_label("< %s >" % Settings.aspect_mode, 15, Color(0.35, 1.0, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	r0.add_child(_aspect_lbl)
	var btn_toggle := Button.new()
	btn_toggle.text = "SWITCH"
	btn_toggle.add_theme_font_override("font", _font)
	btn_toggle.pressed.connect(func(): _adjust_aspect())
	r0.add_child(btn_toggle)

	# Row 1: Music Volume Slider
	var r1 := _make_row("Music Volume")
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = Settings.music_volume
	_music_slider.custom_minimum_size = Vector2(160, 20)
	_music_slider.value_changed.connect(func(v: float):
		Settings.set_music_volume(v)
		_refresh_value_labels()
	)
	r1.add_child(_music_slider)
	_music_bar_lbl = _make_label(_ascii_bar(Settings.music_volume), 14, Color(0.45, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	r1.add_child(_music_bar_lbl)

	# Row 2: SFX Volume Slider
	var r2 := _make_row("SFX Volume")
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = Settings.sfx_volume
	_sfx_slider.custom_minimum_size = Vector2(160, 20)
	_sfx_slider.value_changed.connect(func(v: float):
		Settings.set_sfx_volume(v)
		_refresh_value_labels()
	)
	r2.add_child(_sfx_slider)
	_sfx_bar_lbl = _make_label(_ascii_bar(Settings.sfx_volume), 14, Color(0.45, 0.95, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	r2.add_child(_sfx_bar_lbl)


func _build_credits_tab() -> void:
	var ver := str(ProjectSettings.get_setting("application/config/version", "0.1.1-demo"))
	_body_box.add_child(_make_label("PARABOLAN DUST v%s" % ver, 16, Color(1.0, 0.92, 0.40), HORIZONTAL_ALIGNMENT_LEFT))
	_body_box.add_child(_make_label("Author : Roman Bratchykov", 14, Color(0.45, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT))
	_body_box.add_child(_make_label("Engine : Made with Godot", 14, Color(0.35, 1.0, 0.55), HORIZONTAL_ALIGNMENT_LEFT))
	_body_box.add_child(_make_label("Team   : GlossaSquad", 13, Color(0.85, 0.90, 0.96), HORIZONTAL_ALIGNMENT_LEFT))
	_body_box.add_child(_make_label("With great help from Antigravity", 13, Color(0.75, 0.85, 1.0), HORIZONTAL_ALIGNMENT_LEFT))
	var ds_row := HBoxContainer.new()
	ds_row.add_theme_constant_override("separation", 6)
	ds_row.add_child(_make_label("Discord:", 13, Color(0.85, 0.90, 0.96), HORIZONTAL_ALIGNMENT_LEFT))
	var ds_link := LinkButton.new()
	ds_link.text = "OwO"
	ds_link.uri = "https://discord.gg/DSCk7Wz4P"
	ds_link.add_theme_font_override("font", _font)
	ds_link.add_theme_font_size_override("font_size", 13)
	ds_link.add_theme_color_override("font_color", Color(0.45, 0.65, 1.0))
	ds_link.add_theme_color_override("font_hover_color", Color(0.70, 0.85, 1.0))
	ds_row.add_child(ds_link)
	_body_box.add_child(ds_row)

func _build_controls_tab() -> void:
	var r0 := _make_row("End-Turn Keyword")
	_endturn_lbl = _make_label("< %s >" % Settings.end_turn_key, 15, Color(0.35, 1.0, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	r0.add_child(_endturn_lbl)
	var b := Button.new()
	b.text = "CYCLE"
	b.add_theme_font_override("font", _font)
	b.pressed.connect(func(): _cycle_end_turn(1))
	r0.add_child(b)

	var hints := [
		"Copy / Paste    : Ctrl+C / Ctrl+Ins  |  Ctrl+V / Shift+Ins",
		"Tablet Zoom     : Ctrl+Shift + / -",
		"Flip Tablet     : @flip",
		"Slot Room Tools : @slotroom  @regenslots  @regenfill  @debugslots",
	]
	for h in hints:
		_body_box.add_child(_make_label(h, 13, Color(0.85, 0.90, 0.96), HORIZONTAL_ALIGNMENT_LEFT))


func _build_aliases_tab() -> void:
	_body_box.add_child(_make_label("Saved Command Aliases (user://settings.cfg):", 14, Color(1.0, 0.92, 0.45), HORIZONTAL_ALIGNMENT_LEFT))
	for k in Settings.aliases.keys():
		var r := _make_row("alias %s" % str(k))
		r.add_child(_make_label("-> %s" % str(Settings.aliases[k]), 14, Color(0.35, 1.0, 0.55), HORIZONTAL_ALIGNMENT_RIGHT))
	_body_box.add_child(_make_label("Tip: Edit aliases in user://settings.cfg or via terminal commands.", 12, Color(0.72, 0.82, 0.95), HORIZONTAL_ALIGNMENT_LEFT))


func _make_row(label_text: String) -> HBoxContainer:
	var panel := PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	panel.add_child(hb)
	var lbl := _make_label(label_text, 15, Color(0.92, 0.95, 1.0), HORIZONTAL_ALIGNMENT_LEFT)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(lbl)
	_body_box.add_child(panel)
	_row_panels.append(panel)
	return hb


func _highlight_rows() -> void:
	for i in range(_row_panels.size()):
		var p := _row_panels[i] as PanelContainer
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.12, 0.36, 0.18, 0.9) if i == _row_idx else Color(0.05, 0.12, 0.07, 0.5)
		st.set_content_margin_all(6)
		p.add_theme_stylebox_override("panel", st)


func _adjust_current_row(dir: int) -> void:
	if _tab_idx == 0:
		if _row_idx == 0:
			_adjust_aspect()
		elif _row_idx == 1 and _music_slider:
			_music_slider.value = clampf(_music_slider.value + dir * 0.05, 0.0, 1.0)
		elif _row_idx == 2 and _sfx_slider:
			_sfx_slider.value = clampf(_sfx_slider.value + dir * 0.05, 0.0, 1.0)
	elif _tab_idx == 1 and _row_idx == 0:
		_cycle_end_turn(dir)


func _adjust_aspect() -> void:
	var next_mode := "16:9" if Settings.aspect_mode == "4:3" else "4:3"
	Settings.set_aspect_mode(next_mode)
	_refresh_value_labels()


func _cycle_end_turn(dir: int) -> void:
	var idx := Settings.END_TURN_OPTIONS.find(Settings.end_turn_key)
	if idx < 0:
		idx = 0
	idx = (idx + dir + Settings.END_TURN_OPTIONS.size()) % Settings.END_TURN_OPTIONS.size()
	Settings.set_end_turn_key(Settings.END_TURN_OPTIONS[idx])
	_refresh_value_labels()


func _refresh_value_labels() -> void:
	if _aspect_lbl:
		_aspect_lbl.text = "< %s >" % Settings.aspect_mode
	if _music_bar_lbl:
		_music_bar_lbl.text = _ascii_bar(Settings.music_volume)
	if _sfx_bar_lbl:
		_sfx_bar_lbl.text = _ascii_bar(Settings.sfx_volume)
	if _endturn_lbl:
		_endturn_lbl.text = "< %s >" % Settings.end_turn_key


func _ascii_bar(v: float) -> String:
	var filled := int(round(clampf(v, 0.0, 1.0) * 10.0))
	return "[%s%s] %3d%%" % ["#".repeat(filled), "-".repeat(10 - filled), int(round(v * 100.0))]


func _make_label(txt: String, fsize: int, col: Color, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = align
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", col)
	return l
