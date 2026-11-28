## Planet → what life can become: the catalog traits a planet allows, and the first three.
##
##   var planet := PlanetGenerator.generate(world_seed, true)
##   var first := TraitPicker.starting_traits(world_seed, planet)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Planet := preload("res://src/world/planet.gd")

const STARTING_COUNT := 3
const SENSE_KIND := "sense"

static var _catalog: RefCounted


## Every catalog trait whose requires the planet meets, in catalog order.
static func possible_traits(planet: Planet) -> Array:
	var dials := planet.to_dict()
	return _shipped_catalog().traits.filter(
		func(entry: Dictionary) -> bool: return _meets(dials, entry["requires"])
	)


## Three possible traits, at least one of them a sense. The same seed gives the same three.
## The draw order below is part of every shared seed: append new draws, never reorder.
static func starting_traits(world_seed: int, planet: Planet) -> Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "evolution"))
	var left := possible_traits(planet)
	var senses := left.filter(func(entry: Dictionary) -> bool: return entry["kind"] == SENSE_KIND)
	if senses.is_empty():
		return []
	var chosen: Array = [rng.pick(senses)]
	left.erase(chosen[0])
	while chosen.size() < STARTING_COUNT and not left.is_empty():
		chosen.append(left.pop_at(rng.next_int(left.size())))
	return chosen


static func _shipped_catalog() -> RefCounted:
	if _catalog == null:
		_catalog = TraitCatalog.load_file(TraitCatalog.DEFAULT_PATH)
		assert(_catalog.errors.is_empty(), str(_catalog.errors))
	return _catalog


static func _meets(dials: Dictionary, requires: Dictionary) -> bool:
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
