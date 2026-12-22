## The handmade traits that evolution picks from, loaded from data/traits.json.
## A trait's "requires" names planet dials: a numeric dial takes "min" and "max",
## the liquid dial takes "in" with the liquids it allows, and the geology dial takes
## "any" with materials, of which the planet must be rich in at least one. The chemistry
## condition takes "any" with ids from data/chemistries.json, one of which life must be.
## "any_of" takes a non-empty list of such "requires" objects, of which one must be met.
## A trait is a node of the skill tree: "tier" is one of TIERS, "after" lists the parents
## (one of them unlocks it, or all of them for a "fusion"), "excludes" the traits it
## closes while it is held, and "needs_region" the biomes from data/biomes.json of which the
## population must live in one. Tier 0 is the root without parents, the seed of life that
## every game starts with; SPARK_TIER holds only the Spark of Mind. "needs_kind" maps a
## kind to the number of active traits of that kind, of NEEDS_KIND_TIER or higher, that the
## species must hold.
##
## How evolution changes form, see src/game/forms.gd: a "fusion" has two parents of
## different kinds and takes the kind of its first. "step" is GROW (the default) or
## RESHAPE, and a reshape step names in "reshapes" the parent whose ability it replaces.
## "upkeep" is a whole number of at least 0, and 0 when missing.
##
##   var catalog := TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
##   if not catalog.errors.is_empty(): push_error(catalog.errors[0])
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const DEFAULT_PATH := "res://data/traits.json"
const BIOMES_PATH := "res://data/biomes.json"
const KINDS: Array[String] = ["origin", "sense", "body", "metabolism"]
## Tier 0 holds only the root of the tree, the seed of life.
const ROOT_TIER := 0
## The tier of the Spark of Mind alone, above the five tiers of evolution.
const SPARK_TIER := 6
const TIERS: Array[int] = [ROOT_TIER, 1, 2, 3, 4, 5, SPARK_TIER]
## The capstone of chapter 1, which every tree holds at SPARK_TIER: research/concept.md.
const SPARK_ID := "spark_of_mind"
const SPARK_NAME := "Spark of Mind"
const NEEDS_KIND := "needs_kind"
## The lowest tier of a trait that counts for "needs_kind".
const NEEDS_KIND_TIER := 3
const FUSION := "fusion"
const FUSION_PARENTS := 2
const STEP := "step"
const GROW := "grow"
const RESHAPE := "reshape"
const STEPS: Array[String] = [GROW, RESHAPE]
const RESHAPES := "reshapes"
const UPKEEP := "upkeep"
const LINK_FIELDS: Array[String] = ["after", "excludes", "needs_region", RESHAPES]
## The link fields that hold one id, not a list of ids.
const SINGLE_LINKS: Array[String] = [RESHAPES]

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
	catalog.errors.append_array(_check_links(catalog.traits))
	return catalog


## The tree problems that only show across traits: unknown ids, parents of a tier that is
## not lower, and an "excludes" that the other trait does not return.
static func _check_links(entries: Array[Dictionary]) -> Array[String]:
	var by_id := {}
	for entry: Dictionary in entries:
		by_id[entry["id"]] = entry
	var regions := _biome_ids()
	var found: Array[String] = []
	for entry: Dictionary in entries:
		var id: String = entry["id"]
		var tier := int(entry["tier"])
		var parents: Array = entry.get("after", [])
		if tier == ROOT_TIER and not parents.is_empty():
			found.append("%s: a tier %d trait cannot have parents" % [id, ROOT_TIER])
		elif tier > ROOT_TIER and parents.is_empty():
			found.append("%s: a tier %d trait needs a parent" % [id, tier])
		for parent: String in parents:
			if not by_id.has(parent):
				found.append("%s: unknown parent %s" % [id, parent])
			elif int(by_id[parent]["tier"]) >= tier:
				found.append("%s: parent %s is not of a lower tier" % [id, parent])
		if entry.get(FUSION, false) == true:
			found.append_array(_check_fusion(entry, by_id))
		for other: String in entry.get("excludes", []):
			if not by_id.has(other):
				found.append("%s: excludes unknown trait %s" % [id, other])
			elif not by_id[other].get("excludes", []).has(id):
				found.append("%s: excludes %s, but %s does not exclude it" % [id, other, other])
		for region: String in entry.get("needs_region", []):
			if not regions.has(region):
				found.append("%s: unknown region %s" % [id, region])
	return found


