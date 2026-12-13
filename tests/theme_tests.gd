extends "res://tests/update_tests.gd"
## Theme lifecycle checks; use the real Compatibility renderer for instance data.
const THEME_SETTINGS := "user://matterleak-theme-tests.cfg"

func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(THEME_SETTINGS))
	var settings := AppSettings.new(THEME_SETTINGS)
	settings.load_settings()
	check(settings.environment_theme == "research_facility", "Legacy/missing preference defaults to Research Facility")
	settings.environment_theme = "suburban_town"
	settings.tutorial_completed = true
	settings.touch_sensitivity = 1.35
	settings.quality = 2
	settings.save_settings()
	var restored := AppSettings.new(THEME_SETTINGS)
	restored.load_settings()
	check(restored.environment_theme == "suburban_town" and restored.tutorial_completed and is_equal_approx(restored.touch_sensitivity, 1.35) and restored.quality == 2, "Reload restores theme and existing preferences/tutorial")
	var file := ConfigFile.new()
	file.load(THEME_SETTINGS)
	file.set_value("appearance", "theme", "unavailable_theme")
	file.save(THEME_SETTINGS)
	restored.load_settings()
	check(restored.environment_theme == "research_facility" and restored.tutorial_completed, "Invalid saved theme falls back without losing tutorial")
	check(EnvironmentThemes.choose("random", "research_facility", ["research_facility"]) == "research_facility", "Single-theme random selection is safe")
	var frequencies: Dictionary = {}
	for id: String in EnvironmentThemes.REGISTERED:
		frequencies[id] = 0
	var prior := ""
	var valid := true
	var config := GameConfig.new()
	var recipes := WorldGenerator.recipes(config)
	for i in range(800):
		var selected := EnvironmentThemes.choose("random", prior)
		valid = valid and EnvironmentThemes.REGISTERED.has(selected) and selected != prior
		frequencies[selected] += 1
		prior = selected
	check(frequencies.values().min() > 0, "All eight registered themes participate in Random")
	print("RANDOM SAMPLE (not a probability proof): ", frequencies)
	check(valid and recipes == WorldGenerator.recipes(config), "Random excludes previous theme and preserves gameplay RNG")
	var app := load("res://scenes/main.tscn").instantiate() as AppController
	app.settings = AppSettings.new(THEME_SETTINGS)
	root.add_child(app)
	current_scene = app
	await settle()
	Engine.max_fps = 0
	var rf := EnvironmentThemes.definition("research_facility")
	var town := EnvironmentThemes.definition("suburban_town")
	check(not ResourceLoader.has_cached(rf.atlas) and not ResourceLoader.has_cached(town.atlas), "Menu/registry do not eagerly retain theme atlases")
	app.open_settings()
	check(app.theme_option.item_count == EnvironmentThemes.REGISTERED.size() + 1 and app.settings_stack.visible, "Main settings offers every registered theme and Random")
	app.close_settings()
	for id: String in EnvironmentThemes.REGISTERED:
		app.settings.environment_theme = id
		for level in range(3):
			app.load_level(level + 1, 0)
			await settle()
			Engine.max_fps = 0
			check(app.game.active_theme_id == id, "Fixed theme survives map regeneration: " + id)
		var game := app.game
		var theme := game.batches.theme
		check(game.config.floor_texture.resource_path == game.active_theme.floor_texture and theme.ATLAS.resource_path == game.active_theme.atlas, "Floor and atlas match active theme: " + id)
		check(theme.ATLAS.get_image().has_mipmaps() and game.config.floor_texture.get_image().has_mipmaps(), "Floor and atlas mipmaps: " + id)
		var pools_valid := true
		for body: ConsumableObject in game.objects.get_children():
			var allowed := false
			for tile: String in theme.POOLS[body.kind]:
				allowed = allowed or int(theme.tiles[tile].index) == body.atlas_index
			pools_valid = pools_valid and allowed
		check(pools_valid, "All five shapes use metadata pools: " + id)
		var caps_valid := true
		for side: String in theme.caps:
			var rect := theme.rectangle(theme.caps[side])
			caps_valid = caps_valid and theme.cap_bounds[int(theme.tiles[side].index)] == Vector4(rect.r, rect.g, rect.b, rect.a)
		check(caps_valid, "Cylinder cap pairings follow configuration: " + id)
		for quality in range(3):
			game.settings.quality = quality
			game.apply_settings()
			Engine.max_fps = 0
			await settle()
			check(game.batches.materials[2].get_shader_parameter("atlas") == theme.ATLAS, "Atlas preserved on preset %d: %s" % [quality,id])
		var group: Dictionary
		for candidate: Dictionary in game.batches.groups.values():
			if candidate.bodies.size() > 1:
				group = candidate
				break
		var body := group.bodies[0] as ConsumableObject
		var swapped := group.bodies[-1] as ConsumableObject
		var rect := body.atlas_rect
		body.begin_fall()
		check(int(group.multimesh.get_instance_custom_data(0).r) == swapped.atlas_index and swapped.batch_slot == 0, "Swap-last keeps per-instance tile: " + id)
		check(body.fall_material.get_shader_parameter("atlas") == theme.ATLAS and body.fall_material.get_shader_parameter("tile_rect") == Vector4(rect.r,rect.g,rect.b,rect.a), "Falling keeps atlas and variant: " + id)
		# Drop local strong references before checking previous-level ownership below.
		game = null
		theme = null
		group = {}
		body = null
		swapped = null
	var game_id := app.game.get_instance_id()
	var active := app.game.active_theme_id
	app.game.score = 123
	app.game.consumed_count = 1
	app.open_settings()
	var next_id := "research_facility" if active == "suburban_town" else "suburban_town"
	app.theme_option.item_selected.emit(app.theme_ids.find(next_id))
	app.close_settings()
	check(app.game.get_instance_id() == game_id and app.game.active_theme_id == active and app.game.score == 123 and app.game.consumed_count == 1 and paused, "Pause theme preference preserves active map/progress")
	app.restart_level()
	await settle()
	Engine.max_fps = 0
	check(app.game.active_theme_id == next_id and app.game.score == 0, "Pending preference applies on restart")
	app.settings.environment_theme = "random"
	var cleanup := true
	var alternating := true
	var counts: Array[int] = []
	for level in range(8):
		prior = app.game.active_theme_id
		var old_atlas: WeakRef = weakref(app.game.batches.theme.ATLAS)
		var old_floor: WeakRef = weakref(app.game.config.floor_texture)
		# Exercise the actual completion/Continue path, not a simulated theme switch.
		for body: ConsumableObject in app.game.objects.get_children():
			app.game.on_consumed(body)
		app.continue_run()
		await settle()
		await settle()
		Engine.max_fps = 0
		alternating = alternating and app.game.active_theme_id != prior and app.game.score == 0 and app.game.hole.radius == app.game.config.initial_radius
		cleanup = cleanup and old_atlas.get_ref() == null and old_floor.get_ref() == null
		counts.append(int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)))
	check(alternating, "Random avoids repeats through eight real Continue transitions and resets level state")
	check(cleanup, "Previous-theme atlas and floor released after transitions (WeakRef)")
	check(counts.max() - counts.min() <= 2, "Resource counts remain bounded across alternating themes")
	app.show_main_menu()
	await settle()
	var caches_clear := true
	for id: String in EnvironmentThemes.REGISTERED:
		var definition := EnvironmentThemes.definition(id)
		caches_clear = caches_clear and not ResourceLoader.has_cached(definition.atlas) and not ResourceLoader.has_cached(definition.floor_texture)
	check(caches_clear, "Unloading world clears all theme atlas/floor cache entries")
	app.open_settings()
	await settle()
	check(app.back_button.get_global_rect().end.y <= root.size.y, "Expanded settings fits reference viewport")
	app.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(THEME_SETTINGS))
	print("THEME RESULT: %d checks, %d failures; resource counts=%s" % [checks,failures,counts])
	quit(0 if failures == 0 else 1)
