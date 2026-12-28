extends "res://tests/test_case.gd"

const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const VolumePartSkins := preload("res://src/render/volume_part_skins.gd")
const CreatureBuildTest := preload("res://tests/render/test_creature_build.gd")

const PAINT := CreatureBuildTest.PAINT
const DRAWN := CreatureBuildTest.DRAWN_PART_TRAITS
## The parts of the three trees, as in data/part_traits.json.
const PARTS: Array[String] = [
	"front",
	"back",
	"skin",
	"head",
	"tail",
	"breath",
	"eyes",
	"ears",
	"nose",
	"feelers",
	"voice",
	"food",
	"gut",
	"energy",
]


func _build(plan: String, traits: Array) -> Dictionary:
	var look := {"plan": plan, "traits": traits, "thickness": 100, "length": 100, "eyes": "pair"}
	return CreatureBuild.build(look, PAINT)


func _differs(a: Dictionary, b: Dictionary) -> bool:
	return a["primitives"] != b["primitives"] or a["features"] != b["features"]


func test_part_traits_load_from_their_file() -> void:
	assert_eq(PartTraits.trait_by_id("woolly_coat")["parts"], ["skin"])
	assert_eq(PartTraits.trait_by_id("no_such_trait"), {})


## Also on a body that stands up, since a risen coil or star has a long neck already.
func test_each_part_trait_changes_every_plan() -> void:
	var unchanged: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for base: Array in [["strong_legs"], ["strong_legs", "knuckle_walk"]]:
			var plain := _build(plan, base)
			for id: String in DRAWN:
				if not _differs(_build(plan, base + [id]), plain):
					unchanged.append("%s/%s/%s" % [plan, base.back(), id])
	assert_eq(unchanged, [] as Array[String], "every trait changes the drawing")


func test_a_part_trait_alone_grows_a_body() -> void:
	assert_eq(_build("walker", ["fat_tail"])["name"], "walker")


func test_two_traits_of_one_part_look_different() -> void:
	var same: Array[String] = []
	for plan: String in CreatureForm.PLANS:
		for i: int in DRAWN.size():
			for j: int in range(i + 1, DRAWN.size()):
				var a := DRAWN[i]
				var b := DRAWN[j]
				if PartTraits.trait_by_id(a)["parts"] != PartTraits.trait_by_id(b)["parts"]:
					continue
				if not _differs(_build(plan, ["strong_legs", a]), _build(plan, ["strong_legs", b])):
					same.append("%s: %s and %s" % [plan, a, b])
	assert_eq(same, [] as Array[String])


## A trait and the answer of the same drawing: the higher one shows, and nothing twice.
func test_a_trait_and_its_answer_draw_once() -> void:
	var pairs: Array[Array] = [
		[["woolly_coat", "deep_down"], ["deep_down"]],
		[["ever_fur", "winter_down"], ["ever_fur"]],
		[["ever_fur"], ["deep_down"]],
		[["woolly_coat"], ["winter_down"]],
		[["hard_shell", "spiked_shell"], ["thorn_shell"]],
	]
	for plan: String in CreatureForm.PLANS:
		for pair: Array in pairs:
			var both := _build(plan, ["strong_legs"] + pair[0])
			var alone := _build(plan, ["strong_legs"] + pair[1])
			assert_eq(both["primitives"], alone["primitives"], "%s %s" % [plan, pair])
			assert_eq(both["features"], alone["features"], "%s %s" % [plan, pair])


func test_the_skin_takes_the_colour_of_the_last_skin_held() -> void:
	var mirror_last := _build("walker", ["strong_legs", "woolly_coat", "mirror_hide"])
	assert_eq(mirror_last["skin"], VolumePartSkins.SILVER)
	assert_eq(mirror_last["features"][14], 1.0, "the coat keeps the silver")
	var coat_last := _build("walker", ["strong_legs", "mirror_hide", "woolly_coat"])
	assert_eq(coat_last["skin"], PAINT["skin"])
	assert_eq(coat_last["features"][14], 0.0, "the coat gives its colour")
	assert_eq(coat_last["features"][4], 1.0, "the coat still grows")


func test_fat_tails_give_way_to_a_fatter_answer() -> void:
	for plan: String in CreatureForm.PLANS:
		var answer := _build(plan, ["strong_legs", "double_belt"])
		var both := _build(plan, ["strong_legs", "fat_tail", "double_belt"])
		assert_eq(both["primitives"], answer["primitives"], plan)
		var store := _build(plan, ["strong_legs", "store_tail"])
		var stronger := _build(plan, ["strong_legs", "store_tail", "fat_belt", "fat_tail"])
		assert_eq(stronger["primitives"], store["primitives"], plan)


## One trait of each of the 14 parts, the one that adds most, still fits the shader.
func test_a_trait_in_every_part_fits_the_shader() -> void:
	for plan: String in CreatureForm.PLANS:
		var traits: Array[String] = []
		for part: String in PARTS:
			traits.append(_biggest_of(plan, part, traits))
		assert_eq(traits.size(), PARTS.size())
		var creature := _build(plan, traits)
		var count: int = (creature["primitives"] as Array).size()
		assert_true(count <= CreatureVolume.MAX_PRIMITIVES, "%s: %d primitives" % [plan, count])
		assert_eq((creature["features"] as PackedFloat32Array).size(), CreatureVolume.FEATURES)


## The trait of part that adds most primitives to a walker of Strong Legs on plan.
func _biggest_of(plan: String, part: String, taken: Array[String]) -> String:
	var best := ""
	var most := -1
	for entry: Dictionary in _part_traits():
		var id: String = entry["id"]
		if not (entry["parts"] as Array).has(part) or taken.has(id):
			continue
		var count: int = (_build(plan, ["strong_legs", id])["primitives"] as Array).size()
		if count > most:
			most = count
			best = id
	return best


func _part_traits() -> Array:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PartTraits.PATH))
	return data["traits"]
