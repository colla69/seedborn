## The name of the player's species, made like a rival's name from the same word parts,
## and never the name of a rival of the same game. Plain data, no nodes.
##
##   var name := SpeciesName.of(world_seed, ["Quovex", "Kirlith"])
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const RivalGenerator := preload("res://src/world/rival_generator.gd")


## Has its own derive label, so the rivals' draws and names stay as they were.
static func of(world_seed: int, rival_names: Array[String]) -> String:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "species_name"))
	var starts := RivalGenerator.NAME_STARTS
	var ends := RivalGenerator.NAME_ENDS
	var candidate := ""
	while candidate.is_empty() or rival_names.has(candidate):
		candidate = starts[rng.next_int(starts.size())] + ends[rng.next_int(ends.size())]
	return candidate
