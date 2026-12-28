## With "Part trees" on, the hints, "What's happening?", the region info, the species
## sheet, the report and the story name traits of the parts, never steps or paths. Each
## screen is checked in three cases for a group that cannot live in its land: an open
## answer of the group, an open trait of the parts, and a way of traits to grow.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const Remedies := preload("res://src/game/remedies.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const RegionInfo := preload("res://src/game/region_info.gd")
const Happening := preload("res://src/game/happening.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const GameReport := preload("res://src/game/game_report.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")

const ANSWER := "answer"
const TRAIT := "trait"
const WAY := "way"
const SEEDS := 40
const RICH := 10000
## Every tree this high, so each answer has a place.
const PLACES := {"body": 5, "senses": 5, "metabolism": 5}
## Words of the three trees' steps and paths. "Last step you earned" is a step of time.
const STEP_WORDS: Array[String] = ["free step", "step on", "steps on", "path"]


func test_helps_names_an_open_answer_first() -> void:
	var found := _harsh(ANSWER)
	var help: Dictionary = found["help"]
	assert_true(not help["way"], "an answer is no way")
	assert_eq(help["ids"][0], found["answer"])


func test_helps_names_open_traits_of_the_parts_when_no_answer_is_open() -> void:
	var found := _harsh(TRAIT)
	var help: Dictionary = found["help"]
	assert_true(not help["way"], "open traits are no way")
	assert_true(help["names"].size() <= PartGrowth.MOST_NAMED, "at most three")
	for id: String in help["ids"]:
		assert_true(not ThreeTrees.trait_by_id(id).is_empty() or _is_part_trait(id), id)


func test_helps_names_the_way_when_nothing_open_gives_it() -> void:
	var found := _harsh(WAY)
	var help: Dictionary = found["help"]
	assert_true(help["way"], "a way")
	assert_true(help["ids"].size() <= PartGrowth.MOST_NAMED, "at most three")
	assert_true(Remedies.way_text(help["names"]).begins_with("Grow "), "Grow A, then B")


func test_region_info_names_what_lets_them_live_there_in_each_case() -> void:
	for kind: String in [ANSWER, TRAIT, WAY]:
		var found := _harsh(kind)
		var game: RefCounted = found["game"]
		var text := RegionInfo.text(game, {}, found["region"])
		var help: Dictionary = found["help"]
		if not game.is_open(found["region"]):
			var reach: Array = ThreeTrees.land(found["biome"]).get("reach", [])
			help = Remedies.helps(game, reach, found["biome"])
		assert_true(text.contains(help["names"][0]), "%s: %s %s" % [kind, help, text])
		if help["way"]:
			assert_true(text.contains(Remedies.way_text(help["names"])), text)
		_assert_no_steps(text, kind)
	var way: Dictionary = _harsh(WAY)["help"]
	var line := RegionInfo.help_line(way, RegionInfo.LIVE_BY_TEXT, RegionInfo.WAY_LIVE_TEXT, "")
	assert_eq(line, "To live here: %s." % Remedies.way_text(way["names"]))


func test_whats_happening_helps_with_what_lets_them_live_there_in_each_case() -> void:
	for kind: String in [ANSWER, TRAIT, WAY]:
		var found := _harsh(kind)
		var game: RefCounted = found["game"]
		var said := ""
		for card: Dictionary in Happening.lands(game, TurnHint.biome_names()):
			said += JSON.stringify(card)
		var help: Dictionary = found["help"]
		assert_true(said.contains(help["names"][0]), "%s: %s" % [kind, said])
		_assert_no_steps(said, kind)
		for question: Dictionary in Happening.how_it_works(game):
			_assert_no_steps(JSON.stringify(question), kind)


func test_an_open_answer_comes_before_a_trait_that_keeps_more_alive() -> void:
	# for_region() finds both only in a crisis where each saves a tenth more, which no seed
	# sets up: a crowded land is a crisis, but there no trait saves more. So this sorts
	# remedies built from a real game's candidates, as _worked_out() does.
	var found := _harsh(ANSWER)
	var game: RefCounted = found["game"]
	var answer := {}
	var part_trait := {}
	for entry: Dictionary in Remedies.three_candidates(game, found["biome"]):
		if entry["id"] == found["answer"]:
			answer = entry
		elif part_trait.is_empty() and _is_part_trait(entry["id"]):
			part_trait = entry
	assert_true(not answer.is_empty() and not part_trait.is_empty(), "an answer and a trait")
	var found_remedies: Array[Dictionary] = [
		{"entry": part_trait, "left": 900, "without": 100, "short": 0, "order": 0},
		{"entry": answer, "left": 500, "without": 100, "short": 0, "order": 1},
	]
	var answers_first := ThreeTreeGame.has_parts(game.three)
	assert_true(answers_first, "a part-trees game sorts answers first")
	var sorted := Remedies._sorted(found_remedies, Remedies.MAX_REMEDIES, answers_first)
	assert_eq(sorted[0]["entry"]["id"], found["answer"], "the answer first")
	assert_eq(sorted[1]["entry"]["id"], part_trait["id"], "then the trait that keeps more")


func test_a_way_that_goes_on_after_the_named_traits_says_so() -> void:
	var names: Array = ["Thin Legs", "Big Lungs", "Fat Tail", Remedies.WAY_MORE]
	var text := Remedies.way_text(names)
	assert_eq(text, "Grow Thin Legs, then Big Lungs, then Fat Tail, then more")
	var found := _harsh(WAY)
	var game: RefCounted = found["game"]
	var live: Array = ThreeTrees.land(found["biome"]).get("live", [])
	var giving: Dictionary = game.three.growth.giving(live, found["biome"])
	var help: Dictionary = found["help"]
	assert_eq(help["names"].has(Remedies.WAY_MORE), giving["more"], "more only when cut")


func test_the_remedy_of_a_way_reads_grow_a_then_b() -> void:
	var found := _harsh(WAY)
	# for_region() asks for this only in a crisis, once no trait saves the group.
	var remedies: Array[Dictionary] = Remedies._way_remedy(found["game"], found["region"], 0)
	assert_eq(remedies.size(), 1, "a way remedy")
	if remedies.is_empty():
		return
	var way := Remedies.way_text(found["help"]["names"])
	assert_eq(Remedies.region_text(remedies[0]), "%s, so they can live here." % way)
	assert_true(Remedies.danger_text(remedies[0], "the vents").contains(way), "danger text")
	assert_true(Remedies.answer_line(remedies[0])["text"].begins_with(way), "answer line")
	assert_eq(remedies[0]["entry"]["id"], found["help"]["ids"][0], "a tap opens the first")


func test_the_turn_hint_names_an_open_trait_that_lets_them_live_there() -> void:
	for kind: String in [ANSWER, TRAIT, WAY]:
		var found := _harsh(kind)
		var game: RefCounted = found["game"]
		var open: Array[Dictionary] = game.three.open_now(game)
		var helping := TurnHint.helping_now(game, open)
		if kind == WAY:
			assert_true(helping.get("biome", "") != found["biome"], "a way is not open now")
			continue
		assert_eq(helping.get("name", ""), found["help"]["names"][0], kind)
		var hint := TurnHint.evolve_hint(game)
		assert_true(hint.contains(helping["name"]), hint)
		assert_true(hint.contains(game.biome_name(found["biome"])), "the land by name: " + hint)


func test_the_species_sheet_lists_held_traits_by_part_without_replaced_ones() -> void:
	var game := GameState.new_game(5, true, true)
	game.evolution_points = RICH
	var first: Dictionary = game.three.open_now(game)[0]
	game.three.unlock(game, first["id"], "", first["part"])
	var sheet: Control = SpeciesSheet.new()
	sheet._game = game
	var text: String = sheet.traits_text()
	sheet.free()
	assert_true(text.contains(game.three.name_of(first["id"])), text)
	assert_true(text.contains(PartTraits.part_name(first["part"])), text)
	_assert_no_steps(text, "sheet")


func test_the_report_holds_the_plan_and_the_traits_by_part() -> void:
	var game := GameState.new_game(5, true, true)
	game.evolution_points = RICH
	var first: Dictionary = game.three.open_now(game)[0]
	game.three.unlock(game, first["id"], "", first["part"])
	var report := GameReport.take(game, {"zoom": 30, "middle_hex": 0})
	assert_eq(report["plan"], game.three.growth.body_plan())
	assert_true(report["parts"][first["part"]].has(first["id"]), "held on its part")
	var off := GameReport.take(GameState.new_game(5, true), {})
	assert_true(not off.has("parts") and not off.has("plan"), "nothing new with parts off")


func test_the_story_tells_a_trait_that_took_the_place_of_another() -> void:
	var game := _water_game()
	game.evolution_points = RICH
	game.three.unlock(game, "stubby_legs", "", PartGrowth.FRONT)
	game.three.unlock(game, "fins", "", PartGrowth.FRONT)
	assert_true(game.three.unlock(game, "fins", "", PartGrowth.BACK), "fins at both ends")
	var told: Array[Dictionary] = game.three.lines.told
	assert_eq(told.size(), 1)
	assert_eq(told[0]["beat"], ThreeTreeStory.REPLACED)
	var text: String = told[0]["text"]
	assert_true(text.contains(game.three.name_of("fins")), text)
	assert_true(text.contains(game.three.name_of("stubby_legs")), text)
	assert_true(not text.contains("{"), "no empty slot: " + text)


## A part-trees game where a group lives in a land it cannot live in, and what helps it
## there is of the kind, with at least fewest names: {"game", "region", "biome", "help",
## "answer"}.
func _harsh(kind: String, fewest: int = 1) -> Dictionary:
	for seed_value: int in range(1, SEEDS):
		var game := GameState.new_game(seed_value, true, true)
		game.evolution_points = RICH
		for region: Dictionary in game.region_map.regions:
			var biome: String = region["biome"]
			var live: Array = ThreeTrees.land(biome).get("live", [])
			if live.is_empty():
				continue
			if game.three.lives_in(game, biome) or game.three.groups.has_group(biome):
				continue
			game.populations[region["id"]] = game.START_POPULATION
			game.three.sync_groups(game)
			var answer := _open_answer(game, biome, live) if kind == ANSWER else ""
			var help := Remedies.helps(game, live, biome)
			if _is_kind(help, kind, answer) and help["ids"].size() >= fewest:
				var found := {"game": game, "region": region["id"], "biome": biome}
				found.merge({"help": help, "answer": answer})
				return found
			game.populations.erase(region["id"])
			game.three.sync_groups(game)
	assert_true(false, "a harsh land helped by a " + kind)
	return {}


static func _is_kind(help: Dictionary, kind: String, answer: String) -> bool:
	if help["ids"].is_empty():
		return false
	if kind == ANSWER:
		return answer != "" and help["ids"][0] == answer
	if kind == WAY:
		return help["way"]
	return not help["way"] and _is_part_trait(help["ids"][0])


## Brings the danger of a level 1 answer that gives one of live to the group in biome,
## and returns the answer's id, or "" without one.
static func _open_answer(game: RefCounted, biome: String, live: Array) -> String:
	for answer: Dictionary in ThreeTrees.answers():
		if int(answer["level"]) != 1 or not (answer["abilities"] as Array).any(live.has):
			continue
		var came := {biome: [answer["danger"]]}
		game.three.groups.end_stretch({}, came, PLACES, {})
		return answer["id"]
	return ""


static func _is_part_trait(id: String) -> bool:
	return not PartTraits.trait_by_id(id).is_empty()


func _assert_no_steps(text: String, label: String) -> void:
	var lower := text.to_lower()
	for word: String in STEP_WORDS:
		assert_true(not lower.contains(word), "%s says %s: %s" % [label, word, text])


## The first part-trees game from seed 1 on where fins can grow.
func _water_game() -> RefCounted:
	for seed_value: int in range(1, SEEDS):
		var game := GameState.new_game(seed_value, true, true)
		if game.three.growth.can_grow("fins"):
			return game
	assert_true(false, "a seed with water")
	return null
