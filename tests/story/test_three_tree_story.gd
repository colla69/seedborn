extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const Book := preload("res://src/story/book.gd")

const SEED := 5


func test_a_danger_that_came_is_told_once_with_the_variant_of_its_turn() -> void:
	var game := GameState.new_game_on_paths(SEED, true)
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var lines := ThreeTreeStory.new()
	lines.after_stretch(game, {home: ["cold"]}, {})
	assert_eq(lines.told.size(), 1, "one line for the danger")
	var beat: Dictionary = lines.told[0]
	var label := "three_tree_line:danger_came:%d" % game.turn
	var variants := ThreeTreeWords.variants("danger_came", "cold")
	var index := SeedRng.new(SeedRng.derive(game.world_seed, label)).next_int(variants.size())
	assert_eq(beat["line"], index, "drawn with the label of its line and turn")
	assert_true((beat["text"] as String).contains(game.biome_name(home)), beat["text"])
	assert_true(not (beat["text"] as String).contains("{"), beat["text"])
	assert_true(not (beat["spoken"] as String).is_empty(), "the voice has a line to say")
	lines.after_stretch(game, {home: ["cold"], "test_other": ["cold"]}, {})
	assert_eq(lines.told.size(), 2, "a line for each land")
	assert_true(lines.told[0]["line"] != lines.told[1]["line"], "two lands, two variants")
	lines.after_stretch(game, {}, {})
	assert_eq(lines.told, [] as Array[Dictionary], "a danger that stays is not told again")


func test_taking_answers_tells_a_line_and_the_book_names_steps_and_first_answers() -> void:
	var game := GameState.new_game_on_paths(SEED, true)
	game.evolution_points = 10000
	var steps := 0
	for i: int in 30:
		for offer: Dictionary in game.three.open_now(game):
			if offer["id"] == "spark_of_mind":
				continue
			var told_before: Array[Dictionary] = game.three.lines.told
			assert_true(game.unlock(offer["id"], offer["biome"]), offer["id"])
			if offer["biome"] == "":
				steps += 1
			else:
				assert_true(not is_same(told_before, game.three.lines.told), "a new line")
				assert_eq(game.three.lines.told[0]["beat"], ThreeTreeStory.ANSWER_TAKEN, "taken")
				var text: String = game.three.lines.told[0]["text"]
				assert_true(text.contains(offer["name"]), text)
			break
		game.end_turn()
	assert_true(steps > 0, "some steps taken")
	var noted: Array[String] = []
	for entry: Dictionary in game.narration.record:
		if entry.get("choice", "") == "unlock":
			noted.append(entry["id"])
	assert_true(noted.size() >= steps, "every step is in the book")
	assert_true(noted.size() <= steps + game.three.held_biomes(game).size() + 1, "answers once")
	var book := " ".join(Book.chapter_one(game))
	var named := noted.filter(
		func(id: String) -> bool: return book.contains(game.three.name_of(id))
	)
	assert_true(not named.is_empty(), "the book names the steps taken: %s" % book)


func test_shedding_a_step_tells_a_line_once() -> void:
	var game := GameState.new_game_on_paths(SEED, true)
	game.evolution_points = 10000
	var taken := ""
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] == "" and offer["id"] != "spark_of_mind":
			taken = offer["id"]
			game.unlock(taken, "")
			break
	assert_true(game.three.shed(game, taken, ""), "the top step can be shed")
	assert_eq(game.three.lines.told[0]["beat"], ThreeTreeStory.STEP_SHED, "shed")
	var noted: Array = game.narration.record.filter(
		func(entry: Dictionary) -> bool: return entry.get("choice", "") == "shed"
	)
	assert_eq(noted, [], "the next passage does not tell it again")
