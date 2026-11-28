## Checks a "requires" object, as written in data/traits.json and data/chemistries.json,
## against a planet's dials from Planet.to_dict().
##
##   Conditions.meets(planet.to_dict(), {"light": {"min": 2}})
extends RefCounted

const Planet := preload("res://src/world/planet.gd")


static func meets(dials: Dictionary, requires: Dictionary) -> bool:
	for dial: String in requires:
		var condition: Dictionary = requires[dial]
		var value: Variant = dials[dial]
		if dial == Planet.LIQUID_DIAL:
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
