## The Debug page that shows the new creature for each trait on each body plan.
extends "res://tests/test_case.gd"

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const GameState := preload("res://src/game/game_state.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")

var _drawn: Array[Dictionary] = []


func test_the_page_lists_every_path_trait_and_every_answer_with_what_it_needs() -> void:
	var steps := CreatureSteps.steps()
	assert_eq(steps.size(), 100, "70 path traits and 30 answers")
	var ids := {}
	var names := {}
	for step: Dictionary in steps:
		ids[step["id"]] = true
		names[step["name"]] = true
		var traits: Array = step["traits"]
		assert_eq(traits.back(), step["id"], "%s shows the trait itself" % step["id"])
	assert_eq(ids.size(), 100, "each trait once")
	assert_eq(names.size(), 100, "each with its own name")
	var knuckle := _step("knuckle_walk")
	assert_eq(knuckle["traits"], ["strong_legs", "knuckle_walk"], "a step with the one before")
	var second := _step("ever_fur")
	assert_eq(second["traits"], ["strong_legs", "woolly_coat", "ever_fur"], "level 2 with 1")


func test_the_creature_has_the_seeds_look_and_the_land_of_its_home() -> void:
	var game := GameState.new_game(3, true, true)
	var page := CreatureSteps.new()
	page.start_with(game)
	var index := CreatureSteps.steps().find(_step("big_eyes"))
	var seed_form: RefCounted = CreatureForm.of(game.world_seed, game.planet, [])
	var look := {
		"plan": "star",
		"traits": _step("big_eyes")["traits"],
		"thickness": seed_form.thickness,
		"length": seed_form.length,
		"eyes": seed_form.eyes,
	}
	var paint := CreatureBuild.colours(game.planet, GroupCreature.shown_biome(game))
	assert_eq(page.creature_of(index, "star"), CreatureBuild.build(look, paint))
	page.free()


## A plan chosen while a picture is drawn is drawn once that drawing ends, and only the
## latest choice: the page never shows a picture of a choice that is gone.
func test_a_choice_made_during_a_drawing_is_drawn_next() -> void:
	var page := _open_page()
	# The shader's warm-up and the first picture, both of the seed's plan.
	await _frames(1)
	page.choose(3, "coil")
	page.choose(4, "bell")
	await _frames(6)
	var shown: Dictionary = _drawn.back()
	assert_eq(shown, page.creature_of(4, "bell"), "the latest choice")
	assert_true(not _drawn.has(page.creature_of(3, "coil")), "never the one in between")
	assert_true(page.times().has("bell"), "its milliseconds")
	page.free()


## A browser test asks for step 5 of each planet path: the page draws them one after
## another, each on the next body plan, and leaves out an id it does not know.
func test_steps_asked_for_are_drawn_in_turn() -> void:
	var page := _open_page()
	var ids: Array[String] = ["living_rock", "no_such_trait", "breathless"]
	page.draw_in_turn(ids)
	await _frames(10)
	var drawn: Array[String] = page.drawn_ids()
	assert_eq(drawn.slice(drawn.size() - 2), ["living_rock", "breathless"] as Array[String])
	var plans := CreatureForm.PLANS
	var index := CreatureSteps.steps().find(_step("breathless"))
	var plan: String = plans[(drawn.size() - 1) % plans.size()]
	assert_eq(_drawn.back(), page.creature_of(index, plan), "on the next plan")
	page.free()


## The headless run cannot draw: the page says so in words.
func test_a_renderer_that_cannot_draw_is_named() -> void:
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(3, true, true))
	page.drawer = func(_parent: Node, _creature: Dictionary, _side: int) -> Texture2D: return null
	(Engine.get_main_loop() as SceneTree).root.add_child(page)
	await _frames(1)
	assert_true(page.cannot_draw())
	assert_true(page.times().is_empty())
	page.free()


func _open_page() -> Control:
	_drawn.clear()
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(3, true, true))
	page.drawer = _slow_draw
	(Engine.get_main_loop() as SceneTree).root.add_child(page)
	return page


## Like a real draw, it takes a frame.
func _slow_draw(_parent: Node, creature: Dictionary, _side: int) -> Texture2D:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_drawn.append(creature)
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


func _frames(count: int) -> void:
	for _frame: int in count:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _step(id: String) -> Dictionary:
	for step: Dictionary in CreatureSteps.steps():
		if step["id"] == id:
			return step
	return {}
