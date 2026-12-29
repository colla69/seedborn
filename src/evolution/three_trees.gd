## What the three trees of "Evolution: three trees" in research/concept.md hold besides the
## traits of the parts: the answers to the dangers, the lands and the dangers, as read from
## data/three_trees.json.
##
##   var answer: Dictionary = ThreeTrees.answer("cold", "body", 1)
##   var land: Dictionary = ThreeTrees.land("tundra")
extends RefCounted

const Conditions := preload("res://src/evolution/conditions.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")

## An answer raises its stat by ANSWER_PER_LEVEL for each level.
const ANSWER_PER_LEVEL := 2

const PATH := "res://data/three_trees.json"
const NO_DANGER := ""

static var _data: Dictionary = {}
static var _answers: Dictionary = {}
static var _answers_at: Dictionary = {}
static var _lands: Dictionary = {}
static var _danger_of_event: Dictionary = {}


static func answers() -> Array:
	return _loaded()["answers"]


static func lands() -> Array:
	return _loaded()["lands"]


static func dangers() -> Array:
	return _loaded()["dangers"]


## An answer, or for an id it does not know the trait of part_traits.gd.
static func trait_by_id(id: String) -> Dictionary:
	_loaded()
	if _answers.has(id):
		return _answers[id]
	return PartTraits.trait_by_id(id)


static func answer(danger: String, tree_id: String, level: int) -> Dictionary:
	_loaded()
	return _answers_at.get(_answer_key(danger, tree_id, level), {})


static func land(biome: String) -> Dictionary:
	_loaded()
	return _lands.get(biome, {})


## The danger an event of data/events.json brings, or NO_DANGER.
static func danger_of_event(event_id: String) -> String:
	_loaded()
	return _danger_of_event.get(event_id, NO_DANGER)


## What an answer does to the stats, as stat id to amount. A group holds every level up to
## its own, so each level adds ANSWER_PER_LEVEL.
static func stats(answer_id: String) -> Dictionary:
	return {trait_by_id(answer_id)["up"]: ANSWER_PER_LEVEL}


## Whether the planet meets what the answer itself needs.
static func can_grow(answer_id: String, dials: Dictionary) -> bool:
	return Conditions.meets(dials, trait_by_id(answer_id).get("planet", {}))


## Whether the answer changes no stat and gives no ability in the biome.
static func is_useless_in(answer_id: String, biome: String) -> bool:
	return trait_by_id(answer_id).get("useless_in", []).has(biome)


static func _answer_key(danger: String, tree_id: String, level: int) -> String:
	return "%s/%s/%d" % [danger, tree_id, level]


static func _loaded() -> Dictionary:
	if _data.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(data is Dictionary, "%s must hold answers, lands and dangers" % PATH)
		_data = data
		_index()
	return _data


static func _index() -> void:
	for entry: Dictionary in _data["answers"]:
		var level := int(entry["level"])
		var found := entry.duplicate()
		found["level"] = level
		_answers[entry["id"]] = found
		_answers_at[_answer_key(entry["danger"], entry["tree"], level)] = found
	for entry: Dictionary in _data["lands"]:
		_lands[entry["biome"]] = entry
	for entry: Dictionary in _data["dangers"]:
		for event_id: String in entry["events"]:
			_danger_of_event[event_id] = entry["id"]
