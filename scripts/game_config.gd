class_name GameConfig
extends Resource
## Balance and device settings. Default values are also serialized in default_config.tres.
@export var world_seed: int = 42817
@export_range(30, 400, 1) var object_count: int = 360
@export var map_size: float = 120.0
@export var initial_radius: float = 0.6
@export var movement_speed: float = 4.0 # Base speed at initial radius.
@export_range(0.01, 0.99) var movement_speed_exponent: float = 0.3
@export var movement_acceleration: float = 16.0
@export var movement_deceleration: float = 20.0
@export var direction_smoothing: float = 14.0
@export var growth_multiplier: float = 1.0
@export var growth_factor: float = 0.28
@export var growth_animation_speed: float = 5.0
@export var size_margin: float = 0.06
@export var consumed_depth: float = -4.5
@export var stuck_timeout: float = 7.0
@export var drag_dead_zone: float = 10.0
@export var drag_sensitivity: float = 75.0
@export var camera_distance: float = 11.0
@export var camera_growth_zoom: float = 3.4
@export var camera_smoothing: float = 6.0
@export var shadows_enabled: bool = true

@export_group("Floor appearance")
@export var floor_texture: Texture2D 
@export_range(0.1, 100.0) var floor_repeat_period: float = 5.0
