class_name GameDiagnostics
extends CanvasLayer
var game: GameManager
var settings: AppSettings
var text: Label
var interval: float = 0.0
var frames: int = 0
var recent_seconds: Array[float] = []
var recent_frames: Array[int] = []
var updates: int = 0

func _ready() -> void:
	layer = 5
	visible = settings.diagnostics
	set_process(settings.diagnostics)
	text = Label.new()
	text.position = Vector2(26, 138)
	text.add_theme_font_size_override("font_size", 17)
	text.add_theme_color_override("font_color", Color("f1f5ed"))
	text.add_theme_color_override("font_shadow_color", Color.BLACK)
	text.add_theme_constant_override("shadow_offset_x", 1)
	text.add_theme_constant_override("shadow_offset_y", 1)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(text)

func _process(delta: float) -> void:
	visible = settings.diagnostics
	if not visible:
		return
	interval += delta
	frames += 1
	if interval < 0.5:
		return
	recent_seconds.append(interval)
	recent_frames.append(frames)
	if recent_frames.size() > 4:
		recent_frames.pop_front()
		recent_seconds.pop_front()
	var seconds := 0.0
	var count := 0
	for i in range(recent_frames.size()):
		seconds += recent_seconds[i]
		count += recent_frames[i]
	var average := count / maxf(seconds, 0.001)
	text.text = "FPS %d  |  AVG %.1f  |  FRAME ~%.1f ms\nACTIVE PHYSICS %d  |  FALLING %d  |  REMAINING %d\n%s  |  3D %.0f%%  |  %d FPS LIMIT" % [Engine.get_frames_per_second(), average, 1000.0 / maxf(average, 1.0), int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)), game.consumption.active.size(), game.total_count - game.consumed_count, AppSettings.PRESET_NAMES[settings.quality], AppSettings.SCALES[settings.quality] * 100.0, settings.fps_limit]
	interval = 0.0
	frames = 0
	updates += 1
