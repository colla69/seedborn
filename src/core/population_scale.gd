## How many individuals stand for one in the rules as first tuned: every number of
## individuals is POPULATION_SCALE times that, and every rule that turns individuals into
## points divides by it, so a game gives the same points. The rules round a number of
## individuals to whole POPULATION_SCALE with round_down() and round_up(), so a game plays
## as it did before, with every number 100 times larger. See research/concept.md,
## "Thousands per region, and a lifespan".
##
##   const START_POPULATION := 10 * PopulationScale.POPULATION_SCALE
##   var moving := PopulationScale.round_down(size / 2.0)  # 1700 / 2 → 800
extends RefCounted

const POPULATION_SCALE := 100


## The amount of individuals rounded down to a whole POPULATION_SCALE.
static func round_down(individuals: float) -> int:
	return floori(individuals / POPULATION_SCALE) * POPULATION_SCALE


## The amount of individuals rounded up to a whole POPULATION_SCALE.
static func round_up(individuals: float) -> int:
	return ceili(individuals / POPULATION_SCALE) * POPULATION_SCALE


## This step's whole share of an amount of individuals per skip of steps steps. The shares
## of all steps add up to the amount rounded down, so a small amount, such as 5% of 2,000,
## still happens once a skip and does not round to 0 on every step.
static func step_share(per_skip: float, step: int, steps: int) -> int:
	return round_down(per_skip * (step + 1) / steps) - round_down(per_skip * step / steps)


## Like step_share(), with the amount rounded up, so a hungry few still starve.
static func step_share_up(per_skip: float, step: int, steps: int) -> int:
	return round_up(per_skip * (step + 1) / steps) - round_up(per_skip * step / steps)
