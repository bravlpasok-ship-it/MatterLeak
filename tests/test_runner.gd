extends SceneTree
## Dependency-free integration suite; a nonzero exit code means failure.
var failures: int = 0
var checks: int = 0
var results: Array[Dictionary] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	results.append({"test": description, "passed": condition})
	if not condition:
		failures += 1
		push_error("FAIL: " + description)
	else:
		print("PASS: " + description)

func load_game() -> GameManager:
	var scene := load("res://scenes/gameplay.tscn") as PackedScene
	var game := scene.instantiate() as GameManager
	game.settings = AppSettings.new("user://matterleak-gameplay-tests.cfg")
	game.randomize_world = false
	root.add_child(game)
	current_scene = game
	return game

func run() -> void:
	var config := GameConfig.new()
	var data := WorldGenerator.recipes(config)
	check(data.size() == 360, "Default map contains 360 objects")
	check(data == WorldGenerator.recipes(config), "Generation is deterministic")
	var separated := true
	for i in range(data.size()):
		for j in range(i):
			var a := Vector2(data[i].position.x, data[i].position.z)
			var b := Vector2(data[j].position.x, data[j].position.z)
			if a.distance_to(b) <= float(data[i].footprint) + float(data[j].footprint):
				separated = false
	check(separated, "Spawn footprints never overlap, including rotated boxes")
	config.world_seed += 1
	check(data != WorldGenerator.recipes(config), "Seed changes world layout")
	config.world_seed -= 1
	var simulated := GrowthSystem.new(config)
	var ordered := data.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.footprint < b.footprint)
	var reachable := true
	for recipe in ordered:
		if recipe.footprint + config.size_margin > simulated.target_radius:
			reachable = false
		simulated.add_volume(recipe.volume)
	check(reachable, "Every default object is reachable through progressive growth")
	# Multiple seeds catch balance failures caused by primitive size variation.
	var all_seeds_reachable := true
	var all_placements_valid := true
	var varied := false
	for seed_index in range(50):
		config.world_seed = seed_index
		var layout := WorldGenerator.recipes(config)
		all_placements_valid = all_placements_valid and layout.size() == config.object_count
		var final_radius := WorldGenerator.radius_after_consuming(config, layout)
		for i in range(layout.size()):
			var recipe: Dictionary = layout[i]
			var point := Vector2(recipe.position.x, recipe.position.z)
			var limit := config.map_size * 0.5 - final_radius
			all_placements_valid = all_placements_valid and absf(point.x) < limit and absf(point.y) < limit and recipe.color >= 0 and recipe.color < 6
			for j in range(i):
				var other := Vector2(layout[j].position.x, layout[j].position.z)
				all_placements_valid = all_placements_valid and point.distance_to(other) >= float(recipe.footprint) + float(layout[j].footprint)
		var changed := 0
		for i in range(layout.size()):
			if seed_index > 0 and (layout[i].kind != data[i].kind or layout[i].color != data[i].color):
				changed += 1
		varied = varied or changed > 100
		layout.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.footprint < b.footprint)
		var model := GrowthSystem.new(config)
		for recipe in layout:
			if recipe.footprint + config.size_margin > model.target_radius:
				all_seeds_reachable = false
			model.add_volume(recipe.volume)
	check(all_seeds_reachable, "Progression remains clearable across 50 seeds")
	check(all_placements_valid, "50 seeded maps contain 360 separated bodies inside reachable 120-unit boundaries")
	check(varied, "Primitive kinds and palette colors vary independently between seeds")
	config = GameConfig.new()
	var model := GrowthSystem.new(config)
	model.add_volume(2.0)
	var expected := pow(pow(config.initial_radius, 3.0) + 2.0 * config.growth_factor, 1.0 / 3.0)
	check(is_equal_approx(model.target_radius, expected), "Volume growth matches cube-root formula")
	var monotonic := true
	for i in range(100):
		var before := model.radius
		model.step(1.0 / 60.0)
		monotonic = monotonic and model.radius >= before and model.radius <= model.target_radius + 0.00001
	check(monotonic, "Radius interpolates monotonically without overshoot")
	model.add_volume(1e9)
	check(model.target_radius > 7.5 and is_equal_approx(model.target_radius, pow(pow(config.initial_radius, 3.0) + model.consumed_volume * config.growth_factor, 1.0 / 3.0)), "Growth follows uncapped cube-root formula beyond former limit")
	check(GameManager.score_for_volume(0.001) == 10 and GameManager.score_for_volume(1.25) == 125, "Score formula applies minimum reward and volume scaling")
	var game := load_game()
	Engine.max_fps = 0
	await physics_frame
	check(game.score == 0 and game.consumed_count == 0 and not game.completed and is_equal_approx(game.hole.radius, 0.6), "Initial game state")
	check(game.objects.get_child_count() == 360, "Main scene creates 360 rigid bodies")
	var start := game.hole.position
	for i in range(60):
		game.hole.move(Vector2.RIGHT, 1.0 / 60.0)
	check(game.hole.position.x > start.x + 3.0 and game.hole.position.x < start.x + 4.0, "Unified controller moves player with slower accelerated movement")
	for i in range(120):
		game.hole.move(Vector2.ZERO, 1.0 / 60.0)
	check(game.hole.velocity.is_zero_approx(), "Release decelerates to rest")
	game.hole.position = Vector3(100, 0, -100)
	game.hole.clamp_to_map()
	var limit := config.map_size * 0.5 - game.hole.radius
	check(is_equal_approx(game.hole.position.x, limit) and is_equal_approx(game.hole.position.z, -limit), "Hole stays inside map including radius")
	game.hole.position = Vector3.ZERO
	game.consumption.previous_hole_position = Vector3.ZERO
	var small := game.objects.get_child(0) as ConsumableObject
	var large := game.objects.get_child(359) as ConsumableObject
	check(small.can_fit(game.hole.radius, config.size_margin), "Small object is eligible initially")
	check(not large.can_fit(game.hole.radius, config.size_margin), "Large object cannot be consumed prematurely")
	# Oversized body centered on opening must remain supported for real physics frames.
	large.position = Vector3(0.0, large.dimensions.y * 0.5 + 0.025, 0.0)
	for i in range(20):
		await physics_frame
	check(large.state == ConsumableObject.State.SUPPORTED and large.position.y > 0.0 and large.collision_mask == 1 and large.freeze, "Oversized body retains frozen ground support above opening")
	large.position = Vector3(30.0, large.dimensions.y * 0.5, 30.0)
	small.position = Vector3(0.0, small.dimensions.y * 0.5 + 0.025, 0.0)
	game.consumption.invalidate_query()
	var saw_falling := false
	var saw_below_ground := false
	for i in range(240):
		await physics_frame
		if is_instance_valid(small):
			saw_falling = saw_falling or small.state == ConsumableObject.State.FALLING
			saw_below_ground = saw_below_ground or small.position.y < -0.5
		if game.consumed_count == 1:
			break
	check(saw_falling and saw_below_ground, "Eligible object visibly falls under gravity before removal")
	check(game.consumed_count == 1 and game.score == GameManager.score_for_volume(data[0].volume), "Physical consumption awards exact score once")
	check(game.growth.target_radius > config.initial_radius, "Consumption increases target radius")
	var duplicate := ConsumableObject.new()
	duplicate.object_id = 0
	duplicate.volume = data[0].volume
	var before_score := game.score
	game.on_consumed(duplicate)
	check(game.score == before_score and game.consumed_count == 1, "Duplicate rewards are rejected by stable ID")
	duplicate.free()
	var fallback := game.objects.get_child(1) as ConsumableObject
	fallback.begin_fall()
	fallback.gravity_scale = 0.0
	fallback.linear_velocity = Vector3.ZERO
	fallback.position = Vector3(0, 2, 0)
	fallback.falling_time = config.stuck_timeout
	game.consumption.active.append(fallback)
	game.consumption.step(0.01)
	check(game.consumed_count == 2, "Stuck consumption has a bounded timeout")
	check(not game.consumption.finish(fallback), "Consumption state cannot finish twice")
	game.toggle_pause()
	check(paused and game.hud.overlay.visible, "Pause displays overlay and freezes scene")
	game.toggle_pause()
	check(not paused, "Pause resumes through same action")
	# Real physics collection for all remaining objects validates complete-map playability.
	game.set_physics_process(false)
	var remaining: Array[ConsumableObject] = []
	for node in game.objects.get_children():
		if node is ConsumableObject and node.state == ConsumableObject.State.SUPPORTED:
			remaining.append(node)
	remaining.sort_custom(func(a: ConsumableObject, b: ConsumableObject) -> bool: return a.footprint < b.footprint)
	var physical_clear := true
	for body in remaining:
		if not is_instance_valid(body) or body.state != ConsumableObject.State.SUPPORTED:
			continue
		# Let growth settle, then relocate the hole; objects still fall using Godot physics.
		for i in range(100):
			game.growth.step(1.0 / 60.0)
		game.hole.radius = game.growth.radius
		game.hole.position = Vector3(body.position.x, 0.0, body.position.z)
		game.hole.clamp_to_map()
		game.consumption.previous_hole_position = game.hole.position
		var before_count := game.consumed_count
		for i in range(150):
			await physics_frame
			game.consumption.step(1.0 / 60.0)
			if not is_instance_valid(body) or body.state == ConsumableObject.State.CONSUMED:
				break
		if game.consumed_count == before_count:
			print("CLEAR BLOCKED id=", body.object_id, " footprint=", body.footprint, " radius=", game.hole.radius, " position=", body.position, " hole=", game.hole.position, " state=", body.state)
			physical_clear = false
			break
	check(physical_clear and game.consumed_count == game.total_count, "Full map clears via physical falling and progressive growth")
	check(game.completed and game.hud.overlay.visible and not game.hud.resume_button.visible, "Completion displays final score and restart")
	var expected_score := 0
	for recipe in data:
		expected_score += GameManager.score_for_volume(recipe.volume)
	check(game.score == expected_score, "Final score equals sum of all object rewards")
	game.restart()
	await process_frame
	await process_frame
	game = current_scene as GameManager
	check(game != null and game.score == 0 and game.consumed_count == 0 and game.objects.get_child_count() == 360 and not paused, "Restart reloads fresh map")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://matterleak-gameplay-tests.cfg"))
	var output := FileAccess.open("res://test-results.json", FileAccess.WRITE)
	output.store_string(JSON.stringify({"checks": checks, "failures": failures, "results": results}, "  "))
	output.close()
	print("RESULT: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
