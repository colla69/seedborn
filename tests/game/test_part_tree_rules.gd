## The windows of the part-tree screen, the whole animal and the close-up of its area, and
## the rows of part buttons: four parts stand two by two, any other count three in a row.
extends "res://tests/test_case.gd"

const Scene := preload("res://src/game/part_tree_screen.tscn")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const GameState := preload("res://src/game/game_state.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePlaces := preload("res://src/render/creature_places.gd")
const Build := preload("res://tests/render/test_creature_build.gd")

const SEED := 42
const LEGS := "strong_legs"
## The phone, and the gap under its tabs as the screen lays it out at 720×1280.
const VIEW := Vector2(720, 1280)
const GAP := Rect2(12, 184, 696, 532)


func test_the_close_up_of_every_part_zooms_a_little_and_shows_it_in_the_gap() -> void:
	for plan: String in CreatureForm.PLANS:
		var creature := Build._build(plan, [])
		var places: Dictionary = creature["places"]
		var whole := PartTreeRules.whole_window(places[CreaturePlaces.ANIMAL], VIEW, GAP)
		for tree_id: String in PartTreeRules.TREE_IDS:
			for part: String in PartTraits.parts_of(tree_id):
				var place: Rect2 = places.get(part, places[CreaturePlaces.ANIMAL])
				var window := _close_window(place, part, places, whole)
				var zoom := whole.size.x / window.size.x
				var at := "%s %s" % [plan, part]
				assert_true(zoom >= 1.0 - 0.001, "%s: as close as the whole animal at least" % at)
				assert_true(zoom <= PartTreeRules.MOST_CLOSE_ZOOM + 0.001, "%s: not too close" % at)
				var seen := PartTreeRules.on_view(place.get_center(), window, VIEW.x)
				assert_true(GAP.grow(0.01).has_point(seen), "%s: it shows in the gap" % at)


## The owner saw only the feelers and the top of the head on 29 Dec 2026: the close-up shows
## the whole head.
func test_the_close_up_of_feather_feelers_shows_the_whole_head_on_every_plan() -> void:
	for plan: String in CreatureForm.PLANS:
		var without := Build._build(plan, [])
		var wearing := Build._build(plan, ["feather_feelers"])
		var places: Dictionary = wearing["places"]
		var place := CreaturePlaces.of_trait(without, wearing, "feelers")
		var whole := PartTreeRules.whole_window(places[CreaturePlaces.ANIMAL], VIEW, GAP)
		var window := _close_window(place, "feelers", places, whole)
		var head: Rect2 = places[CreaturePlaces.HEAD]
		assert_true(window.encloses(head), "%s: %s holds the head %s" % [plan, window, head])


func test_the_area_of_a_trunk_part_is_its_place_alone() -> void:
	var places: Dictionary = Build._build("walker", [])["places"]
	var gut: Rect2 = places["gut"]
	assert_eq(PartTreeRules.area_of(gut, "gut", places), gut)


func test_the_whole_animal_stands_with_its_feet_under_the_gap() -> void:
	for plan: String in CreatureForm.PLANS:
		var animal: Rect2 = Build._build(plan, [])["places"][CreaturePlaces.ANIMAL]
		var whole := PartTreeRules.whole_window(animal, VIEW, GAP)
		var feet := PartTreeRules.on_view(animal.end, whole, VIEW.x)
		assert_eq(roundi(feet.y), roundi(GAP.end.y + PartTreeRules.FEET_UNDER_GAP), plan)
		var left := PartTreeRules.on_view(animal.position, whole, VIEW.x)
		assert_true(left.x >= 0.0 and feet.x <= VIEW.x, "%s: as wide as the view at most" % plan)


## Listening Feet grows on the ears but lies at the feet: the close-up must look at the feet.
func test_the_close_up_of_listening_feet_looks_at_the_feet() -> void:
	var without := Build._build("walker", [LEGS])
	var wearing := Build._build("walker", [LEGS, "listening_feet"])
	var place := CreaturePlaces.of_trait(without, wearing, "ears")
	var head: Rect2 = without["places"][CreaturePlaces.HEAD]
	var whole := PartTreeRules.whole_window(without["places"][CreaturePlaces.ANIMAL], VIEW, GAP)
	var window := _close_window(place, "ears", wearing["places"], whole)
	var head_window := _close_window(head, CreaturePlaces.HEAD, without["places"], whole)
	assert_true(window.encloses(place), "the window holds the feet")
	assert_true(place.get_center().y > head.get_center().y, "the feet lie under the head")
	assert_true(window.get_center().y > head_window.get_center().y, "it looks lower than the head")


## The zoom bar: 1 is the whole animal, below it the whole grows around the middle of the
## gap, from the close-up's zoom on it is the close-up at that zoom, and 3 still shows the part
## in the gap.
func test_the_zoom_window_meets_the_whole_and_the_close_up_on_a_phone() -> void:
	for plan: String in CreatureForm.PLANS:
		var places: Dictionary = Build._build(plan, [])["places"]
		var place: Rect2 = places[CreaturePlaces.HEAD]
		var area := PartTreeRules.area_of(place, CreaturePlaces.HEAD, places)
		var whole := PartTreeRules.whole_window(places[CreaturePlaces.ANIMAL], VIEW, GAP)
		var at := func(zoom: float) -> Rect2:
			return PartTreeRules.zoom_window(zoom, place, area, whole, VIEW, GAP)
		var close := PartTreeRules.close_zoom(area, whole, VIEW, GAP)
		var close_window := PartTreeRules.close_window(place, area, whole, VIEW, GAP)
		assert_true(_near(at.call(1.0), whole), "%s: 1 is the whole animal" % plan)
		if close > 1.0:
			assert_true(_near(at.call(close), close_window), "%s: the close-up at its zoom" % plan)
		var widest: Rect2 = at.call(PartTreeRules.LEAST_ZOOM)
		assert_true(widest.encloses(whole), "%s: 0.7 holds the whole window" % plan)
		var middle := PartTreeRules.on_view(
			whole.position + GAP.get_center() * whole.size.x / VIEW.x, widest, VIEW.x
		)
		assert_true(middle.distance_to(GAP.get_center()) < 0.5, "%s: around the gap" % plan)
		var between: Rect2 = at.call(PartTreeRules.MOST_CLOSE_ZOOM)
		assert_true(
			absf(between.size.x - whole.size.x / PartTreeRules.MOST_CLOSE_ZOOM) < 0.001,
			"%s: 1.6 is 1.6 times closer" % plan
		)
		var most: Rect2 = at.call(PartTreeRules.MOST_ZOOM)
		assert_true(
			absf(most.size.x - whole.size.x / PartTreeRules.MOST_ZOOM) < 0.001,
			"%s: 3 is three times closer" % plan
		)
		var seen := PartTreeRules.on_view(place.get_center(), most, VIEW.x)
		assert_true(GAP.grow(0.01).has_point(seen), "%s: at 3 the part is in the gap" % plan)


func test_four_parts_stand_two_in_a_row_and_other_counts_three() -> void:
	assert_eq(PartTreeRules.parts_per_row(4), 2, "four: two in a row")
	assert_eq(PartTreeRules.parts_per_row(3), 3, "three: one row")
	assert_eq(PartTreeRules.parts_per_row(5), 3, "five: three and two")


## No tab has four parts yet, but Metabolism will (#713): its buttons must stand two by two.
func test_the_screen_shows_four_parts_in_two_rows_of_two() -> void:
	var screen: Control = Scene.instantiate()
	screen.start_with(GameState.new_game(SEED, true))
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var parts: Array[String] = []
	parts.assign(
		PartTraits.parts_of("body").slice(0, 3) + PartTraits.parts_of("senses").slice(0, 1)
	)
	screen.call("_build_parts", parts)
	var rows: Array[int] = []
	for row: Node in (screen.get("_parts") as Node).get_children():
		rows.append(row.get_child_count())
	assert_eq(rows, [2, 2] as Array[int], "two rows of two")
	screen.free()


static func _near(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) < 0.001 and a.size.distance_to(b.size) < 0.001


func _close_window(place: Rect2, part: String, places: Dictionary, whole: Rect2) -> Rect2:
	var area := PartTreeRules.area_of(place, part, places)
	return PartTreeRules.close_window(place, area, whole, VIEW, GAP)
