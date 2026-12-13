class_name CameraController
extends Camera3D
var config: GameConfig
var initialized: bool = false

func follow(target: Vector3, radius: float, delta: float) -> void:
	var distance := config.camera_distance + maxf(radius - config.initial_radius, 0.0) * config.camera_growth_zoom
	# Keep the entire larger opening inside the far plane without limiting zoom.
	far = maxf(180.0, distance + radius * 2.0)
	# Fixed 60-degree pitch; +Z points toward the lower edge of the viewport.
	var wanted := target + Vector3(0.0, sin(PI / 3.0), cos(PI / 3.0)) * distance
	position = position.lerp(wanted, 1.0 - exp(-config.camera_smoothing * delta)) if initialized else wanted
	rotation = Vector3(-PI / 3.0, 0.0, 0.0)
	initialized = true
