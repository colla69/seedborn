## The new creature of one group in a game on the three trees, for CreatureView.show_creature():
## the path traits of the species, the answers of the group in its biome, the seed's body
## plan and proportions, the skin from the planet and the ground and sky from the biome.
##
##   if GroupCreature.is_new(game):
##       view.show_creature(GroupCreature.of(game, GroupCreature.shown_biome(game)))
extends RefCounted

const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")


## Whether game draws the new creature: a game on the three trees.
static func is_new(game: RefCounted) -> bool:
	return game.three != null


## The creature of the group in biome, ready for CreatureVolume.draw().
static func of(game: RefCounted, biome: String) -> Dictionary:
	return CreatureBuild.build(look(game, biome), CreatureBuild.colours(game.planet, biome))


## What CreatureBuild.build() reads: the plan, the seed's proportions and the traits.
static func look(game: RefCounted, biome: String) -> Dictionary:
	# No traits: only the seed's draws, in the order CreatureForm makes them.
	var seed_form: RefCounted = CreatureForm.of(game.world_seed, game.planet, [])
	var traits: Array[String] = game.three.growth.held().duplicate()
	for found: Dictionary in ThreeTrees.answers():
		var level: int = game.three.groups.held_level(biome, found["danger"], found["tree"])
		if int(found["level"]) <= level:
			traits.append(found["id"])
	return {
		"plan": seed_form.plan,
		"traits": traits,
		"thickness": seed_form.thickness,
		"length": seed_form.length,
		"eyes": seed_form.eyes,
	}


## Whether the creature of the group in biome shows trait_id: a step the species holds,
## or an answer of that group. An empty biome reads the group of shown_biome().
static func holds(game: RefCounted, biome: String, trait_id: String) -> bool:
	var place := biome if biome != "" else shown_biome(game)
	return look(game, place)["traits"].has(trait_id)


## The biome of the group a screen of the whole species shows: the group at home while it
## lives, or else the first group by biome, or else the home biome.
static func shown_biome(game: RefCounted) -> String:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var biomes: Array[String] = game.three.held_biomes(game)
	if biomes.is_empty() or biomes.has(home):
		return home
	return biomes[0]
