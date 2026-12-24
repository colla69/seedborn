## The rival lines of a region's info box: who lives there, and how they live beside the
## species.
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Niche := preload("res://src/game/niche.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const RivalTrees := preload("res://src/game/rival_trees.gd")


## Such as "Rival: the Velkari, fit 66%. Seed of Life, Fin Tail".
static func text(game: GameState, rival: int, region_id: int) -> String:
	var biome: String = game.region_map.regions[region_id]["biome"]
	var names := RivalTrees.trait_names(game, rival, biome)
	return (
		"Rival: the %s, fit %d%%. %s"
		% [game.rivals[rival]["name"], game.rival_fit(rival, region_id), ", ".join(names)]
	)


## Such as "The Velkari live differently: neighbours. SPD SEN CUN vs STR TGH FER. They
## live about 240 years", the species' niche first.
static func niche_text(game: GameState, rival: int) -> String:
	var relation := (
		"live differently: neighbours"
		if Niche.is_neighbour(game, rival)
		else "live as you do: competitors"
	)
	var species := Niche.of_species(game)
	var theirs := Niche.of_rival(game, rival)
	return (
		"The %s %s. %s vs %s. They live about %s years"
		% [
			game.rivals[rival]["name"],
			relation,
			Niche.short_text(species),
			Niche.short_text(theirs),
			GameState.grouped(Lifespan.rounded(Lifespan.of_rival(game, rival))),
		]
	)
