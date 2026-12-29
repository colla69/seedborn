## The Debug page that shows the new creature for each trait on each body plan.
extends "res://tests/test_case.gd"

const CreatureSteps := preload("res://src/ui/creature_steps.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const GameState := preload("res://src/game/game_state.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")

## Every id that web-tests/phone.spec.mjs queues with ?creature_steps=.
const BROWSER_QUEUED: Array[String] = [
	"light_speech",
	"light_weaver",
	"endless_body",
	"fungus_garden",
	"living_island",
	"living_rock",
	"land_feeler",
	"weather_nose",
	"breathless",
	"inner_sun",
	"facet_body",
	"walking_tree",
	"great_web",
	"field_sight",
	"living_lightning",
	"acid_heart",
	"sea_reader",
	"swarm_gulp",
	"burning_sweat",
	"sea_strider",
	"lava_whale",
	"great_burrower",
	"ice_breaker",
	"one_mind",
	"stone_sight",
	"frozen_sleep",
	"fire_breath",
]

var _drawn: Array[Dictionary] = []


func test_the_page_lists_every_part_trait_and_every_answer_with_what_it_needs() -> void:
	var steps := CreatureSteps.steps()
	var total: int = ThreeTrees.answers().size()
	for tree_id: String in PartTraits.trees():
		for part: String in PartTraits.parts_of(tree_id):
			total += PartTraits.ids_on_part(part).size()
	assert_eq(steps.size(), total, "every trait of every part and every answer")
	var names := {}
	for step: Dictionary in steps:
		names[step["name"]] = true
		if step.has("traits"):
			var traits: Array = step["traits"]
			assert_eq(traits.back(), step["id"], "%s shows the trait itself" % step["id"])
	assert_eq(names.size(), total, "each with its own name")
	var second := _step("deep_down")
	assert_eq(second["traits"], ["strong_legs", "winter_down", "deep_down"], "level 2 with 1")


func test_the_creature_has_the_seeds_look_and_the_land_of_its_home() -> void:
	var game := GameState.new_game(3, true)
	var page := CreatureSteps.new()
	page.start_with(game)
	var index := CreatureSteps.steps().find(_step("deep_down"))
	var seed_form: RefCounted = CreatureForm.of(game.world_seed)
	var look := {
		"plan": "star",
		"traits": _step("deep_down")["traits"],
		"thickness": seed_form.thickness,
		"length": seed_form.length,
		"eyes": seed_form.eyes,
	}
	var paint := CreatureBuild.colours(game.planet, GroupCreature.shown_biome(game))
	assert_eq(page.creature_of(index, "star"), CreatureBuild.build(look, paint))
	page.free()


## The browser tests queue traits that only some planets grow, so the page grows each
## trait on its way whatever the planet of the game.
func test_every_trait_the_browser_tests_queue_is_grown_on_seed_3() -> void:
	var plan: String = CreatureForm.of(GameState.new_game(3, true).world_seed).plan
	for id: String in BROWSER_QUEUED:
		assert_true(CreatureSteps.way_of(id, plan).held().has(id), "%s is grown" % id)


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


## The browser tests draw the traits of planets and seas this way, one after another.
func test_queued_steps_are_drawn_one_after_another() -> void:
	_drawn.clear()
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(3, true))
	page.drawer = _slow_draw
	var queued: Array[String] = ["inner_sun", "no_such_trait", "lava_whale"]
	page.queue_steps(queued)
	(Engine.get_main_loop() as SceneTree).root.add_child(page)
	await _frames(8)
	var first: String = CreatureSteps.steps()[0]["id"]
	assert_eq(page.drawn_steps(), [first, "inner_sun", "lava_whale"])
	assert_eq(_drawn[0].get("window"), CreatureSteps.TALL_WINDOW, "the untimed first is tall")
	assert_true(not _drawn.back().has("window"), "the steps show the whole square")
	page.free()


## The headless run cannot draw: the page says so in words.
func test_a_renderer_that_cannot_draw_is_named() -> void:
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(3, true))
	page.drawer = func(_parent: Node, _creature: Dictionary, _side: int) -> Texture2D: return null
	(Engine.get_main_loop() as SceneTree).root.add_child(page)
	await _frames(1)
	assert_true(page.cannot_draw())
	assert_true(page.times().is_empty())
	page.free()


func _open_page() -> Control:
	_drawn.clear()
	var page := CreatureSteps.new()
	page.start_with(GameState.new_game(3, true))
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
