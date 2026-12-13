extends "res://tests/test_case.gd"

const Starfield := preload("res://src/render/starfield.gd")
const GlobePreviewScene := preload("res://src/render/globe_preview.tscn")

const FIELD := Vector2(720, 1280)


func test_the_same_seed_gives_the_same_stars() -> void:
	var first := _field(42)
	var second := _field(42)
	for layer: int in first.layer_count():
		assert_eq(first.stars_of(layer), second.stars_of(layer))
	first.free()
	second.free()


func test_another_seed_gives_other_stars() -> void:
	var first := _field(42)
	var other := _field(43)
	assert_true(first.stars_of(0) != other.stars_of(0), "seed 43 has its own sky")
	first.free()
	other.free()


func test_layers_have_their_star_counts() -> void:
	var stars := _field(42)
	assert_eq(stars.layer_count(), 3)
	for layer: int in stars.layer_count():
		assert_eq(stars.stars_of(layer).size(), Starfield.COUNTS[layer])
	stars.free()


func test_the_near_layer_moves_most_for_the_same_turn() -> void:
	var stars := _field(42)
	stars.turn(100.0)
	var far := stars.layer_shift(0).x
	var middle := stars.layer_shift(1).x
	var near := stars.layer_shift(2).x
	assert_true(0.0 < far and far < middle and middle < near, "%s %s %s" % [far, middle, near])
	stars.free()


func test_the_near_layer_moves_most_for_the_same_scroll() -> void:
	var stars := _field(42)
	stars.scroll_to(200.0)
	var far := stars.layer_shift(0).y
	var near := stars.layer_shift(2).y
	assert_true(near < far and far < 0.0, "scrolling down moves stars up: %s %s" % [far, near])
	stars.free()


func test_a_layer_is_back_after_a_full_wrap() -> void:
	var stars := _field(42)
	for layer: int in stars.layer_count():
		var before := stars.positions(layer)
		stars.turn(FIELD.x / Starfield.DEPTHS[layer])
		_assert_same_places(stars.positions(layer), before, "turn, layer %d" % layer)
		stars.turn(-FIELD.x / Starfield.DEPTHS[layer])
		stars.scroll_to(FIELD.y / Starfield.DEPTHS[layer])
		_assert_same_places(stars.positions(layer), before, "scroll, layer %d" % layer)
		stars.scroll_to(0.0)
	stars.free()


func test_stars_stay_inside_the_field() -> void:
	var stars := _field(42)
	stars.turn(-12345.0)
	stars.scroll_to(9876.0)
	for layer: int in stars.layer_count():
		for at: Vector2 in stars.positions(layer):
			assert_true(Rect2(Vector2.ZERO, FIELD).has_point(at), "%s" % at)
	stars.free()


func test_the_globe_page_lays_out_the_stars_of_its_seed_behind_everything() -> void:
	var preview: Control = GlobePreviewScene.instantiate()
	preview.start_with(42, false)
	(Engine.get_main_loop() as SceneTree).root.add_child(preview)
	var shown: Starfield = preview.get_node("%Starfield")
	assert_eq(shown.get_index(), 0)
	assert_eq(shown.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	var expected := _field(42)
	assert_eq(shown.stars_of(2), expected.stars_of(2))
	assert_true(preview.get_node("%GlobeView/Viewport").transparent_bg, "stars show round it")
	expected.free()
	preview.free()


func test_turning_the_globe_moves_the_stars() -> void:
	var preview: Control = GlobePreviewScene.instantiate()
	preview.start_with(42, false)
	(Engine.get_main_loop() as SceneTree).root.add_child(preview)
	var shown: Starfield = preview.get_node("%Starfield")
	var before := shown.layer_shift(2)
	var drag := InputEventScreenDrag.new()
	drag.relative = Vector2(100, 0)
	preview.get_node("%GlobeView").gui_input.emit(drag)
	assert_true(shown.layer_shift(2).x > before.x, "a drag to the right moves the stars right")
	preview.free()


func test_scrolling_the_page_moves_the_stars_up() -> void:
	var preview: Control = GlobePreviewScene.instantiate()
	preview.start_with(42, false)
	(Engine.get_main_loop() as SceneTree).root.add_child(preview)
	var shown: Starfield = preview.get_node("%Starfield")
	(preview.get_node("%Scroll") as ScrollContainer).get_v_scroll_bar().value_changed.emit(300.0)
	assert_true(shown.layer_shift(2).y < 0.0, "stars move up as the page scrolls down")
	preview.free()


func _field(world_seed: int) -> Starfield:
	var stars := Starfield.new()
	stars.size = FIELD
	stars.lay_out(world_seed)
	return stars


func _assert_same_places(
	got: PackedVector2Array, expected: PackedVector2Array, label: String
) -> void:
	for i: int in expected.size():
		var a := got[i]
		var b := expected[i]
		# A star on the very edge may come back on the other side of it.
		var dx := absf(a.x - b.x)
		var dy := absf(a.y - b.y)
		var same := (
			(dx < 0.01 or absf(dx - FIELD.x) < 0.01) and (dy < 0.01 or absf(dy - FIELD.y) < 0.01)
		)
		if not same:
			assert_true(false, "%s: star %d at %s, was %s" % [label, i, a, b])
			return
