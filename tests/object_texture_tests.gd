extends SceneTree
## Run with a real Compatibility renderer: custom MultiMesh data needs GPU storage.
var checks := 0
func _initialize() -> void:
	run.call_deferred()

func verify(condition: bool, description: String) -> void:
	if not condition:
		push_error(description)
		quit(1)
		return
	checks += 1
	print("PASS: ", description)

func run() -> void:
	var game := load("res://scenes/gameplay.tscn").instantiate() as GameManager
	game.randomize_world = false
	game.settings = AppSettings.new("user://object-texture-tests.cfg")
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var before := WorldGenerator.recipes(game.config)
	var theme := game.batches.theme
	verify(theme.ATLAS.get_width() == 2048 && theme.ATLAS.get_height() == 1024 && theme.ATLAS.get_image().has_mipmaps(), "Atlas dimensions and mipmaps")
	for pool: Array in theme.POOLS:
		for id: String in pool:
			verify(theme.tiles.has(id), "Metadata tile: " + id)
	for body: ConsumableObject in game.objects.get_children():
		var allowed := false
		for id: String in theme.POOLS[body.kind]:
			allowed = allowed || body.atlas_rect.is_equal_approx(theme.rectangle(id))
		assert(allowed)
	verify(before == WorldGenerator.recipes(game.config), "Visual selection preserves gameplay recipes/RNG")
	verify(game.objects.get_child_count() == 360, "Object count preserved")
	verify(game.batches.get_child_count() == game.batches.groups.size(), "No extra supported rendering nodes or variant batches")
	var group: Dictionary
	for candidate: Dictionary in game.batches.groups.values():
		if candidate.bodies.size() >= 2:
			group = candidate
			break
	var body := group.bodies[0] as ConsumableObject
	var swapped := group.bodies[-1] as ConsumableObject
	var rect := body.atlas_rect
	verify(body.begin_fall(), "Capture creates falling visual")
	var visual := body.get_child(1) as MeshInstance3D
	verify(visual.material_override == body.fall_material && visual.mesh == body.shared_mesh && visual.scale == body.dimensions, "Falling reuses appearance, mesh and dimensions")
	verify(body.fall_material.get_shader_parameter("tile_rect") == Vector4(rect.r, rect.g, rect.b, rect.a), "Falling tile equals supported tile")
	verify(int(group.multimesh.get_instance_custom_data(0).r) == swapped.atlas_index && swapped.batch_slot == 0, "Swap-last preserves tile data and slot")
	verify(group.multimesh.visible_instance_count == group.bodies.size(), "Detach visibility count")
	for quality in range(3):
		game.settings.quality = quality
		game.apply_settings()
		Engine.max_fps = 0
		await process_frame
		await RenderingServer.frame_post_draw
		verify(game.batches.materials[0].get_shader_parameter("atlas") == theme.ATLAS, "Atlas remains on preset " + str(quality))
	game.free()
	await process_frame
	game = load("res://scenes/gameplay.tscn").instantiate() as GameManager
	game.settings = AppSettings.new("user://object-texture-tests.cfg")
	root.add_child(game)
	verify(game.objects.get_child_count() == 360 && game.batches.theme != theme, "Regeneration creates only current map visual state")
	game.free()
	print("TEXTURE CHECKS: ", checks)
	quit()
