extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TraitShedding := preload("res://src/game/trait_shedding.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")


func test_shedding_removes_the_trait_and_its_stats() -> void:
	var game := _game_with_tree()
	var stat: String = TraitStats.ids()[0]
	var before: int = TraitStats.of(game.species_traits())[stat]
	game.evolution_points = 100
	assert_true(game.unlock("shell"), "unlock")
	assert_eq(TraitStats.of(game.species_traits())[stat], before + 3)
	var points: int = game.evolution_points
	assert_true(TraitShedding.shed(game, "shell"), "shed")
	assert_true(not game.unlocked.has("shell"), "shell is gone")
	assert_eq(TraitStats.of(game.species_traits())[stat], before)
	# Shell cost 5 EP: 2 come back.
	assert_eq(GameState.TIER_COSTS[1], 5)
	assert_eq(game.evolution_points, points + 2)


func test_shedding_gives_back_half_the_price_rounded_down() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	var price := 7
	game.paid["shell"] = price
	var points: int = game.evolution_points
	assert_eq(TraitShedding.refund(game, "shell"), 3)
	TraitShedding.shed(game, "shell")
	assert_eq(game.evolution_points, points + 3)
	assert_true(not game.paid.has("shell"), "the price is forgotten")


func test_a_kept_mutation_gives_nothing_back() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.stay()
	OfferMutation.offer(game)
	var id: String = game.mutation.pending
	assert_true(game.mutation.keep(game), "kept")
	var points: int = game.evolution_points
	assert_true(TraitShedding.shed(game, id), "mutation shed")
	assert_eq(game.evolution_points, points)
	var trait_name: String = game.tree_index.entry(game.tree, id)["name"]
	assert_eq(game.history.back()["text"], "Shed %s" % trait_name)


## The starting traits are the seed of life, which cannot be shed, so the check is that
## new_game() records no price for them.
func test_a_starting_trait_would_give_nothing_back() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	assert_true(game.starting_count > 0, "seed 42 starts with a trait")
	assert_true(game.paid.is_empty(), "no price recorded: %s" % game.paid)
	for id: String in game.unlocked.slice(0, game.starting_count):
		assert_eq(TraitShedding.refund(game, id), 0, id)


func test_a_trait_evolved_again_after_shedding_is_paid_at_its_new_price() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	game.paid["shell"] = 99
	TraitShedding.shed(game, "shell")
	game.unlock("shell")
	assert_eq(game.paid["shell"], GameState.TIER_COSTS[1])


func test_a_shed_trait_can_be_evolved_again_at_the_cost_of_the_traits_held_now() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	game.unlock("fins")
	game.unlock("gills")
	TraitShedding.shed(game, "shell")
	# Two tier 1 traits held beyond the seed of life: still the base price. With Shell
	# counted it would be the 4th and cost 7.
	assert_eq(game.cost("shell"), GameState.TIER_COSTS[1])
	assert_true(game.unlock("shell"), "evolved again")


func test_a_trait_another_held_trait_builds_on_cannot_be_shed() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	game.unlock("spikes")
	assert_eq(TraitShedding.why_not(game, "shell"), "Spikes builds on it")
	assert_true(not TraitShedding.shed(game, "shell"), "refused")
	assert_true(game.unlocked.has("shell"), "kept")


func test_the_seed_of_life_cannot_be_shed() -> void:
	var game := _game_with_tree()
	assert_true(TraitShedding.why_not(game, "seed") != "", "seed")
	assert_true(not TraitShedding.shed(game, "seed"), "refused")
	assert_true(game.unlocked.has("seed"), "kept")


func test_the_only_opener_of_a_lived_biome_cannot_be_shed() -> void:
	var game := _game_with_tree()
	var away := _region_away_from_start(game)
	var biome: String = game.region_map.regions[away]["biome"]
	game.opened_by = {biome: ["fins"]}
	game.evolution_points = 100
	game.unlock("fins")
	game.populations[away] = 10
	assert_eq(TraitShedding.why_not(game, "fins"), "They live in the %s" % game.biome_name(biome))
	assert_true(not TraitShedding.shed(game, "fins"), "refused")
	# A second opener keeps the land open, so the first may go.
	game.opened_by = {biome: ["fins", "shell"]}
	game.unlock("shell")
	assert_eq(TraitShedding.why_not(game, "fins"), "")
	# Nobody lives there: nothing holds the trait.
	game.opened_by = {biome: ["fins"]}
	game.populations.erase(away)
	assert_eq(TraitShedding.why_not(game, "fins"), "")


func test_a_second_land_of_the_home_biome_holds_no_opener() -> void:
	var game := _game_with_tree()
	var same := _region_where(game, func(biome: String, home: String) -> bool: return biome == home)
	assert_true(same >= 0, "seed 3 has a second region of the home biome")
	var biome: String = game.region_map.regions[same]["biome"]
	game.opened_by = {biome: ["fins"]}
	game.evolution_points = 100
	game.unlock("fins")
	game.populations[same] = 10
	# The home biome is open without the trait, so the trait may go.
	assert_eq(TraitShedding.why_not(game, "fins"), "")


