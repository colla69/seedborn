## What the seed decides of the species' look, as plain data: its body plan, the drop that
## plan grows from, and its proportions. GroupCreature builds the creature on top of it.
##
##   var form := CreatureForm.of(game.world_seed)
##   var look := {"plan": form.plan, "thickness": form.thickness}
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")

const PLANS: Array[String] = ["walker", "coil", "star", "bell"]
## The drop each plan grows from.
const DROPS := {"walker": "round", "coil": "long", "star": "lobed", "bell": "floating"}
## What floats in the drop. Nothing shows it any more, but it is still drawn, so the draws
## after it keep their values.
const CONTENTS: Array[String] = ["beads", "rings", "sparks", "threads"]
const EYES: Array[String] = ["one_big", "pair", "many_small"]
## Thickness and length, in whole percent.
const PROPORTION_MIN := 80
const PROPORTION_MAX := 120

var plan: String
var drop: String
var thickness: int
var length: int
var eyes: String


## The form of the species of world_seed.
static func of(world_seed: int) -> RefCounted:
	var form := new()
	# Every value is drawn, in this order, also when it is not used, so a later draw never
	# shifts an earlier one.
	var rng := SeedRng.new(SeedRng.derive(world_seed, "creature"))
	form.plan = rng.pick(PLANS)
	rng.pick(CONTENTS)  # Nothing paints what floats inside any more; the draw keeps the order.
	form.thickness = rng.next_range(PROPORTION_MIN, PROPORTION_MAX)
	form.length = rng.next_range(PROPORTION_MIN, PROPORTION_MAX)
	form.eyes = rng.pick(EYES)
	form.drop = DROPS[form.plan]
	return form
