## A species' niche, "Rivals that live differently share the land" in research/concept.md:
## its SIZE highest stats. Two kinds of life whose niches share more than
## NEIGHBOUR_MAX_SHARED stats are competitors and fight for land; the others are
## neighbours and share it. Plain data, no nodes, and no random draw.
##
##   Niche.of(TraitStats.of(game.species_traits()))  # ["cunning", "toughness", "fertility"]
##   Niche.is_neighbour(game, 0)  # rival 0 shares the land with the species
extends RefCounted

const TraitStats := preload("res://src/evolution/trait_stats.gd")

const SIZE := 3
const NEIGHBOUR_MAX_SHARED := 1
## rival_at() of a region no rival holds, as GameState.NO_RIVAL.
const NO_RIVAL := -1
## The key of a rival's own three trees in its entry of game.rivals.
const RIVAL_TREES := "three"


## The SIZE stat ids with the highest values. On a tie, the stat earlier in
## data/stats.json comes first.
static func of(stats: Dictionary) -> Array[String]:
	var order := TraitStats.ids()
	var ranked: Array[String] = order.duplicate()
	ranked.sort_custom(
		func(a: String, b: String) -> bool:
			var value_a := int(stats.get(a, 0))
			var value_b := int(stats.get(b, 0))
			return value_a > value_b or (value_a == value_b and order.find(a) < order.find(b))
	)
	return ranked.slice(0, SIZE)


## The niche as the stats' short names from data/stats.json, such as "CUN TGH FER".
static func short_text(niche: Array[String]) -> String:
	var shorts: Array[String] = []
	for id: String in niche:
		for stat: Dictionary in TraitStats.all():
			if stat["id"] == id:
				shorts.append(stat["short"])
	return " ".join(shorts)


## How many stat ids the niches of a and b have in common.
static func shared(a: Dictionary, b: Dictionary) -> int:
	var niche_b := of(b)
	return of(a).filter(func(id: String) -> bool: return niche_b.has(id)).size()


static func neighbours(a: Dictionary, b: Dictionary) -> bool:
	return shared(a, b) <= NEIGHBOUR_MAX_SHARED


## Whether the rival at index and the species of game are neighbours now.
static func is_neighbour(game: RefCounted, index: int) -> bool:
	var in_common := of_species(game).filter(of_rival(game, index).has)
	return in_common.size() <= NEIGHBOUR_MAX_SHARED


## The niche of the species of game, without the bonus of bonds. Read-only.
static func of_species(game: RefCounted) -> Array[String]:
	if game.three != null:
		return game.three.niche(game)
	return game.sheets.of(game, game.unlocked).niche


## The niche of the rival at index, without the bonus of its bond. Read-only.
static func of_rival(game: RefCounted, index: int) -> Array[String]:
	var trees := rival_trees(game, index)
	if trees != null:
		return trees.niche(game)
	return game.sheets.of(game, game.rivals[index]["traits"]).niche


## The rival's own three trees, a ThreeTreeGame that rival_trees.gd gives it, or null in
## a game of the old tree. Here, since this script loads no other of the game.
static func rival_trees(game: RefCounted, index: int) -> RefCounted:
	return game.rivals[index].get(RIVAL_TREES, null)


## Whether a rival that is a competitor of the species holds the region: the species can
## take it only by a fight.
static func competitor_at(game: RefCounted, region_id: int) -> bool:
	var index: int = game.rival_at(region_id)
	return index != NO_RIVAL and not is_neighbour(game, index)
