## A bond between neighbours, "Rivals that live differently share the land" in
## research/concept.md: a rival and the species that end BOND_TURNS turns in a row sharing
## a region as neighbours are bonded. While the bond holds, each gets +1 in the other's
## highest stat, the first stat of Niche.of(). The niche itself is read without the bonus,
## so a bond never turns neighbours into competitors. No random draw.
## It lives beside GameState and not in it, since GameState is at its limit of lines.
##
##   game.bond.count_turn(game)  # at the end of a turn, after the rivals' turns
##   Bond.species_stats(game)  # the species' stats with every bond's +1
extends RefCounted

const Niche := preload("res://src/game/niche.gd")

const BOND_TURNS := 3
const BONUS := 1

## Rival index → the turns in a row that ended with it and the species sharing a region
## as neighbours.
var turns: Dictionary = {}


## The species' stats with the bonus of each bond that holds. On the three trees, the
## stats of the trees without the answers of any group.
static func species_stats(game: RefCounted) -> Dictionary:
	if game.three != null:
		return _with_bonds(game, game.three.species_stats(game))
	return _with_bonds(game, game.sheets.of(game, game.unlocked).stats)


## The stats of the species' group in the region's biome with the bonus of each bond, as
## ThreeTreeGame.group_stats() gives them, or species_stats() on the old tree.
static func region_stats(game: RefCounted, region_id: int) -> Dictionary:
	var group := group_stats(game, region_id)
	return species_stats(game) if group.is_empty() else group


## region_stats() on the three trees, and empty on the old tree, which has no groups.
static func group_stats(game: RefCounted, region_id: int) -> Dictionary:
	if game.three == null:
		return {}
	var biome: String = game.region_map.regions[region_id]["biome"]
	return _with_bonds(game, game.three.group_stats(game, biome))


static func _with_bonds(game: RefCounted, base: Dictionary) -> Dictionary:
	var stats: Dictionary = base.duplicate()
	for bonus: Dictionary in species_bonuses(game):
		stats[bonus["stat"]] = stats.get(bonus["stat"], 0) + BONUS
	return stats


## The rival's stats with the bonus of its bond with the species, if it holds. On the
## three trees, the stats of its trees without the answers of any group.
static func rival_stats(game: RefCounted, index: int) -> Dictionary:
	var trees := Niche.rival_trees(game, index)
	if trees != null:
		return _with_rival_bond(game, index, trees.species_stats(game))
	return _with_rival_bond(game, index, game.sheets.of(game, game.rivals[index]["traits"]).stats)


## rival_stats() of the rival's group in the region's biome, with its answers, as
## region_stats() gives the species'. On the old tree, rival_stats().
static func rival_region_stats(game: RefCounted, index: int, region_id: int) -> Dictionary:
	var trees := Niche.rival_trees(game, index)
	if trees == null:
		return rival_stats(game, index)
	var biome: String = game.region_map.regions[region_id]["biome"]
	return _with_rival_bond(game, index, trees.group_stats(game, biome))


static func _with_rival_bond(game: RefCounted, index: int, base: Dictionary) -> Dictionary:
	var stats: Dictionary = base.duplicate()
	if game.bond.holds(index):
		stats[Niche.of_species(game)[0]] += BONUS
	return stats


## One {"stat": String, "rival": String} for each bond that holds, in rival order: the
## stat the bond raises for the species, and the rival's name.
static func species_bonuses(game: RefCounted) -> Array[Dictionary]:
	var bonuses: Array[Dictionary] = []
	for index: int in game.rivals.size():
		if game.bond.holds(index):
			var top: String = Niche.of_rival(game, index)[0]
			bonuses.append({"stat": top, "rival": game.rivals[index]["name"]})
	return bonuses


## Counts the turn that ends for each rival: one more when it shares a region with the
## species as a neighbour, else back to 0.
func count_turn(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		var held: Dictionary = game.rivals[index]["populations"]
		var sharing: bool = held.keys().any(func(id: int) -> bool: return game.populations.has(id))
		if sharing and Niche.is_neighbour(game, index):
			turns[index] = int(turns.get(index, 0)) + 1
		else:
			turns[index] = 0


func holds(index: int) -> bool:
	return int(turns.get(index, 0)) >= BOND_TURNS
