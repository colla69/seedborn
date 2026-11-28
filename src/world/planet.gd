## A planet's six dials, as made by planet_generator.gd. Plain data, no nodes.
extends RefCounted

const LEVEL_MIN := 0
const LEVEL_MAX := 4
const LEVEL_DIALS: Array[String] = ["temperature", "light", "gravity", "radiation", "atmosphere"]
const LIQUID_DIAL := "liquid"
const LIQUIDS: Array[String] = ["water", "ammonia", "none"]

var temperature: int
var light: int
var gravity: int
var radiation: int
var atmosphere: int
var liquid: String


func levels() -> Array[int]:
	var found: Array[int] = []
	for dial: String in LEVEL_DIALS:
		found.append(get(dial))
	return found


func to_dict() -> Dictionary:
	var dict := {}
	for dial: String in LEVEL_DIALS:
		dict[dial] = get(dial)
	dict[LIQUID_DIAL] = liquid
	return dict
