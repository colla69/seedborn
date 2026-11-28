## Turns a world seed into a planet. The same seed gives the same planet on every device.
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")

## The safe range for a player's first game.
const MILD_LEVEL_MIN := 1
const MILD_LEVEL_MAX := 3
const MILD_LIQUIDS: Array[String] = ["water", "ammonia", "methane"]

## The temperatures each liquid can exist at, so no story shows a frozen lava sea.
const LIQUID_TEMPERATURES := {
	"water": [1, 3],
	"ammonia": [0, 2],
	"methane": [0, 1],
	"molten_rock": [4, 4],
	"none": [Planet.LEVEL_MIN, Planet.LEVEL_MAX],
}


## Example: var planet = PlanetGenerator.generate(42, true)
## Mild softens the wild planet of the same seed, so both show one world.
static func generate(world_seed: int, mild: bool) -> Planet:
	var planet := _draw_wild(world_seed)
	if mild:
		_soften(planet)
	return planet


## The liquids from candidates that can exist at this temperature, in candidate order.
static func liquids_at(temperature: int, candidates: Array[String]) -> Array[String]:
	var fitting: Array[String] = []
	for liquid: String in candidates:
		var span: Array = LIQUID_TEMPERATURES[liquid]
		if temperature >= span[0] and temperature <= span[1]:
			fitting.append(liquid)
	return fitting


## The draw order below is part of every shared seed: append new draws, never reorder.
static func _draw_wild(world_seed: int) -> Planet:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "planet"))
	var planet := Planet.new()
	planet.temperature = rng.next_range(Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	planet.light = rng.next_range(Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	planet.gravity = rng.next_range(Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	planet.radiation = rng.next_range(Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	planet.atmosphere = rng.next_range(Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	planet.liquid = rng.pick(liquids_at(planet.temperature, Planet.LIQUIDS))
	planet.geology = _draw_geology(rng)
	return planet


## Makes no random draw, so the mild planet stays the wild one with its extremes cut off.
static func _soften(planet: Planet) -> void:
	for dial: String in Planet.LEVEL_DIALS:
		planet.set(dial, clampi(planet.get(dial), MILD_LEVEL_MIN, MILD_LEVEL_MAX))
	if not planet.liquid in MILD_LIQUIDS:
		planet.liquid = liquids_at(planet.temperature, MILD_LIQUIDS)[0]


static func _draw_geology(rng: SeedRng) -> Array[String]:
	var left: Array[String] = Planet.MATERIALS.duplicate()
	var count := rng.next_range(Planet.GEOLOGY_MIN, Planet.GEOLOGY_MAX)
	var chosen: Array[String] = []
	for i: int in count:
		chosen.append(left.pop_at(rng.next_int(left.size())))
	return chosen
