## How CreatureBuild draws the senses and foods of the part trees.
extends "res://tests/test_case.gd"

const Build := preload("res://tests/render/test_creature_build.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const VolumeMouths := preload("res://src/render/volume_mouths.gd")

## The senses and foods of the part trees that have a drawing of their own.
const DRAWN_PART_TRAITS: Array[String] = [
	"eyestalks",
	"night_eyes",
	"drum_skin",
	"fan_ears",
	"long_trunk",
	"star_nose",
	"feather_feelers",
	"grazing_mouth",
	"bug_snapper",
	"rock_licker",
	"garden_back",
	"trap_leaf",
	"lightning_eater",
	"flower_drinker",
	"wood_grinder",
	"blood_drinker",
	"shell_cracker",
	"metal_teeth",
]


func _parts(id: String) -> Array:
	return PartTraits.trait_by_id(id).get("parts", [])


func test_every_part_trait_changes_every_plan_inside_the_picture() -> void:
	var unchanged: Array[String] = []
	var broken: Array[String] = []
	var outside: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for id: String in DRAWN_PART_TRAITS:
			var with_it := Build._build(plan, ["strong_legs", id])
			if not Build._differs(with_it, Build._build(plan, ["strong_legs"])):
				unchanged.append(plan + "/" + id)
			if not Build._is_finite(with_it):
				broken.append(plan + "/" + id)
			for end: Vector3 in Build._ends(with_it["primitives"]):
				var at := Build._project(end, with_it["camera"])
				if absf(at.x) > 0.5 or absf(at.y) > 0.5:
					outside.append("%s/%s %s" % [plan, id, at])
					break
	assert_eq(unchanged, [] as Array[String], "every part trait changes the drawing")
	assert_eq(broken, [] as Array[String], "no NaN or infinite value")
	assert_eq(outside, [] as Array[String], "every part lies inside the square picture")


## The shader mirrors every primitive in z, so a berry off the middle line would show twice.
func test_garden_back_grows_two_berries_on_the_middle_line() -> void:
	var berry := CreatureVolume.linear(VolumeMouths.BERRY)
	for plan: String in CreatureForm.PLANS:
		var berries: Array[float] = []
		for row: Array in Build._build(plan, ["strong_legs", "garden_back"])["primitives"]:
			if Vector3(row[16], row[17], row[18]) == berry:
				berries.append(row[6])
		assert_eq(berries, [0.0, 0.0] as Array[float], plan + ": two berries, on the middle line")


func test_no_two_part_traits_of_one_part_look_alike() -> void:
	var alike: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for i: int in DRAWN_PART_TRAITS.size():
			for j: int in range(i + 1, DRAWN_PART_TRAITS.size()):
				var a := DRAWN_PART_TRAITS[i]
				var b := DRAWN_PART_TRAITS[j]
				if _parts(a) != _parts(b):
					continue
				var first := Build._build(plan, ["strong_legs", a])
				if not Build._differs(first, Build._build(plan, ["strong_legs", b])):
					alike.append("%s: %s and %s" % [plan, a, b])
	assert_eq(alike, [] as Array[String])


func test_a_part_trait_is_read_from_the_part_trees() -> void:
	var look := Build._look("walker", ["strong_legs", "night_eyes", "no_such_trait"])
	var s := CreatureBuild.read(look)
	assert_true(s.has("night_eyes"))
	assert_true(not s.has("no_such_trait"))


## On a look of the part trees, every food shows its mouth in full, beside the top step.
func test_every_food_shows_in_full_on_a_look_of_the_part_trees() -> void:
	var traits := ["strong_legs", "stone_gut", "brood_pouch", "big_jaws", "grazing_mouth"]
	var s := CreatureBuild.read(Build._look("walker", traits))
	for id: String in ["stone_gut", "brood_pouch", "big_jaws", "grazing_mouth"]:
		assert_true(s.has(id), id)
	assert_eq(s.hints, [] as Array[String])
	var limbs := Build._look("walker", ["strong_legs", "brood_pouch", "big_jaws"])
	limbs["limbs"] = {}
	assert_true(CreatureBuild.read(limbs).has("big_jaws"), "a look with limbs is of the part trees")


## The old paths put breath and some skins on Metabolism; the part trees read them from
## data/part_traits.json, where they collect side by side.
func test_every_two_breath_traits_show_together() -> void:
	var breaths := PartTraits.ids_on_part("breath")
	for i: int in breaths.size():
		for j: int in range(i + 1, breaths.size()):
			_assert_both_show(breaths[i], breaths[j])
	_assert_both_show("salt_beads", "ash_coat")


func test_a_breath_trait_alone_leaves_a_drop() -> void:
	for id: String in PartTraits.ids_on_part("breath"):
		var look := Build._look("walker", [id])
		look["limbs"] = {"front": "", "back": ""}
		assert_eq(CreatureBuild.read(look).plan, "drop", id)


func _assert_both_show(a: String, b: String) -> void:
	var look := Build._look("walker", ["strong_legs", a, b])
	look["limbs"] = {"front": "strong_legs", "back": "strong_legs"}
	var s := CreatureBuild.read(look)
	assert_true(s.held.has(a) and s.held.has(b), "%s and %s are held" % [a, b])
	assert_eq(s.hints, [] as Array[String], "%s and %s" % [a, b])


func test_a_look_of_the_three_trees_keeps_the_highest_metabolism_rule() -> void:
	var look := Build._look("walker", ["strong_legs", "big_jaws", "brood_pouch"])
	var s := CreatureBuild.read(look)
	assert_true(s.has("brood_pouch"))
	assert_true(not s.has("big_jaws"))


func test_an_eye_that_replaces_another_shows_alone() -> void:
	var traits := ["strong_legs", "hawk_sight", "eight_eyes", "night_eyes", "third_eye"]
	var s := CreatureBuild.read(Build._look("walker", traits))
	assert_true(s.has("night_eyes"), "the eye grown last shows")
	assert_true(not s.has("hawk_sight"), "Night Eyes replaces Hawk Sight")
	assert_true(s.has("eight_eyes") and s.has("third_eye"), "beside any other eye")
	var night_only := Build._build(
		"walker", ["strong_legs", "eight_eyes", "night_eyes", "third_eye"]
	)
	assert_eq(Build._build("walker", traits)["primitives"], night_only["primitives"])
	var sight := Build._look("walker", ["strong_legs", "hawk_sight", "star_sight"])
	var today := CreatureBuild.read(sight)
	assert_true(today.has("hawk_sight") and today.has("star_sight"), "today's looks stay")


## A creature that holds a trait on each of the 14 parts, the one that adds the most
## primitives there, stays inside what the shader can hold, on every plan.
func test_a_trait_on_every_part_fits_the_shader() -> void:
	for plan: String in CreatureForm.PLANS:
		var base: int = Build._build(plan, ["strong_legs"])["primitives"].size()
		var heaviest := {}
		var most := {}
		for id: String in Build._all_ids() + DRAWN_PART_TRAITS:
			var added: int = Build._build(plan, ["strong_legs", id])["primitives"].size() - base
			for part: String in _parts(id):
				if added > most.get(part, -1):
					most[part] = added
					heaviest[part] = id
		assert_eq(heaviest.size(), 14, "a trait on each of the 14 parts")
		var traits: Array = ["strong_legs"] + heaviest.values()
		var rows: int = Build._build(plan, traits)["primitives"].size()
		assert_true(rows <= CreatureVolume.MAX_PRIMITIVES, "%s holds %d primitives" % [plan, rows])