## A fusion needs exactly two parents of different kinds, and has the kind of the first.
static func _check_fusion(entry: Dictionary, by_id: Dictionary) -> Array[String]:
	var id: String = entry["id"]
	var parents: Array = entry.get("after", [])
	if parents.size() != FUSION_PARENTS:
		return ["%s: a fusion needs exactly %d parents" % [id, FUSION_PARENTS]]
	if not parents.all(func(parent: String) -> bool: return by_id.has(parent)):
		return []
	var first: String = by_id[parents[0]]["kind"]
	if first == by_id[parents[1]]["kind"]:
		return ["%s: a fusion needs parents of different kinds" % id]
	if entry["kind"] != first:
		return ["%s: a fusion has the kind of its first parent, %s" % [id, first]]
	return []


## Read from the file, because preloading biome_catalog.gd here would be circular.
static func _biome_ids() -> Array:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(BIOMES_PATH))
	if not data is Array:
		return []
	return data.map(func(entry: Dictionary) -> String: return str(entry.get("id", "")))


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
	if not _is_tier(entry.get("tier")):
		found.append("%s: tier must be one of %s" % [label, TIERS])
	for field: String in LINK_FIELDS:
		if SINGLE_LINKS.has(field):
			if not entry.get(field, "") is String:
				found.append("%s: %s must be an id" % [label, field])
		elif not _is_id_list(entry.get(field, [])):
			found.append("%s: %s must be a list of ids" % [label, field])
	found.append_array(_check_form(label, entry))
	return found


## step is GROW or RESHAPE; a reshape step, and only a reshape step, names in RESHAPES one
## of its parents. upkeep is a whole number of at least 0.
static func _check_form(label: String, entry: Dictionary) -> Array[String]:
	var found: Array[String] = []
	var step := str(entry.get(STEP, GROW))
	if not STEPS.has(step):
		found.append("%s: step must be one of %s" % [label, STEPS])
	if step == RESHAPE and not entry.get("after", []).has(entry.get(RESHAPES, "")):
		found.append("%s: a reshape step must reshape one of its parents" % label)
	elif step != RESHAPE and entry.has(RESHAPES):
		found.append("%s: only a reshape step reshapes a trait" % label)
	var upkeep: Variant = entry.get(UPKEEP, 0)
	if not ((upkeep is int or upkeep is float) and int(upkeep) == upkeep and upkeep >= 0):
		found.append("%s: upkeep must be a whole number of at least 0" % label)
	found.append_array(_check_needs_kind(label, entry.get(NEEDS_KIND, {})))
	return found


## needs_kind maps kinds of KINDS to whole numbers of at least 1.
static func _check_needs_kind(label: String, needs: Variant) -> Array[String]:
	if not needs is Dictionary:
		return ["%s: %s must be an object" % [label, NEEDS_KIND]]
	var found: Array[String] = []
	for kind: Variant in needs:
		var count: Variant = needs[kind]
		if not KINDS.has(kind):
			found.append("%s: %s has an unknown kind %s" % [label, NEEDS_KIND, kind])
		elif not ((count is int or count is float) and int(count) == count and count >= 1):
			found.append(
				"%s: %s %s must be a whole number of at least 1" % [label, NEEDS_KIND, kind]
			)
	return found


## JSON gives every number as a float, so 2.0 counts as tier 2 and 2.5 does not.
static func _is_tier(value: Variant) -> bool:
	return (value is int or value is float) and int(value) == value and TIERS.has(int(value))


static func _is_id_list(value: Variant) -> bool:
	return value is Array and value.all(func(item: Variant) -> bool: return item is String)


## The problems in a "requires" object, each starting with label. Biomes use it too.
static func check_requires(label: String, requires: Variant) -> Array[String]:
	if not requires is Dictionary:
		return ["%s: requires must be an object" % label]
	var found: Array[String] = []
	for dial: String in requires:
		if dial == Conditions.ANY_OF:
			found.append_array(_check_any_of(label, requires[dial]))
		else:
			found.append_array(_check_condition(label, dial, requires[dial]))
	return found


static func _check_any_of(label: String, options: Variant) -> Array[String]:
	if not options is Array or options.is_empty():
		return ["%s: any_of must be a non-empty list of requires objects" % label]
	var found: Array[String] = []
	for option: Variant in options:
		found.append_array(check_requires("%s any_of" % label, option))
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
