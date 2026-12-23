## How much a species' stats count in a situation, such as growth or an attack, in one
## land. Each stat counts with its weight in the situation, from data/stats.json, times
## its weight in the land, from the biome's "weights" in data/biomes.json. A stat the
## land leaves out weighs 1 there, so no weight is zero and every point helps.
##
##   var stats := TraitStats.of(game.species_traits())
##   StatScore.score(stats, StatScore.GROWTH, {"speed": 2, "fertility": 2})  # 80 at BASE
extends RefCounted

const TraitStats := preload("res://src/evolution/trait_stats.gd")

const GROWTH := "growth"
const PREDATOR := "predator"
const EVENT := "event"
const SPREAD := "spread"
const MOVE := "move"
const ATTACK := "attack"
const DEFENCE := "defence"
const DEFAULT_WEIGHT := 1


## The sum over the stats of stat × situation weight × land weight.
static func score(stats: Dictionary, situation: String, land_weights: Dictionary) -> int:
	var total := 0
	var weights := TraitStats.weights_for(situation)
	for id: String in weights:
		total += int(stats.get(id, 0)) * weights[id] * int(land_weights.get(id, DEFAULT_WEIGHT))
	return total


## The weight of one stat in the situation and the land.
static func weight(stat_id: String, situation: String, land_weights: Dictionary) -> int:
	return TraitStats.weight_in(stat_id, situation) * int(land_weights.get(stat_id, DEFAULT_WEIGHT))


## The count stats that weigh most in the situation and the land, as entries of
## TraitStats.all(), heaviest first; of equal weights, the first in data/stats.json.
static func heaviest(situation: String, land_weights: Dictionary, count: int) -> Array:
	var sorted := TraitStats.all().duplicate()
	var order := TraitStats.ids()
	sorted.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			var a_weight := weight(a["id"], situation, land_weights)
			var b_weight := weight(b["id"], situation, land_weights)
			if a_weight != b_weight:
				return a_weight > b_weight
			return order.find(a["id"]) < order.find(b["id"])
	)
	return sorted.slice(0, count)


## The count heaviest stats with the species' values, such as "FER 9 · SEN 7 · HRD 5".
static func heaviest_text(
	stats: Dictionary, situation: String, land_weights: Dictionary, count: int = 3
) -> String:
	var parts: Array[String] = []
	for stat: Dictionary in heaviest(situation, land_weights, count):
		parts.append("%s %d" % [stat["short"], int(stats.get(stat["id"], 0))])
	return " · ".join(parts)
