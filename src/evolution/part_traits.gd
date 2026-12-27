## The traits of the part trees, as read from data/part_traits.json: each trait by its id,
## with the parts of the animal it grows on, and the groups of traits that replace each other.
##
##   var found := PartTraits.trait_by_id("night_eyes")
##   var eyes: bool = found.get("parts", []).has("eyes")
extends RefCounted

const PATH := "res://data/part_traits.json"

static var _data: Dictionary = {}
static var _traits: Dictionary = {}


## The trait of that id, or an empty Dictionary when the file has none.
static func trait_by_id(id: String) -> Dictionary:
	_loaded()
	return _traits.get(id, {})


## The groups of trait ids of which a creature holds one at a time: a new one replaces the old.
static func swaps() -> Array:
	return _loaded()["swaps"]


## The parts of the animal the trait of that id grows on, empty when the file has none.
static func parts_of(id: String) -> Array:
	return trait_by_id(id).get("parts", [])


static func _loaded() -> Dictionary:
	if _data.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(data is Dictionary, "%s must hold parts, swaps and traits" % PATH)
		_data = data
		for entry: Dictionary in _data["traits"]:
			_traits[entry["id"]] = entry
	return _data
