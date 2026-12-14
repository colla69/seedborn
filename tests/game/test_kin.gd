extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const KinEvolution := preload("res://src/game/kin_evolution.gd")
const Split := preload("res://src/game/split.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const RivalTies := preload("res://src/game/rival_ties.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")

const SPLIT_TURN := 4


func test_kin_evolve_every_kin_evolve_turns_from_the_split() -> void:
	var game := _world()
	for turn: int in range(SPLIT_TURN, SPLIT_TURN + 2 * KinEvolution.KIN_EVOLVE_TURNS + 1):
		game.turn = turn
		KinEvolution.evolve_all(game)
		var since := turn - SPLIT_TURN
		var grown: int = game.rivals[0]["traits"].size() - 2
		assert_eq(grown, floori(since / float(KinEvolution.KIN_EVOLVE_TURNS)), "turn %d" % turn)


func test_kin_evolve_when_the_turns_end() -> void:
	var game := _world()
	var home: int = game.rivals[0]["home"]
	game.populations = {game.region_map.regions[home]["neighbors"][0]: 100}
	for turn: int in 2 * KinEvolution.KIN_EVOLVE_TURNS:
		game.end_turn()
		game.rivals[0]["populations"] = {home: 300}
		var grown: Array = game.rivals[0].get(KinEvolution.GROWN, [])
		var label := "turn %d" % game.turn
		assert_eq(grown.size(), floori((turn + 1) / float(KinEvolution.KIN_EVOLVE_TURNS)), label)


func test_a_dead_kin_and_a_plain_rival_do_not_evolve() -> void:
	var game := _world()
	game.rivals[0]["populations"] = {}
	game.rivals.append({"name": "Other", "traits": ["seed"], "home": 0, "populations": {0: 5}})
	game.rivals[1][Split.SINCE] = SPLIT_TURN
	game.turn = SPLIT_TURN + KinEvolution.KIN_EVOLVE_TURNS
	KinEvolution.evolve_all(game)
	assert_eq(game.rivals[0]["traits"], ["seed", "shell"] as Array[String])
	assert_eq(game.rivals[1]["traits"], ["seed"])


func test_kin_take_only_traits_they_may_take() -> void:
	var game := _world()
	var choices := KinEvolution.candidates(game, game.rivals[0]["traits"])
	# Not held, parents met, a fusion only with both parents, nothing excluded, no Spark.
	assert_eq(choices, ["plates", "spikes", "gills"] as Array[String])
	game.rivals[0]["traits"] = ["seed", "shell", "gills"] as Array[String]
	choices = KinEvolution.candidates(game, game.rivals[0]["traits"])
	assert_eq(choices, ["plates", "spikes", "fused"] as Array[String])


func test_every_draw_is_a_trait_the_kin_may_take() -> void:
	var game := _world()
	for step: int in 4:
		var before: Array = game.rivals[0]["traits"].duplicate()
		var may: Array[String] = KinEvolution.candidates(game, before)
		var picked := KinEvolution.evolve(game, 0)
		assert_true(may.has(picked), "%s of %s" % [picked, may])
		game.turn += KinEvolution.KIN_EVOLVE_TURNS
	assert_true(not game.rivals[0]["traits"].has("spark"), "never the Spark")
	assert_true(not game.rivals[0]["traits"].has("horns"), "never excluded")


func test_the_same_seed_gives_the_same_choices() -> void:
	var one := _world()
	var two := _world()
	for step: int in 3:
		one.turn += KinEvolution.KIN_EVOLVE_TURNS
		two.turn += KinEvolution.KIN_EVOLVE_TURNS
		assert_eq(KinEvolution.evolve(one, 0), KinEvolution.evolve(two, 0))
	assert_eq(one.rivals[0]["traits"], two.rivals[0]["traits"])


func test_the_draw_leans_to_traits_that_raise_the_home_fit() -> void:
	var game := _world()
	assert_true(KinEvolution.weight(game, 0, "gills") > 1, "gills raise fit")
	assert_eq(KinEvolution.weight(game, 0, "spikes"), 1)
	assert_eq(game.rivals[0]["traits"], ["seed", "shell"] as Array[String])


func test_a_kin_reshape_drops_the_old_traits_effects() -> void:
	var game := _world()
	var home: int = game.rivals[0]["home"]
	var before: int = game.rival_fit(0, home)
	game.tree = game.tree.filter(
		func(entry: Dictionary) -> bool: return entry["id"] in ["seed", "shell", "plates"]
	)
	assert_eq(KinEvolution.evolve(game, 0), "plates")
	var names: Array = game.rival_traits(0).map(func(e: Dictionary) -> String: return e["name"])
	assert_true(not names.has("Chalk Shell"), str(names))
	assert_true(game.rival_fit(0, home) < before, "the shell's fit is gone")
	assert_eq(game.rivals[0][KinEvolution.GROWN], ["Bone Plates"])


func test_a_kin_evolving_never_splits() -> void:
	var game := _world()
	game.tree = game.tree.filter(
		func(entry: Dictionary) -> bool: return entry["id"] in ["seed", "shell", "plates"]
	)
	KinEvolution.evolve(game, 0)
	assert_true(not game.split.waits(), "no split")
	assert_eq(game.rivals.size(), 1)


func test_kin_met_after_they_evolved_are_told_once() -> void:
	var game := _world()
	var home: int = game.rivals[0]["home"]
	game.populations = {game.region_map.regions[home]["neighbors"][0]: 100}
	game.ties.check(game)
	assert_true(not _facts(game).has(RivalTies.KIN_CHANGED), "not before they evolve")
	game.tree = game.tree.filter(
		func(entry: Dictionary) -> bool: return entry["id"] in ["seed", "shell", "plates"]
	)
	KinEvolution.evolve(game, 0)
	game.ties.check(game)
	var moments: Array = game.ties.take_untold().filter(
		func(m: Dictionary) -> bool: return m["fact"] == RivalTies.KIN_CHANGED
	)
	assert_eq(moments.size(), 1)
	assert_eq(moments[0]["slots"], {"rival": "Test Shells", "trait": "Bone Plates"})
	assert_eq(game.history.back()["text"], "Saw the Test Shells change", "tells no new meeting")
	game.ties.check(game)
	assert_true(not _facts(game).has(RivalTies.KIN_CHANGED), "told once")
	game.ties.put_back(0, RivalTies.KIN_CHANGED)
	var beats: Array[Dictionary] = MomentBeats.of(game.narration, game)
	var kin_beats := beats.filter(
		func(b: Dictionary) -> bool: return b["thread"] == MomentBeats.KIN_THREAD
	)
	assert_eq(kin_beats.size(), 1, str(beats))
	assert_true(String(kin_beats[0]["text"]).contains("Test Shells"), str(kin_beats[0]))
	assert_true(_names_no_slot(kin_beats[0]), str(kin_beats[0]))


func _facts(game: RefCounted) -> Array:
	return game.ties.take_untold().map(func(m: Dictionary) -> String: return m["fact"])


func _names_no_slot(beat: Dictionary) -> bool:
	return not String(beat["text"]).contains("{")


## A game with a handmade tree and one kin, split off at SPLIT_TURN, holding Chalk Shell
## (fit 60 in level land) in a region of its own. Bone Plates reshape the shell to fit 20,
## Thorn Spikes add nothing, Gill Slits add fit, Horns are closed by the shell, Fused Fins
## need both the shell and the gills, and the Spark of Mind stands above all.
func _world() -> RefCounted:
	var game: RefCounted = FitTraits.without_drift(GameState.new_game(3, true))
	game.rivals.clear()
	game.predators = {}
	var high: Dictionary = FitTraits.at(60)["stats"]
	var low: Dictionary = FitTraits.at(20)["stats"]
	game.tree = [
		{"id": "seed", "name": "Seed of Life", "tier": 0, "requires": {}},
		_entry("shell", "Chalk Shell", 1, ["seed"], high),
		_entry("plates", "Bone Plates", 2, ["shell"], low),
		_entry("spikes", "Thorn Spikes", 2, ["shell"], {}),
		_entry("gills", "Gill Slits", 1, ["seed"], {FitTraits.CARRIER: 20}),
		_entry("horns", "Horns", 1, ["seed"], {}),
		_entry("fused", "Fused Fins", 2, ["shell", "gills"], {}),
		_entry("spark", "Spark of Mind", 6, ["seed"], {}),
	]
	game.tree[2]["step"] = "reshape"
	game.tree[2]["reshapes"] = "shell"
	game.tree[5]["excludes"] = ["shell"]
	game.tree[6]["fusion"] = true
	FitTraits.level_lands(game)
	game.unlocked = ["seed"] as Array[String]
	var home: int = game.populations.keys()[0]
	game.populations.erase(home)
	var kin := {
		"name": "Test Shells",
		"traits": ["seed", "shell"] as Array[String],
		"home": home,
		"populations": {home: 300},
	}
	kin[Split.KIN] = true
	kin[Split.SINCE] = SPLIT_TURN
	game.rivals.append(kin)
	game.turn = SPLIT_TURN
	return game


func _entry(id: String, name: String, tier: int, after: Array, stats: Dictionary) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"kind": "body",
		"tier": tier,
		"after": after,
		"requires": {},
		"stats": stats,
	}
