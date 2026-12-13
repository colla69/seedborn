extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Happening := preload("res://src/game/happening.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const ORDER: Array[String] = ["now", "why", "coming", "do"]


func test_sections_keep_their_order_and_leave_out_empty_ones() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 0
	assert_eq(_ids(game), [] as Array[String], "nothing happens on a quiet start")
	game.events = [_quake_on(_held(game), game.turn + 2)]
	_starve(game, _held(game), 40)
	game.evolution_points = 100
	var ids := _ids(game)
	assert_eq(ids.slice(0, 3), ["now", "why", "coming"] as Array[String], str(ids))
	var last := -1
	for id: String in ids:
		assert_true(ORDER.find(id) > last, "order: %s" % [ids])
		last = ORDER.find(id)
	for section: Dictionary in Happening.sections(game):
		assert_true(not section["lines"].is_empty(), "%s has lines" % section["id"])


func test_an_event_on_a_held_region_is_a_now_line() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.events = [_quake_on(region, game.turn + 2)]
	var line: Dictionary = _section(game, "now")["lines"][0]
	var years := GameState.years_text(2)
	assert_true(line["text"].contains("Quake"), line["text"])
	assert_true(line["text"].contains(_name(game, region)), line["text"])
	assert_true(line["text"].contains(years), line["text"])
	assert_eq(line["kind"], "urgent")
	assert_eq(line["target"], {"region": region})
	var coming: Dictionary = _section(game, "coming")["lines"][0]
	assert_true(coming["why"].contains(years), coming["why"])


func test_a_hungry_region_below_growth_fit_is_a_why_line_with_its_fit() -> void:
	var game := _game_of_seed_42()
	game.tree[0].merge(FitTraits.at(25), true)
	var region := _held(game)
	assert_true(game.fit(region) < GameState.GROWTH_FIT, "fit %d" % game.fit(region))
	_starve(game, region, 40)
	var section := _section(game, "why")
	assert_eq(section["title"], "Why is my life falling?")
	var line: Dictionary = section["lines"][0]
	assert_true(line["text"].contains(_name(game, region)), line["text"])
	assert_true(line["text"].contains("hunger"), line["text"])
	assert_true(line["why"].contains("%d%%" % game.fit(region)), line["why"])
	assert_eq(line["kind"], "urgent")
	assert_eq(line["target"], {"region": region})


## A failed attack counts deaths in a rival's region the species never held.
func test_a_region_the_species_does_not_hold_is_no_why_line() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	var elsewhere: int = game.region_map.regions[region]["neighbors"][0]
	assert_true(not game.populations.has(elsewhere), "seed 42 does not hold the neighbour")
	game.last_deaths = {elsewhere: {GameState.DEATH_RIVALS: 30}}
	game.last_population_change = -30
	assert_eq(_ids(game).find("why"), -1, str(_ids(game)))


func test_a_trait_to_unlock_now_is_a_do_line_on_that_trait() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 100
	var can_unlock: Array[String] = []
	for entry: Dictionary in game.tree:
		if game.node_state(entry["id"]) == GameState.NodeState.CAN_UNLOCK:
			can_unlock.append(entry["id"])
	assert_true(not can_unlock.is_empty(), "seed 42 has a trait to unlock with 100 EP")
	var targets: Array = _section(game, "do")["lines"].map(
		func(line: Dictionary) -> Dictionary: return line["target"]
	)
	var traits := targets.filter(func(target: Dictionary) -> bool: return target.has("trait"))
	assert_true(not traits.is_empty(), str(targets))
	assert_true(traits.size() <= Happening.MAX_TRAIT_LINES, str(traits))
	for target: Dictionary in traits:
		assert_true(can_unlock.has(target["trait"]), str(target))


func test_every_why_holds_a_number() -> void:
	# The game's own events, so the story told on each turn finds them.
	var game := GameState.new_game(42, true)
	for turn: int in 3:
		game.end_turn()
	game.events.append(_quake_on(_held(game), game.turn + 1))
	game.evolution_points = 100
	var count := 0
	for section: Dictionary in Happening.sections(game):
		for line: Dictionary in section["lines"]:
			count += 1
			assert_true(RegEx.create_from_string("\\d").search(line["why"]) != null, line["why"])
	assert_true(count >= 3, "lines to check: %d" % count)


## Seed 42 with no events and no births or deaths yet, so each test sets what it needs.
func _game_of_seed_42() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.events = []
	game.pending_choice = -1
	game.last_births = {}
	game.last_deaths = {}
	return game


func _held(game: RefCounted) -> int:
	return game.populations.keys()[0]


func _quake_on(region_id: int, start_turn: int) -> Dictionary:
	return {
		"event_id": "quake",
		"start_turn": start_turn,
		"end_turn": start_turn,
		"regions": [region_id]
	}


## As in a real step: old age kills many times more than hunger, and births replace the old.
func _starve(game: RefCounted, region_id: int, deaths: int) -> void:
	var old_age := deaths * 10
	game.last_births = {region_id: old_age}
	game.last_deaths = {region_id: {GameState.DEATH_HUNGER: deaths, GameState.DEATH_AGE: old_age}}
	game.last_population_change = -deaths


func _ids(game: RefCounted) -> Array[String]:
	var ids: Array[String] = []
	for section: Dictionary in Happening.sections(game):
		ids.append(section["id"])
	return ids


func _section(game: RefCounted, id: String) -> Dictionary:
	for section: Dictionary in Happening.sections(game):
		if section["id"] == id:
			return section
	assert_true(false, "no section %s" % id)
	return {"lines": [{}], "title": ""}


func _name(game: RefCounted, region_id: int) -> String:
	return TurnHint.region_name(game, region_id, TurnHint.biome_names())
