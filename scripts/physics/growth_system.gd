class_name GrowthSystem
extends RefCounted
var config: GameConfig
var consumed_volume: float = 0.0
var radius: float
var target_radius: float

func _init(settings: GameConfig) -> void:
	config = settings
	radius = config.initial_radius
	target_radius = radius

func add_volume(volume: float) -> void:
	consumed_volume += maxf(volume, 0.0) * config.growth_multiplier
	target_radius = pow(pow(config.initial_radius, 3.0) + consumed_volume * config.growth_factor, 1.0 / 3.0)

func step(delta: float) -> void:
	radius = lerpf(radius, target_radius, 1.0 - exp(-config.growth_animation_speed * delta))
