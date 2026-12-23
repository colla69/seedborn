extends "res://tests/test_case.gd"

const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePainter := preload("res://src/render/creature_painter.gd")
const SenseParts := preload("res://src/render/creature_sense_parts.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const SEED := 42
const BODY := {"id": "made_up_fins", "kind": "body", "tier": 1, "part": "fins", "material": "frost"}
const VIEW_SIZE := Vector2(720, 420)
const SENSE_PARTS: Array[String] = [
	"eyes",
	"compound_eyes",
	"eyestalks",
	"night_eyes",
	"whiskers",
	"horn",
	"fronds",
	"ears",
	"tongue",
	"heat_pits",
	"echo_clicks",
	"antennae",
	"scent_pits",
	"crest",
	"magnet_sense",
	"sky_compass",
	"spark_sense",
	"light_organs",
	"pressure_lines",
	"tremor_pads",
]
const TRAITS_PATH := "res://data/traits.json"
const WORDS_PATH := "res://data/trait_words.json"

var _planet: RefCounted = PlanetGenerator.generate(SEED, true)


func test_every_sense_part_has_a_drawer() -> void:
	var drawers := SenseParts.drawers()
	for part: String in SENSE_PARTS:
		assert_true(drawers.has(part), part)
	var words: Dictionary = _json(WORDS_PATH)
	for entry: Dictionary in words["parts"]["sense"]:
		if not entry.get("fusion", false):
			assert_true(SENSE_PARTS.has(entry["id"]), "%s is in the list" % entry["id"])


## Every part at every tier, on each bare plan and on each drop, adds shapes and keeps
## every point inside the view.
func test_every_part_draws_inside_the_view_on_every_plan_and_drop() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var view := CreatureView.new()
	view.size = VIEW_SIZE
	tree.root.add_child(view)
	var view_rect := Rect2(Vector2.ZERO, VIEW_SIZE)
	for plan: String in CreatureForm.PLANS:
		for is_drop: bool in [false, true]:
			var bare := CreaturePainter.paint(_form([], plan, is_drop, 0)).all_points().size()
			for part: String in SENSE_PARTS:
				for tier: int in range(1, 6):
					var form := _form([_sense(part, tier)], plan, is_drop, tier)
					var label := (
						"%s %s %s tier %d" % [part, plan, "drop" if is_drop else "body", tier]
					)
					var picture := CreaturePainter.paint(form)
					assert_true(picture.all_points().size() > bare, label + " draws")
					view.show_form(form)
					var outside := Array(view.drawn_points()).filter(
						func(point: Vector2) -> bool: return not view_rect.has_point(point)
					)
					assert_eq(outside.size(), 0, label)
	view.free()


func test_tier_one_and_tier_five_differ() -> void:
	for part: String in SENSE_PARTS:
		for plan: String in CreatureForm.PLANS:
			var low := CreaturePainter.paint(_form([_sense(part, 1)], plan, false, 1))
			var high := CreaturePainter.paint(_form([_sense(part, 5)], plan, false, 1))
			assert_true(low.all_points() != high.all_points(), "%s %s" % [part, plan])


func test_the_same_form_draws_the_same_shapes_twice() -> void:
	for part: String in SENSE_PARTS:
		var form := _form([_sense(part, 3)], "walker", false, 1)
		var first := CreaturePainter.paint(form)
		var second := CreaturePainter.paint(form)
		assert_eq(first.all_points(), second.all_points(), part)
		assert_eq(first.front.colors, second.front.colors, part)


## The white of the eye shows only once the species holds an eye part.
func test_a_form_with_no_sense_trait_draws_no_eye() -> void:
	for plan: String in CreatureForm.PLANS:
		for is_drop: bool in [false, true]:
			var label := "%s %s" % [plan, "drop" if is_drop else "body"]
			var bare := CreaturePainter.paint(_form([], plan, is_drop, 0))
			assert_true(not bare.front.colors.has(SenseParts.WHITE), label)
			var seeing := CreaturePainter.paint(_form([_sense("eyes", 1)], plan, is_drop, 0))
			assert_true(seeing.front.colors.has(SenseParts.WHITE), label + " with eyes")


func test_a_part_held_twice_draws_only_its_higher_tier() -> void:
	var twice := [_sense("horn", 4), _sense("horn", 2)]
	var both := CreaturePainter.paint(_form(twice, "walker", false, 0))
	var higher := CreaturePainter.paint(_form([_sense("horn", 4)], "walker", false, 0))
	assert_eq(both.all_points(), higher.all_points())


## The eye part with the highest tier takes the eyes; another adds one small pair.
func test_a_second_eye_part_adds_a_small_pair() -> void:
	var main := _sense("compound_eyes", 4)
	var other := _sense("eyes", 2)
	var one := CreaturePainter.paint(_form([main], "walker", false, 1))
	var two := CreaturePainter.paint(_form([other, main], "walker", false, 1))
	var other_alone := CreaturePainter.paint(_form([other], "walker", false, 1))
	var added: int = two.front.points.size() - one.front.points.size()
	var bare: int = CreaturePainter.paint(_form([], "walker", false, 1)).front.points.size()
	var one_eye := floori((other_alone.front.points.size() - bare) / 2.0)
	assert_eq(added, one_eye * 2, "a pair of the lower part's eyes")
	assert_true(two.front.colors.has(SenseParts.WHITE), "the pair is the lower part's look")
	assert_true(not one.front.colors.has(SenseParts.WHITE), "the facets have no white")


## Tremor pads sit on the feet of a creature with legs, under the belly of one without.
func test_tremor_pads_go_to_the_feet_when_there_are_legs() -> void:
	var legs := BODY.merged({"id": "made_up_legs", "part": "legs"}, true)
	var pads := _sense("tremor_pads", 2)
	var places := CreaturePainter.places_of(_form([], "walker", false, 0))
	var on_feet := CreaturePainter.paint(CreatureForm.of(SEED, _planet, [legs, pads]))
	var lowest := 0.0
	for point: Vector2 in on_feet.front.points:
		lowest = maxf(lowest, point.y)
	assert_true(lowest > CreaturePainter.GROUND_Y, "pads on the ground")
	var without := CreaturePainter.paint(_form([pads], "walker", false, 0))
	var belly: float = places["belly"][0]["at"].y
	for point: Vector2 in without.front.points:
		assert_true(point.y < CreaturePainter.GROUND_Y, "pads under the belly, not on the ground")
	assert_true(belly < CreaturePainter.GROUND_Y, "the belly is above the ground")


func test_a_fusion_draws_nothing_here() -> void:
	var fusion := _sense("eyes", 4).merged({"fusion": true}, true)
	var bare := CreaturePainter.paint(_form([], "walker", false, 0))
	var fused := CreaturePainter.paint(_form([fusion], "walker", false, 0))
	assert_eq(fused.all_points().size(), bare.all_points().size())


func test_every_handwritten_sense_trait_has_a_look() -> void:
	var looks: Dictionary = CreatureForm.looks()
	var traits: Array = _json(TRAITS_PATH)
	for entry: Dictionary in traits:
		if entry["kind"] == "sense" and not entry.get("fusion", false):
			assert_true(looks.has(entry["id"]), entry["id"])
			if looks.has(entry["id"]):
				var part: String = looks[entry["id"]]["part"]
				assert_true(SENSE_PARTS.has(part), "%s: %s is a sense part" % [entry["id"], part])


func test_every_look_names_a_known_part_and_material() -> void:
	var words: Dictionary = _json(WORDS_PATH)
	var parts: Array[String] = []
	for kind: String in words["parts"]:
		for entry: Dictionary in words["parts"][kind]:
			parts.append(entry["id"])
	var materials: Array[String] = []
	for entry: Dictionary in words["materials"]:
		materials.append(entry["id"])
	var looks: Dictionary = CreatureForm.looks()
	for id: String in looks:
		assert_true(parts.has(looks[id]["part"]), "%s: part %s" % [id, looks[id]["part"]])
		assert_true(
			materials.has(looks[id]["material"]), "%s: material %s" % [id, looks[id]["material"]]
		)


## A form of the traits on plan, with BODY unless it is a drop; the eye setting turns with
## turn, so every setting is drawn.
func _form(traits: Array, plan: String, is_drop: bool, turn: int) -> RefCounted:
	var held: Array = traits.duplicate()
	if not is_drop:
		held.push_front(BODY)
	var form: RefCounted = CreatureForm.of(SEED, _planet, held).on_plan(plan, is_drop)
	form.eyes = CreatureForm.EYES[turn % CreatureForm.EYES.size()]
	return form


func _sense(part: String, tier: int) -> Dictionary:
	return {
		"id": "made_up_%s_%d" % [part, tier],
		"kind": "sense",
		"tier": tier,
		"part": part,
		"material": "frost"
	}


func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
