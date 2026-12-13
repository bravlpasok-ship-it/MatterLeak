class_name EnvironmentThemes
extends RefCounted
## Registry contains paths/names only; textures belong to the active world.
const DEFAULT := "research_facility"
const RANDOM := "random"
const REGISTERED := {
	"research_facility": {"name": "Research Facility", "config": "res://resources/themes/research_facility.json"},
	"suburban_town": {"name": "Suburban Town", "config": "res://resources/themes/suburban_town.json"},
	"candy_kingdom": {"name": "Candy Kingdom", "config": "res://resources/themes/candy_kingdom.json"},
	"nuclear_bunker": {"name": "Nuclear Bunker", "config": "res://resources/themes/nuclear_bunker.json"},
	"rust_valley": {"name": "Rust Valley", "config": "res://resources/themes/rust_valley.json"},
	"corrupted_memory": {"name": "Corrupted Memory", "config": "res://resources/themes/corrupted_memory.json"},
	"liminal_space": {"name": "Liminal Space", "config": "res://resources/themes/liminal_space.json"},
	"cat_paradise": {"name": "Cat Paradise", "config": "res://resources/themes/cat_paradise.json"}
}

static func normalize(preference: String) -> String:
	return preference if preference == RANDOM or REGISTERED.has(preference) else DEFAULT

static func choose(preference: String, previous: String = "", available: Array = []) -> String:
	preference = normalize(preference)
	if preference != RANDOM:
		return preference
	var candidates: Array = REGISTERED.keys() if available.is_empty() else available.duplicate()
	if candidates.size() > 1:
		candidates.erase(previous)
	if candidates.is_empty():
		return DEFAULT
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return candidates[rng.randi_range(0, candidates.size() - 1)]

static func definition(id: String) -> Dictionary:
	id = id if REGISTERED.has(id) else DEFAULT
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REGISTERED[id].config))
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(data.metadata))
	data.tiles = metadata.tiles
	if not data.has("shape_pools"):
		data.shape_pools = metadata.shape_pools
	return data
