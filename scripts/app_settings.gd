class_name AppSettings
extends RefCounted
## Local preferences and one-time tutorial completion. No gameplay saves, network or third-party dependencies.
signal changed
const PRESET_NAMES: Array[String] = ["Low", "Medium", "High"]
const SCALES: Array[float] = [0.65, 0.85, 1.0]
var file_path: String
var quality: int = 0
var fps_limit: int = 30
var touch_sensitivity: float = 1.0
var diagnostics: bool = false
var tutorial_completed: bool = false
var environment_theme: String = EnvironmentThemes.DEFAULT
var default_shadow_filter: int = int(ProjectSettings.get_setting_with_override("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))

func _init(path: String = "user://settings.cfg") -> void:
	file_path = path

func load_settings() -> void:
	var file := ConfigFile.new()
	if file.load(file_path) != OK:
		return
	quality = clampi(int(file.get_value("graphics", "quality", 0)), 0, 2)
	fps_limit = int(file.get_value("graphics", "fps_limit", 30))
	if fps_limit != 30 and fps_limit != 60:
		fps_limit = 30
	touch_sensitivity = clampf(float(file.get_value("controls", "touch_sensitivity", 1.0)), 0.5, 2.0)
	diagnostics = bool(file.get_value("graphics", "diagnostics", false))
	tutorial_completed = bool(file.get_value("tutorial", "completed", false))
	environment_theme = EnvironmentThemes.normalize(str(file.get_value("appearance", "theme", EnvironmentThemes.DEFAULT)))

func save_settings() -> Error:
	var file := ConfigFile.new()
	file.set_value("graphics", "quality", quality)
	file.set_value("graphics", "fps_limit", fps_limit)
	file.set_value("graphics", "diagnostics", diagnostics)
	file.set_value("controls", "touch_sensitivity", touch_sensitivity)
	file.set_value("tutorial", "completed", tutorial_completed)
	file.set_value("appearance", "theme", EnvironmentThemes.normalize(environment_theme))
	return file.save(file_path)

func mark_tutorial_completed() -> void:
	if tutorial_completed:
		return
	tutorial_completed = true
	commit()

func set_quality(value: int) -> void:
	quality = clampi(value, 0, 2)
	fps_limit = 30 if quality == 0 else 60
	commit()

func commit() -> void:
	var result := save_settings()
	if result != OK:
		push_warning("Could not save local preferences (error %d)" % result)
	changed.emit()

func apply(viewport: Viewport, sun: DirectionalLight3D = null, allow_shadows: bool = true) -> void:
	Engine.max_fps = fps_limit
	# Godot 4.5.1 GLES3 supports bilinear 3D scaling; the 2D canvas stays native.
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = SCALES[quality]
	viewport.msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.use_taa = false
	if sun != null:
		sun.shadow_enabled = quality > 0 and allow_shadows
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if quality < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = 40.0 if quality < 2 else 65.0
	RenderingServer.directional_shadow_atlas_set_size(1024 if quality < 2 else 4096, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH if quality == 2 else default_shadow_filter)
