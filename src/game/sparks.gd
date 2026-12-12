## Sparks of a GameState: now and then, at the end of an inner step, a spark appears on a
## region the species holds, and a tap collects it for evolution points. A spark fades after
## LIFE_STEPS steps, or at once when the species leaves its region. Sparks only appear and
## fade when a step runs, so they wait while the game is paused. The draws come from the
## world seed, the turn and the step, so the same seed and choices give the same sparks.
## It lives beside GameState and not in it, since GameState is at its limit of lines.
##
##   Sparks.after_step(game, step)
##   var points := Sparks.collect(game, region_id)  # 0 when the region has no spark
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
## The chance, in percent, that a spark appears at the end of a step: about one per
## 1,000 years.
const CHANCE_PERCENT := 25
const LIFE_STEPS := 4
const POINTS := 3
## A spark on a region the species barely fits, below GROWTH_FIT, pays this many.
const HARSH_POINTS := 5
## The source of a spark's payment in last_step_points.
const POINTS_SPARK := "spark"


## Ages every spark by one step, takes away those that faded or whose region the species
## left, and then, with CHANCE_PERCENT, puts a new one on a held region that had none.
static func after_step(game: RefCounted, step: int) -> void:
	# Taken before the old sparks fade, so a spark never fades and comes back at once.
	var free: Array[int] = []
	for region_id: int in game.populations:
		if not game.sparks.has(region_id):
			free.append(region_id)
	for region_id: int in game.sparks.keys():
		var left: int = game.sparks[region_id] - 1
		if left <= 0 or not game.populations.has(region_id):
			game.sparks.erase(region_id)
		else:
			game.sparks[region_id] = left
	if free.is_empty():
		return
	# The order of populations follows the game's history; sorted, the pick does not.
	free.sort()
	var key := "%d:%d" % [game.turn, step]
	var rng := SeedRng.new(SeedRng.derive(SeedRng.derive(game.world_seed, "sparks"), key))
	if rng.next_int(100) < CHANCE_PERCENT:
		game.sparks[rng.pick(free)] = LIFE_STEPS


## The regions with a spark the player can collect now, in id order. A spark on a region
## the species has left since the last step is not among them.
static func shown(game: RefCounted) -> Array[int]:
	var ids: Array[int] = []
	for region_id: int in game.sparks:
		if game.populations.has(region_id):
			ids.append(region_id)
	ids.sort()
	return ids


## Pays the spark on the region, POINTS or HARSH_POINTS, takes it away, and returns the
## points; 0 when the region has no spark to collect.
static func collect(game: RefCounted, region_id: int) -> int:
	var collectable := shown(game).has(region_id)
	game.sparks.erase(region_id)
	if not collectable:
		return 0
	var amount := HARSH_POINTS if game.fit(region_id) < game.GROWTH_FIT else POINTS
	game.evolution_points += amount
	game.last_step_points.append({"region": region_id, "amount": amount, "source": POINTS_SPARK})
	game._log(game.HISTORY_POINTS, "Spark: +%d EP" % amount, region_id)
	return amount
