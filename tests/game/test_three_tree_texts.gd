## The texts outside the tree screen in a game on the three trees: the remedies, the hints
## and the region info speak of the traits and answers of the three trees.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const Remedies := preload("res://src/game/remedies.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const RegionInfo := preload("res://src/game/region_info.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
## The handwritten traits of the old tree, whose names must not show in these texts.
const OLD_TRAITS_PATH := "res://data/traits.json"
const Narration := preload("res://src/story/narration.gd")
const Book := preload("res://src/story/book.gd")
const EndInfo := preload("res://src/game/end_info.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")

## A seed whose deal of paths opens every closed land with some trait. The deal decides
## it, so a new path in data/three_trees.json can need another seed.
const SEED := 6
const HARSH_SEEDS := 20
const RICH := 10000
const SIZE := 5000

## An id as the data files write it, such as "tool_hands".
static var id_pattern := RegEx.create_from_string("\\b[a-z]+_[a-z_]+\\b")
## What an empty name leaves behind: two spaces, or a space before "." or ",".
static var empty_name := RegEx.create_from_string("  | [.,]")
## The markup of an icon, with its path, or of a hint.
static var markup := RegEx.create_from_string("\\[[^\\]]*\\][^\\[]*\\[/img\\]|\\[[^\\]]*\\]")


func test_remedies_try_the_steps_and_answers_of_the_three_trees_and_put_them_back() -> void:
	var game := _harsh_game()
	var region := _only_region(game)
	var held: Array[String] = game.three.growth.held()
	var groups_before: Dictionary = inst_to_dict(game.three.groups).duplicate(true)
	var remedies := Remedies.for_region(game, region)
	assert_true(not remedies.is_empty(), "a harsh land is trouble that a trait helps")
	for remedy: Dictionary in remedies:
		var id: String = remedy["entry"]["id"]
		assert_true(ThreeTreeGame.owns(id), "%s is of the three trees" % id)
		assert_true(remedy["left"] > remedy["without"], "%s leaves more alive" % id)
	assert_eq(game.three.growth.held(), held, "the trial took no step for good")
	assert_eq(inst_to_dict(game.three.groups), groups_before, "the trial took no answer")


func test_a_remedy_that_is_an_answer_names_its_group() -> void:
	var game := _harsh_game()
	var region := _only_region(game)
	var biome := _biome(game, region)
	var found := false
	for entry: Dictionary in Remedies.three_candidates(game, biome):
		if ThreeTrees.trait_by_id(entry["id"]).has("level"):
			found = true
			assert_eq(entry["biome"], biome, "%s is for the group there" % entry["id"])
		else:
			assert_eq(entry["biome"], ThreeTreeGame.NO_BIOME, "%s is a step" % entry["id"])
	assert_true(found, "the harsh land's danger offers answers")


func test_a_cached_remedy_is_worked_out_again_after_a_free_answer() -> void:
	var game := _harsh_game()
	var region := _only_region(game)
	var before := Remedies._key_of(game)
	var biome := _biome(game, region)
	var free: Array[String] = game.three.groups.free_answers(biome)
	assert_true(not free.is_empty(), "a mutation could give an answer")
	game.three.give(biome, free[0])
	assert_true(Remedies._key_of(game) != before, "a kept mutation changes the key")


func test_the_hint_names_the_danger_and_the_land_of_an_open_answer() -> void:
	var game := _harsh_game()
	var biome := _biome(game, _only_region(game))
	var danger: String = ThreeTrees.land(biome)["danger"]
	var expected: String = (
		TurnHint.DANGER_CAME[danger] % _names()[biome] + " " + TurnHint.ANSWER_TEXT
	)
	assert_true(TurnHint.all(game).has(expected), "hints: %s" % [TurnHint.all(game)])


func test_the_hint_says_when_an_answer_is_about_to_fade() -> void:
	var game := GameState.new_game(SEED, true)
	var home := _biome(game, game.start_region)
	var answer := _free_answer(game, home)
	game.three.give(home, answer)
	game.three.end_stretch(game)
	game.three.end_stretch(game)
	var expected: String = TurnHint.FADING_TEXT % [game.three.name_of(answer), _names()[home]]
	assert_true(TurnHint.all(game).has(expected), "hints: %s" % [TurnHint.all(game)])


func test_the_evolve_badge_counts_the_three_trees() -> void:
	var game := GameState.new_game(SEED, true)
	game.evolution_points = RICH
	assert_true(TurnHint.can_evolve(game), "a step is open")
	game.evolution_points = 0
	assert_true(not TurnHint.can_evolve(game), "nothing is affordable")


