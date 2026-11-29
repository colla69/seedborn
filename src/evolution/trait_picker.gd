## Planet and life chemistry → what life can become: the catalog traits they allow,
## and the first three.
##
##   var planet := PlanetGenerator.generate(world_seed, true)
##   var chemistry := ChemistryPicker.chemistry(world_seed, planet)
##   var first := TraitPicker.starting_traits(world_seed, planet, chemistry["id"])
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

const STARTING_COUNT := 3
const STARTING_TIER := 1
const SENSE_KIND := "sense"

static var _catalog: RefCounted


## Every catalog trait whose requires the planet and the chemistry meet, in catalog order.
static func possible_traits(planet: Planet, chemistry_id: String) -> Array:
	var dials := planet.to_dict()
	dials[Conditions.CHEMISTRY_DIAL] = chemistry_id
	return _shipped_catalog().traits.filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
	)


## Three possible tier 1 traits, at least one of them a sense. A tier 1 trait has no
## parents, so these are tier 1 traits of the game's skill tree. The same seed gives the
## same three. The draw order below is part of every shared seed: append new draws, never
## reorder.
static func starting_traits(world_seed: int, planet: Planet, chemistry_id: String) -> Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "evolution"))
	var left := possible_traits(planet, chemistry_id).filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == STARTING_TIER
	)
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
