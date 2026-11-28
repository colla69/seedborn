## Turns a world seed into a planet. The same seed gives the same planet on every device.
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")

## The safe range for a player's first game.
const MILD_LEVEL_MIN := 1
const MILD_LEVEL_MAX := 3
const MILD_LIQUIDS: Array[String] = ["water", "ammonia"]


## Example: var planet = PlanetGenerator.generate(42, true)
## The draw order below is part of every shared seed: append new draws, never reorder.
static func generate(world_seed: int, mild: bool) -> Planet:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "planet"))
	var low := MILD_LEVEL_MIN if mild else Planet.LEVEL_MIN
	var high := MILD_LEVEL_MAX if mild else Planet.LEVEL_MAX
	var planet := Planet.new()
	planet.temperature = rng.next_range(low, high)
	planet.light = rng.next_range(low, high)
	planet.gravity = rng.next_range(low, high)
	planet.radiation = rng.next_range(low, high)
	planet.atmosphere = rng.next_range(low, high)
	planet.liquid = rng.pick(MILD_LIQUIDS if mild else Planet.LIQUIDS)
	return planet
