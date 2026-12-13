class_name ConsumptionSystem
extends Node3D
signal consumed(body: ConsumableObject)
var config: GameConfig
var hole: HoleController
var active: Array[ConsumableObject] = []
var query := PhysicsShapeQueryParameters3D.new()
var query_shape := SphereShape3D.new()
var previous_hole_position := Vector3.ZERO
var last_query_position := Vector3(INF, INF, INF)
var last_query_radius: float = -1.0
var query_count: int = 0
var query_elapsed: float = 0.0

func _ready() -> void:
	query.shape = query_shape
	query.collision_mask = 2
	previous_hole_position = hole.position

func step(delta: float) -> void:
	# Only nearby sleeping bodies are inspected, rather than processing every object.
	# Idle refresh also handles a recently changed physics broadphase safely.
	query_elapsed += delta
	if query_elapsed >= 0.25 or hole.position.distance_squared_to(last_query_position) > 0.00000001 or absf(hole.radius - last_query_radius) > 0.00001:
		find_candidates()
	var movement := hole.position - previous_hole_position
	previous_hole_position = hole.position
	for i in range(active.size() - 1, -1, -1):
		var body := active[i]
		body.falling_time += delta
		# Carry captured bodies with the cavity so fast movement cannot expose them.
		body.position += movement
		var center := Vector3(hole.position.x, body.position.y, hole.position.z)
		body.position = body.position.lerp(center, 1.0 - exp(-3.0 * delta))
		# A fully buried top avoids vanishing tall pillars above the surface.
		if body.position.y + body.dimensions.length() * 0.5 < config.consumed_depth or body.falling_time >= config.stuck_timeout:
			finish(body)
			active.remove_at(i)

func invalidate_query() -> void:
	last_query_radius = -1.0

func find_candidates() -> void:
	query_count += 1
	query_elapsed = 0.0
	last_query_position = hole.position
	last_query_radius = hole.radius
	query_shape.radius = hole.radius + 0.15
	query.transform = Transform3D(Basis.IDENTITY, hole.position)
	for hit in get_world_3d().direct_space_state.intersect_shape(query, config.object_count):
		var body := hit.collider as ConsumableObject
		if body == null or not body.can_fit(hole.radius, config.size_margin):
			continue
		var distance := Vector2(body.position.x - hole.position.x, body.position.z - hole.position.z).length()
		# Whole footprint is inside the opening before losing support.
		if distance + body.footprint <= hole.radius - config.size_margin:
			if body.begin_fall():
				active.append(body)

func finish(body: ConsumableObject) -> bool:
	if body.state != ConsumableObject.State.FALLING:
		return false
	body.state = ConsumableObject.State.CONSUMED
	consumed.emit(body)
	body.queue_free()
	return true
