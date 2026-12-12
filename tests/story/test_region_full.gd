extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")


## region_full tells of a land shared with a rival, so a region the species fills alone,
## at MAX_POPULATION, does not make it true.
func test_region_full_holds_only_beside_a_rival() -> void:
	var game := GameState.new_game(42, true)
	game.events = []
	game.pending_choice = GameState.NO_CHOICE
	game.populations = {0: GameState.MAX_POPULATION}
	var narration := Narration.create(game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS)
	assert_eq(game.rival_at(0), GameState.NO_RIVAL, "no rival holds region 0")
	assert_true(not narration._holds_numbers_fact("region_full", game, 0), "no rival there")
	game.rivals[0]["populations"][0] = 10
	game.populations[0] = game.cap(0)
	assert_true(narration._holds_numbers_fact("region_full", game, 0), "a rival shares it")


## region_crashed tells of deaths in the land. Those who died on the way to it never
## reached it, so they alone do not make it true, while the same number dying there does.
func test_deaths_on_the_way_are_no_crash_of_the_land_they_went_to() -> void:
	var game := GameState.new_game(42, true)
	game.events = []
	game.pending_choice = GameState.NO_CHOICE
	game.populations = {0: 100}
	var narration := Narration.create(game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS)
	narration._before = {0: 100}
	game.story.deaths = {0: {GameState.DEATH_TRAVEL: 100}}
	assert_true(not narration._holds_numbers_fact("region_crashed", game, 0), "died on the way")
	game.story.deaths = {0: {GameState.DEATH_HUNGER: 100}}
	assert_true(narration._holds_numbers_fact("region_crashed", game, 0), "died in the land")
