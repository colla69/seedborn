## SpeciesDescription: who the species is, from the seed and its traits, with the words of
## data/species_words.json.
extends "res://tests/test_case.gd"

const SpeciesDescription := preload("res://src/game/species_description.gd")
const GameState := preload("res://src/game/game_state.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")

const SEEDS: Array[int] = [1, 7, 42, 1234, 99999]
const MAX_SENTENCES := 6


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


func test_the_spark_gives_the_sense_its_own_sentence() -> void:
	var game := GameState.new_game(42, true)
	var before := _sentences(SpeciesDescription.of(game))
	game.unlocked.append(HeldTraits.SPARK_ID)
	var after := _sentences(SpeciesDescription.of(game))
	var spark := SpeciesDescription.trait_line(_entry(game, HeldTraits.SPARK_ID))
	assert_true(after.has(spark), str(after))
	assert_eq(after.size(), before.size() + 1, str(after))
	assert_eq(after.slice(0, 2), before.slice(0, 2), "the lifespan and origin stay")
	assert_eq(after[-1], before[-1], "the closing line stays")


func test_it_never_has_more_than_six_sentences() -> void:
	for world_seed: int in SEEDS:
		var game := GameState.new_game(world_seed, true)
		game.unlocked.append(HeldTraits.SPARK_ID)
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


func test_every_held_trait_of_a_told_kind_has_a_one_sentence_line() -> void:
	var lines: Dictionary = SpeciesDescription.words()["trait"]
	for entry: Dictionary in HeldTraits.entries():
		if SpeciesDescription.KINDS.has(entry["kind"]):
			assert_true(lines.has(entry["id"]), "%s has a line" % entry["id"])
			assert_eq(_sentences(lines.get(entry["id"], "")).size(), 1, entry["id"])


func test_every_world_dial_has_a_word_for_each_level() -> void:
	var world: Dictionary = SpeciesDescription.words()["world"]
	for dial: String in SpeciesDescription.Planet.LEVEL_DIALS:
		assert_eq(world[dial].size(), SpeciesDescription.Planet.LEVEL_MAX + 1, dial)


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
