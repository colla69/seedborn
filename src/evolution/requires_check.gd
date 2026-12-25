## The problems in a "requires" object, as data/biomes.json writes them and conditions.gd
## reads them. A numeric dial takes "min" and "max", the liquid dial takes "in" with the
## liquids it allows, and the geology dial takes "any" with materials, of which the planet
## must be rich in at least one. The chemistry condition takes "any" with ids from
## data/chemistries.json, one of which life must be. "any_of" takes a non-empty list of
## such "requires" objects, of which one must be met.
##
##   var found := RequiresCheck.check("tundra", {"heat": {"max": 2}})  # [] when all is well
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")


## The problems in requires, each starting with label.
static func check(label: String, requires: Variant) -> Array[String]:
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
		found.append_array(check("%s any_of" % label, option))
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
