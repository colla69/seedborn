## The handmade biomes that a planet's regions are made of, loaded from data/biomes.json.
## A biome's "requires" is checked against the planet, in the format of conditions.gd.
## Its "modifiers" add whole numbers to the planet's level dials in that region.
## Its "opened_by" lists the traits that let the species enter its regions: any one is enough.
## Its "parts" lists the trait parts that fit it, for the generated traits that open it.
## Its "line" is the one line that a tapped hex of the biome shows under its name.
##
##   var catalog := BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH)
##   if not catalog.errors.is_empty(): push_error(catalog.errors[0])
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const DEFAULT_PATH := "res://data/biomes.json"

var biomes: Array[Dictionary] = []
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
		catalog.errors.append("the catalog must be a list of biomes")
		return catalog
	var seen_ids := {}
	for entry: Variant in data:
		if not entry is Dictionary:
			catalog.errors.append("a biome must be an object, got %s" % entry)
			continue
		var biome_errors := _check_biome(entry, seen_ids)
		catalog.errors.append_array(biome_errors)
		if biome_errors.is_empty():
			catalog.biomes.append(entry)
		seen_ids[_id_of(entry)] = true
	return catalog


static func _failed(message: String) -> RefCounted:
	var catalog: RefCounted = _new_catalog()
	catalog.errors.append(message)
	return catalog


static func _id_of(entry: Dictionary) -> String:
	return str(entry.get("id", "")).strip_edges()


static func _check_biome(entry: Dictionary, seen_ids: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var id := _id_of(entry)
	var label := id if not id.is_empty() else "a biome without id"
	if id.is_empty():
		found.append("a biome has an empty id")
	elif seen_ids.has(id):
		found.append("%s: the id is used twice" % label)
	if str(entry.get("name", "")).strip_edges().is_empty():
		found.append("%s: name is empty" % label)
	if str(entry.get("line", "")).strip_edges().is_empty():
		found.append("%s: line is empty" % label)
	found.append_array(check_planet_requires(label, entry.get("requires")))
	found.append_array(check_modifiers(label, entry.get("modifiers")))
	found.append_array(_check_opened_by(label, entry.get("opened_by")))
	found.append_array(_check_parts(label, entry.get("parts")))
	return found


## A biome that no trait opens would stay closed for good, so the list must not be empty.
static func _check_opened_by(label: String, opened_by: Variant) -> Array[String]:
	if not opened_by is Array or opened_by.is_empty():
		return ["%s: opened_by must be a non-empty list of trait ids" % label]
	if not opened_by.all(func(id: Variant) -> bool: return id is String and not id.is_empty()):
		return ["%s: opened_by must hold only trait ids" % label]
	return []


## The trait parts that read right for a land, from the "parts" of data/trait_words.json.
## A generated trait that opens the biome takes one of them.
static func _check_parts(label: String, parts: Variant) -> Array[String]:
	if not parts is Array or parts.is_empty():
		return ["%s: parts must be a non-empty list of part ids" % label]
	if not parts.all(func(id: Variant) -> bool: return id is String and not id.is_empty()):
		return ["%s: parts must hold only part ids" % label]
	return []


## The problems in a "requires" that is checked against the planet alone, which has no
## life chemistry yet. Events use it too.
static func check_planet_requires(label: String, requires: Variant) -> Array[String]:
	var found: Array[String] = []
	if requires is Dictionary and requires.has(Conditions.CHEMISTRY_DIAL):
		found.append("%s: unknown dial %s" % [label, Conditions.CHEMISTRY_DIAL])
		requires = requires.duplicate()
		requires.erase(Conditions.CHEMISTRY_DIAL)
	if requires is Dictionary and requires.get(Conditions.ANY_OF) is Array:
		for option: Variant in requires[Conditions.ANY_OF]:
			if option is Dictionary and option.has(Conditions.CHEMISTRY_DIAL):
				found.append("%s any_of: unknown dial %s" % [label, Conditions.CHEMISTRY_DIAL])
	found.append_array(TraitCatalog.check_requires(label, requires))
	return found


## The problems in a "modifiers" object, each starting with label. Events use it too.
static func check_modifiers(label: String, modifiers: Variant) -> Array[String]:
	if not modifiers is Dictionary:
		return ["%s: modifiers must be an object" % label]
	var found: Array[String] = []
	for dial: String in modifiers:
		var change: Variant = modifiers[dial]
		if not Planet.LEVEL_DIALS.has(dial):
			found.append("%s: unknown dial %s in modifiers" % [label, dial])
		elif not (change is float or change is int) or change != floorf(change):
			found.append("%s: the %s modifier must be a whole number" % [label, dial])
	return found


static func _new_catalog() -> RefCounted:
	# A script without class_name cannot name itself, so it loads its own file.
	return load("res://src/world/biome_catalog.gd").new()
