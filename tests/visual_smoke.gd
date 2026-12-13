extends SceneTree
var exit_called: bool = false
## Run with a real display; captures original in-engine screenshots and exercises input.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var app := scene.instantiate() as AppController
	var test_path := "user://matterleak-v020-visual.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	app.settings = AppSettings.new(test_path)
	app.exit_callback = func() -> void: exit_called = true
	root.add_child(app)
	current_scene = app
	await process_frame
	await process_frame
	await capture("main-menu")
	await tap(app.settings_button.get_global_rect().get_center())
	if app.view != AppController.View.SETTINGS:
		push_error("Touch main-menu Settings failed")
		quit(1)
		return
	await capture("settings")
	await tap(app.back_button.get_global_rect().get_center())
	await tap(app.play_button.get_global_rect().get_center())
	await process_frame
	await process_frame
	var game := app.game
	if game == null:
		push_error("Touch Play failed")
		quit(1)
		return
	for i in range(75):
		await process_frame
	await capture("gameplay-low")
	var header_rect := game.hud.header.get_global_rect()
	app.settings.quality = 2
	app.apply_settings()
	for i in range(30):
		await process_frame
	await capture("gameplay-high")
	if header_rect != game.hud.header.get_global_rect() or root.get_texture().get_size() != Vector2(1280, 720):
		push_error("Quality switch changed native UI dimensions")
		quit(1)
		return
	app.settings.quality = 0
	app.apply_settings()
	var start := game.hole.position
	var press := InputEventKey.new()
	press.physical_keycode = KEY_D
	press.pressed = true
	Input.parse_input_event(press)
	for i in range(45):
		await physics_frame
	await capture("falling")
	press = InputEventKey.new()
	press.physical_keycode = KEY_D
	press.pressed = false
	Input.parse_input_event(press)
	if game.hole.position.x <= start.x + 1.0:
		push_error("Graphical keyboard input failed")
		quit(1)
		return
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = Vector2(500, 350)
	touch.pressed = true
	Input.parse_input_event(touch)
	await process_frame
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(500, 500)
	drag.relative = Vector2(0, 150)
	Input.parse_input_event(drag)
	await process_frame
	var before := game.hole.position.z
	for i in range(45):
		await physics_frame
	touch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = Vector2(500, 500)
	touch.pressed = false
	Input.parse_input_event(touch)
	Input.flush_buffered_events()
	await process_frame
	await process_frame
	if game.hole.position.z <= before + 1.0 or game.input_controller.pointer_id != -2:
		push_error("Graphical touch drag/release failed")
		quit(1)
		return
	# Actual touchscreen events must activate built-in buttons without steering.
	var pause_point := game.hud.pause_button.get_global_rect().get_center()
	await tap(pause_point)
	if not paused or game.input_controller.pointer_id != -2:
		push_error("Touch Pause button or UI movement isolation failed")
		quit(1)
		return
	await process_frame
	await capture("paused")
	await tap(find_button(game.hud, "Settings").get_global_rect().get_center())
	if app.view != AppController.View.SETTINGS or not paused:
		push_error("Touch in-game Settings failed")
		quit(1)
		return
	await tap(app.debug_check.get_global_rect().get_center())
	await tap(app.back_button.get_global_rect().get_center())
	await tap(game.hud.resume_button.get_global_rect().get_center())
	if paused:
		push_error("Touch Resume button failed")
		quit(1)
		return
	for i in range(35):
		await process_frame
	await capture("diagnostics")
	await tap(game.hud.pause_button.get_global_rect().get_center())
	await tap(find_button(game.hud, "Return to Main Menu").get_global_rect().get_center())
	if not app.confirmation.visible:
		push_error("Touch Return to Main Menu confirmation failed")
		quit(1)
		return
	await capture("leave-confirmation")
	await tap(Vector2(app.confirmation.position) + app.confirmation.get_cancel_button().get_global_rect().get_center())
	if app.confirmation.visible or app.game == null:
		push_error("Touch leave confirmation Cancel failed")
		quit(1)
		return
	await tap(find_button(game.hud, "Return to Main Menu").get_global_rect().get_center())
	await tap(Vector2(app.confirmation.position) + app.confirmation.get_ok_button().get_global_rect().get_center())
	await process_frame
	await process_frame
	if app.game != null or app.view != AppController.View.MAIN:
		push_error("Touch confirmed return did not unload gameplay")
		quit(1)
		return
	await tap(app.exit_button.get_global_rect().get_center())
	if not exit_called:
		push_error("Touch main-menu Exit failed")
		quit(1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("PASS: graphical Compatibility, Low/High native UI, keyboard, touch drag/release, Play/Settings/Back/Pause/Resume, diagnostics, leave confirmation Cancel/OK, Main Menu/Exit")
	quit()

func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://docs/%s.png" % name)

func find_button(node: Node, caption: String) -> Button:
	for child in node.find_children("*", "Button", true, false):
		if child.text == caption:
			return child as Button
	return null

func tap(point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = point
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
		await process_frame
