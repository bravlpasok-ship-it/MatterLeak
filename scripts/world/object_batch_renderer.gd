class_name ObjectBatchRenderer
extends Node3D
## Shared unit meshes; spatial batches keep engine frustum culling useful.
const CHUNK_SIZE: float = 16.0
var meshes: Array[Mesh] = []
var groups: Dictionary = {}
var theme: ObjectAppearance
var materials: Array[ShaderMaterial] = []
var pending: Array[ConsumableObject] = []

func _init(definition: Dictionary = {}) -> void:
	theme = ObjectAppearance.new(definition)
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 6
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.5
	cylinder.bottom_radius = 0.5
	cylinder.height = 1.0
	cylinder.radial_segments = 12
	meshes = [box, sphere, cylinder]
	for geometry in range(3):
		materials.append(theme.make_material(geometry, Color(), true))

func mesh_for(kind: int) -> Mesh:
	return meshes[1 if kind == 2 else (2 if kind == 3 else 0)]

func register(body: ConsumableObject) -> void:
	var tile := theme.select_tile(body.kind)
	var rect := theme.rectangle(tile)
	body.atlas_index = int(theme.tiles[tile].index)
	body.atlas_rect = rect
	body.fall_material = theme.falling_material(body.kind, rect)
	pending.append(body)

func build() -> void:
	for body in pending:
		var point := body.position
		var mesh_index := 1 if body.kind == 2 else (2 if body.kind == 3 else 0)
		var key := Vector3i(floori(point.x / CHUNK_SIZE), floori(point.z / CHUNK_SIZE), mesh_index)
		body.batch_key = key
		body.batch_renderer = self
		if not groups.has(key):
			groups[key] = {"bodies": [], "multimesh": null}
		groups[key].bodies.append(body)
	for key: Vector3i in groups:
		var group: Dictionary = groups[key]
		var bodies: Array = group.bodies
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.use_colors = true
		mesh.use_custom_data = true
		mesh.mesh = meshes[key.z]
		mesh.instance_count = bodies.size()
		var bounds := AABB()
		for i in range(bodies.size()):
			var body := bodies[i] as ConsumableObject
			body.batch_slot = i
			var pose := Transform3D(body.basis.scaled_local(body.dimensions), body.position)
			mesh.set_instance_transform(i, pose)
			mesh.set_instance_color(i, body.tint)
			mesh.set_instance_custom_data(i, Color(body.atlas_index, 0, 0, 1))
			var body_bounds := pose * mesh.mesh.get_aabb()
			bounds = body_bounds if i == 0 else bounds.merge(body_bounds)
		mesh.custom_aabb = bounds
		group.multimesh = mesh
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = mesh
		instance.material_override = materials[key.z]
		add_child(instance)
	pending.clear()

func detach(body: ConsumableObject) -> void:
	if body.batch_slot < 0:
		return
	var group: Dictionary = groups[body.batch_key]
	var bodies: Array = group.bodies
	var mesh := group.multimesh as MultiMesh
	var last := bodies.size() - 1
	var slot := body.batch_slot
	if slot != last:
		var swapped := bodies[last] as ConsumableObject
		bodies[slot] = swapped
		swapped.batch_slot = slot
		mesh.set_instance_transform(slot, mesh.get_instance_transform(last))
		mesh.set_instance_color(slot, mesh.get_instance_color(last))
		mesh.set_instance_custom_data(slot, mesh.get_instance_custom_data(last))
	bodies.pop_back()
	mesh.visible_instance_count = last
	body.batch_slot = -1
