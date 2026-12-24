extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitDrift := preload("res://src/game/trait_drift.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")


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


func test_a_trait_lost_to_drift_gives_nothing_back_even_when_paid_for() -> void:
	var game := _game_with_tree()
	game.paid["shell"] = 8
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(not game.unlocked.has("shell"), "lost")
	assert_eq(game.evolution_points, 100)
	assert_true(not game.paid.has("shell"), "the price is forgotten")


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


func test_an_announced_drift_that_stops_is_told_once() -> void:
	var game := _game_with_tree()
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS)
	var away := _region_away_from_start(game)
	game.land_weights[game.region_map.regions[away]["biome"]] = {"toughness": 2}
	game.populations[away] = 10
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_eq(_choices(game, Narration.DRIFT_HELD_THREAD), ["Basalt Shell"])
	var told: Array[Dictionary] = []
	for skip: int in 2:
		told.append_array(game.narration.tell(game, game.turn + 1 + skip))
	var held := told.filter(
		func(beat: Dictionary) -> bool: return beat["thread"] == Narration.DRIFT_HELD_THREAD
	)
	assert_eq(held.size(), 1, str(told))
	var text := str(held[0]["text"])
	assert_true(text.contains("Basalt Shell"), text)


func test_a_drift_that_stops_before_its_announcement_tells_nothing() -> void:
	var game := _game_with_tree()
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS - 1)
	game.evolution_points = 100
	assert_true(game.unlock("spikes"), "unlock the child")
	_skips(game, 1)
	assert_eq(_choices(game, Narration.DRIFT_HELD_THREAD), [])


## Seed 1 read "Brine Fronds did not fade after all" after a reshape had made the fronds
## into another part: a trait reshaped away is not held.
func test_a_drifting_trait_reshaped_away_is_not_told_as_held() -> void:
	var game := _game_with_tree()
	game.tree[3][TraitCatalog.RESHAPES] = "shell"
	_skips(game, TraitDrift.DRIFT_WARN_SKIPS)
	assert_true(game.unlock("spikes"), "unlock the reshape")
	_skips(game, 1)
	assert_eq(_choices(game, Narration.DRIFT_HELD_THREAD), [])


## Seed 5 read "Their shell was gone" for Basalt Dome while it still held Basalt Shell.
func test_a_trait_whose_part_another_holds_is_told_as_any_trait() -> void:
	var game := _game_with_tree()
	game.tree[1]["part"] = "shell"
	game.tree[3]["part"] = "shell"
	assert_true(game.unlock("spikes"), "unlock the child")
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(not game.unlocked.has("spikes"), "the child is lost")
	assert_true(game.unlocked.has("shell"), "the parent is kept")
	assert_eq(_parts(game, Narration.DRIFT_WARN_THREAD), [""])
	assert_eq(_parts(game, Narration.DRIFT_THREAD), [""])
	_skips(game, TraitDrift.DRIFT_SKIPS)
	assert_true(not game.unlocked.has("shell"), "the parent is lost")
	assert_eq(_parts(game, Narration.DRIFT_THREAD), ["", "shell"])


func test_every_drift_line_names_the_trait_and_has_an_again_line() -> void:
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/threads.json")
	)
	for thread: String in Narration.DRIFT_THREADS:
		for case: Dictionary in data[thread]:
			var where := "%s/%s" % [thread, case["fact"]]
			assert_true(str(case.get("again", "")).contains("{trait}"), where)
			for line: String in case["lines"]:
				assert_true(line.contains("{trait}"), "%s: %s" % [where, line])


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
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	# Seed 42's species cannot flee its first volcano, and would die under it before it
	# loses the trait: the volcano misses its start region.
	game.events[0]["regions"].erase(game.start_region)
	# No land weighs any stat twice: every trait the species can lose drifts.
	for biome: String in game.land_weights:
		game.land_weights[biome] = {}
	game.evolution_points = 100
	var drifting := _tier_one(game)
	assert_true(game.unlock(drifting), "unlock")
	for turn: int in TraitDrift.DRIFT_SKIPS + 3:
		game.end_turn()
	var name: String = game.tree_index.entry(game.tree, drifting)["name"]
	for thread: String in [Narration.DRIFT_WARN_THREAD, Narration.DRIFT_THREAD]:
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


func _parts(game: RefCounted, choice: String) -> Array:
	var parts := []
	for entry: Dictionary in game.narration.record:
		if entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == choice:
			parts.append(entry["part"])
	return parts


func _tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and game.can_unlock(entry["id"]) == "":
			return entry["id"]
	return ""


## A region of another biome than the start region's: the home biome needs no opener.
func _region_away_from_start(game: RefCounted) -> int:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			return region["id"]
	return -1


## The seed of life, with shell and claws after it and spikes after shell, at home in a
## land that weighs only speed twice.
func _game_with_tree() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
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
