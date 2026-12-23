extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Decline := preload("res://src/game/decline.gd")
const EndInfo := preload("res://src/game/end_info.gd")

const ICE := "event:ice_age"


func test_the_fall_names_years_population_and_regions() -> void:
	var game := _game_with([233_000, 100_000, 5_000, 2_000, 1_000], 62, {ICE: 1})
	assert_eq(
		EndInfo.fall_text(game),
		"In their last 5,000 years they fell from 233,000 in 62 regions to none."
	)


func test_one_region_is_singular() -> void:
	var game := _game_with([100], 1, {ICE: 1})
	assert_eq(
		EndInfo.fall_text(game), "In their last 1,000 years they fell from 100 in 1 region to none."
	)


func test_at_most_three_causes_show_with_their_share() -> void:
	var losses := {
		ICE: 84,
		GameState.DEATH_HUNGER: 8,
		GameState.DEATH_PREDATORS: 5,
		GameState.DEATH_RIVALS: 3,
	}
	var game := _game_with([100], 1, losses)
	assert_eq(
		EndInfo.causes_text(game),
		"What they died of\nIce Age, over the whole planet: 84%\nHunger: 8%\nPredators: 5%"
	)


func test_causes_below_one_percent_are_left_out_but_the_biggest() -> void:
	var game := _game_with([100], 1, {GameState.DEATH_TRAVEL: 1000, GameState.DEATH_RIVALS: 1})
	assert_eq(EndInfo.causes_text(game), "What they died of\nLost on the way: 100%")


func test_a_regional_event_has_no_whole_planet() -> void:
	var game := GameState.new_game(1, true)
	assert_eq(EndInfo.cause_name(game, "event:volcano"), "Volcano")
	assert_eq(EndInfo.cause_name(game, Decline.TOO_FEW_BIRTHS), "Too few births")
	assert_eq(EndInfo.cause_name(game, GameState.DEATH_RIVALS), "Fights with rivals")


func test_each_biggest_cause_has_its_why() -> void:
	var expected := {
		ICE:
		(
			"While the Ice Age lasted, too few were born to replace the old. The longer a"
			+ " species lives, the less it loses: Toughness and Hardiness lengthen its life."
		),
		GameState.DEATH_HUNGER:
		(
			"There were more of them than the land could feed. It helps to spread early and"
			+ " to evolve for the land."
		),
		GameState.DEATH_PREDATORS:
		(
			"Predators ate more of them than were born. It helps to evolve a trait that"
			+ " protects against them, or to move away."
		),
		GameState.DEATH_RIVALS:
		(
			"They lost their fights with rivals. It helps to attack only where the fight looks"
			+ " good, and to leave land you cannot hold."
		),
		GameState.DEATH_TRAVEL:
		(
			"Too many died on the way to new land. It helps to move less often and to land"
			+ " that is near."
		),
		Decline.TOO_FEW_BIRTHS:
		(
			"Too few were born to replace the old, because the land did not suit them. It"
			+ " helps to evolve for the land."
		),
	}
	for key: String in expected:
		assert_eq(EndInfo.why_text(_game_with([100], 1, {key: 1})), expected[key], key)


func test_a_game_without_skips_has_no_text() -> void:
	var game := GameState.new_game(1, true)
	assert_eq(EndInfo.fall_text(game), "")
	assert_eq(EndInfo.causes_text(game), "")
	assert_eq(EndInfo.why_text(game), "")


## A game whose skips started with these populations, the first in this many regions, and
## lost losses in the last.
static func _game_with(populations: Array, regions: int, losses: Dictionary) -> GameState:
	var game := GameState.new_game(1, true)
	for population: int in populations:
		game.decline.skips.append(
			{"population": population, "regions": regions, "end": 0, "losses": {}}
		)
	game.decline.skips[-1]["losses"] = losses
	return game
