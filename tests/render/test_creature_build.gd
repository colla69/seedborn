extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const Planet := preload("res://src/world/planet.gd")
const CreaturePalettes := preload("res://src/render/creature_palettes.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")

const PAINT := {
	"skin": Color(0.5, 0.6, 0.4),
	"belly": Color(0.8, 0.8, 0.7),
	"dark": Color(0.2, 0.25, 0.2),
	"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)],
}


func _look(plan: String, traits: Array) -> Dictionary:
	return {"plan": plan, "traits": traits, "thickness": 100, "length": 100, "eyes": "pair"}


func _build(plan: String, traits: Array) -> Dictionary:
	return CreatureBuild.build(_look(plan, traits), PAINT)


func _all_ids() -> Array[String]:
	var ids: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for entry: Dictionary in path["traits"]:
				ids.append(entry["id"])
	for entry: Dictionary in ThreeTrees.answers():
		ids.append(entry["id"])
	return ids


func _is_finite(creature: Dictionary) -> bool:
	for row: Array in creature["primitives"]:
		for value: float in row:
			if is_nan(value) or is_inf(value):
				return false
	for value: float in creature["features"]:
		if is_nan(value) or is_inf(value):
			return false
	var camera: Vector3 = creature["camera"]
	return camera.is_finite()


func _differs(a: Dictionary, b: Dictionary) -> bool:
	return a["primitives"] != b["primitives"] or a["features"] != b["features"]


func test_every_trait_and_answer_changes_every_plan() -> void:
	var ids := _all_ids()
	assert_eq(ids.size(), 75, "45 path traits and 30 answers")
	var unchanged: Array[String] = []
	var broken: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for id: String in ids:
			# Strong Legs is the first Body trait: without it the creature is the drop.
			var base: Array = [] if id == "strong_legs" else ["strong_legs"]
			var with_it := _build(plan, base + [id])
			if not _differs(with_it, _build(plan, base)):
				unchanged.append(plan + "/" + id)
			if not _is_finite(with_it):
				broken.append(plan + "/" + id)
	assert_eq(unchanged, [] as Array[String], "every trait changes the drawing")
	assert_eq(broken, [] as Array[String], "no NaN or infinite value")


func test_the_same_look_gives_the_same_list() -> void:
	var traits := ["strong_legs", "knuckle_walk", "big_eyes", "hard_shell", "sun_skin"]
	assert_eq(_build("walker", traits)["primitives"], _build("walker", traits)["primitives"])


func test_groups_with_different_answers_differ() -> void:
	var shelled := _build("star", ["strong_legs", "big_eyes", "hard_shell"])
	var plated := _build("star", ["strong_legs", "big_eyes", "dust_plates"])
	assert_true(_differs(shelled, plated))


func test_without_a_body_trait_it_is_the_drop() -> void:
	var drop := _build("walker", [])
	assert_eq(_build("coil", ["big_eyes", "sun_skin"])["primitives"], drop["primitives"])
	assert_eq(drop["name"], "drop")


func test_only_the_highest_metabolism_trait_shows_in_full() -> void:
	var s := CreatureBuild.read(_look("walker", ["strong_legs", "stone_gut", "twin_humps"]))
	assert_true(s.has("twin_humps"))
	assert_true(not s.has("stone_gut"))
	assert_eq(s.hints, ["stone_gut"] as Array[String])


func test_the_hands_path_rises() -> void:
	var rises: Array[int] = []
	var traits: Array = []
	for id: String in ["strong_legs", "knuckle_walk", "upright_walk", "tool_hands"]:
		traits.append(id)
		rises.append(CreatureBuild.read(_look("walker", traits)).rise)
	assert_eq(rises, [0, 1, 2, 3] as Array[int])


func test_seed_proportions_change_the_body() -> void:
	var look := _look("walker", ["strong_legs"])
	var normal := CreatureBuild.build(look, PAINT)
	look["length"] = 120
	var long := CreatureBuild.build(look, PAINT)
	look["length"] = 100
	look["thickness"] = 80
	var thin := CreatureBuild.build(look, PAINT)
	assert_true(normal["primitives"] != long["primitives"])
	assert_true(normal["primitives"] != thin["primitives"])


func test_a_sense_that_does_not_see_gives_no_eye() -> void:
	var plain := _build("walker", ["strong_legs"])
	var hearing := _build("walker", ["strong_legs", "big_ears"])
	var seeing := _build("walker", ["strong_legs", "big_eyes"])
	assert_eq(_wet_count(hearing), _wet_count(plain))
	assert_true(_wet_count(seeing) > _wet_count(plain))


## Eyes are wet: the count of primitives of the wet material.
func _wet_count(creature: Dictionary) -> int:
	var count := 0
	for row: Array in creature["primitives"]:
		if int(row[2]) == 2:
			count += 1
	return count


func _made_up_planet(liquid: String, geology: Array[String]) -> Planet:
	var planet := Planet.new()
	planet.temperature = 2
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 1
	planet.atmosphere = 2
	planet.liquid = liquid
	planet.geology = geology
	return planet


func test_colours_take_the_skin_from_the_planet_and_the_land_from_the_biome() -> void:
	var planet := _made_up_planet("water", ["iron", "carbon"] as Array[String])
	var paint := CreatureBuild.colours(planet, "plains")
	var drop := CreaturePalettes.for_drop(planet)
	assert_eq(paint["skin"], drop[CreaturePalettes.BASE])
	assert_eq(paint["belly"], drop[CreaturePalettes.LIGHT])
	assert_eq(paint["dark"], drop[CreaturePalettes.DARK])
	var tones: Array = PlanetPalettes.for_planet(planet)["plains"]
	assert_eq(paint["land"], [tones[4], tones[3], tones[2]] as Array[Color], "sky down to ground")
	var desert := CreatureBuild.colours(planet, "dust_desert")
	assert_true(desert["land"] != paint["land"], "another biome, another land")
	assert_eq(desert["skin"], paint["skin"], "the skin is the planet's in every biome")
	var other := _made_up_planet("ammonia", ["sulfur", "crystal"] as Array[String])
	assert_true(CreatureBuild.colours(other, "plains")["skin"] != paint["skin"])