func test_a_closed_land_names_only_traits_of_the_three_trees_that_get_there() -> void:
	var game := GameState.new_game(SEED, true)
	var biomes := _biomes()
	var names := _trait_names()
	var checked := 0
	for region: Dictionary in game.region_map.regions:
		if game.is_open(region["id"]):
			continue
		checked += 1
		var text := RegionInfo.text(game, biomes, region["id"])
		var openers: Array[String] = game.openers_of(region["id"])
		assert_true(not openers.is_empty(), "a trait gets them to %s" % region["biome"])
		assert_true(text.contains(RegionInfo.CLOSED_TEXT % ", ".join(openers)), text)
		for opener: String in openers:
			assert_true(names.has(opener), "%s is a trait of the three trees" % opener)
	assert_true(checked > 0, "the new species is closed off from some land")


func test_the_openers_of_a_closed_region_are_steps_whose_reach_gets_there() -> void:
	var game := GameState.new_game(SEED, true)
	var by_name := {}
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for found: Dictionary in path["traits"]:
				var step: Dictionary = ThreeTrees.trait_by_id(found["id"])
				by_name[step["name"]] = step
	var checked := 0
	for region: Dictionary in game.region_map.regions:
		if game.is_open(region["id"]):
			continue
		var reach: Array = ThreeTrees.land(region["biome"]).get("reach", [])
		for name: String in game.openers_of(region["id"]):
			checked += 1
			var abilities: Array = by_name[name].get("abilities", [])
			assert_true(abilities.any(reach.has), "%s reaches %s" % [name, region["biome"]])
	assert_true(checked > 0, "some step opens a closed region")


func test_a_harsh_land_names_what_lets_them_live_there() -> void:
	var game := _harsh_game()
	var region := _only_region(game)
	var biomes := _biomes()
	var settlers: Array[String] = RegionInfo.three_settlers(game, _biome(game, region))
	assert_true(not settlers.is_empty(), "something lets them live there")
	var text := RegionInfo.text(game, biomes, region)
	assert_true(text.contains(RegionInfo.LIVE_BY_TEXT % ", ".join(settlers)), text)
	assert_true(not text.contains("Here you can evolve"), "no trait of the old tree")


func test_the_region_info_names_no_step_below_the_top_of_a_tree() -> void:
	var game := _harsh_game()
	var below: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			below.append(ThreeTrees.trait_by_id(path["traits"][0]["id"])["name"])
	for region: Dictionary in game.region_map.regions:
		var biome: String = region["biome"]
		var named: Array[String] = game.openers_of(region["id"])
		named.append_array(RegionInfo.three_settlers(game, biome))
		for name: String in named:
			assert_true(not below.has(name), "%s needs a shed first" % name)


func test_a_harsh_land_names_only_answers_its_group_is_offered() -> void:
	var game := _harsh_game()
	var biome := _biome(game, _only_region(game))
	var offered: Array[String] = []
	for offer: Dictionary in game.three.groups.offers(biome):
		offered.append(ThreeTrees.answer(offer["danger"], offer["tree"], offer["level"])["name"])
	var steps := _trait_names()
	for name: String in RegionInfo.three_settlers(game, biome):
		assert_true(steps.has(name) or offered.has(name), "%s is on offer there" % name)


func test_a_held_answer_counts_as_held_only_in_its_group() -> void:
	var game := GameState.new_game(SEED, true)
	var home := _biome(game, game.start_region)
	var answer := _free_answer(game, home)
	assert_true(not ThreeTreeGame.holds(game.three, answer, home), "not before")
	game.three.give(home, answer)
	assert_true(ThreeTreeGame.holds(game.three, answer, home), "the group holds it")
	assert_true(not ThreeTreeGame.holds(game.three, answer, "test_elsewhere"), "no other group")


