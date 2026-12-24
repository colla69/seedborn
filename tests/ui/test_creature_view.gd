extends "res://tests/test_case.gd"

const CreatureView := preload("res://src/ui/creature_view.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")

const PAINT := {
	"skin": Color(0.5, 0.6, 0.4),
	"belly": Color(0.8, 0.8, 0.7),
	"dark": Color(0.2, 0.25, 0.2),
	"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)],
}

var _draws := 0


func _fake_draw(_parent: Node, _drawn: Dictionary) -> Texture2D:
	_draws += 1
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


func _creature(traits: Array) -> Dictionary:
	var look := {"plan": "walker", "traits": traits, "thickness": 100, "length": 100}
	return CreatureBuild.build(look, PAINT)


func _view() -> CreatureView:
	var view := CreatureView.new()
	view.drawer = _fake_draw
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	return view


func test_a_creature_is_drawn_once_for_each_change() -> void:
	_draws = 0
	var view := _view()
	var walker := _creature(["strong_legs"])
	var seeing := _creature(["strong_legs", "big_eyes"])
	await view.show_creature(walker)
	await view.show_creature(walker)
	assert_eq(_draws, 1, "the same creature again is not drawn again")
	await view.show_creature(seeing)
	assert_eq(_draws, 2)
	await view.show_creature(walker)
	assert_eq(_draws, 2, "a creature shown before comes from the cache")
	for _frame: int in 5:
		await view.get_tree().process_frame
	assert_eq(_draws, 2, "breathing never draws again")
	assert_true(view.shown_picture().texture != null)
	view.free()


func test_the_cache_keeps_the_last_eight() -> void:
	_draws = 0
	var view := _view()
	var ids: Array[String] = [
		"big_eyes",
		"big_ears",
		"long_whiskers",
		"hard_shell",
		"fins",
		"pincers",
		"quills",
		"sun_skin",
		"stone_gut"
	]
	for id: String in ids:
		await view.show_creature(_creature(["strong_legs", id]))
	assert_eq(_draws, 9)
	await view.show_creature(_creature(["strong_legs", ids[8]]))
	assert_eq(_draws, 9, "the newest is kept")
	await view.show_creature(_creature(["strong_legs", ids[0]]))
	assert_eq(_draws, 10, "the oldest was dropped")
	view.free()
