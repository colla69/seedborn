extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ShrinkInfo := preload("res://src/game/shrink_info.gd")


func test_a_region_dying_of_hunger_faster_than_born_shrinks_and_names_hunger_with_the_fit() -> void:
	var game := _game_holding(5)
	game.last_births = {5: 100}
	game.last_deaths = {5: _deaths({GameState.DEATH_AGE: 50, GameState.DEATH_HUNGER: 1250})}
	assert_eq(ShrinkInfo.shrinking(game), [5] as Array[int])
	var text := ShrinkInfo.text(game, 5)
	assert_true(text.begins_with("Shrinking: −1,200 since the last 1,000 years began."), text)
	assert_true(text.contains("Hunger: 1,250."), text)
	assert_true(text.contains("(fit %d%%)" % game.fit(5)), text)
	assert_true(text.contains("Move some away, or evolve: "), text)


func test_a_growing_region_does_not_shrink_and_has_no_text() -> void:
	var game := _game_holding(5)
	game.last_births = {5: 500}
	game.last_deaths = {5: _deaths({GameState.DEATH_AGE: 200, GameState.DEATH_HUNGER: 100})}
	assert_eq(ShrinkInfo.shrinking(game), [] as Array[int])
	assert_eq(ShrinkInfo.text(game, 5), "")


func test_age_alone_is_never_a_cause() -> void:
	var game := _game_holding(5)
	game.last_births = {5: 0}
	game.last_deaths = {5: _deaths({GameState.DEATH_AGE: 900})}
	assert_eq(ShrinkInfo.shrinking(game), [5] as Array[int])
	var text := ShrinkInfo.text(game, 5)
	assert_eq(text.split("\n").size(), 1, text)
	assert_true(not text.to_lower().contains("age"), text)


func test_causes_are_listed_biggest_first() -> void:
	var game := _game_holding(5)
	game.last_births = {5: 0}
	var deaths := {
		GameState.DEATH_AGE: 5000,
		GameState.DEATH_HUNGER: 10,
		GameState.DEATH_PREDATORS: 300,
		GameState.DEATH_RIVALS: 40,
		GameState.DEATH_TRAVEL: 2,
		GameState.DEATH_EVENTS: 120,
	}
	game.last_deaths = {5: _deaths(deaths)}
	var lines := ShrinkInfo.text(game, 5).split("\n")
	assert_eq(lines.size(), 6, str(lines))
	assert_true(lines[1].begins_with("Predators: 300."), lines[1])
	assert_true(lines[2].begins_with("Events: 120. Endure by: "), lines[2])
	assert_eq(lines[3], "Fights with rivals: 40.")
	assert_true(lines[4].begins_with("Hunger: 10."), lines[4])
	assert_eq(lines[5], "Lost on the way here: 2.")


## The owner's case: a population moved into a region bigger than its food dies of hunger.
func test_a_region_crowded_over_its_food_shrinks_of_hunger_after_one_step() -> void:
	var game := GameState.new_game(42, true)
	# Seed 42 opens on a choice about where the species lives; answer it first.
	game.stay()
	game.events = []
	game.predators = {}
	var region_id: int = game.populations.keys()[0]
	game.populations = {region_id: GameState.MAX_POPULATION}
	assert_true(GameState.food(game.fit(region_id)) < GameState.MAX_POPULATION, "over its food")
	game.start_skip()
	game.run_step(0)
	assert_eq(ShrinkInfo.shrinking(game), [region_id] as Array[int], str(game.last_deaths))
	assert_true(ShrinkInfo.text(game, region_id).contains("Hunger"), str(game.last_deaths))


func _game_holding(region_id: int) -> RefCounted:
	var game := GameState.new_game(42, true)
	game.populations = {region_id: 3000}
	return game


static func _deaths(counts: Dictionary) -> Dictionary:
	var all := {
		GameState.DEATH_AGE: 0,
		GameState.DEATH_HUNGER: 0,
		GameState.DEATH_EVENTS: 0,
		GameState.DEATH_PREDATORS: 0,
		GameState.DEATH_RIVALS: 0,
		GameState.DEATH_TRAVEL: 0,
	}
	all.merge(counts, true)
	return all
