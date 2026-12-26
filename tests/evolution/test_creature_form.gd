extends "res://tests/test_case.gd"

const CreatureForm := preload("res://src/evolution/creature_form.gd")

const SEED := 42
## Seed, plan, thickness, length and eyes.
const PINNED: Array[Array] = [
	[1, "star", 109, 104, "one_big"],
	[42, "walker", 88, 114, "one_big"],
	[43, "star", 113, 85, "one_big"],
	[777, "coil", 120, 116, "many_small"],
	[9001, "walker", 96, 108, "one_big"],
]


func test_the_same_seed_gives_the_same_form() -> void:
	var first := CreatureForm.of(SEED)
	var second := CreatureForm.of(SEED)
	for field: String in ["plan", "drop", "thickness", "length", "eyes"]:
		assert_eq(second.get(field), first.get(field), field)


## The values of the old CreatureForm.of() for these seeds, before it lost the parts: the
## same seed must keep the same creature.
func test_the_draws_keep_their_values() -> void:
	for pinned: Array in PINNED:
		var form := CreatureForm.of(pinned[0])
		assert_eq(
			[form.plan, form.thickness, form.length, form.eyes], pinned.slice(1), str(pinned[0])
		)


func test_200_seeds_give_every_plan_and_eye_setting() -> void:
	var seen := {}
	for world_seed: int in 200:
		var form := CreatureForm.of(world_seed)
		seen[form.plan] = true
		seen[form.eyes] = true
		assert_eq(form.drop, CreatureForm.DROPS[form.plan])
		assert_true(form.thickness >= 80 and form.thickness <= 120, "thickness")
		assert_true(form.length >= 80 and form.length <= 120, "length")
	for value: String in CreatureForm.PLANS + CreatureForm.EYES:
		assert_true(seen.has(value), value)
