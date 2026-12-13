class_name AppController
extends Node
## Lightweight shell around the existing game; no map is loaded before Play.
enum View { MAIN, GAME, SETTINGS }
var settings := AppSettings.new()
var game: GameManager
var diagnostics: GameDiagnostics
var view: View = View.MAIN
var settings_origin: View = View.MAIN
var transitioning: bool = false
var last_world_seed: int = -1
var last_theme_id: String = ""
var theme_ids: Array = EnvironmentThemes.REGISTERED.keys() + [EnvironmentThemes.RANDOM]
var theme_option: OptionButton
var menu: Panel
var main_stack: VBoxContainer
var settings_stack: VBoxContainer
var play_button: Button
var settings_button: Button
var exit_button: Button
var back_button: Button
var quality_option: OptionButton
var fps_option: OptionButton
var sensitivity_slider: HSlider
var sensitivity_label: Label
var debug_check: CheckButton
var confirmation: ConfirmationDialog
var pending_action: Callable
var exit_callback: Callable # Injectable for automated lifecycle tests.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	get_viewport().gui_embed_subwindows = true
	settings.load_settings()
	settings.changed.connect(apply_settings)
	build_menu()
	show_main_menu()

func build_menu() -> void:
	var canvas := CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)
	menu = Panel.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("101d21")
	menu.add_theme_stylebox_override("panel", background)
	var theme := Theme.new()
	theme.default_font_size = 22
	menu.theme = theme
	canvas.add_child(menu)
	main_stack = centered_stack(440.0, 440.0)
	menu.add_child(main_stack)
	main_stack.add_child(make_label("MATTER LEAK", 44, Color("9de5c0")))
	main_stack.add_child(make_label("A quiet place to consume everything.", 20, Color("c5d6d1")))
	play_button = make_button("Play", start_game)
	main_stack.add_child(play_button)
	settings_button = make_button("Settings", open_settings)
	main_stack.add_child(settings_button)
	exit_button = make_button("Exit", request_exit)
	main_stack.add_child(exit_button)
	main_stack.add_child(make_label("v0.5.1  ·  Fully offline", 17, Color("a9bbb6")))
	settings_stack = centered_stack(560.0, 650.0)
	menu.add_child(settings_stack)
	settings_stack.add_child(make_label("Settings", 36, Color("9de5c0")))
	settings_stack.add_child(make_label("Environment Theme", 19))
	theme_option = OptionButton.new()
	theme_option.custom_minimum_size.y = 58
	theme_option.get_popup().add_theme_constant_override("v_separation", 24)
	for id: String in theme_ids:
		theme_option.add_item("Random" if id == EnvironmentThemes.RANDOM else EnvironmentThemes.REGISTERED[id].name)
	theme_option.item_selected.connect(func(index: int) -> void:
		settings.environment_theme = theme_ids[index]
		settings.commit())
	settings_stack.add_child(theme_option)
	settings_stack.add_child(make_label("New theme applies to the next map", 17, Color("a9bbb6")))
	settings_stack.add_child(make_label("Graphics quality", 19))
	quality_option = OptionButton.new()
	quality_option.custom_minimum_size.y = 58
	quality_option.get_popup().add_theme_constant_override("v_separation", 24)
	for preset in AppSettings.PRESET_NAMES:
		quality_option.add_item(preset)
	quality_option.item_selected.connect(func(index: int) -> void:
		settings.set_quality(index)
		fps_option.select(0 if settings.fps_limit == 30 else 1))
	settings_stack.add_child(quality_option)
	settings_stack.add_child(make_label("FPS limit", 19))
	fps_option = OptionButton.new()
	fps_option.custom_minimum_size.y = 58
	fps_option.get_popup().add_theme_constant_override("v_separation", 24)
	fps_option.add_item("30 FPS")
	fps_option.add_item("60 FPS")
	fps_option.item_selected.connect(func(index: int) -> void:
		settings.fps_limit = 30 if index == 0 else 60
		settings.commit())
	settings_stack.add_child(fps_option)
	sensitivity_label = make_label("Touch sensitivity  ·  1.00×", 19)
	settings_stack.add_child(sensitivity_label)
	sensitivity_slider = HSlider.new()
	sensitivity_slider.min_value = 0.5
	sensitivity_slider.max_value = 2.0
	sensitivity_slider.step = 0.05
	sensitivity_slider.custom_minimum_size.y = 42
	sensitivity_slider.value_changed.connect(func(value: float) -> void:
		settings.touch_sensitivity = value
		sensitivity_label.text = "Touch sensitivity  ·  %.2f×" % value)
	sensitivity_slider.drag_ended.connect(func(_changed: bool) -> void: settings.commit())
	settings_stack.add_child(sensitivity_slider)
	debug_check = CheckButton.new()
	debug_check.text = "Performance diagnostics"
	debug_check.custom_minimum_size.y = 58
	debug_check.toggled.connect(func(enabled: bool) -> void:
		settings.diagnostics = enabled
		settings.commit())
	settings_stack.add_child(debug_check)
	back_button = make_button("Back", close_settings)
	settings_stack.add_child(back_button)
	confirmation = ConfirmationDialog.new()
	confirmation.title = "Leave current game?"
	confirmation.dialog_text = "Current session progress will be lost."
	confirmation.ok_button_text = "Leave game"
	confirmation.cancel_button_text = "Keep playing"
	confirmation.min_size = Vector2i(520, 220)
	confirmation.get_ok_button().custom_minimum_size.y = 58
	confirmation.get_cancel_button().custom_minimum_size.y = 58
	confirmation.confirmed.connect(confirm_pending)
	confirmation.canceled.connect(func() -> void: pending_action = Callable())
	canvas.add_child(confirmation)

