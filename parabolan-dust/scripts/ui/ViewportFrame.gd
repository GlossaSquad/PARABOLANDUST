extends AspectRatioContainer

## Syncs AspectRatioContainer ratio and 3D tablet framing with Settings.aspect_mode.

func _ready() -> void:
	_apply_aspect(Settings.get_aspect_ratio(), Settings.aspect_mode)
	Settings.aspect_changed.connect(_on_aspect_changed)

func _on_aspect_changed(new_ratio: float, mode_name: String) -> void:
	_apply_aspect(new_ratio, mode_name)

func _apply_aspect(new_ratio: float, _mode_name: String) -> void:
	ratio = new_ratio
	var tab_cont := get_node_or_null("GameContainer/Tablet3DContainer") as Control
	if tab_cont:
		tab_cont.anchor_left = 0.0
		tab_cont.anchor_top = 0.0
		tab_cont.anchor_right = 1.0
		tab_cont.anchor_bottom = 1.0
		tab_cont.offset_left = 0.0
		tab_cont.offset_top = 0.0
		tab_cont.offset_right = 0.0
		tab_cont.offset_bottom = 0.0

func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var game_cont := get_node_or_null("GameContainer") as Control
	if game_cont == null:
		return
	var fs := game_cont.get_node_or_null("FullscreenScreen") as Control
	if fs != null and fs.visible:
		return
	var pb := game_cont.get_node_or_null("PencilPaperBoss")
	if pb != null and pb.has_method("is_boss_active") and bool(pb.is_boss_active()):
		return
	var fh := game_cont.get_node_or_null("FlatHub3D")
	if fh != null and fh.has_method("is_flat_active") and bool(fh.is_flat_active()):
		return
	var tut := game_cont.get_node_or_null("MeowbertTutorialOverlay")
	if tut != null and tut.has_method("is_tutorial_blocking_input") and bool(tut.is_tutorial_blocking_input()):
		return
	var tab := get_node_or_null("GameContainer/Tablet3DContainer/Tablet3DViewport/Tablet3D")
	if tab != null and tab.has_method("handle_root_mouse_event") and bool(tab.handle_root_mouse_event(event)):
		get_viewport().set_input_as_handled()