func test_a_mutation_tells_the_three_tree_lines_with_the_land_and_their_own_label() -> void:
	var game := GameState.new_game(SEED, true)
	var home := _biome(game, game.start_region)
	_free_answer(game, home)
	var turn := 1
	while game.mutation.pending == "" and turn < 500:
		turn += 1
		game.turn = turn
		game.mutation.open(game)
	assert_true(game.mutation.pending != "", "a mutation came")
	var filled := {
		"trait": game.three.name_of(game.mutation.pending),
		"land": "the " + game.biome_name(game.mutation.pending_biome),
	}
	var label := "three_tree_line:mutation_offer:%d" % turn
	var variants := ThreeTreeWords.variants("mutation_offer")
	var index := SeedRng.new(SeedRng.derive(game.world_seed, label)).next_int(variants.size())
	var told: Dictionary = game.mutation.told[0]
	assert_eq(told["text"], (variants[index]["text"] as String).format(filled))
	assert_eq(told["spoken"], (variants[index]["spoken"] as String).format(filled), "voiced")
	assert_true(game.mutation.keep(game), "kept")
	assert_true(game.mutation.told[0]["text"].contains(filled["land"]), "the kept line")


func test_the_way_out_is_an_open_step_that_gets_them_into_a_closed_neighbour() -> void:
	var game := GameState.new_game(SEED, true)
	game.evolution_points = RICH
	var checked := 0
	for region: Dictionary in game.region_map.regions:
		var neighbors: Array = region["neighbors"]
		if neighbors.any(game.is_open):
			continue
		var found := TurnHint.way_out(game, region["id"])
		var openers: Array[String] = []
		for neighbor: int in neighbors:
			openers.append_array(game.openers_of(neighbor))
		if found.is_empty():
			continue
		checked += 1
		assert_eq(found["biome"], ThreeTreeGame.NO_BIOME, "a step of a tree")
		assert_true(openers.has(found["name"]), "the region info names %s too" % found["name"])
		assert_true(game.can_unlock(found["id"]) == "", "%s can be taken now" % found["id"])
	assert_true(checked > 0, "some region is closed in and has a way out")
	game.evolution_points = 0
	for region: Dictionary in game.region_map.regions:
		assert_eq(TurnHint.way_out(game, region["id"]), {}, "no step can be taken")


func test_the_end_panel_names_the_answers_of_the_last_group_first() -> void:
	var game := GameState.new_game(SEED, true)
	var last := _biome(game, game.start_region)
	game.last_deaths = {game.start_region: {}}
	var answers: Array = ThreeTrees.answers()
	var step: Dictionary = game.three.growth.choices(ThreeTrees.trees()[0]["id"])[0]
	var entries: Array[Dictionary] = [
		{"id": step["id"], "name": "test step", "biome": ThreeTreeGame.NO_BIOME},
		{"id": answers[0]["id"], "name": "test elsewhere", "biome": "test_elsewhere"},
		{"id": answers[1]["id"], "name": "test last", "biome": last},
	]
	var remedies: Array[Dictionary] = []
	for entry: Dictionary in entries:
		remedies.append({"entry": entry, "left": 20, "without": 10, "short": 0})
	game.decline.skips.append({"population": SIZE, "regions": 1, "end": 0, "losses": {}})
	game.decline.remedies[0] = {"region_id": game.start_region, "remedies": remedies}
	var missed: Array[Dictionary] = game.decline.missed(game)
	assert_eq(missed.size(), game.decline.MAX_MISSED, "as many as before")
	assert_eq(missed[0]["entry"]["name"], "test last", "the last group's answer first")
	assert_eq(missed[1]["entry"]["name"], "test step", "then the rest in their order")


## The texts the player reads on the three trees, over seeds 1 to 5 and 60 turns of a
## species that takes the first open trait each turn: the hints, the region info, the
## story strip with its three-tree lines, the book and the end panel. None shows an id,
## an empty name or the name of a trait of the old tree.
func test_the_texts_of_sixty_turns_show_no_id_and_no_trait_of_the_old_tree() -> void:
	var old_names := _old_tree_names()
	var biomes := _biomes()
	for world_seed: int in range(1, 6):
		var game := GameState.new_game(world_seed, true)
		var texts: Array[String] = []
		for turn: int in 60:
			if game.populations.is_empty():
				break
			var open: Array[Dictionary] = game.three.open_now(game)
			if not open.is_empty():
				game.unlock(open[0]["id"], open[0]["biome"])
			game.end_turn()
			texts.append_array(TurnHint.all(game))
			for region_id: int in game.populations:
				texts.append(RegionInfo.text(game, biomes, region_id))
				for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
					texts.append(RegionInfo.text(game, biomes, neighbor))
			texts.append(Narration.text_of(game.last_story))
			for beat: Dictionary in game.three.lines.told:
				texts.append(beat["text"])
				texts.append(beat["spoken"])
		texts.append_array(Book.chapter_one(game))
		texts.append_array(_sheet_texts(game))
		if game.populations.is_empty():
			for remedy: Dictionary in game.decline.missed(game):
				texts.append(EndInfo.missed_text(game, remedy))
		for shown: String in texts:
			# The markup of the icons is not read.
			var text := markup.sub(shown, "", true)
			var label := "seed %d: %s" % [world_seed, text.replace("\n", " / ")]
			var found := id_pattern.search(text)
			assert_true(
				found == null, "shows %s: %s" % [found.get_string() if found else "", label]
			)
			assert_true(not text.contains("{"), label)
			# An empty name leaves two spaces, or a space before the stop or the comma. A
			# line of icons is left out: it spaces its icons with two spaces.
			for line: String in shown.split("\n"):
				if markup.search(line) == null:
					assert_true(empty_name.search(line) == null, "an empty name: %s" % label)
			for old: String in old_names:
				assert_true(not text.contains(old), "names %s: %s" % [old, label])


