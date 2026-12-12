## Parts of the end of a skip in a GameState: the pressure and survival points, and the predators
## breeding and starving. They live beside GameState and not in it, since GameState is at
## its limit of lines.
##
##   game.last_pressure_points = SkipEnd.pressure_points(game)
##   SkipEnd.feed_predators(game)
extends RefCounted

const POPULATION_SCALE := preload("res://src/core/population_scale.gd").POPULATION_SCALE


## The evolution points from pressure: in each region held below GROWTH_FIT, the percent
## of the population the fit lacks, divided by PRESSURE_DIVISOR. The size counts in units
## of POPULATION_SCALE, so the points stay those of the rules as first tuned.
static func pressure_points(game: RefCounted) -> int:
	var pressure := 0
	for region_id: int in game.populations:
		var region_fit: int = game.fit(region_id)
		if region_fit < game.GROWTH_FIT:
			var size: int = floori(game.populations[region_id] / float(POPULATION_SCALE))
			var lacking := floori(size * (game.GROWTH_FIT - region_fit) / 100.0)
			pressure += floori(lacking / float(game.PRESSURE_DIVISOR))
	return pressure


## EVENT_SURVIVAL_POINTS for each region, of an event that ends this turn, that still
## has a population.
static func survival_points(game: RefCounted) -> int:
	var points := 0
	for event: Dictionary in game.events:
		if event["end_turn"] != game.turn:
			continue
		for region_id: int in event["regions"]:
			if game.populations.has(region_id):
				points += game.EVENT_SURVIVAL_POINTS
	return points


## Predators multiply on what they ate this turn and starve at PREDATOR_DEATH_PERCENT, so
## they boom after the prey does and crash after it falls.
static func feed_predators(game: RefCounted) -> void:
	for region_id: int in game.predators:
		var count: int = game.predators[region_id]["count"]
		var eaten: int = game.last_deaths.get(region_id, {}).get(game.DEATH_PREDATORS, 0)
		var births := floori(eaten / float(game.PREY_PER_PREDATOR_BIRTH))
		var deaths := ceili(count * game.PREDATOR_DEATH_PERCENT / 100.0)
		game.predators[region_id]["count"] = clampi(
			count + births - deaths, game.PREDATOR_MIN, game.PREDATOR_MAX
		)
