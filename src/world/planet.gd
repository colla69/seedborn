## A planet's six dials, as made by planet_generator.gd. Plain data, no nodes.
extends RefCounted

const LEVEL_MIN := 0
const LEVEL_MAX := 4
const LIQUIDS: Array[String] = ["water", "ammonia", "none"]

var temperature: int
var light: int
var gravity: int
var radiation: int
var atmosphere: int
var liquid: String


func levels() -> Array[int]:
	return [temperature, light, gravity, radiation, atmosphere]


func to_dict() -> Dictionary:
	return {
		"temperature": temperature,
		"light": light,
		"gravity": gravity,
		"radiation": radiation,
		"atmosphere": atmosphere,
		"liquid": liquid,
	}
