## SpeciesDescription: who the species is, from the seed and its traits, with the words of
## data/species_words.json.
extends "res://tests/test_case.gd"

const SpeciesDescription := preload("res://src/game/species_description.gd")
const GameState := preload("res://src/game/game_state.gd")
const Lifespan := preload("res://src/game/lifespan.gd")

const TRAITS_PATH := "res://data/traits.json"
const SEEDS: Array[int] = [1, 7, 42, 1234, 99999]
const MAX_SENTENCES := 6
const TRAIT_WORDS := "res://data/trait_words.json"


func test_the_same_seed_gives_the_same_text() -> void:
	for world_seed: int in SEEDS:
		var first := SpeciesDescription.of(GameState.new_game(world_seed, true))
		assert_eq(SpeciesDescription.of(GameState.new_game(world_seed, true)), first)


func test_it_starts_with_the_name_and_the_lifespan() -> void:
	for world_seed: int in SEEDS:
		var game := GameState.new_game(world_seed, true)
		var years := GameState.grouped(Lifespan.rounded(Lifespan.of_species(game)))
		var text := SpeciesDescription.of(game)
		var start := "The %s live about %s years." % [game.species_name, years]
		assert_true(text.begins_with(start), text)


func test_the_origin_line_names_the_biome_where_life_began() -> void:
	var game := GameState.new_game(42, true)
	var biome: String = game.region_map.regions[game.start_region]["biome"]
	assert_true(SpeciesDescription.of(game).contains(game.biome_name(biome)))


func test_with_no_traits_it_holds_a_bare_line_of_each_kind() -> void:
	for world_seed: int in SEEDS:
		var game := GameState.new_game(world_seed, true)
		assert_eq(game.unlocked.size(), 1, "only the seed of life")
		var bare := _sentences(SpeciesDescription.of(game))[2].to_lower()
		for kind: String in SpeciesDescription.KINDS:
			var found := false
			for fragment: String in SpeciesDescription.words()["bare"][kind]:
				found = found or bare.contains(fragment.to_lower())
			assert_true(found, "%d: %s holds a bare %s line" % [world_seed, bare, kind])


func test_a_body_trait_rewrites_only_the_body_sentence() -> void:
	var game := _game_with_catalog(42)
	game.unlocked.append(_trait_of_kind(game, "sense", 0))
	var first := _trait_of_kind(game, "body", 0)
	game.unlocked.append(first)
	var before := _sentences(SpeciesDescription.of(game))
	var body := {}
	for entry: Dictionary in game.trait_entries:
		var line := SpeciesDescription.trait_line(entry)
		if entry["kind"] == "body" and line != SpeciesDescription.trait_line(_entry(game, first)):
			body = entry
			break
	game.unlocked.append(body["id"])
	var after := _sentences(SpeciesDescription.of(game))
	assert_eq(after.size(), before.size())
	var changed: Array[int] = []
	for index: int in range(1, after.size()):
		if after[index] != before[index]:
			changed.append(index)
	assert_eq(changed.size(), 1, "one sentence changed: %s" % str(changed))
	assert_true(after.has(SpeciesDescription.trait_line(body)), str(after))


func test_it_never_has_more_than_six_sentences() -> void:
	for world_seed: int in SEEDS:
		var game := _game_with_catalog(world_seed)
		for kind: String in SpeciesDescription.KINDS:
			game.unlocked.append(_trait_of_kind(game, kind, 0))
		game.contact.fights.append({})
		var sentences := _sentences(SpeciesDescription.of(game))
		assert_true(sentences.size() <= MAX_SENTENCES, "%d: %s" % [world_seed, str(sentences)])


func test_the_closing_line_changes_once_a_rival_has_met_them() -> void:
	var game := GameState.new_game(42, true)
	game.predators.clear()
	var closing: Dictionary = SpeciesDescription.words()["closing"]
	assert_true(closing["unmet"].has(_sentences(SpeciesDescription.of(game))[-1]), "unmet")
	game.contact.fights.append({})
	assert_true(closing["met"].has(_sentences(SpeciesDescription.of(game))[-1]), "met")


func test_every_trait_has_a_one_sentence_line() -> void:
	var lines: Dictionary = SpeciesDescription.words()["trait"]
	for entry: Dictionary in _catalog():
		assert_true(lines.has(entry["id"]), "%s has a line" % entry["id"])
		assert_eq(_sentences(lines.get(entry["id"], "")).size(), 1, entry["id"])


func test_every_part_of_a_generated_trait_has_a_one_sentence_line() -> void:
	var lines: Dictionary = SpeciesDescription.words()["part"]
	var parts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TRAIT_WORDS))["parts"]
	for kind: String in parts:
		for part: Dictionary in parts[kind]:
			assert_true(lines.has(part["id"]), "%s has a line" % part["id"])
			var line: String = lines.get(part["id"], "")
			assert_true(line.contains("{material}"), part["id"])
			assert_eq(_sentences(line).size(), 1, part["id"])


func test_every_world_dial_has_a_word_for_each_level() -> void:
	var world: Dictionary = SpeciesDescription.words()["world"]
	for dial: String in SpeciesDescription.Planet.LEVEL_DIALS:
		assert_eq(world[dial].size(), SpeciesDescription.Planet.LEVEL_MAX + 1, dial)


## The id of the index-th trait of the kind in the game's tree that the species lacks.
func _trait_of_kind(game: RefCounted, kind: String, index: int) -> String:
	var found: Array[String] = []
	for entry: Dictionary in game.trait_entries:
		if entry["kind"] == kind and not game.unlocked.has(entry["id"]):
			found.append(entry["id"])
	return found[index]


## The entries of data/traits.json.
func _catalog() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(TRAITS_PATH))


## A new game whose entries are those of data/traits.json, so a trait of each kind can be held.
func _game_with_catalog(world_seed: int) -> RefCounted:
	var game := GameState.new_game(world_seed, true)
	game.trait_entries = _catalog()
	game.three._changed()
	return game


func _entry(game: RefCounted, id: String) -> Dictionary:
	for entry: Dictionary in game.trait_entries:
		if entry["id"] == id:
			return entry
	return {}


func _sentences(text: String) -> PackedStringArray:
	var sentences := PackedStringArray()
	for part: String in text.split(". ", false):
		sentences.append(part if part.ends_with(".") else part + ".")
	return sentences
