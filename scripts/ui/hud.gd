class_name GameHUD
extends CanvasLayer
signal next_level_requested
signal restart_requested
signal pause_requested
signal settings_requested
signal main_menu_requested
signal exit_requested
var level_number: int = 1
var run_score_before: int = 0
var level_label: Label
var next_button: Button
var restart_button: Button
var radius_label: Label
var score_label: Label
var count_label: Label
var fps_label: Label
var footer_panel: PanelContainer
var pause_button: Button
var overlay: PanelContainer
var overlay_title: Label
var overlay_detail: Label
var resume_button: Button
var hint: Label
var header: PanelContainer
var pause_actions: Array[Button] = []
var managed_input: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var theme := Theme.new()
	theme.default_font_size = 19
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	add_child(root)
	var top := PanelContainer.new()
	header = top
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_top = 22
	top.offset_right = -24
	top.offset_bottom = 122
	top.add_theme_stylebox_override("panel", panel_style())
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	top.add_child(row)
	var brand := VBoxContainer.new()
	brand.custom_minimum_size.x = 224
	row.add_child(brand)
	var title := label("MATTER LEAK", 27, Color("9de5c0"))
	brand.add_child(title)
	level_label = label("LEVEL %d  /  v0.5.1" % level_number, 14, Color("a9bbb6"))
	brand.add_child(level_label)
	radius_label = statistic(row, "RADIUS", "0.60 m")
	score_label = statistic(row, "Score (Level / Run)", "0 / 0")
	count_label = statistic(row, "COLLECTED", "0 / 360")
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var restart := button("Restart")
	restart.pressed.connect(func() -> void: restart_requested.emit())
	row.add_child(restart)
	pause_button = button("Pause")
	pause_button.pressed.connect(func() -> void: pause_requested.emit())
	row.add_child(pause_button)
	var bottom := PanelContainer.new()
	footer_panel = bottom
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 24
	bottom.offset_right = -24
	bottom.offset_top = -76
	bottom.offset_bottom = -22
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_stylebox_override("panel", panel_style())
	root.add_child(bottom)
	var footer := HBoxContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(footer)
	hint = label("Drag to move  ·  WASD / arrows  ·  Collect small shapes to grow", 18, Color("d2e2dc"))
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(hint)
	fps_label = label("", 16, Color("9de5c0"))
	footer.add_child(fps_label)
	fps_label.hide()
	overlay = PanelContainer.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	overlay.offset_left = -260
	overlay.offset_right = 260
	overlay.offset_top = -250
	overlay.offset_bottom = 250
	overlay.add_theme_stylebox_override("panel", panel_style())
	root.add_child(overlay)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 18)
	overlay.add_child(stack)
	overlay_title = label("Paused", 34, Color("9de5c0"))
	overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(overlay_title)
	overlay_detail = label("Take your time. There is no timer.", 19, Color("d2e2dc"))
	overlay_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(overlay_detail)
	resume_button = button("Resume")
	resume_button.pressed.connect(func() -> void: pause_requested.emit())
	stack.add_child(resume_button)
	next_button = button("Continue to Next Level")
	next_button.pressed.connect(func() -> void: next_level_requested.emit())
	stack.add_child(next_button)
	next_button.hide()
	var again := button("Restart map")
	restart_button = again
	again.pressed.connect(func() -> void: restart_requested.emit())
	stack.add_child(again)
	var settings_button := button("Settings")
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	stack.add_child(settings_button)
	pause_actions.append(settings_button)
	var menu_button := button("Return to Main Menu")
	menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	stack.add_child(menu_button)
	var exit_button := button("Exit Game")
	exit_button.pressed.connect(func() -> void: exit_requested.emit())
	stack.add_child(exit_button)
	pause_actions.append(exit_button)
	overlay.hide()

func statistic(row: HBoxContainer, caption: String, initial: String) -> Label:
	var group := VBoxContainer.new()
	group.custom_minimum_size.x = 118
	row.add_child(group)
	group.add_child(label(caption, 13, Color("a9bbb6")))
	var value := label(initial, 25, Color("f1f5ed"))
	group.add_child(value)
	return value

func label(value: String, size: int, color: Color) -> Label:
	var result := Label.new()
	result.text = value
	result.add_theme_font_size_override("font_size", size)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result

func button(caption: String) -> Button:
	var result := Button.new()
	result.text = caption
	result.custom_minimum_size = Vector2(116, 58)
	result.focus_mode = Control.FOCUS_NONE
	return result

func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.09, 0.10, 0.96)
	style.set_corner_radius_all(12)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

func update_stats(radius: float, score: int, count: int, total: int) -> void:
	radius_label.text = "%.2f m" % radius
	score_label.text = "%d / %d" % [score, run_score_before + score]
	count_label.text = "%d / %d" % [count, total]
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func apply_preferences(show_debug: bool, tutorial_completed: bool) -> void:
	fps_label.visible = show_debug
	hint.visible = not tutorial_completed
	footer_panel.visible = show_debug or not tutorial_completed

func show_status(paused: bool, completed: bool, score: int) -> void:
	overlay.visible = paused or completed
	overlay_title.text = "Level %d complete!" % level_number if completed else "Paused"
	overlay_detail.text = "Level Score: %d  ·  Run Score: %d" % [score, run_score_before + score] if completed else "Take your time. There is no timer."
	next_button.visible = completed
	restart_button.text = "Start Over" if completed else "Restart map"
	resume_button.visible = not completed
	pause_button.text = "Resume" if paused else "Pause"
	pause_button.disabled = completed
	for action in pause_actions:
		action.visible = not completed

func blocks_pointer(point: Vector2) -> bool:
	return header.get_global_rect().has_point(point) or (overlay.visible and overlay.get_global_rect().has_point(point))

func _unhandled_key_input(event: InputEvent) -> void:
	if managed_input:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			pause_requested.emit()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_R:
			restart_requested.emit()
			get_viewport().set_input_as_handled()