func test_the_history_logs_the_shed() -> void:
	var game := _game_with_tree()
	game.evolution_points = 100
	game.unlock("shell")
	TraitShedding.shed(game, "shell")
	var last: Dictionary = game.history.back()
	assert_eq(last["kind"], GameState.HISTORY_EVOLVE)
	assert_eq(last["text"], "Shed Basalt Shell, +2 EP back")


func test_the_shed_is_told_once_as_a_moment() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.evolution_points = 100
	var trait_id := _tier_one(game)
	var trait_name: String = game.tree_index.entry(game.tree, trait_id)["name"]
	assert_true(game.unlock(trait_id), "unlock")
	assert_true(TraitShedding.shed(game, trait_id), "shed")
	game.end_turn()
	var told := _shed_beats(game.last_story)
	assert_eq(told.size(), 1)
	assert_eq(told[0]["slots"], {"trait": trait_name})
	assert_true(told[0]["text"].contains(trait_name), told[0]["text"])
	assert_eq(game.last_story[0]["thread"], Narration.SHED_THREAD)
	game.end_turn()
	assert_eq(_shed_beats(game.last_story).size(), 0)


func test_the_book_tells_the_shed_once() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.evolution_points = 100
	var trait_id := _tier_one(game)
	var trait_name: String = game.tree_index.entry(game.tree, trait_id)["name"]
	game.unlock(trait_id)
	game.end_turn()
	TraitShedding.shed(game, trait_id)
	game.end_turn()
	var book := "\n".join(Book.chapter_one(game))
	var shed_lines: Array = (
		JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))["choices"]["shed"]
	)
	var told := shed_lines.filter(
		func(line: String) -> bool: return book.contains(line.replace("{trait}", trait_name))
	)
	assert_eq(told.size(), 1, book)
	# The unlock is told before the shed, never after it, so the trait is not grown back.
	var shed_line: String = String(told[0]).replace("{trait}", trait_name)
	var shed_end := book.find(shed_line) + shed_line.length()
	assert_true(book.rfind(trait_name) < shed_end, book)


## An unlock for a land is told before the spread into it. Shed before that spread, it is
## told where it grew, so the trait does not grow back after it was lost.
func test_an_unlock_shed_before_the_land_it_answers_is_told_where_it_grew() -> void:
	# Old tree: goes with its code
	var narration: RefCounted = GameState.new_game(5, true, false).narration
	var unlock := {
		"kind": Narration.RECORD_CHOICE,
		"turn": 1,
		"choice": "unlock",
		"slots": {"trait": "Fin Tail"},
		"why": {"opens": 2, "opens_name": "Open Sea"},
	}
	var shed := {
		"kind": Narration.RECORD_CHOICE, "turn": 1, "choice": "shed", "slots": {"trait": "Fin Tail"}
	}
	var spread := {
		"kind": Narration.RECORD_CHOICE,
		"turn": 2,
		"choice": "spread",
		"slots": {"region": "Open Sea"},
		"to": 2,
		"held": true,
		"returning": false,
	}
	narration.record.assign([unlock, shed, spread])
	var plan := {"answer_open": {}, "skip": {}, "told_for_choice": {}, "plain": {}, "before": {}}
	Book._plan_unlocks(plan, [] as Array[Dictionary], narration)
	assert_true(plan["plain"].has(0), "told where it grew")
	assert_true(plan["before"].is_empty(), "not moved past its shed")


func _shed_beats(beats: Array[Dictionary]) -> Array[Dictionary]:
	return beats.filter(
		func(beat: Dictionary) -> bool: return beat["thread"] == Narration.SHED_THREAD
	)


func _tier_one(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1 and game.can_unlock(entry["id"]) == "":
			return entry["id"]
	return ""


func _region_away_from_start(game: RefCounted) -> int:
	return _region_where(game, func(biome: String, home: String) -> bool: return biome != home)


## A region other than the start region whose biome passes wanted(biome, home biome).
func _region_where(game: RefCounted, wanted: Callable) -> int:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	for region: Dictionary in game.region_map.regions:
		if region["id"] != game.start_region and wanted.call(region["biome"], home):
			return region["id"]
	return -1


## The seed of life, with shell and fins after it and spikes after shell.
func _game_with_tree() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(3, true, false)
	var stat: String = TraitStats.ids()[0]
	game.tree = [
		{"id": "seed", "name": "Seed of Life", "tier": 0, "requires": {}},
		{
			"id": "shell",
			"name": "Basalt Shell",
			"tier": 1,
			"after": ["seed"],
			"requires": {},
			"stats": {stat: 3}
		},
		{"id": "fins", "name": "Fins", "tier": 1, "after": ["seed"], "requires": {}},
		{"id": "gills", "name": "Gills", "tier": 1, "after": ["seed"], "requires": {}},
		{"id": "spikes", "name": "Spikes", "tier": 2, "after": ["shell"], "requires": {}},
	]
	game.unlocked = ["seed"] as Array[String]
	game.starting_count = 1
	game.opened_by = {}
	game.populations = {game.start_region: 10}
	return game
