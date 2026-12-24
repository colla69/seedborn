extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Book := preload("res://src/story/book.gd")
const Split := preload("res://src/game/split.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")


func test_the_last_line_names_each_living_kin_and_its_land_when_the_species_died() -> void:
	var game := _ended_game()
	var lands: Array[int] = _free_regions(game, 3)
	game.rivals.append(_kin("Test Shells", {lands[0]: 50, lands[1]: 900}))
	game.rivals.append(_kin("Test Fins", {lands[2]: 70}))
	var sentences := Book.sentences(game)
	var kinds: Array = sentences.map(func(s: Dictionary) -> String: return s["kind"])
	assert_eq(kinds.count(Book.CLOSING), 2, "the closing line, then the kin's")
	var last: String = sentences[-1]["text"]
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
	var told := 0
	for kin: Array in [["Test Shells", lands[1]], ["Test Fins", lands[2]]]:
		var slots := {"kin": kin[0], "land": game._region_names[kin[1]]}
		for line: String in data[Book.KIN_LIVED_ON]:
			if last.contains(line.format(slots)):
				told += 1
				break
	assert_eq(told, 2, last)
	assert_true(last.find("Test Shells") < last.find("Test Fins"), "in rival order")
	assert_true(not last.contains("{"), last)


func test_no_kin_line_when_no_kin_lives() -> void:
	var game := _ended_game()
	var lands: Array[int] = _free_regions(game, 2)
	game.rivals.append(_kin("Test Shells", {}))
	game.rivals.append(
		{"name": "Plain Rivals", "traits": [], "home": 0, "populations": {lands[1]: 80}}
	)
	var sentences := Book.sentences(game)
	assert_eq(sentences[-1]["kind"], Book.CLOSING)
	var kinds: Array = sentences.map(func(s: Dictionary) -> String: return s["kind"])
	assert_eq(kinds.count(Book.CLOSING), 1, "only the closing line")
	assert_true(not sentences[-1]["text"].contains("Plain Rivals"), sentences[-1]["text"])


func test_no_kin_line_when_the_species_lives_at_the_end() -> void:
	var game := _ended_game()
	var lands: Array[int] = _free_regions(game, 2)
	game.rivals.append(_kin("Test Shells", {lands[0]: 50}))
	game.populations = {lands[1]: 10}
	var book := "\n".join(Book.chapter_one(game))
	assert_true(not book.contains("Test Shells"), book)


func test_no_kin_line_before_the_end() -> void:
	var game := GameState.new_game(42, true)
	var lands: Array[int] = _free_regions(game, 1)
	game.rivals.append(_kin("Test Shells", {lands[0]: 50}))
	game.populations = {}
	var book := "\n".join(Book.chapter_one(game))
	assert_true(not book.contains("Test Shells"), book)


## Seed 42 with a species that fits nowhere, one population of 1, and no rivals: it dies
## out in the first turn, and the narration tells its end.
func _ended_game() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.rivals.clear()
	game.tree = [FitTraits.none().merged({"id": "never", "name": "Never", "tier": 1})]
	game.unlocked = ["never"] as Array[String]
	game.populations = {game.populations.keys()[0]: 1}
	game.end_turn()
	assert_true(game.narration.has_ended(), "the species died out")
	assert_true(game.populations.is_empty(), "no population left")
	return game


func _kin(kin_name: String, populations: Dictionary) -> Dictionary:
	var home: int = populations.keys()[0] if not populations.is_empty() else 0
	var kin := {"name": kin_name, "traits": [], "home": home, "populations": populations}
	kin[Split.KIN] = true
	return kin


## The first count region ids, each of a different land, so each names its own land.
func _free_regions(game: RefCounted, count: int) -> Array[int]:
	var ids: Array[int] = []
	var lands := {}
	for region: Dictionary in game.region_map.regions:
		if ids.size() < count and not lands.has(region["biome"]):
			lands[region["biome"]] = true
			ids.append(region["id"])
	return ids
