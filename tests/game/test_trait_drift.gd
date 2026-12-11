extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitDrift := preload("res://src/game/trait_drift.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")


func test_the_main_stat_is_the_parts_up_stat_or_the_first_rise() -> void:
	assert_eq(TraitDrift.main_stat({"part": "eyes", "stats": {"speed": 9, "senses": 2}}), "senses")
	assert_eq(TraitDrift.main_stat({"stats": {"stealth": -2, "senses": 2, "speed": 1}}), "senses")
	assert_eq(TraitDrift.main_stat({"stats": {}}), "")


func test_an_unneeded_trait_is_announced_at_three_skips_and_lost_at_five() -> void:
	var game := _game_with_tree()
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS - 1)
	assert_true(not game.drift.warned("shell"), "not yet announced")
	_skips(game, 1)
	assert_true(game.drift.warned("shell"), "announced")
	assert_eq(_choices(game, Narration.DRIFT_WARN_THREAD), ["Basalt Shell"])
	_skips(game, TraitDrift.DRIFT_SKIPS - TraitDrift.DRIFT_WARN_SKIPS - 1)
	assert_true(game.unlocked.has("shell"), "kept until the fifth skip")
	_skips(game, 1)
	assert_true(not game.unlocked.has("shell"), "lost")
	assert_eq(_choices(game, Narration.DRIFT_THREAD), ["Basalt Shell"])
	assert_eq(game.history.back()["text"], "Lost Basalt Shell to drift")


func test_living_in_a_land_that_needs_it_stops_the_drift() -> void:
	var game := _game_with_tree()
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS)
	var away := _region_away_from_start(game)
	game.land_weights[game.region_map.regions[away]["biome"]] = {"toughness": 2}
	game.populations[away] = 10
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(game.unlocked.has("shell"), "kept")
	assert_true(not game.drift.warned("shell"), "no longer fading")
	# Left again, the count starts from nothing.
	game.populations.erase(away)
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS - 1)
	assert_true(not game.drift.warned("shell"), "counted again from zero")


func test_unlocking_its_child_stops_the_drift() -> void:
	var game := _game_with_tree()
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS)
	game.evolution_points = 100
	assert_true(game.unlock("spikes"), "unlock the child")
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(game.unlocked.has("shell"), "kept")
	assert_true(not game.drift.warned("shell"), "no longer fading")


func test_only_the_first_unlocked_drifts_and_the_next_starts_after_it() -> void:
	var game := _game_with_tree()
	game.unlock("claws")
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(not game.unlocked.has("shell"), "first lost")
	assert_true(game.unlocked.has("claws"), "second kept")
	assert_true(not game.drift.warned("claws"), "second not announced with the first")
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS)
	assert_true(game.drift.warned("claws"), "second announced after its own count")


func test_a_trait_that_cannot_be_shed_does_not_drift() -> void:
	var game := _game_with_tree()
	var away := _region_away_from_start(game)
	var biome: String = game.region_map.regions[away]["biome"]
	game.opened_by = {biome: ["shell"]}
	game.populations[away] = 10
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(game.unlocked.has("shell"), "the sole opener of a lived land stays")


func test_the_announcement_and_the_loss_are_each_told_once_as_a_moment() -> void:
	var game := GameState.new_game(42, true)
	# No land weighs any stat twice: every trait the species can lose drifts.
	for biome: String in game.land_weights:
		game.land_weights[biome] = {}
	game.evolution_points = 100
	var drifting := _tier_one(game)
	assert_true(game.unlock(drifting), "unlock")
	for turn: int in TraitDrift.DRIFT_SKIPS + 3:
		game.end_turn()
	var name: String = game.tree_index.entry(game.tree, drifting)["name"]
	for thread: String in Narration.DRIFT_THREADS:
		var told: Array = game.narration.record.filter(
			func(entry: Dictionary) -> bool:
				return entry["kind"] == Narration.RECORD_BEAT and entry["thread"] == thread
		)
		assert_eq(told.size(), 1, thread)
		assert_eq(told[0]["slots"]["trait"], name, thread)
	var book := "\n".join(Book.chapter_one(game))
	assert_true(book.contains(name), book)


func _skips(game: RefCounted, count: int) -> void:
	for skip: int in count:
		game.drift.count_skip(game)


func _choices(game: RefCounted, choice: String) -> Array:
	var names := []
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == choice:
			names.append(entry["slots"]["trait"])
	return names


func _tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and game.can_unlock(entry["id"]) == "":
			return entry["id"]
	return ""


func _region_away_from_start(game: RefCounted) -> int:
	for region: Dictionary in game.region_map.regions:
		if region["id"] != game.start_region:
			return region["id"]
	return -1


## The seed of life, with shell and claws after it and spikes after shell, at home in a
## land that weighs only speed twice.
func _game_with_tree() -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = [
		{"id": "seed", "name": "Seed of Life", "tier": 0, "requires": {}},
		{
			"id": "shell",
			"name": "Basalt Shell",
			"tier": 1,
			"after": ["seed"],
			"requires": {},
			"stats": {"toughness": 3}
		},
		{
			"id": "claws",
			"name": "Claws",
			"tier": 1,
			"after": ["seed"],
			"requires": {},
			"stats": {"strength": 2}
		},
		{
			"id": "spikes",
			"name": "Spikes",
			"tier": 2,
			"after": ["shell"],
			"requires": {},
			"stats": {"toughness": 1}
		},
	]
	game.unlocked = ["seed", "shell"] as Array[String]
	game.starting_count = 2
	game.opened_by = {}
	game.populations = {game.start_region: 10}
	game.land_weights = {game.region_map.regions[game.start_region]["biome"]: {"speed": 2}}
	game.evolution_points = 100
	return game
