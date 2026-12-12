extends Label


func _ready() -> void:

	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vertical_alignment = VERTICAL_ALIGNMENT_TOP

	add_theme_font_size_override("font_size", 20)

	_update_visibility()


func _process(_delta: float) -> void:

	_update_visibility()

	if visible:

		text = "FPS: %d" % Engine.get_frames_per_second()


func _update_visibility() -> void:

	var main := get_tree().get_first_node_in_group("main")

	if main == null:
		hide()
		return

	if main.is_mobile_platform:

		visible = SettingsManager.mobile_show_fps

	else:

		visible = SettingsManager.pc_show_fps
