## Planet dials for the tests of the part trees: a middle planet, one for every liquid,
## and one with each level dial at its lowest and its highest.
extends RefCounted

const Planet := preload("res://src/world/planet.gd")

const MIDDLE := 2


static func middle() -> Dictionary:
	var dials := {Planet.LIQUID_DIAL: "water", Planet.GEOLOGY_DIAL: Planet.MATERIALS.duplicate()}
	for dial: String in Planet.LEVEL_DIALS:
		dials[dial] = MIDDLE
	return dials


static func all() -> Array[Dictionary]:
	var found: Array[Dictionary] = [middle()]
	for liquid: String in Planet.LIQUIDS:
		var dials := middle()
		dials[Planet.LIQUID_DIAL] = liquid
		found.append(dials)
	for dial: String in Planet.LEVEL_DIALS:
		for level: int in [Planet.LEVEL_MIN, Planet.LEVEL_MAX]:
			var dials := middle()
			dials[dial] = level
			found.append(dials)
	return found