func centered_stack(width: float, height: float) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stack.offset_left = -width * 0.5
	stack.offset_right = width * 0.5
	stack.offset_top = -height * 0.5
	stack.offset_bottom = height * 0.5
	stack.add_theme_constant_override("separation", 12)
	return stack

func make_label(value: String, size: int, color: Color = Color("e1ece7")) -> Label:
	var label := Label.new()
	label.text = value
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func make_button(caption: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 64
	button.pressed.connect(action)
	return button

func start_game() -> void:
	load_level(1, 0)

func load_level(number: int, prior_score: int) -> void:
	if transitioning:
		return
	transitioning = true
	unload_game()
	game = load("res://scenes/gameplay.tscn").instantiate() as GameManager
	game.config = game.config.duplicate() as GameConfig
	last_world_seed = WorldGenerator.new_seed(last_world_seed)
	game.config.world_seed = last_world_seed
	game.randomize_world = false
	game.level_number = number
	game.run_score_before = prior_score
	last_theme_id = EnvironmentThemes.choose(settings.environment_theme, last_theme_id)
	game.active_theme_id = last_theme_id
	game.settings = settings
	game.settings_requested.connect(open_settings)
	game.main_menu_requested.connect(request_main_menu)
	game.exit_requested.connect(request_exit)
	game.restart_requested.connect(request_restart)
	game.next_level_requested.connect(continue_run)
	add_child(game)
	game.hud.managed_input = true
	diagnostics = GameDiagnostics.new()
	diagnostics.game = game
	diagnostics.settings = settings
	game.add_child(diagnostics)
	menu.hide()
	view = View.GAME
	get_viewport().disable_3d = false
	await get_tree().process_frame
	transitioning = false

func unload_game() -> void:
	get_tree().paused = false
	if is_instance_valid(game):
		game.input_controller.reset()
		remove_child(game)
		game.free() # Release bodies, signals and resources before generating another map.
	game = null
	diagnostics = null

func show_main_menu() -> void:
	unload_game()
	view = View.MAIN
	menu.show()
	main_stack.show()
	settings_stack.hide()
	get_viewport().disable_3d = true
	settings.apply(get_viewport())
	Engine.max_fps = 30

func open_settings() -> void:
	if view == View.SETTINGS:
		return
	settings_origin = view
	if is_instance_valid(game):
		if not get_tree().paused and not game.completed:
			game.toggle_pause()
		game.hud.hide()
		if is_instance_valid(diagnostics):
			diagnostics.hide()
	view = View.SETTINGS
	menu.show()
	main_stack.hide()
	settings_stack.show()
	theme_option.select(theme_ids.find(EnvironmentThemes.normalize(settings.environment_theme)))
	quality_option.select(settings.quality)
	fps_option.select(0 if settings.fps_limit == 30 else 1)
	sensitivity_slider.set_value_no_signal(settings.touch_sensitivity)
	sensitivity_label.text = "Touch sensitivity  ·  %.2f×" % settings.touch_sensitivity
	debug_check.set_pressed_no_signal(settings.diagnostics)
	get_viewport().disable_3d = true
	Engine.max_fps = 30

func close_settings() -> void:
	settings.commit()
	if settings_origin == View.GAME and is_instance_valid(game):
		view = View.GAME
		menu.hide()
		game.hud.show()
		get_viewport().disable_3d = false
		Engine.max_fps = 30 if get_tree().paused else settings.fps_limit
	else:
		show_main_menu()

func apply_settings() -> void:
	if is_instance_valid(diagnostics):
		diagnostics.visible = settings.diagnostics
		diagnostics.set_process(settings.diagnostics)
	if is_instance_valid(game):
		game.apply_settings()
	else:
		settings.apply(get_viewport())
	if view != View.GAME or get_tree().paused:
		Engine.max_fps = 30

func request_main_menu() -> void:
	request_leave(show_main_menu)

func request_exit() -> void:
	request_leave(exit_game)

func continue_run() -> void:
	if transitioning or not is_instance_valid(game) or not game.completed:
		return
	load_level.call_deferred(game.level_number + 1, game.run_score_before + game.score)

func restart_level() -> void:
	if is_instance_valid(game):
		load_level(game.level_number, game.run_score_before)

func request_restart() -> void:
	if is_instance_valid(game) and game.consumed_count > 0 and not game.completed:
		request_leave(restart_level)
	elif is_instance_valid(game) and not game.completed:
		restart_level.call_deferred()
	else:
		start_game.call_deferred()

func request_leave(action: Callable) -> void:
	if is_instance_valid(game) and not game.completed:
		if not get_tree().paused:
			game.toggle_pause()
		pending_action = action
		confirmation.popup_centered()
	else:
		action.call_deferred()

func confirm_pending() -> void:
	confirmation.hide()
	var action := pending_action
	pending_action = Callable()
	if action.is_valid():
		action.call_deferred()

func exit_game() -> void:
	settings.save_settings()
	unload_game()
	if exit_callback.is_valid():
		exit_callback.call()
	else:
		get_tree().quit()

func handle_back() -> void:
	if confirmation.visible:
		confirmation.hide()
		pending_action = Callable()
	elif view == View.SETTINGS:
		close_settings()
	elif view == View.GAME and is_instance_valid(game):
		if game.completed:
			show_main_menu.call_deferred()
		else:
			game.toggle_pause()
			Engine.max_fps = 30 if get_tree().paused else settings.fps_limit
	else:
		request_exit()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			handle_back()
			get_viewport().set_input_as_handled()
		elif event.physical_keycode == KEY_R and view == View.GAME and not confirmation.visible:
			request_restart()
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_instance_valid(menu):
		handle_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(menu):
		request_exit()
