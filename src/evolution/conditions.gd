## Checks a "requires" object, as written in data/chemistries.json, data/biomes.json and
## data/events.json, against a planet's dials from Planet.to_dict(). A "requires" can also
## name a life chemistry: then the dials also carry the chemistry id under CHEMISTRY_DIAL. The key
## ANY_OF holds a list of "requires" objects, of which at least one must be met. The
## other keys beside it must all be met as before.
##
##   Conditions.meets(planet.to_dict(), {"light": {"min": 2}})
extends RefCounted

const Planet := preload("res://src/world/planet.gd")

const CHEMISTRY_DIAL := "chemistry"
const ANY_OF := "any_of"


static func meets(dials: Dictionary, requires: Dictionary) -> bool:
	for dial: String in requires:
		if dial == ANY_OF:
			var options: Array = requires[dial]
			if not options.any(func(option: Dictionary) -> bool: return meets(dials, option)):
				return false
			continue
		var condition: Dictionary = requires[dial]
		var value: Variant = dials[dial]
		if dial == CHEMISTRY_DIAL:
			if not condition["any"].has(value):
				return false
		elif dial == Planet.LIQUID_DIAL:
			if not condition["in"].has(value):
				return false
		elif dial == Planet.GEOLOGY_DIAL:
			if not condition["any"].any(func(material: String) -> bool: return value.has(material)):
				return false
		elif (
			value < condition.get("min", Planet.LEVEL_MIN)
			or value > condition.get("max", Planet.LEVEL_MAX)
		):
			return false
	return true
