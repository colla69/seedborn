## A planet's seven dials, as made by planet_generator.gd. Plain data, no nodes.
extends RefCounted

const LEVEL_MIN := 0
const LEVEL_MAX := 4
const LEVEL_DIALS: Array[String] = ["temperature", "light", "gravity", "radiation", "atmosphere"]
const LIQUID_DIAL := "liquid"
const LIQUIDS: Array[String] = ["water", "ammonia", "methane", "molten_rock", "none"]
const GEOLOGY_DIAL := "geology"
const MATERIALS: Array[String] = ["carbon", "iron", "copper", "crystal", "silicon", "sulfur"]
const GEOLOGY_MIN := 2
const GEOLOGY_MAX := 3

var temperature: int
var light: int
var gravity: int
var radiation: int
var atmosphere: int
var liquid: String
## The 2–3 different materials the planet is rich in.
var geology: Array[String] = []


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
	dict[GEOLOGY_DIAL] = geology.duplicate()
	return dict
