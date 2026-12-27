## The traits of the part trees in data/part_traits.json, by id: each names its tree and the
## parts of the animal it grows on, such as "front" and "back" for the limbs.
##
##   var found := PartTraits.trait_by_id("jumping_legs")
##   var places: Array = found["parts"]   # ["back"]
extends RefCounted

const PATH := "res://data/part_traits.json"
const LIMB_PARTS: Array[String] = ["front", "back"]

static var _traits: Dictionary = {}


## The trait of that id, or an empty dictionary when the file has none.
static func trait_by_id(id: String) -> Dictionary:
	_loaded()
	return _traits.get(id, {})


## Whether the trait of that id grows on the front or the back limbs.
static func is_limb(id: String) -> bool:
	for place: String in trait_by_id(id).get("parts", []):
		if LIMB_PARTS.has(place):
			return true
	return false


## The ids of every trait that grows on the part, in the order of the file.
static func on_part(part: String) -> Array[String]:
	_loaded()
	var ids: Array[String] = []
	for id: String in _traits:
		if (_traits[id]["parts"] as Array).has(part):
			ids.append(id)
	return ids


static func _loaded() -> void:
	if not _traits.is_empty():
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	assert(data is Dictionary, "%s must hold the traits" % PATH)
	for entry: Dictionary in (data as Dictionary)["traits"]:
		_traits[entry["id"]] = entry
