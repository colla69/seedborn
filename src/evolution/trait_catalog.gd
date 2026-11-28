## The handmade traits that evolution picks from, loaded from data/traits.json.
## A trait's "requires" names planet dials: a numeric dial takes "min" and "max",
## the liquid dial takes "in" with the liquids it allows, and the geology dial takes
## "any" with materials, of which the planet must be rich in at least one. The chemistry
## condition takes "any" with ids from data/chemistries.json, one of which life must be.
##
##   var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
##   if not catalog.errors.is_empty(): push_error(catalog.errors[0])
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const DEFAULT_PATH := "res://data/traits.json"
const KINDS: Array[String] = ["sense", "body", "metabolism"]

var traits: Array[Dictionary] = []
var errors: Array[String] = []


static func load_file(path: String) -> RefCounted:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return _failed("cannot read %s" % path)
	var data: Variant = JSON.parse_string(text)
	if data == null:
		return _failed("%s is not valid JSON" % path)
	return from_data(data)


## Builds a catalog from parsed JSON and records every problem in errors.
static func from_data(data: Variant) -> RefCounted:
	var catalog: RefCounted = _new_catalog()
	if not data is Array:
		catalog.errors.append("the catalog must be a list of traits")
		return catalog
	var seen_ids := {}
	for entry: Dictionary in data:
		if not entry is Dictionary:
			catalog.errors.append("a trait must be an object, got %s" % entry)
			continue
		var trait_errors := _check_trait(entry, seen_ids)
		catalog.errors.append_array(trait_errors)
		if trait_errors.is_empty():
			catalog.traits.append(entry)
		seen_ids[_id_of(entry)] = true
	return catalog


static func all_dials() -> Array[String]:
	var dials: Array[String] = Planet.LEVEL_DIALS.duplicate()
	dials.append(Planet.LIQUID_DIAL)
	return dials


## The dials that at least one trait requires.
func used_dials() -> Array[String]:
	var used: Array[String] = []
	for entry: Dictionary in traits:
		for dial: String in entry["requires"]:
			if not used.has(dial):
				used.append(dial)
	return used


static func _failed(message: String) -> RefCounted:
	var catalog: RefCounted = _new_catalog()
	catalog.errors.append(message)
	return catalog


static func _id_of(entry: Dictionary) -> String:
	return str(entry.get("id", "")).strip_edges()


static func _check_trait(entry: Dictionary, seen_ids: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var id := _id_of(entry)
	var label := id if not id.is_empty() else "a trait without id"
	if id.is_empty():
		found.append("a trait has an empty id")
	elif seen_ids.has(id):
		found.append("%s: the id is used twice" % label)
	for field: String in ["name", "description"]:
		if str(entry.get(field, "")).strip_edges().is_empty():
			found.append("%s: %s is empty" % [label, field])
	if not KINDS.has(entry.get("kind")):
		found.append("%s: kind must be one of %s" % [label, KINDS])
	found.append_array(check_requires(label, entry.get("requires")))
	return found


## The problems in a "requires" object, each starting with label. Biomes use it too.
static func check_requires(label: String, requires: Variant) -> Array[String]:
	if not requires is Dictionary:
		return ["%s: requires must be an object" % label]
	var found: Array[String] = []
	for dial: String in requires:
		found.append_array(_check_condition(label, dial, requires[dial]))
	return found


static func _check_condition(label: String, dial: String, condition: Variant) -> Array[String]:
	if not condition is Dictionary or condition.is_empty():
		return ["%s: the %s condition must be a non-empty object" % [label, dial]]
	if Planet.LEVEL_DIALS.has(dial):
		return _check_numeric(label, dial, condition)
	if dial == Planet.LIQUID_DIAL:
		return _check_liquid(label, condition)
	if dial == Planet.GEOLOGY_DIAL:
		return _check_geology(label, condition)
	if dial == Conditions.CHEMISTRY_DIAL:
		return _check_chemistry(label, condition)
	return ["%s: unknown dial %s" % [label, dial]]


static func _check_numeric(label: String, dial: String, condition: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for key: String in condition:
		if key != "min" and key != "max":
			found.append("%s: %s takes min and max, not %s" % [label, dial, key])
		elif not (condition[key] is float or condition[key] is int):
			found.append("%s: %s %s must be a number" % [label, dial, key])
		elif condition[key] < Planet.LEVEL_MIN or condition[key] > Planet.LEVEL_MAX:
			found.append(
				(
					"%s: %s %s must be between %d and %d"
					% [label, dial, key, Planet.LEVEL_MIN, Planet.LEVEL_MAX]
				)
			)
	if (
		found.is_empty()
		and condition.has("min")
		and condition.has("max")
		and condition["min"] > condition["max"]
	):
		found.append("%s: %s min is above max, so the trait can never appear" % [label, dial])
	return found


static func _check_liquid(label: String, condition: Dictionary) -> Array[String]:
	var allowed: Variant = condition.get("in")
	if condition.size() != 1 or not allowed is Array or allowed.is_empty():
		return ['%s: liquid takes only "in" with a list of liquids' % label]
	var found: Array[String] = []
	for liquid: String in allowed:
		if not Planet.LIQUIDS.has(liquid):
			found.append("%s: unknown liquid %s" % [label, liquid])
	return found


static func _check_geology(label: String, condition: Dictionary) -> Array[String]:
	var wanted: Variant = condition.get("any")
	if condition.size() != 1 or not wanted is Array or wanted.is_empty():
		return ['%s: geology takes only "any" with a list of materials' % label]
	var found: Array[String] = []
	for material: String in wanted:
		if not Planet.MATERIALS.has(material):
			found.append("%s: unknown material %s" % [label, material])
	return found


static func _check_chemistry(label: String, condition: Dictionary) -> Array[String]:
	var wanted: Variant = condition.get("any")
	if condition.size() != 1 or not wanted is Array or wanted.is_empty():
		return ['%s: chemistry takes only "any" with a list of chemistries' % label]
	var known := ChemistryPicker.all_chemistries().map(
		func(entry: Dictionary) -> String: return entry["id"]
	)
	var found: Array[String] = []
	for chemistry: String in wanted:
		if not known.has(chemistry):
			found.append("%s: unknown chemistry %s" % [label, chemistry])
	return found


static func _new_catalog() -> RefCounted:
	# A script without class_name cannot name itself, so it loads its own file.
	return load("res://src/evolution/trait_catalog.gd").new()
