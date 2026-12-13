class_name GameManager
extends Node3D
signal settings_requested
signal main_menu_requested
signal exit_requested
signal next_level_requested
signal restart_requested
@export var config: GameConfig
var active_theme_id: String = ""
var active_theme: Dictionary
var settings: AppSettings
var growth: GrowthSystem
var hole: HoleController
var input_controller: InputController
var consumption: ConsumptionSystem
var camera: CameraController
var hud: GameHUD
var ground_material: ShaderMaterial
var cavity: MeshInstance3D
var objects: Node3D
var batches: ObjectBatchRenderer
var sun: DirectionalLight3D
var previous_radius: float = 0.6
var last_visual_position := Vector3(INF, INF, INF)
var last_visual_radius: float = -1.0
var level_number: int = 1
var run_score_before: int = 0
var randomize_world: bool = true
var score: int = 0
var consumed_count: int = 0
var total_count: int = 0
var completed: bool = false
var rewarded_ids: Dictionary = {}
var hud_elapsed: float = 0.0

func _ready() -> void:
	if config == null:
		config = GameConfig.new()
	config = config.duplicate() as GameConfig
	if randomize_world:
		config.world_seed = WorldGenerator.new_seed()
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if settings == null:
		settings = AppSettings.new()
	if active_theme_id.is_empty():
		active_theme_id = EnvironmentThemes.choose(settings.environment_theme)
	active_theme = EnvironmentThemes.definition(active_theme_id)
	config.floor_texture = load(active_theme.floor_texture) as Texture2D
	growth = GrowthSystem.new(config)
	build_environment()
	settings.apply(get_viewport(), sun, config.shadows_enabled)
	hole = HoleController.new()
	hole.config = config
	hole.radius = growth.radius
	add_child(hole)
	input_controller = InputController.new()
	input_controller.config = config
	input_controller.touch_multiplier = settings.touch_sensitivity
	add_child(input_controller)
	consumption = ConsumptionSystem.new()
	consumption.config = config
	consumption.hole = hole
	consumption.consumed.connect(on_consumed)
	add_child(consumption)
	camera = CameraController.new()
	camera.config = config
	camera.fov = 55.0
	camera.far = 180.0
	add_child(camera)
	camera.make_current()
	camera.follow(hole.position, growth.radius, 1.0)
	build_objects()
	hud = GameHUD.new()
	hud.level_number = level_number
	hud.run_score_before = run_score_before
	hud.next_level_requested.connect(func() -> void: next_level_requested.emit())
	hud.restart_requested.connect(restart)
	hud.pause_requested.connect(toggle_pause)
	hud.settings_requested.connect(func() -> void: settings_requested.emit())
	hud.main_menu_requested.connect(func() -> void: main_menu_requested.emit())
	hud.exit_requested.connect(func() -> void: exit_requested.emit())
	add_child(hud)
	hud.apply_preferences(settings.diagnostics, settings.tutorial_completed)
	input_controller.is_ui_position = hud.blocks_pointer
	hud.update_stats(growth.radius, score, consumed_count, total_count)
	update_opening()

func build_objects() -> void:
	objects = Node3D.new()
	objects.name = "Objects"
	add_child(objects)
	batches = ObjectBatchRenderer.new(active_theme)
	batches.name = "InactiveBatches"
	add_child(batches)
	var palette: Array[Color] = [Color("ffd18c"), Color("f19778"), Color("9ccad8"), Color("c4b4e2"), Color("a9d39a"), Color("e4b978")]
	var materials: Array[StandardMaterial3D] = []
	for color in palette:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		materials.append(material)
	var data := WorldGenerator.recipes(config)
	total_count = data.size()
	for recipe in data:
		var body := ConsumableObject.new()
		body.name = "Shape_%03d" % int(recipe.id)
		body.configure(recipe, materials[int(recipe.color)], batches.mesh_for(int(recipe.kind)))
		objects.add_child(body)
		batches.register(body)
	batches.build()

