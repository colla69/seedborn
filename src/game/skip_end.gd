## Parts of a skip in a GameState: the evolution points of each inner step, and the predators
## breeding and starving at its end. They live beside GameState and not in it, since
## GameState is at its limit of lines.
##
##   SkipEnd.clear_points(game)
##   SkipEnd.pay_step(game, step)
##   SkipEnd.feed_predators(game)
##   SkipEnd.log_points(game)
extends RefCounted

const TraitEffects := preload("res://src/evolution/trait_effects.gd")
const Records := preload("res://src/game/records.gd")
const POPULATION_SCALE := preload("res://src/core/population_scale.gd").POPULATION_SCALE
const POINTS_BASE := "base"
const POINTS_PRESSURE := "pressure"
const POINTS_EVENT := "event"
const POINTS_TRAIT := "trait"
const POINTS_RECORD := "record"
## Held regions that add one base point per skip, so base points grow slower than land.
const HEXES_PER_BASE_POINT := 5
## The most regions that pay pressure in a skip: the ones with the most pressure.
const PRESSURE_HEXES := 5
## The skip's total that each source of points adds to.
const TOTALS := {
	POINTS_BASE: "last_base_points",
	POINTS_PRESSURE: "last_pressure_points",
	POINTS_EVENT: "last_survival_points",
	POINTS_TRAIT: "last_trait_points",
	POINTS_RECORD: "last_record_points",
}


static func clear_points(game: RefCounted) -> void:
	for total: String in TOTALS.values():
		game.set(total, 0)
	game.last_step_points.clear()


## Pays one inner step its share of each amount a skip pays, worked out on the populations
## after the step, so the four shares add up to a skip's amount. Base points are
## base_points(), of no region. The survival points of
## events come whole at the last step, since events end on a skip. Records pay at the step
## the total population first reaches them, see pay_records().
static func pay_step(game: RefCounted, step: int) -> void:
	game.last_step_points.clear()
	var steps: int = game.SKIP_STEPS
	_pay(game, game.NO_REGION, POINTS_BASE, _share(base_points(game), step, steps))
	var pressure := pressure_by_region(game)
	for region_id: int in pressure:
		_pay(game, region_id, POINTS_PRESSURE, _share(pressure[region_id], step, steps))
	var traits := TraitEffects.points(game.species_traits())
	_pay(game, game.NO_REGION, POINTS_TRAIT, _share(traits, step, steps))
	if step == steps - 1:
		var survival := survival_by_region(game)
		for region_id: int in survival:
			_pay(game, region_id, POINTS_EVENT, survival[region_id])
	pay_records(game)


## The base points of a skip: game.BASE_POINTS, plus one for every HEXES_PER_BASE_POINT
## regions held.
static func base_points(game: RefCounted) -> int:
	return game.BASE_POINTS + floori(game.populations.size() / float(HEXES_PER_BASE_POINT))


## Pays Records.POINTS, of no region, for each mark of Records.MARKS the total population
## reaches for the first time this game, and logs each record.
static func pay_records(game: RefCounted) -> void:
	var reached := Records.passed(game.total_population())
	while game.records_passed < reached:
		var mark: int = Records.MARKS[game.records_passed]
		game.records_passed += 1
		_pay(game, game.NO_REGION, POINTS_RECORD, Records.POINTS)
		var text := "Record: %s alive, +%d EP" % [game.grouped(mark), Records.POINTS]
		game._log(game.HISTORY_POINTS, text)


## This step's whole share of points per skip, so the shares of all steps add up to the
## points. PopulationScale.step_share() would round them to whole POPULATION_SCALE.
static func _share(per_skip: int, step: int, steps: int) -> int:
	return floori(per_skip * (step + 1) / float(steps)) - floori(per_skip * step / float(steps))


## The skip's points in the history: the events that ended, the survivors' points and the
## points gained in all.
static func log_points(game: RefCounted) -> void:
	for event: Dictionary in game.events:
		if event["end_turn"] == game.turn:
			game._log(game.HISTORY_EVENT, "%s ends" % game._event_name(event))
	if game.last_survival_points > 0:
		game._log(game.HISTORY_EVENT, "Survivors: +%d EP" % game.last_survival_points)
	var gained := 0
	for total: String in TOTALS.values():
		gained += game.get(total)
	var text := (
		"+%d EP: %d base, %d pressure" % [gained, game.last_base_points, game.last_pressure_points]
	)
	if game.last_survival_points > 0:
		text += ", %d survivors" % game.last_survival_points
	if game.last_record_points > 0:
		text += ", %d records" % game.last_record_points
	game._log(game.HISTORY_POINTS, text)


static func _pay(game: RefCounted, region_id: int, source: String, amount: int) -> void:
	if amount <= 0:
		return
	game.last_step_points.append({"region": region_id, "amount": amount, "source": source})
	game.evolution_points += amount
	game.set(TOTALS[source], game.get(TOTALS[source]) + amount)


## The evolution points from pressure, the sum of pressure_by_region().
static func pressure_points(game: RefCounted) -> int:
	return _sum(pressure_by_region(game))


## Region id → its evolution points from pressure, in the PRESSURE_HEXES held regions below
## GROWTH_FIT with the most pressure (ties: lowest id): the percent of the population the
## fit lacks, divided by PRESSURE_DIVISOR. The size counts in units of POPULATION_SCALE, so
## the points stay those of the rules as first tuned.
static func pressure_by_region(game: RefCounted) -> Dictionary:
	var pressure := _pressure_in_every_region(game)
	var ranked: Array = pressure.keys()
	ranked.sort_custom(
		func(a: int, b: int) -> bool:
			return pressure[a] > pressure[b] or (pressure[a] == pressure[b] and a < b)
	)
	var harshest := {}
	for region_id: int in ranked.slice(0, PRESSURE_HEXES):
		harshest[region_id] = pressure[region_id]
	return harshest


static func _pressure_in_every_region(game: RefCounted) -> Dictionary:
	var pressure := {}
	for region_id: int in game.populations:
		var region_fit: int = game.fit(region_id)
		if region_fit < game.GROWTH_FIT:
			var size: int = floori(game.populations[region_id] / float(POPULATION_SCALE))
			var lacking := floori(size * (game.GROWTH_FIT - region_fit) / 100.0)
			pressure[region_id] = floori(lacking / float(game.PRESSURE_DIVISOR))
	return pressure


## The survival points, the sum of survival_by_region().
static func survival_points(game: RefCounted) -> int:
	return _sum(survival_by_region(game))


## Region id → EVENT_SURVIVAL_POINTS once for each event that ends this turn with a region
## still held, paid on its held region with the largest population (ties: lowest id).
static func survival_by_region(game: RefCounted) -> Dictionary:
	var points := {}
	for event: Dictionary in game.events:
		if event["end_turn"] != game.turn:
			continue
		var survivor := _most_populous_held(game, event["regions"])
		if survivor != game.NO_REGION:
			points[survivor] = points.get(survivor, 0) + game.EVENT_SURVIVAL_POINTS
	return points


static func _most_populous_held(game: RefCounted, region_ids: Array) -> int:
	var best: int = game.NO_REGION
	for region_id: int in region_ids:
		if not game.populations.has(region_id):
			continue
		var size: int = game.populations[region_id]
		if best == game.NO_REGION or size > game.populations[best]:
			best = region_id
		elif size == game.populations[best] and region_id < best:
			best = region_id
	return best


static func _sum(points: Dictionary) -> int:
	var total := 0
	for amount: int in points.values():
		total += amount
	return total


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
