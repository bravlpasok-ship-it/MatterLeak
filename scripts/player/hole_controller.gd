class_name HoleController
extends Node3D
var config: GameConfig
var velocity := Vector2.ZERO
var smoothed_direction := Vector2.ZERO
var previous_position := Vector3.ZERO
var radius: float = 0.6

func maximum_speed() -> float:
	var ratio := maxf(radius / maxf(config.initial_radius, 0.001), 1.0)
	return config.movement_speed * pow(ratio, config.movement_speed_exponent)

func move(direction: Vector2, delta: float) -> void:
	previous_position = position
	var before := velocity
	if direction.is_zero_approx():
		smoothed_direction = Vector2.ZERO
		velocity = velocity.move_toward(Vector2.ZERO, config.movement_deceleration * delta)
	else:
		smoothed_direction = smoothed_direction.lerp(direction.limit_length(), 1.0 - exp(-config.direction_smoothing * delta))
		velocity = velocity.move_toward(smoothed_direction * maximum_speed(), config.movement_acceleration * delta)
	# Trapezoidal integration keeps acceleration/deceleration distance consistent.
	var movement := (before + velocity) * (0.5 * delta)
	position.x += movement.x
	position.z += movement.y
	clamp_to_map()

func clamp_to_map() -> void:
	var limit := maxf(0.0, config.map_size * 0.5 - radius)
	position.x = clampf(position.x, -limit, limit)
	position.z = clampf(position.z, -limit, limit)
	if absf(position.x) >= limit:
		velocity.x = 0.0
	if absf(position.z) >= limit:
		velocity.y = 0.0
