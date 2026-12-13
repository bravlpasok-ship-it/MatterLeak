extends SceneTree
var failures: int = 0
var checks: int = 0
var skipped: int = 0
var results: Array[Dictionary] = []
const SETTINGS_PATH: String = "user://matterleak-v020-tests.cfg"
var exit_called: bool = false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	results.append({"test": description, "passed": condition})
	if condition:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)

func settle() -> void:
	await process_frame
	await process_frame

func body_count() -> int:
	return root.find_children("*", "RigidBody3D", true, false).size()

func instance_count(game: GameManager) -> int:
	var total := 0
	for group: Dictionary in game.batches.groups.values():
		var mesh := group.multimesh as MultiMesh
		total += mesh.instance_count if mesh.visible_instance_count == -1 else mesh.visible_instance_count
	return total

func batches_match_bodies(game: GameManager) -> bool:
	for group: Dictionary in game.batches.groups.values():
		var mesh := group.multimesh as MultiMesh
		for i in range(group.bodies.size()):
			var body := group.bodies[i] as ConsumableObject
			var expected := Transform3D(body.basis.scaled_local(body.dimensions), body.position)
			if body.batch_slot != i or not mesh.get_instance_transform(i).is_equal_approx(expected):
				return false
	return true

func check_rendered_batches(game: GameManager, description: String) -> void:
	if DisplayServer.get_name() == "headless":
		skipped += 1
		results.append({"test": description, "passed": null, "skipped": "Dummy renderer does not retain MultiMesh transforms; run this suite with a display"})
		print("SKIP (requires real renderer): " + description)
	else:
		check(batches_match_bodies(game), description)

func movement_checks() -> void:
	var config := GameConfig.new()
	check(is_equal_approx(config.movement_speed, 4.0) and is_equal_approx(config.movement_speed_exponent, 0.3), "Movement defaults are 4.0 base and 0.3 exponent")
	var positions: Array[Vector3] = []
	var bounded := true
	var smooth := true
	for hz: int in [30, 60, 120]:
		var hole := HoleController.new()
		hole.config = config
		var delta := 1.0 / hz
		for i in range(hz):
			var before := hole.velocity
			hole.move(Vector2.RIGHT, delta)
			bounded = bounded and hole.velocity.length() <= 4.0001
			smooth = smooth and hole.velocity.distance_to(before) <= config.movement_acceleration * delta + 0.0001
		var old := hole.velocity
		hole.move(Vector2.LEFT, delta)
		smooth = smooth and hole.velocity.x > 0.0 and hole.velocity.distance_to(old) <= config.movement_acceleration * delta + 0.0001
		for i in range(hz - 1):
			hole.move(Vector2.LEFT, delta)
		for i in range(hz):
			hole.move(Vector2.ZERO, delta)
		positions.append(hole.position)
		bounded = bounded and hole.velocity.is_zero_approx()
		hole.free()
	check(positions[0].distance_to(positions[1]) < 0.05 and positions[1].distance_to(positions[2]) < 0.05, "30/60/120 Hz movement paths agree within 0.05 world units")
	check(smooth, "Acceleration and direction reversal stay smooth and bounded")
	check(bounded, "Initial speed stays within its size-dependent target and deceleration reaches a precise stop")
	var grown := HoleController.new()
	grown.config = config
	grown.radius = 12.0
	for i in range(120):
		grown.move(Vector2.RIGHT, 1.0 / 60.0)
	check(grown.velocity.length() <= grown.maximum_speed() + 0.0001 and grown.velocity.length() > config.movement_speed, "Growth increases speed according to the radius formula")
	grown.radius = config.initial_radius * 2.0
	check(is_equal_approx(grown.maximum_speed(), 4.0 * pow(2.0, 0.3)), "Speed uses sublinear radius scaling")
	grown.radius = config.initial_radius * 1000.0
	check(grown.maximum_speed() > 15.0 and is_equal_approx(grown.maximum_speed(), 4.0 * pow(1000.0, 0.3)), "Synthetic radius exceeds former speed ceiling without a replacement cap")
	# A synthetic larger map avoids the positional boundary zeroing velocity.
	grown.config = config.duplicate() as GameConfig
	grown.config.map_size = 2000.0
	for i in range(180):
		grown.move(Vector2.RIGHT, 1.0 / 60.0)
	check(grown.velocity.length() > 15.0 and is_equal_approx(grown.velocity.length(), grown.maximum_speed()), "Synthetic movement actually accelerates above former speed ceiling")
	grown.config = config
	config.movement_speed = 2.0
	config.movement_speed_exponent = 0.2
	grown.radius = config.initial_radius * 2.0
	check(is_equal_approx(grown.maximum_speed(), 2.0 * pow(2.0, 0.2)), "Base speed and exponent remain configurable")
	grown.free()

