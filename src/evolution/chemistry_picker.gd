## Planet → what life is built from: the chemistries a planet allows, and the one life gets.
##
##   var planet := PlanetGenerator.generate(world_seed, true)
##   var chemistry := ChemistryPicker.chemistry(world_seed, planet)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

const DEFAULT_PATH := "res://data/chemistries.json"
## Life is always possible: a planet that fits no chemistry gets this one.
const FALLBACK_ID := "carbon"

static var _chemistries: Array


## Every chemistry whose requires the planet meets, in file order.
## Public so that the player can later choose among them instead of the seed.
static func possible_chemistries(planet: Planet) -> Array:
	var dials := planet.to_dict()
	return all_chemistries().filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
	)


## One possible chemistry, drawn by the seed, or carbon when none fits.
static func chemistry(world_seed: int, planet: Planet) -> Dictionary:
	var possible := possible_chemistries(planet)
	if possible.is_empty():
		return _by_id(FALLBACK_ID)
	var rng := SeedRng.new(SeedRng.derive(world_seed, "chemistry"))
	return rng.pick(possible)


static func all_chemistries() -> Array:
	if _chemistries.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DEFAULT_PATH))
		assert(data is Array, "%s must be a list of chemistries" % DEFAULT_PATH)
		_chemistries = data
	return _chemistries


static func _by_id(id: String) -> Dictionary:
	for entry: Dictionary in all_chemistries():
		if entry["id"] == id:
			return entry
	assert(false, "no chemistry %s in %s" % [id, DEFAULT_PATH])
	return {}
