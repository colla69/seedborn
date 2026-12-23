extends "res://tests/test_case.gd"

const CreatureForm := preload("res://src/evolution/creature_form.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED := 42
const SENSE := {"id": "glow_eyes", "kind": "sense", "tier": 1}
const METABOLISM := {
	"id": "made_up_gut", "kind": "metabolism", "tier": 1, "part": "gut", "material": "loam"
}
const BODY := {"id": "made_up_fins", "kind": "body", "tier": 1, "part": "fins", "material": "frost"}


func test_the_same_seed_and_traits_give_the_same_form() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var first := CreatureForm.of(SEED, planet, [SENSE, BODY])
	var second := CreatureForm.of(SEED, planet, [SENSE, BODY])
	for field: String in ["plan", "drop", "contents", "thickness", "length", "eyes", "is_drop"]:
		assert_eq(second.get(field), first.get(field), field)
	assert_eq(second.parts, first.parts)


func test_200_seeds_give_every_plan_content_and_eye_setting() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var seen := {}
	for world_seed: int in 200:
		var form := CreatureForm.of(world_seed, planet, [])
		seen[form.plan] = true
		seen[form.contents] = true
		seen[form.eyes] = true
		assert_eq(form.drop, CreatureForm.DROPS[form.plan])
		assert_true(form.thickness >= 80 and form.thickness <= 120, "thickness")
		assert_true(form.length >= 80 and form.length <= 120, "length")
	for value: String in CreatureForm.PLANS + CreatureForm.CONTENTS + CreatureForm.EYES:
		assert_true(seen.has(value), value)


func test_it_stays_a_drop_until_a_body_trait() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	assert_true(CreatureForm.of(SEED, planet, []).is_drop, "no traits")
	assert_true(CreatureForm.of(SEED, planet, [SENSE, METABOLISM]).is_drop, "sense, metabolism")
	assert_true(not CreatureForm.of(SEED, planet, [SENSE, BODY]).is_drop, "a body trait")


## A generated trait brings its own part and material; a handwritten one takes them from
## data/creature_looks.json, and stays in the list with an empty part while it has none.
func test_each_trait_gives_one_part_but_the_origin_and_the_spark() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var origin := {"id": "seed_of_life", "kind": "origin", "tier": 0}
	var spark := {"id": "spark_of_mind", "kind": "sense", "tier": 5}
	var fusion := {
		"id": "made_up_fusion",
		"kind": "body",
		"tier": 4,
		"part": "watching_shell",
		"material": "stone",
		"fusion": true,
		"after": ["made_up_fins", "glow_eyes"],
	}
	var form := CreatureForm.of(SEED, planet, [origin, SENSE, BODY, fusion, spark])
	assert_eq(
		form.parts.map(func(part: Dictionary) -> String: return part["id"]),
		["glow_eyes", "made_up_fins", "made_up_fusion"]
	)
	assert_eq(form.parts[0]["part"], "eyes")
	assert_eq(form.parts[0]["material"], "sun")
	var unknown := {"id": "made_up_handwritten", "kind": "sense", "tier": 1}
	var without_look: Dictionary = CreatureForm.of(SEED, planet, [unknown]).parts[0]
	assert_eq(without_look["part"], "")
	assert_eq(without_look["material"], "")
	assert_eq(
		form.parts[1],
		{
			"id": "made_up_fins",
			"kind": "body",
			"tier": 1,
			"part": "fins",
			"material": "frost",
			"outside": "",
			"fusion": false,
			"after": [],
		}
	)
	var sail := {"id": "sun_sail", "kind": "metabolism", "tier": 1}
	assert_eq(CreatureForm.of(SEED, planet, [sail]).parts[0]["outside"], "sail")
	assert_true(form.parts[2]["fusion"], "fusion")
	assert_eq(form.parts[2]["after"], ["made_up_fins", "glow_eyes"])


## The skin takes the Body trait with the highest tier, at a tie the one unlocked last.
func test_the_skin_is_the_highest_body_trait_unlocked_last() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var low := BODY.merged({"id": "low", "material": "rust"}, true)
	var high := BODY.merged({"id": "high", "tier": 2, "material": "sun"}, true)
	var tie := BODY.merged({"id": "tie", "tier": 2, "material": "bone"}, true)
	assert_eq(CreatureForm.of(SEED, planet, [low, high, METABOLISM]).skin_material(), "sun")
	assert_eq(CreatureForm.of(SEED, planet, [high, low, tie]).skin_material(), "bone")
	assert_eq(CreatureForm.of(SEED, planet, [SENSE]).skin_material(), "")


func test_every_value_is_drawn_also_when_it_is_not_used() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var drop := CreatureForm.of(SEED, planet, [])
	var body := CreatureForm.of(SEED, planet, [BODY])
	assert_eq(body.eyes, drop.eyes)
	assert_eq(body.contents, drop.contents)


func test_every_handwritten_body_trait_has_a_known_look() -> void:
	var words: Dictionary = _json("res://data/trait_words.json")
	var part_ids: Array = words["parts"]["body"].map(
		func(part: Dictionary) -> String: return part["id"]
	)
	var materials: Array = words["materials"].map(
		func(material: Variant) -> String:
			return material["id"] if material is Dictionary else material
	)
	var looks := CreatureForm.looks()
	for entry: Dictionary in _json("res://data/traits.json"):
		if entry["kind"] != "body":
			continue
		var id: String = entry["id"]
		assert_true(looks.has(id), "%s has no entry in creature_looks.json" % id)
		var look: Dictionary = looks.get(id, {})
		assert_true(part_ids.has(look.get("part", "")), "%s: unknown part" % id)
		assert_true(materials.has(look.get("material", "")), "%s: unknown material" % id)
	assert_eq(looks["jelly_body"]["part"], "hide")
	assert_eq(looks["glass_frame"]["part"], "hide")


func test_only_giant_growth_grows_a_quarter_larger() -> void:
	var planet := PlanetGenerator.generate(SEED, true)
	var giant := {"id": "giant_growth", "kind": "body", "tier": 3}
	var sturdy := {"id": "sturdy_frame", "kind": "body", "tier": 1}
	assert_eq(CreatureForm.of(SEED, planet, [BODY]).size_percent, 100)
	assert_eq(CreatureForm.of(SEED, planet, [sturdy]).size_percent, 110)
	assert_eq(CreatureForm.of(SEED, planet, [giant]).size_percent, 125)
	assert_eq(CreatureForm.of(SEED, planet, [giant, sturdy]).size_percent, 125)
	assert_eq(CreatureForm.of(SEED, planet, [sturdy, giant]).size_percent, 125)
	for id: String in CreatureForm.looks():
		var size: int = int(CreatureForm.looks()[id].get("size", CreatureForm.NORMAL_SIZE))
		if id == "giant_growth":
			assert_eq(size, 125)
		elif id == "sturdy_frame":
			assert_eq(size, 110)
		else:
			assert_eq(size, CreatureForm.NORMAL_SIZE, id)


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
