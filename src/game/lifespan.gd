## How long a species lives, from its stats, and how its numbers change in one inner step
## of a skip. Old age takes every individual within its lifespan and births replace them,
## so a short-lived species turns over many generations in a step: it booms and crashes
## fast. A long-lived one barely changes. See research/concept.md, "Thousands per region,
## and a lifespan".
##
##   var lifespan := Lifespan.of_species(game)  # years, such as 95
##   var change := Lifespan.change(size, 12.0, room, Lifespan.generations(250.0, lifespan), 1, 0)
##   # {"births": int, "age": int}
extends RefCounted

const Bond := preload("res://src/game/bond.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")

## The lifespan of a species whose toughness and hardiness equal its fertility.
const BASE_YEARS := 30
## Each this many points of toughness plus hardiness over fertility double the lifespan.
const DOUBLING_STATS := 3
const MIN_YEARS := 5
const MAX_YEARS := 5000
## At most this many generations count in one step, so a very short life does not turn a
## small growth into an explosion.
const GENERATIONS_MAX := 8
## The fewest births a skip, on its first step, where the species grows: a few can grow.
const MIN_BIRTHS := PopulationScale.POPULATION_SCALE


## The species' lifespan in years, from its stats with its bonds.
static func of_species(game: RefCounted) -> int:
	return years(Bond.species_stats(game))


## The rival's lifespan in years, from its own stats with its bonds.
static func of_rival(game: RefCounted, index: int) -> int:
	return years(Bond.rival_stats(game, index))


## The lifespan in years of a species with these stats, as {"toughness": int, ...}.
static func years(stats: Dictionary) -> int:
	var lead: int = (
		stats.get("toughness", 0) + stats.get("hardiness", 0) - stats.get("fertility", 0)
	)
	var span := floori(BASE_YEARS * pow(2.0, lead / float(DOUBLING_STATS)))
	return clampi(span, MIN_YEARS, MAX_YEARS)


## The lifespan as the game shows it, rounded to two significant digits: 3840 → 3800.
static func rounded(lifespan: int) -> int:
	var step := 1
	while lifespan >= step * 100:
		step *= 10
	return roundi(lifespan / float(step)) * step


## How many generations of a species of this lifespan live through a step of step_years.
static func generations(step_years: float, lifespan: int) -> float:
	return minf(step_years / lifespan, GENERATIONS_MAX)


## The births and the deaths of age of size individuals over these generations, each
## growing by growth_percent, which is below 0 in land they barely fit, with cut_percent
## of each generation's growth taken off, as planet events do: deaths of age stay, so a
## cut shows as fewer births. The size after them, size + births - age, grows at most by
## room, and not at all when room is below 0. Where the growth after the cut and room are
## above 0, it grows at least by least, so a small group of a long life, whose growth
## rounds down to 0, can still grow.
static func change(
	size: int, growth_percent: float, room: int, gens: float, least: int, cut_percent: int
) -> Dictionary:
	var rate := (1.0 + growth_percent / 100.0) * (1.0 - clampi(cut_percent, 0, 100) / 100.0)
	var factor := pow(rate, gens) if gens >= 1.0 else 1.0 + gens * (rate - 1.0)
	var after := PopulationScale.round_down(size * factor)
	if size > 0 and rate > 1.0:
		after = maxi(after, size + least)
	if after > size:
		after = size + mini(after - size, maxi(room, 0))
	var age := PopulationScale.round_down(size * minf(gens, 1.0))
	var births := maxi(after - size + age, 0)
	return {"births": births, "age": size + births - after}
