class_name ObjectAppearance
extends RefCounted
## Visual-only theme data. No access to the world generator's random stream.
const SHADER = preload("res://shaders/object_atlas.gdshader")
var ATLAS: Texture2D
var POOLS: Array = []
var caps: Dictionary = {}
var cap_bounds := PackedVector4Array()
var mirror_sphere_longitude: bool
var tiles: Dictionary
var rng := RandomNumberGenerator.new()
var falling: Dictionary = {}

func _init(definition: Dictionary = {}) -> void:
	if definition.is_empty():
		definition = EnvironmentThemes.definition(EnvironmentThemes.DEFAULT)
	ATLAS = load(definition.atlas) as Texture2D
	tiles = definition.tiles
	mirror_sphere_longitude = definition.get("mirror_sphere_longitude", true)
	for shape: String in ["cube", "box", "sphere", "cylinder", "pillar"]:
		var pool: Array = []
		for variant: Variant in definition.shape_pools[shape]:
			if variant is Dictionary:
				pool.append(variant.side)
				caps[variant.side] = variant.cap
			else:
				pool.append(variant)
		POOLS.append(pool)
	var default_cap: String = definition.get("cylinder_cap", caps.values()[0] if not caps.is_empty() else "")
	cap_bounds.resize(32)
	for id: String in tiles:
		var cap := rectangle(caps.get(id, default_cap))
		cap_bounds[int(tiles[id].index)] = Vector4(cap.r, cap.g, cap.b, cap.a)
	rng.randomize()

func rectangle(id: String) -> Color:
	var tile: Dictionary = tiles[id]
	return Color(tile.uv_min_texel_center[0], tile.uv_min_texel_center[1], tile.uv_max_texel_center[0], tile.uv_max_texel_center[1])

func select_tile(kind: int) -> String:
	var pool: Array = POOLS[kind]
	return pool[rng.randi_range(0, pool.size() - 1)]

func make_material(geometry: int, rect: Color, batched: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("atlas", ATLAS)
	material.set_shader_parameter("geometry_type", geometry)
	material.set_shader_parameter("tile_rect", Vector4(rect.r, rect.g, rect.b, rect.a))
	material.set_shader_parameter("cap_bounds", cap_bounds)
	material.set_shader_parameter("mirror_sphere_longitude", mirror_sphere_longitude)
	var selected_cap := Vector4.ZERO
	for id: String in tiles:
		if rectangle(id).is_equal_approx(rect):
			selected_cap = cap_bounds[int(tiles[id].index)]
			break
	material.set_shader_parameter("cap_rect", selected_cap)
	var bounds := PackedVector4Array()
	bounds.resize(32)
	for id: String in tiles:
		var bound := rectangle(id)
		bounds[int(tiles[id].index)] = Vector4(bound.r, bound.g, bound.b, bound.a)
	material.set_shader_parameter("tile_bounds", bounds)
	material.set_shader_parameter("batched", batched)
	return material

func falling_material(kind: int, rect: Color) -> ShaderMaterial:
	var geometry := 1 if kind == 2 else (2 if kind == 3 else 0)
	var key := str(geometry) + str(rect)
	if not falling.has(key):
		falling[key] = make_material(geometry, rect, false)
	return falling[key]
