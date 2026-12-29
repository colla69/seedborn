## The traits that grow out of the parts of the animal, from data/part_traits.json, by
## "Evolution: three trees" in research/concept.md. Loaded once.
##
##   var fins := PartTraits.trait_by_id("fins")  # {"id", "name", "tree", "parts", "from", ...}
##   PartTraits.stats("fins")  # {"speed": 2, "fertility": 1, "strength": -1}
extends RefCounted

const PATH := "res://data/part_traits.json"
## The mark in "from" of a trait open to every animal.
const EVERYONE := "*"
## What a trait open to every animal does to its stats, and what every other trait does.
## The balance runs may change these four numbers.
const EVERYONE_UP := 2
const EVERYONE_DOWN := 1
const OTHER_UP := 4
const OTHER_DOWN := 1
const ALSO_RAISE := 1

const DEEP_CAVES := "deep_caves"
const LIGHT := "light"
const EYES := "eyes"
const FINDS_ITS_WAY_IN_THE_DARK := "dark"
## Wings and gliders are no use under a roof of rock.
const FLYING: Array[String] = ["glide", "fly_few", "fly_far"]
## The parts the creature's limbs grow on, drawn apart by the look's key "limbs".
const LIMB_PARTS: Array[String] = ["front", "back"]
## The name the player reads for each tree.
const TREE_NAMES := {"body": "Body", "senses": "Senses", "metabolism": "Metabolism"}

static var _data: Dictionary = {}
static var _by_id: Dictionary = {}
static var _tree_of_part: Dictionary = {}
static var _parts_of_tree: Dictionary = {}
static var _family_of: Dictionary = {}
static var _on_part: Dictionary = {}
static var _part_names: Dictionary = {}


## The trait with this id, or an empty Dictionary. Read it, do not change it.
static func trait_by_id(id: String) -> Dictionary:
	_loaded()
	return _by_id.get(id, {})


## Every trait, in the order of the data. Read it, do not change it.
static func all() -> Array:
	return _loaded()["traits"]


## The tree ids: body, senses and metabolism.
static func trees() -> Array[String]:
	_loaded()
	var ids: Array[String] = []
	ids.assign(_parts_of_tree.keys())
	return ids


## The part ids of the tree, in the order of the data.
static func parts_of(tree: String) -> Array[String]:
	_loaded()
	return _parts_of_tree.get(tree, [] as Array[String])


## The tree the part belongs to, or "".
static func tree_of(part: String) -> String:
	_loaded()
	return _tree_of_part.get(part, "")


## The name the player reads for the part, such as "Front limbs", or the id itself.
static func part_name(part: String) -> String:
	_loaded()
	return _part_names.get(part, part)


## The ids of the family in which a new trait takes the place of the old, or empty.
static func swap_family(id: String) -> Array:
	_loaded()
	return _family_of.get(id, [])


## Every swap family, each a list of ids.
static func swaps() -> Array:
	return _loaded()["swaps"]


## The plan's head start: {"first": ids open from the start, "more": ids open while it
## holds a trait of the Body tree}.
static func starts(plan: String) -> Dictionary:
	return _loaded()["plans"].get(plan, {})


## The traits that can grow on the part, in the order of the data.
static func on_part(part: String) -> Array:
	_loaded()
	return _on_part.get(part, [])


## The ids of the traits that can grow on the part, in the order of the data.
static func ids_on_part(part: String) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in on_part(part):
		ids.append(entry["id"])
	return ids


## Whether the trait grows on the front or the back limbs.
static func is_limb(id: String) -> bool:
	for place: String in trait_by_id(id).get("parts", []):
		if LIMB_PARTS.has(place):
			return true
	return false


## The parts that hold one trait at a time.
static func one_at_a_time() -> Array:
	return _loaded()["one_at_a_time"]


## The traits whose limb nothing from another part can change.
static func no_bridge_from() -> Array:
	return _loaded()["no_bridge_from"]


## What the trait does to the stats, as stat id to amount.
static func stats(id: String) -> Dictionary:
	var found := trait_by_id(id)
	var up := OTHER_UP
	var down := OTHER_DOWN
	if (found["from"] as Array).has(EVERYONE):
		up = EVERYONE_UP
		down = EVERYONE_DOWN
	var changes := {}
	changes[found["up"]] = up
	if found["also"] != "":
		changes[found["also"]] = changes.get(found["also"], 0) + ALSO_RAISE
	changes[found["down"]] = changes.get(found["down"], 0) - down
	return changes


## Whether the trait changes no stat and gives no ability in the biome. In the Deep Caves
## that is food that is only light, wings and gliders, and eyes that do not find their way
## in the dark.
static func is_useless_in(id: String, biome: String) -> bool:
	if biome != DEEP_CAVES:
		return false
	var found := trait_by_id(id)
	var abilities: Array = found["abilities"]
	if found.get("eats", []) == [LIGHT]:
		return true
	if FLYING.any(abilities.has):
		return true
	return (found["parts"] as Array).has(EYES) and not abilities.has(FINDS_ITS_WAY_IN_THE_DARK)


static func _loaded() -> Dictionary:
	if _data.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(data is Dictionary, "%s must hold parts, plans and traits" % PATH)
		_data = data
		_index()
	return _data


static func _index() -> void:
	for tree: Dictionary in _data["parts"]:
		var ids: Array[String] = []
		for part: Dictionary in tree["parts"]:
			ids.append(part["id"])
			_tree_of_part[part["id"]] = tree["tree"]
			_part_names[part["id"]] = part["name"]
			_on_part[part["id"]] = []
		_parts_of_tree[tree["tree"]] = ids
	for family: Array in _data["swaps"]:
		for id: String in family:
			_family_of[id] = family
	for entry: Dictionary in _data["traits"]:
		_by_id[entry["id"]] = entry
		for part: String in entry["parts"]:
			_on_part[part].append(entry)
