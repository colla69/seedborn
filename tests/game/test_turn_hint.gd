extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")

const FITS_ANYWHERE := {"id": "any", "name": "Any", "tier": 1, "requires": {}}
const LOW_GRAVITY := {"id": "low", "name": "Low", "tier": 1, "requires": {"gravity": {"max": 2}}}
const NEVER := {"id": "never", "name": "Never", "tier": 1, "requires": {"light": {"min": 9}}}


func test_an_announced_event_on_a_held_region_comes_first() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE])
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]}]
	assert_eq(
		TurnHint.text(game),
		(
			"Quake hits %s in about %s. Move away, or stay for survival points."
			% [_name(game, 0), GameState.years_text(2)]
		)
	)


func test_an_announced_event_beats_a_shrinking_region() -> void:
	var game := _game_on_region_0([NEVER])
	game.events = [{"event_id": "quake", "start_turn": 2, "end_turn": 2, "regions": [0]}]
	assert_true(game.fit(0) < GameState.GROWTH_FIT, "region 0 shrinks")
	assert_eq(
		TurnHint.text(game),
		(
			"Quake hits %s in about %s. Move away, or stay for survival points."
			% [_name(game, 0), GameState.years_text(1)]
		)
	)


## The story strip asks to flee or stay; the hint saying the same left no room on a phone.
func test_an_event_with_a_waiting_choice_gives_no_event_hint() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE])
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]}]
	game.pending_choice = 0
	assert_eq(TurnHint.text(game), "")


func test_an_event_on_a_region_the_species_does_not_hold_gives_no_event_hint() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE])
	game.events = [{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [1]}]
	assert_eq(TurnHint.text(game), "")


func test_a_shrinking_region_names_its_fit() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE, NEVER, NEVER])
	assert_eq(
		TurnHint.text(game),
		(
			"%s shrinks: your species fits it 33%%. Move to a better neighbour or evolve."
			% _name(game, 0)
		)
	)


func test_a_trait_to_unlock_now_gives_the_evolve_hint() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE])
	var spare := {"id": "spare", "name": "Spare", "tier": 1, "requires": {}}
	game.tree = [FITS_ANYWHERE, spare]
	game.evolution_points = 12
	assert_eq(TurnHint.text(game), "You can evolve: 12 EP. Open Evolve.")


func test_a_neighbor_that_fits_better_comes_last() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE, LOW_GRAVITY])
	var neighbors: Array = game.region_map.regions[0]["neighbors"]
	game.region_map.regions[0]["dials"]["gravity"] = 4
	for neighbor: int in neighbors:
		game.region_map.regions[neighbor]["dials"]["gravity"] = 4
	var better: int = neighbors[0]
	game.region_map.regions[better]["dials"]["gravity"] = 2
	assert_eq(game.fit(0), 50, "region 0 holds, it does not shrink")
	assert_eq(
		TurnHint.text(game), "%s next to you would fit 100%%. Spread there." % _name(game, better)
	)


func test_no_hint_when_nothing_needs_doing() -> void:
	var game := _game_on_region_0([FITS_ANYWHERE])
	assert_eq(TurnHint.text(game), "")


## A game on seed 3 with the species of tree_entries, all of them unlocked as starting
## traits, in region 0 alone, and no events.
func _game_on_region_0(tree_entries: Array) -> RefCounted:
	var game := GameState.new_game(3, true)
	game.tree = tree_entries
	var ids: Array[String] = []
	for entry: Dictionary in tree_entries:
		ids.append(entry["id"])
	game.unlocked = ids
	game.starting_count = ids.size()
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
	var game := GameState.new_game(42, true)
	var start: int = game.start_region
	assert_true(not TurnHint.way_out(game, start).is_empty(), "the start pays for an opener")
	game.evolution_points = 0
	assert_eq(TurnHint.way_out(game, start), {})
