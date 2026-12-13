class_name ConsumableObject
extends RigidBody3D
enum State { SUPPORTED, FALLING, CONSUMED }
var object_id: int
var volume: float
var footprint: float
var dimensions: Vector3
var state: State = State.SUPPORTED
var falling_time: float = 0.0
var kind: int
var tint: Color
var atlas_rect := Color()
var atlas_index: int
var shared_mesh: Mesh
var fall_material: Material
var batch_renderer: ObjectBatchRenderer
var batch_key := Vector3i.ZERO
var batch_slot: int = -1

func configure(recipe: Dictionary, material: Material, mesh: Mesh) -> void:
	object_id = recipe.id
	volume = recipe.volume
	footprint = recipe.footprint
	dimensions = recipe.dimensions
	kind = int(recipe.kind)
	shared_mesh = mesh
	fall_material = material
	tint = (material as StandardMaterial3D).albedo_color
	position = recipe.position
	rotation.y = recipe.yaw
	collision_layer = 2
	collision_mask = 1
	mass = clampf(volume, 0.1, 30.0)
	can_sleep = true
	continuous_cd = false
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	var shape := CollisionShape3D.new()
	match int(recipe.kind):
		2:
			var collider := SphereShape3D.new()
			collider.radius = dimensions.x * 0.5
			shape.shape = collider
		3:
			var collider := CylinderShape3D.new()
			collider.radius = dimensions.x * 0.5
			collider.height = dimensions.y
			shape.shape = collider
		_:
			var collider := BoxShape3D.new()
			collider.size = dimensions
			shape.shape = collider
	add_child(shape)
	# Frozen static proxies remain queryable; no dynamics until actual capture.
	sleeping = true

func can_fit(radius: float, margin: float) -> bool:
	return state == State.SUPPORTED and footprint + margin <= radius

func begin_fall() -> bool:
	if state != State.SUPPORTED:
		return false
	state = State.FALLING
	if batch_renderer != null:
		batch_renderer.detach(self)
	var visual := MeshInstance3D.new()
	visual.mesh = shared_mesh
	visual.material_override = fall_material
	visual.scale = dimensions
	add_child(visual)
	# Remove support ONLY for this body; also prevent piles blocking the cavity.
	collision_mask = 0
	collision_layer = 0
	freeze = false
	sleeping = false
	linear_velocity = Vector3(0.0, -0.65, 0.0)
	angular_velocity = Vector3(0.7, 0.25, -0.55)
	return true
