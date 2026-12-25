extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const Remedies := preload("res://src/game/remedies.gd")


func test_an_announced_event_on_a_held_region_comes_first() -> void:
	var game := _game_on_region_0(FitTraits.full())
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]}]
	assert_eq(
		TurnHint.text(game),
		(
			"Quake hits %s in about %s. Head for another hex, or stay for survival points."
			% [_name(game, 0), GameState.years_text(2)]
		)
	)


func test_an_announced_event_beats_a_shrinking_region() -> void:
	var game := _game_on_region_0(FitTraits.none())
	game.events = [{"event_id": "quake", "start_turn": 2, "end_turn": 2, "regions": [0]}]
	assert_true(game.fit(0) < GameState.GROWTH_FIT, "region 0 shrinks")
	assert_eq(
		TurnHint.text(game),
		(
			"Quake hits %s in about %s. Head for another hex, or stay for survival points."
			% [_name(game, 0), GameState.years_text(1)]
		)
	)


## The story strip asks to flee or stay; the hint saying the same left no room on a phone.
func test_an_event_with_a_waiting_choice_gives_no_event_hint() -> void:
	var game := _game_on_region_0(FitTraits.full())
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]}]
	game.pending_choice = 0
	assert_eq(TurnHint.text(game), "")


func test_an_event_on_a_region_the_species_does_not_hold_gives_no_event_hint() -> void:
	var game := _game_on_region_0(FitTraits.full())
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [1]}]
	assert_eq(TurnHint.text(game), "")


func test_a_shrinking_region_names_its_fit() -> void:
	var game := _game_on_region_0(FitTraits.at(33))
	assert_eq(
		TurnHint.text(game),
		(
			"%s shrinks: your species fits it 33%%. Head for a better neighbour, or evolve."
			% _name(game, 0)
		)
	)


func test_a_trait_to_unlock_now_gives_the_evolve_hint() -> void:
	var game := _game_on_region_0(FitTraits.full())
	var spare := {"id": "spare", "name": "Spare", "tier": 1, "requires": {}}
	game.tree.append(spare)
	game.evolution_points = 12
	assert_eq(TurnHint.text(game), "You can evolve: 12 EP. Open Evolve.")


func test_a_neighbor_that_fits_better_comes_last() -> void:
	var game := _game_on_region_0(FitTraits.at(50))
	var better: int = game.region_map.regions[0]["neighbors"][0]
	game.region_map.regions[better]["biome"] = "rich_test_land"
	game.land_weights["rich_test_land"] = {FitTraits.CARRIER: 2}
	assert_eq(game.fit(0), 50, "region 0 holds, it does not shrink")
	assert_eq(
		TurnHint.text(game),
		"%s next to you would fit 100%%. Tap it, then press Head here." % _name(game, better)
	)


func test_no_hint_when_nothing_needs_doing() -> void:
	var game := _game_on_region_0(FitTraits.full())
	assert_eq(TurnHint.text(game), "")
	assert_eq(TurnHint.all(game), [] as Array[String])


func test_all_lists_every_hint_in_check_order() -> void:
	var game := _game_on_region_0(FitTraits.at(33))
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]}]
	game.tree.append({"id": "spare", "name": "Spare", "tier": 1, "requires": {}})
	game.evolution_points = 12
	var hints := TurnHint.all(game)
	assert_eq(hints.size(), 3, "event, shrink and evolve: %s" % [hints])
	assert_true(hints[0].begins_with("Quake hits"), hints[0])
	assert_true(hints[1].contains(" shrinks: "), hints[1])
	assert_eq(hints[2], "You can evolve: 12 EP. Open Evolve.")
	assert_eq(TurnHint.text(game), hints[0], "text() is the first of all()")


func test_can_evolve_with_enough_ep_for_a_tier_1_trait() -> void:
	var game := _game_on_region_0(FitTraits.full())
	game.tree.append({"id": "spare", "name": "Spare", "tier": 1, "requires": {}})
	game.evolution_points = 12
	assert_true(TurnHint.can_evolve(game), "12 EP pays for the spare trait")
	game.evolution_points = 0
	assert_true(not TurnHint.can_evolve(game), "0 EP pays for nothing")


## A game on seed 3 on level lands with fixture, a trait of FitTraits, as the species'
## only trait, in region 0 alone, and no events.
func _game_on_region_0(fixture: Dictionary) -> RefCounted:
	# Old tree: goes with its code
	var game := FitTraits.level_lands(GameState.new_game(3, true, false))
	var entry := fixture.duplicate()
	entry.merge({"id": "fixture", "name": "Fixture", "tier": 1})
	game.tree = [entry]
	game.unlocked = ["fixture"] as Array[String]
	game.starting_count = 1
	game.populations = {0: 10}
	game.events = []
	return game


func _name(game: RefCounted, region_id: int) -> String:
	var biome: String = game.region_map.regions[region_id]["biome"]
	for entry: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		if entry["id"] == biome:
			return entry["name"]
	return biome


func test_way_out_names_no_trait_the_species_cannot_pay_for() -> void:
	var game := GameState.new_game(BoxedIn.seeds(1)[0], true)
	var start: int = game.start_region
	assert_true(not TurnHint.way_out(game, start).is_empty(), "the start pays for an opener")
	game.evolution_points = 0
	assert_eq(TurnHint.way_out(game, start), {})


func test_a_species_in_danger_hears_first_which_trait_keeps_more_alive() -> void:
	var game := DangerGame.make()
	var remedy: Dictionary = Remedies.for_region(game, 0)[0]
	var hints := TurnHint.all(game)
	assert_eq(
		hints[0],
		(
			"Your species is in danger. Evolve %s: about %s live through the next %s in the %s, not %s."
			% [
				DangerGame.SHIELD_NAME,
				GameState.grouped(remedy["left"]),
				GameState.years_text(1),
				_name(game, 0),
				GameState.grouped(remedy["without"])
			]
		)
	)
	game.evolution_points = 2
	var save := "Your species is in danger. Save 3 more EP for %s: " % DangerGame.SHIELD_NAME
	assert_true(TurnHint.text(game).begins_with(save), TurnHint.text(game))


func test_a_region_in_trouble_names_its_remedy_on_the_region_info() -> void:
	var game := DangerGame.make()
	var remedy: Dictionary = Remedies.for_region(game, 0)[0]
	assert_eq(
		TurnHint.region_hint(game, 0),
		{"trait": DangerGame.SHIELD, "text": Remedies.region_text(remedy)}
	)
	assert_eq(TurnHint.region_hint(game, -1), {}, "nothing selected")


func test_the_way_out_wins_over_a_remedy_on_the_region_info() -> void:
	var game := DangerGame.boxed_in()
	var home: int = game.start_region
	assert_true(not Remedies.for_region(game, home).is_empty(), "a remedy is named")
	var opener: Dictionary = TurnHint.way_out(game, home)
	assert_true(not opener.is_empty(), "home is closed in")
	if opener.is_empty():
		return
	var remedy: Dictionary = Remedies.for_region(game, home)[0]
	assert_true(remedy["entry"]["id"] != opener["id"], "the two are told apart: %s" % [remedy])
	assert_eq(TurnHint.region_hint(game, home)["trait"], opener["id"])
