extends SceneTree
var output_path: String = "res://profile-results.json"
var game: Node3D
var samples: Array[Dictionary] = []
var preset: int = 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output_path = arg.trim_prefix("--output=")
		elif arg.begins_with("--preset="):
			preset = clampi(int(arg.trim_prefix("--preset=")), 0, 2)
	var path := "res://scenes/gameplay.tscn" if ResourceLoader.exists("res://scenes/gameplay.tscn") else "res://scenes/main.tscn"
	game = load(path).instantiate()
	root.add_child(game)
	current_scene = game
	var updated := game.has_method("apply_settings")
	if updated:
		game.get("settings").set("quality", preset)
		game.call("apply_settings")
	game.set_physics_process(false)
	game.set_process(false)
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for wide in [false, true]:
		game.camera.initialized = false
		game.camera.follow(Vector3.ZERO, 7.5 if wide else 0.6, 1.0)
		var warmup := Time.get_ticks_usec()
		while Time.get_ticks_usec() - warmup < 2000000:
			await process_frame
		var frame_ms: Array[float] = []
		var draws := 0.0
		var primitives := 0.0
		var physics_ms := 0.0
		var process_ms := 0.0
		var active := 0.0
		var start := Time.get_ticks_usec()
		var before := start
		while Time.get_ticks_usec() - start < 3000000:
			await process_frame
			var now := Time.get_ticks_usec()
			frame_ms.append((now - before) / 1000.0)
			before = now
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			active += Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS)
		frame_ms.sort()
		var count := frame_ms.size()
		var result := {"view": "wide" if wide else "near", "frames": count, "fps": count * 1000000.0 / (Time.get_ticks_usec() - start),
			"frame_ms_p50": frame_ms[count / 2], "frame_ms_p95": frame_ms[int(count * 0.95)], "draw_calls_mean": draws / count,
			"primitives_mean": primitives / count, "physics_ms_mean": physics_ms / count,
			"process_ms_mean": process_ms / count, "active_bodies_mean": active / count}
		samples.append(result)
		print(JSON.stringify(result))
	var file := FileAccess.open(output_path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"engine": Engine.get_version_info().string, "adapter": RenderingServer.get_video_adapter_name(), "resolution": root.size, "preset": ["Low", "Medium", "High"][preset] if updated else "v0.1.0 baseline", "scale": root.scaling_3d_scale, "uncapped": true, "warmup_seconds_per_view": 2, "sample_seconds_per_view": 3, "samples": samples}, "  "))
	quit()
