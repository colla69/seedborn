extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const FitReport := preload("res://src/game/fit_report.gd")


func test_reasons_name_the_fitting_traits_then_what_each_other_needs() -> void:
	var game := GameState.new_game(3, true)
	game.region_map.regions[0]["dials"]["light"] = 1
	game.region_map.regions[0]["dials"]["liquid"] = "water"
	game.tree = [
		{"id": "a", "name": "Shell", "tier": 1, "requires": {}},
		{"id": "b", "name": "Scales", "tier": 1, "requires": {"light": {"max": 1}}},
		{"id": "c", "name": "Eyes", "tier": 1, "requires": {"light": {"min": 3}}},
		{"id": "d", "name": "Fronds", "tier": 1, "requires": {"liquid": {"in": ["ammonia"]}}},
		{"id": "e", "name": "Fins", "tier": 1, "requires": {"light": {"min": 2, "max": 3}}},
	]
	game.unlocked = ["a", "b", "c", "d", "e"] as Array[String]
	assert_eq(
		FitReport.reasons(game, 0),
		"Shell, Scales fit · Eyes need light 3+ · Fronds need liquid ammonia · Fins need light 2 to 3"
	)


## On many seeds and every region, the traits sorted as met are the ones fit() counts.
func test_met_traits_are_those_fit_counts() -> void:
	for seed_value: int in 10:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var count: int = game.species_traits().size()
		for region_id: int in game.region_map.regions.size():
			var sorted := FitReport.traits(game, region_id)
			var met: int = sorted["met"].size()
			assert_eq(met + sorted["unmet"].size(), count, "seed %d" % seed_value)
			assert_eq(
				floori(met * GameState.FIT_MAX / float(count)),
				game.fit(region_id),
				"seed %d, region %d" % [seed_value, region_id]
			)
			var reasons := FitReport.reasons(game, region_id)
			for entry: Dictionary in sorted["unmet"]:
				assert_true(reasons.contains("%s need " % entry["name"]), reasons)


func test_an_event_on_the_region_changes_what_fits() -> void:
	var game := GameState.new_game(3, true)
	game.tree = [{"id": "low", "name": "Low", "tier": 1, "requires": {"gravity": {"max": 2}}}]
	game.unlocked = ["low"] as Array[String]
	game.region_map.regions[0]["dials"]["gravity"] = 2
	assert_eq(FitReport.reasons(game, 0), "Low fit")
	game.events = [{"event_id": "quake", "start_turn": 1, "end_turn": 2, "regions": [0]}]
	assert_eq(FitReport.reasons(game, 0), "Low need gravity 2 or less")
