extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Happening := preload("res://src/game/happening.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const PatchGame := preload("res://tests/game/patch_game.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const Bond := preload("res://src/game/bond.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const Decline := preload("res://src/game/decline.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const Remedies := preload("res://src/game/remedies.gd")

const ORDER: Array[String] = ["now", "why", "coming", "do"]


func test_sections_keep_their_order_and_leave_out_empty_ones() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 0
	_give_neighbours_the_held_land(game)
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
	var weak := FitTraits.at(25)
	weak.merge({"id": "weak", "name": "Weak", "tier": 1})
	game.tree = [weak]
	game.unlocked = ["weak"] as Array[String]
	FightGame.changed(game)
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
	# Old tree: goes with its code
	var game := _game_of_seed_42(false)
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


func test_how_it_works_answers_seven_questions_with_the_game_numbers() -> void:
	var game := GameState.new_game(42, true)
	game.end_turn()
	var last_step := 0
	for payment: Dictionary in game.last_step_points:
		last_step += payment["amount"]
	assert_true(last_step > 0, "seed 42 earns EP in its first step")
	var questions := Happening.how_it_works(game)
	var asked: Array[String] = []
	for entry: Dictionary in questions:
		asked.append(entry["question"])
	assert_eq(
		asked,
		(
			[
				"What is EP and how do I get more?",
				"What does fit mean?",
				"Why do regions shrink?",
				"What do rivals want?",
				"What happens in an event?",
				"How do I get off this planet?",
				"What do the marks on the map mean?",
			]
			as Array[String]
		)
	)
	var ep: String = questions[0]["answer"]
	for number: int in [GameState.BASE_POINTS, GameState.EVENT_SURVIVAL_POINTS]:
		assert_true(_has_number(ep, number), "%d in %s" % [number, ep])
	assert_true(ep.ends_with("Last step you earned %d." % last_step), ep)
	var shrink: String = questions[2]["answer"]
	assert_true(_has_number(shrink, GameState.GROWTH_FIT), shrink)
	var sentence_end := RegEx.create_from_string("[.!?](\\s|$)")
	for entry: Dictionary in questions.slice(0, questions.size() - 1):
		var answer: String = entry["answer"]
		assert_true(not answer.is_empty(), entry["question"])
		assert_true(sentence_end.search_all(answer).size() <= 3, answer)
	assert_eq(questions[-1]["answer"], "")


func test_the_ep_answer_ranks_pressure_hexes_by_what_they_earn_not_by_fit() -> void:
	var game := GameState.new_game(42, true)
	var ep: String = Happening.how_it_works(game)[0]["answer"]
	var hexes := "in the %d hexes that earn the most" % GameState.SkipEnd.PRESSURE_HEXES
	assert_true(ep.contains(hexes), ep)
	assert_true(not ep.contains("lowest"), ep)


func test_the_fit_answer_names_the_stats_the_best_land_weighs_most() -> void:
	var game := GameState.new_game(42, true)
	var region := _held(game)
	var answer: String = Happening.how_it_works(game)[1]["answer"]
	assert_true(_has_number(answer, GameState.FIT_MAX), answer)
	assert_true(answer.contains(_name(game, region)), answer)
	for stat: Dictionary in StatScore.heaviest(StatScore.GROWTH, game.weights_of(region), 3):
		assert_true(answer.contains(stat["name"]), "%s in %s" % [stat["name"], answer])


func _has_number(text: String, number: int) -> bool:
	return RegEx.create_from_string("\\b%d\\b" % number).search(text) != null


func test_an_answer_tells_the_fit_the_heaviest_stats_and_the_causes() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.last_births = {region: 100}
	game.last_deaths = {
		region:
		{
			GameState.DEATH_HUNGER: 180,
			GameState.DEATH_RIVALS: 60,
			GameState.DEATH_EVENTS: 0,
			GameState.DEATH_AGE: 90,
		}
	}
	game.decline.last_losses = {
		region: {GameState.DEATH_HUNGER: 180, GameState.DEATH_RIVALS: 60, "event:quake": 90}
	}
	var answer := Happening.answer(game, region)
	assert_eq(answer["fit"], game.fit(region))
	assert_eq(answer["growth_fit"], GameState.GROWTH_FIT)
	assert_eq(answer["title"], "%s: hunger" % _name(game, region))
	assert_true(answer["summary"].contains("down 230"), answer["summary"])
	var stats: Array = answer["stats"]
	assert_eq(stats.size(), 3)
	var values := Bond.species_stats(game)
	for stat: Dictionary in stats:
		assert_eq(stat["value"], values[stat["id"]], stat["id"])
		# The bar's end is a value some life of this game has.
		var reached: Array[int] = [values[stat["id"]], TraitStats.BASE]
		for index: int in game.rivals.size():
			reached.append(Bond.rival_stats(game, index)[stat["id"]])
		assert_eq(stat["max"], reached.max(), str(stat))
	var causes: Array = answer["causes"].map(
		func(cause: Dictionary) -> Array: return [cause["cause"], cause["name"], cause["count"]]
	)
	assert_eq(
		causes,
		[
			[GameState.DEATH_HUNGER, "Hunger", 180],
			["event:quake", "Quake", 90],
			[GameState.DEATH_RIVALS, "Fights with rivals", 60],
		]
	)


## The owner, 23 Dec 2026: a region shrinking because an event cuts its births read
## "shrinks: old age". Its loss under age is the event's.
func test_a_region_shrinking_under_an_event_names_the_event_in_its_line_and_answer() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.last_births = {region: 900}
	game.last_deaths = {region: {GameState.DEATH_AGE: 5100, GameState.DEATH_HUNGER: 0}}
	game.decline.last_losses = {region: {"event:ice_age": 4200}}
	game.last_population_change = -4200
	var line: Dictionary = _section(game, "why")["lines"][0]
	assert_eq(line["text"], "%s shrinks: Ice Age." % _name(game, region))
	assert_eq(line["why"], "4,200 lost to the Ice Age, and 900 were born.")
	var answer := Happening.answer(game, region)
	assert_eq(answer["title"], "%s: Ice Age" % _name(game, region))
	assert_eq(
		answer["causes"].map(func(cause: Dictionary) -> String: return cause["name"]), ["Ice Age"]
	)
	for text: String in [line["text"], line["why"], answer["title"], str(answer["causes"])]:
		assert_true(not text.contains("old age"), text)


func test_a_region_shrinking_without_an_event_reads_too_few_births() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.last_births = {region: 100}
	game.last_deaths = {region: {GameState.DEATH_AGE: 1300}}
	game.decline.last_losses = {region: {Decline.TOO_FEW_BIRTHS: 1200}}
	game.last_population_change = -1200
	var line: Dictionary = _section(game, "why")["lines"][0]
	assert_eq(line["text"], "%s shrinks: too few births." % _name(game, region))
	assert_eq(line["why"], "1,200 lost to too few births, and 100 were born.")


func test_an_answer_helps_with_traits_that_lift_the_fit() -> void:
	# Old tree: goes with its code
	var game := _game_of_seed_42(false)
	game.evolution_points = 100
	var region := _held(game)
	var now: int = game.fit(region)
	var helps: Array = Happening.answer(game, region)["helps"]
	var traits := helps.filter(func(line: Dictionary) -> bool: return line["target"].has("trait"))
	assert_true(not traits.is_empty(), str(helps))
	assert_true(traits.size() <= Happening.MAX_TRAIT_LINES, str(traits))
	for line: Dictionary in traits:
		var trait_id: String = line["target"]["trait"]
		var with_trait := TraitWorth.fit_with_trait(game, region, trait_id)
		assert_true(with_trait > now, "%s: %d > %d" % [trait_id, with_trait, now])
		assert_true(line["why"].contains("%d EP" % game.cost(trait_id)), line["why"])


func test_an_answer_helps_with_a_better_neighbour() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	# Every land weighs the same, but one free neighbour's land weighs every stat more.
	FitTraits.level_lands(game)
	var neighbor: int = game.region_map.regions[region]["neighbors"][0]
	assert_true(not game.populations.has(neighbor), "seed 42 does not hold the neighbour")
	var rich := {}
	for id: String in TraitStats.ids():
		rich[id] = 3
	PatchGame.reshape(game, neighbor, rich)
	var neighbors: Array = Happening.answer(game, region)["helps"].filter(
		func(line: Dictionary) -> bool: return line["target"].has("region")
	)
	assert_eq(neighbors.size(), 1, str(neighbors))
	if neighbors.size() == 1:
		var there: int = neighbors[0]["target"]["region"]
		assert_eq(there, neighbor)
		assert_true(game.fit(there) > game.fit(region), "%d" % game.fit(there))
		assert_true(neighbors[0]["why"].contains("%d%%" % game.fit(there)), neighbors[0]["why"])


## Seed 42 with no events and no births or deaths yet, so each test sets what it needs.
func _game_of_seed_42(three_trees: bool = true) -> RefCounted:
	var game := GameState.new_game(42, true, three_trees)
	game.events = []
	game.pending_choice = -1
	game.last_births = {}
	game.last_deaths = {}
	return game


## No free neighbour fits better than home, so the start has nothing to move for.
func _give_neighbours_the_held_land(game: RefCounted) -> void:
	for region_id: int in game.populations:
		var land: String = game.region_map.regions[region_id]["biome"]
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			if not game.populations.has(neighbor):
				game.region_map.regions[neighbor]["biome"] = land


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
	game.decline.last_losses = {region_id: {GameState.DEATH_HUNGER: deaths}}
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


func test_a_species_in_danger_reads_first_the_trait_that_keeps_more_alive() -> void:
	var game := DangerGame.make()
	var first: Dictionary = _section(game, "now")["lines"][0]
	assert_eq(first["kind"], Happening.URGENT)
	assert_eq(first["target"], {"trait": DangerGame.SHIELD})
	var evolve := "Your species is in danger. Evolve %s: " % DangerGame.SHIELD_NAME
	assert_true(first["text"].begins_with(evolve), first["text"])
	game.evolution_points = 2
	first = _section(game, "now")["lines"][0]
	assert_eq(first["target"], {"trait": DangerGame.SHIELD})
	var save := "Save 3 more EP for %s: " % DangerGame.SHIELD_NAME
	assert_true(first["text"].contains(save), first["text"])


func test_an_answer_in_trouble_names_the_traits_that_keep_more_alive() -> void:
	var game := DangerGame.make()
	var remedies := Remedies.for_region(game, 0)
	var traits: Array = Happening.answer(game, 0)["helps"].filter(
		func(line: Dictionary) -> bool: return line["target"].has("trait")
	)
	assert_eq(traits.size(), 2, "%s" % [traits])
	assert_eq(traits[0]["text"], "Evolve %s." % DangerGame.SHIELD_NAME)
	assert_eq(
		traits[0]["why"],
		(
			"%d EP. In %s about %s live here, not %s."
			% [
				game.cost(DangerGame.SHIELD),
				GameState.years_text(1),
				GameState.grouped(remedies[0]["left"]),
				GameState.grouped(remedies[0]["without"])
			]
		)
	)
	assert_eq(traits[1]["text"], "Evolve %s." % DangerGame.SECOND_NAME)
	game.evolution_points = 2
	assert_eq(
		Happening.answer(game, 0)["helps"][0]["text"],
		"Save 3 more EP for %s." % DangerGame.SHIELD_NAME
	)


func test_an_answer_out_of_trouble_keeps_the_fit_lines() -> void:
	# Old tree: goes with its code
	var game := FitTraits.without_drift(FitTraits.level_lands(GameState.new_game(3, true, false)))
	var fixture := FitTraits.at(30).merged({"id": "fixture", "name": "Fixture", "tier": 1})
	var shield := FitTraits.full().merged({"id": "shield", "name": "Shield", "tier": 1})
	game.tree = [fixture, shield]
	game.unlocked = ["fixture"] as Array[String]
	game.populations = {0: 1000}
	game.evolution_points = 12
	game.rivals = [] as Array[Dictionary]
	game.pending_choice = GameState.NO_CHOICE
	game.events = []
	assert_eq(Remedies.for_region(game, 0), [] as Array[Dictionary], "it grows")
	var helps: Array = Happening.answer(game, 0)["helps"]
	assert_true(helps[0]["why"].begins_with("fit 30% → 100%"), helps[0]["why"])


func test_what_can_i_do_names_each_trait_once_the_remedies_first() -> void:
	var game := DangerGame.make()
	var traits: Array = _section(game, "do")["lines"].map(
		func(line: Dictionary) -> String: return line["target"].get("trait", "")
	)
	traits.erase("")
	assert_eq(traits.size(), Happening.MAX_TRAIT_LINES, "%s" % [traits])
	assert_eq(traits[0], DangerGame.SHIELD, "the remedy first, and not twice: %s" % [traits])
	assert_eq(traits[1], DangerGame.SECOND, "then the second remedy: %s" % [traits])
	assert_true(not traits.slice(2).has(DangerGame.SECOND), "%s" % [traits])
	assert_true(not traits.slice(1).has(DangerGame.SHIELD), "%s" % [traits])