## The people, answers and traits lines of the species sheet, for each land the species
## holds.
func _sheet_texts(game: RefCounted) -> Array[String]:
	var sheet := SpeciesSheet.new()
	sheet.set("_game", game)
	var texts: Array[String] = [sheet.traits_text()]
	var held := {}
	for region_id: int in game.populations:
		held[_biome(game, region_id)] = true
	for biome: String in held:
		var region_ids: Array[int] = sheet.call("_regions_of", biome)
		texts.append(sheet.call("_people_text", biome, region_ids))
		texts.append(sheet.answers_text(biome))
	sheet.free()
	return texts


## The names of the old tree's traits that no trait of the three trees shares.
func _old_tree_names() -> Array[String]:
	var three_names := _trait_names()
	three_names.append(HeldTraits.SPARK_NAME)
	for answer: Dictionary in ThreeTrees.answers():
		three_names.append(answer["name"])
	var names: Array[String] = []
	var old: Array = JSON.parse_string(FileAccess.get_file_as_string(OLD_TRAITS_PATH))
	for entry: Dictionary in old:
		# The seed of life is the root of both.
		if entry["id"] != ThreeTreeGame.ROOT_ID and not three_names.has(entry["name"]):
			names.append(entry["name"])
	return names


## A game whose whole species lives in one region of a land it cannot live in, after a
## skip end that opened the answers to that land's hardship, with a step on each tree. The
## land must be open to them, so the first seed from SEED on that has one is taken.
func _harsh_game() -> RefCounted:
	for world_seed: int in range(SEED, SEED + HARSH_SEEDS):
		var game := GameState.new_game(world_seed, true)
		game.evolution_points = RICH
		for tree: Dictionary in ThreeTrees.trees():
			for choice: Dictionary in game.three.growth.choices(tree["id"]):
				# Ember's warm, heatproof belly lives in every land of a hot planet, and
				# would leave no harsh land.
				if (
					choice["open"]
					and ThreeTrees.trait_by_id(choice["id"]).get("path", "") != "ember"
				):
					game.unlock(choice["id"], ThreeTreeGame.NO_BIOME)
					break
		for region: Dictionary in game.region_map.regions:
			if game.lives_in(region["id"]) or not game.is_open(region["id"]):
				continue
			game.populations = {region["id"]: SIZE}
			game.three.end_stretch(game)
			return game
	assert_true(false, "no seed from %d has an open harsh land" % SEED)
	return GameState.new_game(SEED, true)


func _only_region(game: RefCounted) -> int:
	return game.populations.keys()[0]


## A level 1 answer a mutation could give the group in biome, once the trees have grown
## enough steps to give it a place.
func _free_answer(game: RefCounted, biome: String) -> String:
	game.evolution_points = RICH
	for i: int in 10:
		var free: Array[String] = game.three.groups.free_answers(biome)
		if not free.is_empty():
			return free[0]
		for offer: Dictionary in game.three.open_now(game):
			if ThreeTrees.trait_by_id(offer["id"]).has("path"):
				game.unlock(offer["id"], offer["biome"])
				break
	assert_true(false, "no free answer in %s" % biome)
	return ""


func _trait_names() -> Array[String]:
	var names: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for found: Dictionary in path["traits"]:
				names.append(ThreeTrees.trait_by_id(found["id"])["name"])
	return names


func _names() -> Dictionary:
	return TurnHint.biome_names()


func _biome(game: RefCounted, region_id: int) -> String:
	return game.region_map.regions[region_id]["biome"]


func _biomes() -> Dictionary:
	var biomes := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		biomes[biome["id"]] = biome
	return biomes