func build_environment() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("233c40")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("d8e9e3")
	environment.ambient_light_energy = 0.45
	environment_node.environment = environment
	add_child(environment_node)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.light_color = Color("fff2db")
	sun.light_energy = 0.85
	sun.shadow_enabled = config.shadows_enabled
	sun.directional_shadow_max_distance = 65.0
	add_child(sun)
	var floor_body := StaticBody3D.new()
	floor_body.name = "Ground"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 2
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(config.map_size, 1.0, config.map_size)
	collider.shape = box
	collider.position.y = -0.5
	floor_body.add_child(collider)
	add_child(floor_body)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * config.map_size
	floor_mesh.mesh = plane
	ground_material = ShaderMaterial.new()
	ground_material.shader = preload("res://shaders/ground.gdshader")
	ground_material.set_shader_parameter("floor_albedo", config.floor_texture)
	ground_material.set_shader_parameter("floor_repeat_period", maxf(config.floor_repeat_period, 0.1))
	floor_mesh.material_override = ground_material
	add_child(floor_mesh)
	# Fixed primitive mesh: open top, deep shaded interior, no terrain rebuilding.
	cavity = MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.0
	cylinder.height = 6.0
	cylinder.radial_segments = 64
	cylinder.cap_top = false
	cylinder.cap_bottom = true
	cavity.mesh = cylinder
	var cavity_material := ShaderMaterial.new()
	cavity_material.shader = preload("res://shaders/cavity.gdshader")
	cavity.material_override = cavity_material
	cavity.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cavity)
	var boundary_material := ShaderMaterial.new()
	boundary_material.shader = preload("res://shaders/boundary.gdshader")
	for i in range(4):
		var edge := MeshInstance3D.new()
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(config.map_size, 6.2, 0.18) if i < 2 else Vector3(0.18, 6.2, config.map_size)
		edge.mesh = edge_mesh
		edge.material_override = boundary_material
		var side := (-1.0 if i % 2 == 0 else 1.0) * config.map_size * 0.5
		# Preserve rim top at +0.1; conceal the cavity down to -6.1. Visual only.
		edge.position = Vector3(0.0, -3.0, side) if i < 2 else Vector3(side, -3.0, 0.0)
		add_child(edge)

func _physics_process(delta: float) -> void:
	previous_radius = growth.radius
	growth.step(delta)
	hole.radius = growth.radius
	if completed:
		hole.previous_position = hole.position
		hole.clamp_to_map()
		return
	hole.move(input_controller.direction(), delta)
	consumption.step(delta)

func update_opening(visual_position: Vector3 = Vector3(INF, INF, INF), visual_radius: float = -1.0) -> void:
	if visual_radius < 0.0:
		visual_position = hole.position
		visual_radius = hole.radius
	if visual_position.is_equal_approx(last_visual_position) and is_equal_approx(visual_radius, last_visual_radius):
		return
	last_visual_position = visual_position
	last_visual_radius = visual_radius
	ground_material.set_shader_parameter("hole_center", Vector2(visual_position.x, visual_position.z))
	ground_material.set_shader_parameter("hole_radius", visual_radius)
	cavity.position = visual_position + Vector3(0.0, -3.0, 0.0)
	cavity.scale = Vector3(visual_radius, 1.0, visual_radius)

func _process(delta: float) -> void:
	var fraction := Engine.get_physics_interpolation_fraction()
	var visual_position := hole.previous_position.lerp(hole.position, fraction)
	var visual_radius := lerpf(previous_radius, growth.radius, fraction)
	camera.follow(visual_position, visual_radius, delta)
	update_opening(visual_position, visual_radius)
	hud_elapsed += delta
	if hud_elapsed >= 0.25:
		hud_elapsed = 0.0
		hud.update_stats(growth.radius, score, consumed_count, total_count)

func on_consumed(body: ConsumableObject) -> void:
	if rewarded_ids.has(body.object_id):
		return
	rewarded_ids[body.object_id] = true
	consumed_count += 1
	score += score_for_volume(body.volume)
	growth.add_volume(body.volume)
	if consumed_count == total_count:
		completed = true
		settings.mark_tutorial_completed()
		hud.apply_preferences(settings.diagnostics, settings.tutorial_completed)
		hole.velocity = Vector2.ZERO
		input_controller.reset()
		hud.update_stats(growth.radius, score, consumed_count, total_count)
		hud.show_status(false, true, score)
		Engine.max_fps = 30

static func score_for_volume(volume: float) -> int:
	return maxi(10, roundi(volume * 100.0))

func toggle_pause() -> void:
	if completed:
		return
	get_tree().paused = not get_tree().paused
	Engine.max_fps = 30 if get_tree().paused else settings.fps_limit
	input_controller.reset()
	hole.velocity = Vector2.ZERO
	hud.show_status(get_tree().paused, false, score)

func restart() -> void:
	if not restart_requested.get_connections().is_empty():
		restart_requested.emit()
		return
	get_tree().paused = false
	get_tree().reload_current_scene()

func apply_settings() -> void:
	settings.apply(get_viewport(), sun, config.shadows_enabled)
	input_controller.touch_multiplier = settings.touch_sensitivity
	if is_instance_valid(hud):
		hud.apply_preferences(settings.diagnostics, settings.tutorial_completed)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(hud) and not completed:
		if not get_tree().paused:
			toggle_pause()
