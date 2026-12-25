## The two traits a species holds in game.unlocked besides what it grows on the three trees:
## the seed of life, which every species and rival starts with, and the Spark of Mind, the
## capstone of chapter 1 in research/concept.md. Neither has stats or upkeep. Their entries
## are the first of game.trait_entries, where stat_sheets.gd looks a held id up.
##
##   game.unlocked.has(HeldTraits.SPARK_ID)  # chapter 1 is done
##   HeldTraits.entries()[1]["description"]  # what the Spark's card says
extends RefCounted

const SEED_ID := "seed_of_life"
const SPARK_ID := "spark_of_mind"
const SPARK_NAME := "Spark of Mind"


## Fresh copies of both entries, the seed of life first.
static func entries() -> Array:
	return [
		{
			"id": SEED_ID,
			"name": "Seed of Life",
			"description": "A pale speck on bare ground, soft and shapeless, waiting.",
			"kind": "origin",
			"tier": 0,
			"requires": {},
		},
		{
			"id": SPARK_ID,
			"name": SPARK_NAME,
			"description": "A quiet flicker inside: the first thought that knows it is thinking.",
			"kind": "sense",
			"tier": 6,
			"requires": {},
		},
	]
