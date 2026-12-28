extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const VolumeGuts := preload("res://src/render/volume_guts.gd")
const VolumeEnergies := preload("res://src/render/volume_energies.gd")
const BuildTest := preload("res://tests/render/test_creature_build.gd")

const BASE := ["strong_legs"]


func _build(plan: String, traits: Array, limbs := false) -> Dictionary:
	var look := {"plan": plan, "traits": traits, "thickness": 100, "length": 100, "eyes": "pair"}
	if limbs:
		look["limbs"] = {"front": "strong_legs", "back": "strong_legs"}
	return CreatureBuild.build(look, BuildTest.PAINT)


## What the shader gets: the parts, the features and the energy's look.
func _drawn(creature: Dictionary) -> Array:
	return [creature["primitives"], creature["features"], creature.get("energy", 0)]


func _new_traits() -> Array[String]:
	var ids: Array[String] = []
	ids.append_array(VolumeGuts.TRAITS)
	ids.append_array(VolumeEnergies.TRAITS)
	return ids


func test_the_traits_drawn_are_the_guts_and_energies_of_the_part_trees() -> void:
	for id: String in VolumeGuts.TRAITS:
		assert_true(PartTraits.ids_on_part("gut").has(id), id + " grows on the gut")
	for id: String in VolumeEnergies.TRAITS:
		assert_true(PartTraits.ids_on_part("energy").has(id), id + " is an energy")
	assert_eq(VolumeGuts.TRAITS.size(), 13)
	assert_eq(VolumeEnergies.TRAITS.size(), 12)


func test_every_new_gut_and_energy_changes_every_plan() -> void:
	var unchanged: Array[String] = []
	var broken: Array[String] = []
	var tester := BuildTest.new()
	for plan: String in CreatureForm.PLANS:
		var without := _drawn(_build(plan, BASE))
		for id: String in _new_traits():
			var with_it := _build(plan, BASE + [id])
			if _drawn(with_it) == without:
				unchanged.append(plan + "/" + id)
			if not tester._is_finite(with_it):
				broken.append(plan + "/" + id)
	assert_eq(unchanged, [] as Array[String], "every trait changes the drawing")
	assert_eq(broken, [] as Array[String], "no NaN or infinite value")


func test_no_two_guts_or_two_energies_look_the_same() -> void:
	var alike: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for ids: Array[String] in [VolumeGuts.TRAITS, VolumeEnergies.TRAITS]:
			var seen := {}
			for id: String in ids:
				var drawn := _drawn(_build(plan, BASE + [id]))
				if seen.has(drawn):
					alike.append("%s: %s and %s" % [plan, seen[drawn], id])
				seen[drawn] = id
	assert_eq(alike, [] as Array[String], "each trait of a part has its own look")


func test_every_new_trait_lies_inside_the_picture() -> void:
	var outside: Array[String] = []
	var tester := BuildTest.new()
	for plan: String in CreatureForm.PLANS:
		for id: String in _new_traits():
			var creature := _build(plan, BASE + [id])
			for end: Vector3 in tester._ends(creature["primitives"]):
				var at := tester._project(end, creature["camera"])
				if absf(at.x) > 0.5 or absf(at.y) > 0.5:
					outside.append("%s/%s %s" % [plan, id, at])
					break
	assert_eq(outside, [] as Array[String], "every part lies inside the square picture")


func test_the_heaviest_trait_of_each_part_stays_within_the_limit() -> void:
	for plan: String in CreatureForm.PLANS:
		var heaviest := {}
		var rows := {}
		for entry: Dictionary in PartTraits.all():
			var id: String = entry["id"]
			var count: int = _build(plan, BASE + [id])["primitives"].size()
			for part: String in entry.get("parts", []):
				if count > rows.get(part, -1):
					rows[part] = count
					heaviest[part] = id
		assert_eq(heaviest.size(), 14, "a trait for each of the 14 parts")
		var held: Array = BASE.duplicate()
		for id: String in heaviest.values():
			if not held.has(id):
				held.append(id)
		var count: int = _build(plan, held)["primitives"].size()
		assert_true(
			count <= CreatureVolume.MOST_PRIMITIVES, "%s: %d rows for %s" % [plan, count, held]
		)


func test_without_part_traits_only_the_leading_metabolism_trait_shows() -> void:
	var s := CreatureBuild.read({"plan": "walker", "traits": ["strong_legs", "star_blood"]})
	assert_true(not s.of_parts)
	assert_eq(s.gut, "")
	assert_eq(s.energy, "")


func test_a_gut_and_an_energy_show_in_full_together() -> void:
	var s := CreatureBuild.read(
		{"plan": "walker", "traits": ["strong_legs", "long_gut", "metal_body"]}
	)
	assert_true(s.of_parts)
	assert_eq(s.gut, "long_gut")
	assert_eq(s.energy, "metal_body")
	assert_eq(_build("walker", ["strong_legs", "long_gut", "metal_body"])["energy"], 5)


func test_the_gut_wins_the_belly_over_an_energy_of_today() -> void:
	for energy: String in ["star_blood", "slow_burn"]:
		var with_gut := _build("walker", BASE + [energy, "short_gut"], true)
		var gut_only := _build("walker", BASE + ["short_gut"], true)
		var energy_only := _build("walker", BASE + [energy], true)
		assert_true(
			energy_only["features"][8] != gut_only["features"][8],
			energy + " alone paints the belly"
		)
		assert_eq(
			with_gut["features"][8],
			gut_only["features"][8],
			energy + " does not paint the belly over the gut"
		)
		for plan: String in CreatureForm.PLANS:
			assert_true(
				(
					_build(plan, BASE + [energy, "short_gut"], true)["primitives"]
					!= _build(plan, BASE + ["short_gut"], true)["primitives"]
				),
				energy + " still shows on a " + plan + " that has a gut"
			)


func test_todays_traits_draw_no_new_look() -> void:
	var changed: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for tree: Dictionary in ThreeTrees.trees():
			for path: Dictionary in tree["paths"]:
				for entry: Dictionary in path["traits"]:
					var s := CreatureBuild.read({"plan": plan, "traits": BASE + [entry["id"]]})
					if s.of_parts or s.gut != "" or s.energy != "":
						changed.append(plan + "/" + entry["id"])
					if _build(plan, BASE + [entry["id"]])["energy"] != 0:
						changed.append(plan + "/" + entry["id"])
	assert_eq(changed, [] as Array[String], "today's traits keep today's drawing")
