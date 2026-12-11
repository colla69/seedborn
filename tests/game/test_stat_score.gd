extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const PLAINS := {"speed": 2, "fertility": 2}
const DEEP_CAVES := {"senses": 2, "stealth": 2}


func test_raising_any_one_stat_raises_the_growth_score() -> void:
	var stats := TraitStats.of([])
	var before := StatScore.score(stats, StatScore.GROWTH, PLAINS)
	for id: String in TraitStats.ids():
		var raised := stats.duplicate()
		raised[id] += 1
		assert_true(StatScore.score(raised, StatScore.GROWTH, PLAINS) > before, id)


func test_the_score_multiplies_situation_and_land_weights() -> void:
	# At BASE 5: fertility 3 × 2, speed 1 × 2, hardiness 2, senses 2, four others 1.
	assert_eq(StatScore.score(TraitStats.of([]), StatScore.GROWTH, PLAINS), 80)


func test_the_same_species_fits_two_lands_differently() -> void:
	var game := GameState.new_game(42, true)
	var plains := _region_of(game, "plains")
	var caves := _region_of(game, "deep_caves")
	assert_true(plains >= 0 and caves >= 0, "seed 42 has plains and deep caves")
	assert_true(game.fit(plains) != game.fit(caves), "%d %d" % [game.fit(plains), game.fit(caves)])


func test_fit_reference_puts_a_new_species_near_growth_fit_at_home() -> void:
	var game := GameState.new_game(42, true)
	var home: int = game.start_region
	for entry: Dictionary in game.tree:
		if entry["tier"] != 1:
			continue
		game.unlocked.append(entry["id"])
		var region_fit: int = game.fit(home)
		game.unlocked.pop_back()
		assert_true(region_fit >= 40 and region_fit <= 60, "%s: fit %d" % [entry["id"], region_fit])


func test_grows_by_names_the_three_heaviest_stats_with_their_values() -> void:
	var stats := TraitStats.of([])
	stats["fertility"] = 9
	stats["senses"] = 7
	assert_eq(StatScore.heaviest_text(stats, StatScore.GROWTH, DEEP_CAVES), "FER 9 · HRD 5 · STL 5")


func _region_of(game: RefCounted, biome: String) -> int:
	for region: Dictionary in game.region_map.regions:
		if region["biome"] == biome:
			return region["id"]
	return -1
