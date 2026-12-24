extends "res://tests/test_case.gd"

const WebTestHook := preload("res://src/ui/web_test_hook.gd")
const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
## TEST_SEED in web-tests/game.mjs.
const WEB_TEST_SEED := 43
## The browser plays the game's own map, so these tests do too.
const FULL_MAP := true


func test_the_state_names_the_screen_and_its_visible_buttons() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	# Seed 42 opens on a choice, whose card hides Evolve until it is answered.
	Phone.screen_of(phone).get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	var state := WebTestHook.state_of(Phone.screen_of(phone))
	assert_eq(state["screen"], "MapScreen")
	assert_true(state["buttons"].has("EvolveButton"), str(state["buttons"].keys()))
	var rect: Array = state["buttons"]["EvolveButton"]
	assert_true(rect[2] > 0 and rect[3] > 0, "has a size: %s" % [rect])
	phone.free()


func test_the_state_counts_the_stars_of_the_open_globe_page() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var map := Phone.screen_of(phone)
	assert_true(not WebTestHook.state_of(map).has("stars"), "no stars on the map")
	map.get_node("%GlobeButton").pressed.emit()
	await Phone.lay_out()
	assert_true(WebTestHook.state_of(map).get("stars", 0) > 0, "the globe page shows stars")
	phone.free()


## The browser test taps the top bar's values and the creature, and reads the full view's
## zoom.
func test_the_state_shows_the_tap_areas_and_the_zoom_of_the_creature() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var map := Phone.screen_of(phone)
	var state := WebTestHook.state_of(map)
	assert_eq(state["areas"].keys(), ["Values"], "only the values before the sheet opens")
	assert_true(not state.has("creature_zoom"), "no full view yet")
	map.get_node("%TopBar").stats_pressed.emit()
	await Phone.lay_out()
	assert_true(WebTestHook.state_of(map)["areas"].has("Creature"), "the creature on the sheet")
	var form := CreatureForm.of(game.world_seed, game.planet, game.species_traits())
	map.find_child("SpeciesSheet", true, false).call("full_view").call("open", form)
	assert_eq(WebTestHook.state_of(map)["creature_zoom"], 1.0)
	phone.free()


func test_a_seed_in_the_query_is_read() -> void:
	assert_eq(WebTestHook.seed_in_query("?test=1&seed=42"), 42)
	assert_eq(WebTestHook.seed_in_query("?seed=7&test=1"), 7)
	assert_eq(WebTestHook.seed_in_query("?test=1"), WebTestHook.NO_SEED)
	assert_eq(WebTestHook.seed_in_query("?test=1&seed=x"), WebTestHook.NO_SEED)
	assert_eq(WebTestHook.seed_in_query("?test=1&myseed=3"), WebTestHook.NO_SEED)


func test_a_creature_size_in_the_query_is_read() -> void:
	assert_eq(WebTestHook.creature_size_in_query("?test=1&seed=43&creature_size=96"), 96)
	assert_eq(WebTestHook.creature_size_in_query("?test=1&seed=43"), WebTestHook.NO_SIZE)
	assert_eq(WebTestHook.creature_size_in_query("?test=1&creature_size=0"), WebTestHook.NO_SIZE)
	assert_eq(WebTestHook.creature_size_in_query("?test=1&creature_size=x"), WebTestHook.NO_SIZE)


func test_creature_steps_in_the_query_are_read() -> void:
	var asked := WebTestHook.creature_steps_in_query(
		"?test=1&creature_steps=living_rock,breathless"
	)
	assert_eq(asked, ["living_rock", "breathless"] as Array[String])
	assert_eq(WebTestHook.creature_steps_in_query("?test=1&seed=43"), [] as Array[String])
	assert_eq(WebTestHook.creature_steps_in_query("?creature_steps="), [] as Array[String])


## The browser drag tests play WEB_TEST_SEED. A tree that fits the screen cannot scroll,
## and those tests then fail, as they did at random while each test played a random seed.
## The tree shows one tier per page (research/concept.md, 22 Dec 2026), so its canvas is
## wider than the screen and a sideways swipe must move it.
func test_the_web_test_seed_has_a_tree_that_scrolls_both_ways() -> void:
	var game := GameState.new_game(WEB_TEST_SEED, true)
	var phone := Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var scroll := Phone.screen_of(phone).find_child("Scroll", true, false) as ScrollContainer
	var down := scroll.get_v_scroll_bar()
	var across := scroll.get_h_scroll_bar()
	assert_true(down.max_value - down.page > 0, "scrolls up and down")
	assert_true(across.max_value - across.page > 0, "scrolls sideways")
	phone.free()


## openGame in web-tests/game.mjs expects no event choice over the map at the start. When
## seed 42 opened with a volcano choice, every browser test broke: first from the 30-hex
## map, then from the inner starts of #424, which moved the seed to 43.
func test_the_web_test_seed_opens_with_no_choice() -> void:
	var game := GameState.new_game(WEB_TEST_SEED, true)
	assert_eq(game.pending_choice, -1)


## The hook reads the page address through JavaScriptBridge, which a headless run cannot
## fake. So this checks the source: a merge once dropped the call, and the map screen
## played a random seed again, which broke the browser tests that need seed 42.
func test_the_map_screen_asks_the_hook_for_its_first_seed() -> void:
	var source := FileAccess.get_file_as_string("res://src/game/map_screen.gd")
	assert_true(source.contains("WebTestHook.requested_seed()"), "map_screen.gd reads the seed")
