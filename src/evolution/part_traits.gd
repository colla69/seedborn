## The traits of the parts of the animal, as read from data/part_traits.json: each with
## its tree, its parts, what it grows from, what it does, its stats and its abilities.
##
##   var coat: Dictionary = PartTraits.trait_by_id("woolly_coat")
##   var parts: Array = coat["parts"]  # ["skin"]
extends RefCounted

const PATH := "res://data/part_traits.json"

static var _traits: Dictionary = {}


## The trait of that id, or an empty Dictionary when there is none.
static func trait_by_id(id: String) -> Dictionary:
	if _traits.is_empty():
		_load()
	return _traits.get(id, {})


static func _load() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert(data is Dictionary, "%s must hold parts and traits" % PATH)
	for entry: Dictionary in data["traits"]:
		_traits[entry["id"]] = entry
