## The handmade planet events, loaded from data/events.json. An event's "requires" is
## checked against the planet, in the format of conditions.gd, and its "modifiers" change
## the level dials of the regions it hits for "duration" turns. A "regional" event hits
## "size" ({"min", "max"}) neighboring regions, only of its "biomes" when it lists them.
## A "global" event hits every region and has neither field. An optional "weight_by"
## makes the event more likely where one level dial of the planet is high: a dial name,
## such as "radiation", or {"dial": "temperature", "low": true} for where it is low.
##
##   var catalog := EventCatalog.load_file(EventCatalog.DEFAULT_PATH)
##   if not catalog.errors.is_empty(): push_error(catalog.errors[0])
extends RefCounted

const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const Planet := preload("res://src/world/planet.gd")
const WEIGHT_BY_FIELDS: Array[String] = ["dial", "low"]
const DEFAULT_PATH := "res://data/events.json"
const REGIONAL := "regional"
const GLOBAL := "global"
const TEXT_FIELDS: Array[String] = ["name", "description"]
const REGIONAL_FIELDS: Array[String] = ["biomes", "size"]

var events: Array[Dictionary] = []
var errors: Array[String] = []


static func load_file(path: String) -> RefCounted:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return _failed("cannot read %s" % path)
	var data: Variant = JSON.parse_string(text)
	if data == null:
		return _failed("%s is not valid JSON" % path)
	var biomes := BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH)
	if not biomes.errors.is_empty():
		return _failed("the biome catalog has errors: %s" % biomes.errors[0])
	var biome_ids: Array[String] = []
	for biome: Dictionary in biomes.biomes:
		biome_ids.append(biome["id"])
	return from_data(data, biome_ids)


## Builds a catalog from parsed JSON and records every problem in errors.
## biome_ids are the biomes an event may name.
static func from_data(data: Variant, biome_ids: Array[String]) -> RefCounted:
	var catalog: RefCounted = _new_catalog()
	if not data is Array:
		catalog.errors.append("the catalog must be a list of events")
		return catalog
	var seen_ids := {}
	for entry: Variant in data:
		if not entry is Dictionary:
			catalog.errors.append("an event must be an object, got %s" % entry)
			continue
		var event_errors := _check_event(entry, seen_ids, biome_ids)
		catalog.errors.append_array(event_errors)
		if event_errors.is_empty():
			catalog.events.append(entry)
		seen_ids[_id_of(entry)] = true
	return catalog


static func _failed(message: String) -> RefCounted:
	var catalog: RefCounted = _new_catalog()
	catalog.errors.append(message)
	return catalog


static func _id_of(entry: Dictionary) -> String:
	return str(entry.get("id", "")).strip_edges()


static func _check_event(
	entry: Dictionary, seen_ids: Dictionary, biome_ids: Array[String]
) -> Array[String]:
	var found: Array[String] = []
	var id := _id_of(entry)
	var label := id if not id.is_empty() else "an event without id"
	if id.is_empty():
		found.append("an event has an empty id")
	elif seen_ids.has(id):
		found.append("%s: the id is used twice" % label)
	for field: String in TEXT_FIELDS:
		if str(entry.get(field, "")).strip_edges().is_empty():
			found.append("%s: %s is empty" % [label, field])
	found.append_array(BiomeCatalog.check_planet_requires(label, entry.get("requires")))
	found.append_array(BiomeCatalog.check_modifiers(label, entry.get("modifiers")))
	if not _is_whole_number(entry.get("duration")) or entry.get("duration") < 1:
		found.append("%s: duration must be a whole number of turns, 1 or more" % label)
	if entry.has("weight_by"):
		found.append_array(_check_weight_by(label, entry["weight_by"]))
	var scope: Variant = entry.get("scope")
	if scope == REGIONAL:
		found.append_array(_check_regional(label, entry, biome_ids))
	elif scope == GLOBAL:
		for field: String in REGIONAL_FIELDS:
			if entry.has(field):
				found.append("%s: a global event has no %s" % [label, field])
	else:
		found.append("%s: scope must be %s or %s" % [label, REGIONAL, GLOBAL])
	return found


static func _check_regional(
	label: String, entry: Dictionary, biome_ids: Array[String]
) -> Array[String]:
	var found: Array[String] = []
	if entry.has("biomes"):
		found.append_array(_check_biomes(label, entry["biomes"], biome_ids))
	var size: Variant = entry.get("size")
	if (
		not size is Dictionary
		or not _is_whole_number(size.get("min"))
		or not _is_whole_number(size.get("max"))
		or size["min"] < 1
		or size["min"] > size["max"]
	):
		found.append("%s: size must be {min, max}, whole numbers with 1 <= min <= max" % label)
	return found


static func _check_biomes(
	label: String, biomes: Variant, biome_ids: Array[String]
) -> Array[String]:
	if not biomes is Array or biomes.is_empty():
		return ["%s: biomes must be a non-empty list of biome ids" % label]
	var found: Array[String] = []
	for biome: Variant in biomes:
		if not biome_ids.has(biome):
			found.append("%s: unknown biome %s" % [label, biome])
	return found


static func _check_weight_by(label: String, weight_by: Variant) -> Array[String]:
	var dial: Variant = weight_by
	if weight_by is Dictionary:
		for key: Variant in weight_by:
			if not WEIGHT_BY_FIELDS.has(key):
				return ["%s: weight_by takes only dial and low, got %s" % [label, key]]
		if weight_by.has("low") and not weight_by["low"] is bool:
			return ["%s: weight_by low must be true or false" % label]
		dial = weight_by.get("dial")
	if not dial is String or not Planet.LEVEL_DIALS.has(dial):
		return ["%s: unknown dial %s in weight_by" % [label, dial]]
	return []


## JSON gives every number as a float, so 2.0 counts and 2.5 does not.
static func _is_whole_number(value: Variant) -> bool:
	return (value is int or value is float) and int(value) == value


static func _new_catalog() -> RefCounted:
	# A script without class_name cannot name itself, so it loads its own file.
	return load("res://src/world/event_catalog.gd").new()