func settings_checks() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	var settings := AppSettings.new(SETTINGS_PATH)
	settings.load_settings()
	check(settings.quality == 0 and settings.fps_limit == 30 and not settings.tutorial_completed, "First launch defaults to Low / 30 FPS with movement tutorial pending")
	settings.set_quality(2)
	settings.fps_limit = 30
	settings.touch_sensitivity = 1.35
	settings.diagnostics = true
	settings.tutorial_completed = true
	check(settings.save_settings() == OK, "Settings save locally through ConfigFile")
	var restored := AppSettings.new(SETTINGS_PATH)
	restored.load_settings()
	check(restored.quality == 2 and restored.fps_limit == 30 and is_equal_approx(restored.touch_sensitivity, 1.35) and restored.diagnostics and restored.tutorial_completed, "Graphics, sensitivity, diagnostics and tutorial flag survive settings reload")
	for quality in range(3):
		settings.set_quality(quality)
		settings.apply(root)
		check(is_equal_approx(root.scaling_3d_scale, AppSettings.SCALES[quality]) and Engine.max_fps == (30 if quality == 0 else 60), "Preset %s applies supported 3D scale and default FPS" % AppSettings.PRESET_NAMES[quality])
	settings.set_quality(0)
	settings.apply(root)
	check(root.msaa_3d == Viewport.MSAA_DISABLED and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "Low preset disables anti-aliasing")
	var corrupt := ConfigFile.new()
	corrupt.set_value("graphics", "quality", 99)
	corrupt.set_value("graphics", "fps_limit", 999)
	corrupt.set_value("controls", "touch_sensitivity", 99.0)
	corrupt.save(SETTINGS_PATH)
	restored.load_settings()
	check(restored.quality == 2 and restored.fps_limit == 30 and restored.touch_sensitivity == 2.0, "Out-of-range stored preferences are sanitized")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))

