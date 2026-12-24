extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Split := preload("res://src/game/split.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const TraitShedding := preload("res://src/game/trait_shedding.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const Book := preload("res://src/story/book.gd")

## Of the regions held: the steady region's land does not weigh the carrier stat, so its fit
## stays 0 through every step, and it goes with the new line. The two regions of level land
## lose fit with the step, and go with the old line; the larger one is the kin's home.
const STEADY_POP := 400
const LARGE_POP := 300
const SMALL_POP := 200


func test_a_reshape_that_drops_fit_offers_the_split() -> void:
	var world := _world()
	var game: RefCounted = world["game"]
	assert_true(game.unlock("plates"), "plates")
	assert_true(game.split.waits(), "the split waits")
	assert_eq(game.split.pending["old_regions"], _sorted([world["large"], world["small"]]))
	assert_eq(game.split.pending["new_regions"], [world["steady"]] as Array[int])
	assert_eq(game.split.new_name(game), "Bone Plates")
	assert_eq(game.split.old_name(game), "Chalk Shell")


func test_a_grow_step_never_splits() -> void:
	var game: RefCounted = _world()["game"]
	var before: int = game.fit(_level_region(game))
	assert_true(game.unlock("spikes"), "spikes")
	assert_true(before - game.fit(_level_region(game)) >= Split.SPLIT_FIT_DROP, "fit drops")
	assert_true(not game.split.waits(), "no split")


func test_no_split_when_every_region_drops_or_none_does() -> void:
	var world := _world()
	var game: RefCounted = world["game"]
	game.populations.erase(world["steady"])
	assert_true(game.unlock("plates"), "plates")
	assert_true(not game.split.waits(), "no new line")
	var other := _world()
	game = other["game"]
	game.populations.erase(other["large"])
	game.populations.erase(other["small"])
	assert_true(game.unlock("plates"), "plates")
	assert_true(not game.split.waits(), "no old line")


func test_no_split_past_max_kin() -> void:
	var game: RefCounted = _world()["game"]
	for index: int in Split.MAX_KIN:
		game.rivals.append({"name": "Kin %d" % index, "traits": [], "home": 0, "populations": {}})
		game.rivals[index]["kin"] = true
	assert_true(game.unlock("plates"), "plates")
	assert_true(not game.split.waits(), "no split")


func test_following_the_new_line_makes_the_old_line_kin() -> void:
	var world := _world()
	var game: RefCounted = world["game"]
	game.unlock("plates")
	var points: int = game.evolution_points
	assert_true(game.split.follow_new(game), "followed")
	assert_true(not game.split.waits(), "answered")
	assert_eq(game.populations, {world["steady"]: STEADY_POP})
	assert_eq(game.unlocked, ["seed", "shell", "plates"] as Array[String])
	assert_eq(game.evolution_points, points)
	assert_eq(game.rivals.size(), 1)
	var kin: Dictionary = game.rivals[0]
	assert_eq(kin["name"], "%s Shell" % game.species_name)
	assert_eq(kin["traits"], ["seed", "shell"] as Array[String])
	assert_eq(kin["home"], world["large"])
	assert_eq(kin["populations"], {world["large"]: LARGE_POP, world["small"]: SMALL_POP})
	assert_true(Split.is_kin(kin), "kin")
	assert_eq(game.rival_at(world["large"]), 0)
	assert_eq(game.history.back()["kind"], GameState.HISTORY_EVOLVE)


func test_following_the_old_line_makes_the_new_line_kin_and_keeps_the_points_spent() -> void:
	var world := _world()
	var game: RefCounted = world["game"]
	game.unlock("plates")
	var points: int = game.evolution_points
	assert_true(game.split.follow_old(game), "followed")
	assert_eq(game.populations, {world["large"]: LARGE_POP, world["small"]: SMALL_POP})
	assert_eq(game.unlocked, ["seed", "shell"] as Array[String])
	assert_true(not game.paid.has("plates"), "plates no longer paid for")
	assert_eq(game.evolution_points, points)
	assert_eq(game.active_ids(), ["seed", "shell"] as Array[String])
	var kin: Dictionary = game.rivals[0]
	assert_eq(kin["name"], "%s Plates" % game.species_name)
	assert_eq(kin["traits"], ["seed", "shell", "plates"] as Array[String])
	assert_eq(kin["home"], world["steady"])
	assert_eq(kin["populations"], {world["steady"]: STEADY_POP})
	assert_true(Split.is_kin(kin), "kin")


func test_a_kin_takes_the_plural_noun_of_the_part_it_kept() -> void:
	var game: RefCounted = _world()["game"]
	game.tree[1]["part"] = "fins"
	game.unlock("plates")
	game.split.follow_new(game)
	assert_eq(game.rivals[0]["name"], "%s Swimmers" % game.species_name)


func test_following_the_new_line_is_told_in_the_passage_and_the_book() -> void:
	var game: RefCounted = _world()["game"]
	game.unlock("plates")
	game.split.follow_new(game)
	_assert_split_told(game)


func test_following_the_old_line_is_told_in_the_passage_and_the_book() -> void:
	var game: RefCounted = _world()["game"]
	game.unlock("plates")
	game.split.follow_old(game)
	_assert_split_told(game)


func test_the_turn_cannot_end_while_the_split_waits() -> void:
	var game: RefCounted = _world()["game"]
	game.unlock("plates")
	var turn: int = game.turn
	game.end_turn()
	assert_eq(game.turn, turn)
	assert_true(game.split.waits(), "still waits")
	game.split.follow_new(game)
	game.end_turn()
	assert_eq(game.turn, turn + 1)


func test_no_trait_is_evolved_or_shed_while_the_split_waits() -> void:
	var game: RefCounted = _world()["game"]
	game.unlock("plates")
	var held: Array = game.unlocked.duplicate()
	assert_eq(game.can_unlock("spikes"), Split.WAITS_REASON)
	assert_true(not game.unlock("spikes"), "no unlock")
	assert_eq(TraitShedding.why_not(game, "plates"), Split.WAITS_REASON)
	assert_true(not TraitShedding.shed(game, "plates"), "no shed")
	assert_eq(game.unlocked, held)
	game.split.follow_new(game)
	assert_true(game.unlock("spikes"), "unlocks after the answer")


func test_the_game_ends_when_the_species_dies_while_kin_live() -> void:
	var game: RefCounted = _world()["game"]
	game.unlock("plates")
	game.split.follow_new(game)
	game.populations.clear()
	game.story.check(game, game.turn)
	assert_true(game.narration.has_ended(), "the end is told")
	assert_true(not game.rivals[0]["populations"].is_empty(), "the kin lives")


func test_the_split_draws_nothing() -> void:
	var one := _world()
	var two := _world()
	one["game"].unlock("plates")
	one["game"].split.follow_new(one["game"])
	two["game"].unlock("plates")
	two["game"].split.follow_new(two["game"])
	one["game"].end_turn()
	two["game"].end_turn()
	assert_eq(one["game"].populations, two["game"].populations)
	assert_eq(one["game"].rivals[0]["populations"], two["game"].rivals[0]["populations"])


## A game with a handmade tree: Chalk Shell gives fit 60 in level land. Bone Plates reshape
## it to fit 20, and Thorn Spikes grow on it to fit 20. Its species holds one region of a
## land that does not weigh the carrier, and two of level land. No rivals, no predators.
func _world() -> Dictionary:
	# Old tree: goes with its code
	var plain := GameState.new_game(3, true, false)
	var game: RefCounted = FitTraits.without_drift(plain)
	game.rivals.clear()
	game.predators = {}
	var high: Dictionary = FitTraits.at(60)["stats"]
	var low: Dictionary = FitTraits.at(20)["stats"]
	game.tree = [
		{"id": "seed", "name": "Seed of Life", "tier": 0, "requires": {}},
		_entry("shell", "Chalk Shell", 1, "seed", high),
		_entry("plates", "Bone Plates", 2, "shell", low),
		_entry(
			"spikes",
			"Thorn Spikes",
			2,
			"shell",
			{FitTraits.CARRIER: low[FitTraits.CARRIER] - high[FitTraits.CARRIER]}
		),
	]
	game.tree[2]["step"] = "reshape"
	game.tree[2]["reshapes"] = "shell"
	game.unlocked = ["seed", "shell"] as Array[String]
	game.evolution_points = 100
	FitTraits.level_lands(game)
	var steady := _region_away_from(game, "")
	var steady_biome: String = game.region_map.regions[steady]["biome"]
	game.land_weights[steady_biome] = {FitTraits.CARRIER: 0}
	var large := _region_away_from(game, steady_biome)
	var small := _region_away_from(game, steady_biome, large)
	game.populations = {steady: STEADY_POP, large: LARGE_POP, small: SMALL_POP}
	return {"game": game, "steady": steady, "large": large, "small": small}


## The passage after the answer holds one split beat with the kin's name, and the book one
## of the split choice lines.
func _assert_split_told(game: RefCounted) -> void:
	var kin: String = game.rivals[0]["name"]
	# Told directly: in this world the species dies at the next turn, and its end would take
	# the passage.
	var passage: Array[Dictionary] = game.narration.tell_moment(game, game.turn)
	var beats: Array = passage.filter(
		func(beat: Dictionary) -> bool: return beat["thread"] == MomentBeats.SPLIT_THREAD
	)
	assert_eq(beats.size(), 1, str(passage))
	assert_true(String(beats[0]["text"]).contains(kin), str(beats[0]))
	var book := "\n".join(Book.chapter_one(game))
	var lines: Array = (
		JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))["choices"][Split.CHOICE]
	)
	var slots: Dictionary = beats[0]["slots"]
	var told := lines.filter(
		func(line: String) -> bool: return book.contains(line.format(slots, "{_}"))
	)
	assert_eq(told.size(), 1, book)
	assert_true(book.contains(kin), book)


func _entry(id: String, name: String, tier: int, after: String, stats: Dictionary) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"kind": "body",
		"tier": tier,
		"after": [after],
		"requires": {},
		"stats": stats,
	}


## The first region whose biome is not biome, other than skip.
func _region_away_from(game: RefCounted, biome: String, skip: int = -1) -> int:
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != biome and region["id"] != skip:
			return region["id"]
	return -1


func _level_region(game: RefCounted) -> int:
	var steady_biome: String = game.region_map.regions[game.populations.keys()[0]]["biome"]
	return _region_away_from(game, steady_biome)


func _sorted(ids: Array) -> Array[int]:
	var sorted: Array[int] = []
	sorted.assign(ids)
	sorted.sort()
	return sorted
