## The creatures of the three trees' traits did not change when the part trees' senses and
## foods were drawn (28 Dec 2026): a hash of their built parts. Before the values were
## rounded, the same hash matched the sources from before that change.
extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")

const PAINT := {
	"skin": Color(0.5, 0.6, 0.4),
	"belly": Color(0.8, 0.8, 0.7),
	"dark": Color(0.2, 0.25, 0.2),
	"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)],
}
const TODAY_HASH := 1521494884


## Every trait and answer alone, and every path with all its five steps, on every plan.
func test_the_traits_of_today_look_the_same() -> void:
	var looks: Array[Array] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			var steps: Array = ["strong_legs"]
			for entry: Dictionary in path["traits"]:
				var id: String = entry["id"]
				looks.append([] if id == "strong_legs" else ["strong_legs", id])
				steps.append(id)
			looks.append(steps)
	for entry: Dictionary in ThreeTrees.answers():
		looks.append(["strong_legs", entry["id"]])
	var built := PackedFloat64Array()
	for plan: String in CreatureForm.PLANS:
		for traits: Array in looks:
			var look := {"plan": plan, "traits": traits, "thickness": 100, "length": 100}
			var creature := CreatureBuild.build(look, PAINT)
			for row: Array in creature["primitives"]:
				_add_rounded(built, row)
			_add_rounded(built, creature["features"])
			var camera: Vector3 = creature["camera"]
			_add_rounded(built, [camera.x, camera.y, camera.z])
	assert_eq(var_to_str(built).hash(), TODAY_HASH)


## Rounded to 4 places, so that a last-bit difference between the maths of an Arm Mac and
## an x86 CI machine cannot change the hash.
func _add_rounded(built: PackedFloat64Array, values: Array) -> void:
	for value: float in values:
		built.append(snappedf(value, 0.0001))