func run() -> void:
	movement_checks()
	settings_checks()
	var app := load("res://scenes/main.tscn").instantiate() as AppController
	app.settings = AppSettings.new(SETTINGS_PATH)
	app.exit_callback = func() -> void: exit_called = true
	root.add_child(app)
	current_scene = app
	Engine.max_fps = 0
	await settle()
	check(app.view == AppController.View.MAIN and app.game == null and body_count() == 0 and root.disable_3d, "Main menu loads without a gameplay scene or physics bodies")
	app.open_settings()
	check(app.view == AppController.View.SETTINGS and app.game == null and app.settings_stack.visible, "Main menu Settings opens without loading a world")
	app.handle_back()
	check(app.view == AppController.View.MAIN and app.main_stack.visible, "Back from main-menu Settings returns to main menu")
	app.start_game()
	app.start_game()
	await settle()
	Engine.max_fps = 0
	check(app.game != null and body_count() == 360 and app.view == AppController.View.GAME and not root.disable_3d, "Play initializes exactly one map even after a repeated press")
	var game := app.game
	check(game.hud.hint.visible and game.hud.footer_panel.visible and not game.hud.fps_label.visible and not app.diagnostics.visible and not app.diagnostics.is_processing(), "New player sees movement hint while FPS and diagnostic callbacks are disabled")
	check(game.hud.find_children("*", "ProgressBar", true, false).is_empty() and game.hud.score_label.get_parent().get_child(0).text == "Score (Level / Run)" and game.hud.header.visible, "HUD keeps gameplay statistics with explicit score caption and no progress bar")
	var frozen := true
	var shared: Dictionary = {}
	for body: ConsumableObject in game.objects.get_children():
		frozen = frozen and body.freeze and not body.continuous_cd and body.collision_mask == 1
		shared[body.shared_mesh.get_instance_id()] = true
	check(frozen, "All supported bodies are frozen, use primitive floor-only collision, and avoid CCD")
	check(shared.size() == 3 and instance_count(game) == 360, "Inactive visuals reuse three meshes and exactly 360 batched instances")
	check_rendered_batches(game, "Batched visuals preserve every body's position, rotation and dimensions")
	check(not game.sun.shadow_enabled, "Low preset disables directional shadows")
	game.set_physics_process(false)
	var before_queries := game.consumption.query_count
	for i in range(60):
		game.consumption.step(1.0 / 60.0)
	var idle_queries := game.consumption.query_count - before_queries
	check(idle_queries >= 3 and idle_queries <= 5, "Stationary hole refreshes queries at approximately four Hz")
	before_queries = game.consumption.query_count
	for i in range(5):
		game.hole.position.x += 0.01
		game.consumption.step(1.0 / 60.0)
	check(game.consumption.query_count == before_queries + 5, "Moving hole still queries every physics tick without activation delay")
	game.hole.position = Vector3.ZERO
	game.hole.previous_position = Vector3.ZERO
	game.consumption.previous_hole_position = Vector3.ZERO
	game.set_physics_process(true)
	var first := game.objects.get_child(0) as ConsumableObject
	first.begin_fall()
	game.consumption.active.append(first)
	check(not first.freeze and first.batch_slot == -1 and instance_count(game) == 359 and first.get_child_count() == 2, "Capture swaps one batch instance for one live falling rigid-body visual")
	check_rendered_batches(game, "Removing a batch slot keeps all other object transforms and indices correct")
	app.handle_back()
	var fall_position := first.position
	var count_before := game.consumed_count
	await settle()
	check(paused and game.hud.overlay.visible and first.position == fall_position and game.consumed_count == count_before, "Pause freezes movement, falling and consumption while menus remain functional")
	app.open_settings()
	app.settings.set_quality(1)
	app.settings.touch_sensitivity = 1.5
	app.settings.commit()
	check(paused and app.view == AppController.View.SETTINGS and is_equal_approx(root.scaling_3d_scale, 0.85) and game.sun.shadow_enabled and game.sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL, "Paused Settings switches Medium scale and basic shadows live")
	app.settings.set_quality(2)
	check(is_equal_approx(root.scaling_3d_scale, 1.0) and game.sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "High preset restores native resolution and two shadow splits")
	app.handle_back()
	check(app.view == AppController.View.GAME and paused and game.hud.visible and game.input_controller.touch_multiplier == 1.5, "Back from in-game Settings preserves paused state and applies sensitivity")
	app.handle_back()
	check(not paused, "Back while paused resumes gameplay")
	app.settings.diagnostics = true
	app.settings.commit()
	game.hud.update_stats(game.growth.radius, game.score, game.consumed_count, game.total_count)
	check(game.hud.fps_label.visible and "FPS" in game.hud.fps_label.text and "%" not in game.hud.fps_label.text and app.diagnostics.visible and app.diagnostics.is_processing(), "Enabling diagnostics shows standard FPS and existing diagnostic information without progress percentage")
	app.diagnostics._process(0.25)
	var diagnostic_before := app.diagnostics.updates
	app.diagnostics._process(0.25)
	check(app.diagnostics.updates == diagnostic_before + 1 and "ACTIVE PHYSICS" in app.diagnostics.text.text and "REMAINING" in app.diagnostics.text.text, "Optional diagnostics include requested counters at two Hz")
	app.settings.diagnostics = false
	app.settings.commit()
	var hidden_updates := app.diagnostics.updates
	var hidden_fps := game.hud.fps_label.text
	app.diagnostics._process(1.0)
	game.hud.update_stats(game.growth.radius, game.score, game.consumed_count, game.total_count)
	check(not game.hud.fps_label.visible and not app.diagnostics.visible and not app.diagnostics.is_processing() and app.diagnostics.updates == hidden_updates and game.hud.fps_label.text == hidden_fps and game.hud.header.visible and game.hud.hint.visible, "Disabling diagnostics hides all debug information and stops updates while gameplay HUD/tutorial remain")
	var old_id := game.get_instance_id()
	app.request_main_menu()
	check(app.confirmation.visible and app.game.get_instance_id() == old_id and paused, "Leaving an active game requests confirmation before discarding progress")
	app.handle_back()
	check(not app.confirmation.visible and app.game.get_instance_id() == old_id and paused, "Canceling leave preserves the same game state")
	app.request_main_menu()
	app.confirm_pending()
	await settle()
	check(app.view == AppController.View.MAIN and app.game == null and body_count() == 0 and not is_instance_valid(game) and not paused, "Confirmed return unloads world, bodies and gameplay resources")
	var baseline_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	for i in range(4):
		app.start_game()
		await settle()
		Engine.max_fps = 0
		app.show_main_menu()
		await settle()
	check(body_count() == 0 and int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) <= baseline_nodes + 2, "Repeated Play/Main Menu cycles do not retain gameplay nodes or bodies")
	app.start_game()
	await settle()
	old_id = app.game.get_instance_id()
	app.game.restart()
	await settle()
	check(app.game.get_instance_id() != old_id and app.game.score == 0 and body_count() == 360, "Restart replaces the game without duplicating the world")
	check(not app.settings.tutorial_completed and app.game.hud.hint.visible, "Restarting an unfinished level never marks the movement tutorial complete")
	# Complete maps through the reward path; physics completion itself is covered by test_runner.
	var prior_run := 0
	var prior_seed := app.game.config.world_seed
	var stable_nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - app.game.batches.groups.size()
	# Resource monitor counts cached resources; procedural batch count only normalizes nodes.
	var stable_resources := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var transitions_valid := true
	var completion_valid := true
	for level in range(1, 13):
		game = app.game
		for body: ConsumableObject in game.objects.get_children():
			game.on_consumed(body)
		if level == 1:
			var restored := AppSettings.new(SETTINGS_PATH)
			restored.load_settings()
			check(restored.tutorial_completed and not game.hud.hint.visible and not game.hud.footer_panel.visible, "First completion saves tutorial flag immediately and removes the empty footer")
		var earned := game.score
		completion_valid = completion_valid and game.completed and game.hud.next_button.visible and game.hud.restart_button.text == "Start Over" and "Level %d complete!" % level == game.hud.overlay_title.text and str(prior_run + earned) in game.hud.overlay_detail.text
		var previous: WeakRef = weakref(game)
		game.hud.next_button.pressed.emit()
		app.continue_run() # Repeated tap must not skip a level or retain another scene.
		await settle()
		Engine.max_fps = 0
		prior_run += earned
		transitions_valid = transitions_valid and previous.get_ref() == null and app.game.level_number == level + 1 and app.game.run_score_before == prior_run and app.game.score == 0 and app.game.consumed_count == 0 and is_equal_approx(app.game.hole.radius, app.game.config.initial_radius) and app.game.config.world_seed != prior_seed and not app.game.hud.hint.visible and body_count() == 360 and app.game.hud.level_label.text.begins_with("LEVEL %d " % (level + 1))
		prior_seed = app.game.config.world_seed
	check(completion_valid, "Completion shows level number, level/run scores and the three level actions")
	check(transitions_valid, "12 consecutive transitions (beyond ten) reset hole/level score, preserve run score and release each previous world")
	print("TRANSITION COUNTS nodes: ", stable_nodes, " -> ", int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - app.game.batches.groups.size(), "; resources: ", stable_resources, " -> ", int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), "; orphans: ", int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	check(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - app.game.batches.groups.size() <= stable_nodes + 2 and int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)) <= stable_resources + 2 and int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) == 0, "Repeated level transitions retain bounded node/resource counts and zero orphan nodes")
	for body: ConsumableObject in app.game.objects.get_children():
		app.game.on_consumed(body)
	app.game.hud.restart_button.pressed.emit()
	await settle()
	Engine.max_fps = 0
	check(app.game.level_number == 1 and app.game.run_score_before == 0 and app.game.score == 0 and app.game.config.world_seed != prior_seed, "Completion Start Over begins a random level one with a new run score")
	check(not app.game.hud.hint.visible and not app.game.hud.footer_panel.visible, "Start Over never restores completed movement instructions")
	for body: ConsumableObject in app.game.objects.get_children():
		app.game.on_consumed(body)
	app.game.hud.main_menu_requested.emit()
	await settle()
	check(app.game == null and body_count() == 0 and app.view == AppController.View.MAIN, "Completion Main Menu releases the current map")
	# Reload the application settings, then complete a non-one level as a new learner.
	app.settings = AppSettings.new(SETTINGS_PATH)
	app.settings.load_settings()
	app.settings.changed.connect(app.apply_settings)
	app.start_game()
	await settle()
	check(not app.game.hud.hint.visible and app.settings.tutorial_completed, "Fresh settings instance after returning to menu preserves completed tutorial")
	app.show_main_menu()
	app.settings.tutorial_completed = false # Test fixture: another first-ever player.
	app.settings.commit()
	app.load_level(7, 0)
	await settle()
	check(app.game.hud.hint.visible, "New learner still sees instructions on an arbitrary level number")
	for body: ConsumableObject in app.game.objects.get_children():
		app.game.on_consumed(body)
	check(app.settings.tutorial_completed and not app.game.hud.hint.visible, "Successful first-ever completion marks tutorial regardless of level number")
	app.show_main_menu()
	app.start_game()
	await settle()
	app.request_exit()
	check(app.confirmation.visible and not exit_called, "Exit Game requests confirmation during a session")
	app.confirm_pending()
	await settle()
	check(exit_called and app.game == null and body_count() == 0, "Confirmed exit releases the game before requesting application shutdown")
	exit_called = false
	app.show_main_menu()
	app.handle_back()
	await settle()
	check(exit_called, "Back on main menu requests application exit")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	var output := FileAccess.open("res://update-test-results.json", FileAccess.WRITE)
	output.store_string(JSON.stringify({"checks": checks, "skipped": skipped, "failures": failures, "results": results}, "  "))
	print("RESULT: %d update checks, %d failures, %d skipped" % [checks, failures, skipped])
	quit(0 if failures == 0 else 1)
