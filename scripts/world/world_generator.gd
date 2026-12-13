class_name WorldGenerator
extends RefCounted
## Seeded recipes remain reproducible for tests; gameplay selects a fresh seed per map.
static func new_seed(previous: int = -1) -> int:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var value := int(rng.randi())
	while value == previous:
		value = int(rng.randi())
	return value

static func recipes(config: GameConfig) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = config.world_seed
	var starter_phase := rng.randf_range(-PI, PI)
	var result: Array[Dictionary] = []
	var sizes: Array[float] = [0.5, 1.0, 1.65, 2.6, 3.8, 5.4]
	for i in range(config.object_count):
		var tier := mini(5, i * 6 / config.object_count)
		var kind := rng.randi_range(0, 4)
		var s := sizes[tier] * rng.randf_range(0.92, 1.04)
		var dimensions := Vector3(s, s, s)
		match kind:
			1: dimensions = Vector3(s, s * 0.65, s * 0.65)
			2: dimensions = Vector3.ONE * s * 0.9
			3: dimensions = Vector3(s * 0.8, s * 1.2, s * 0.8)
			4: dimensions = Vector3(s * 0.4, s * 2.2, s * 0.4)
		var grid := Vector2.ZERO
		# A small, immediately reachable group makes the first action discoverable.
		if i < 6:
			grid = Vector2.from_angle(starter_phase + i * TAU / 6.0) * rng.randf_range(2.3, 2.7)
		var volume := dimensions.x * dimensions.y * dimensions.z
		var footprint := Vector2(dimensions.x, dimensions.z).length() * 0.5
		if kind == 2:
			volume *= PI / 6.0
			footprint = dimensions.x * 0.5
		elif kind == 3:
			volume *= PI / 4.0
			footprint = dimensions.x * 0.5
		result.append({"id": i, "kind": kind, "tier": tier, "color": rng.randi_range(0, 5), "dimensions": dimensions,
			"position": Vector3(grid.x, dimensions.y * 0.5 + 0.025, grid.y),
			"volume": volume, "footprint": footprint, "yaw": rng.randf_range(-PI, PI)})
	# Pack bounding circles largest first: rotated boxes never overlap at spawn.
	# Reserve the starter cluster and keep tall pillars out of the initial camera view.
	# Volume-derived placement estimate only; it never restricts actual growth.
	var final_radius := radius_after_consuming(config, result)
	var packed: Array[Dictionary] = []
	for i in range(mini(6, result.size())):
		packed.append(result[i])
	var by_size := result.duplicate()
	by_size.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.footprint > b.footprint)
	for recipe in by_size:
		if int(recipe.id) < 6:
			continue
		# Leave a perimeter corridor where even the largest hole can center on a body.
		var limit := config.map_size * 0.5 - maxf(float(recipe.footprint), final_radius) - 0.4
		var placed := false
		for attempt in range(12000):
			var point := Vector2(rng.randf_range(-limit, limit), rng.randf_range(-limit, limit))
			var reserve := 12.5 if recipe.dimensions.y > 5.0 else 4.0
			if point.length() < reserve + float(recipe.footprint):
				continue
			var clear := true
			for other in packed:
				var other_point := Vector2(other.position.x, other.position.z)
				if point.distance_to(other_point) < float(recipe.footprint) + float(other.footprint) + 0.3:
					clear = false
					break
			if clear:
				recipe.position = Vector3(point.x, recipe.dimensions.y * 0.5 + 0.025, point.y)
				packed.append(recipe)
				placed = true
				break
		if not placed:
			# Never return an overlapping/unplaced body. Retry with a fresh random seed.
			var retry := config.duplicate() as GameConfig
			retry.world_seed = new_seed(config.world_seed)
			return recipes(retry)
	# Validate the complete growth path before exposing a map to gameplay.
	var ordered := result.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.footprint < b.footprint)
	var growth := GrowthSystem.new(config)
	for recipe in ordered:
		if float(recipe.footprint) + config.size_margin > growth.target_radius:
			var retry := config.duplicate() as GameConfig
			retry.world_seed = new_seed(config.world_seed)
			return recipes(retry)
		growth.add_volume(recipe.volume)
	return result

static func radius_after_consuming(config: GameConfig, objects: Array[Dictionary]) -> float:
	var growth := GrowthSystem.new(config)
	for recipe in objects:
		growth.add_volume(recipe.volume)
	return growth.target_radius
