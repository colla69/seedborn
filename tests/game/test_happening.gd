extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Happening := preload("res://src/game/happening.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const PatchGame := preload("res://tests/game/patch_game.gd")
const Bond := preload("res://src/game/bond.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")
const Decline := preload("res://src/game/decline.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const Remedies := preload("res://src/game/remedies.gd")

const ROOMY := {"body": 3, "senses": 3, "metabolism": 3}
const NO_PLACE := {"body": 0, "senses": 0, "metabolism": 0}


func test_a_land_of_three_hexes_is_one_card_with_their_summed_life() -> void:
	var game := _game_of_seed_42()
	var home := _held(game)
	var biome := _biome(game, home)
	var hexes: Array[int] = [home]
	for neighbor: int in game.region_map.regions[home]["neighbors"]:
		if hexes.size() < 3 and not game.populations.has(neighbor):
			game.region_map.regions[neighbor]["biome"] = biome
			game.populations[neighbor] = 300
			hexes.append(neighbor)
	var life := 0
	for region_id: int in hexes:
		life += game.populations[region_id]
	var cards := _lands(game).filter(func(land: Dictionary) -> bool: return land["biome"] == biome)
	assert_eq(cards.size(), 1, str(cards))
	assert_eq(cards[0]["life"], life)
	assert_eq(cards[0]["header"], "%s · %s · steady" % [_land_name(biome), GameState.grouped(life)])
	assert_eq(cards[0]["region"], home, "the hex with the most life")


func test_shrinking_lands_come_first_then_lands_in_danger_without_an_answer() -> void:
	var game := _game_of_seed_42()
	var home := _held(game)
	var biomes: Array[String] = []
	for neighbor: int in game.region_map.regions[home]["neighbors"]:
		var biome := _biome(game, neighbor)
		if biome != _biome(game, home) and not biomes.has(biome):
			biomes.append(biome)
			game.populations[neighbor] = 100 * biomes.size()
			game.three.groups.settle(biome)
	assert_true(biomes.size() >= 2, "seed 42 has two other lands next door: %s" % [biomes])
	_starve(game, home, 40)
	game.three._present = {biomes[0]: ["cold"]}
	var order: Array = _lands(game).map(func(land: Dictionary) -> String: return land["biome"])
	assert_eq(order[0], _biome(game, home), "shrinking first: %s" % [order])
	assert_eq(order[1], biomes[0], "then in danger with no answer: %s" % [order])
	assert_eq(_lands(game)[0]["trend"], Happening.SHRINKING)


func test_right_now_reads_the_danger_of_the_species_first() -> void:
	var game := DangerGame.make()
	game.events.append(_quake_on(0, game.turn + 2))
	var page := Happening.page(game)
	var now: Dictionary = page["now"]
	assert_eq(now["kind"], Happening.URGENT)
	assert_eq(now["target"], {"trait": DangerGame.SHIELD, "biome": _biome(game, 0)})
	var evolve := "Your species is in danger. Evolve %s: " % DangerGame.SHIELD_NAME
	assert_true(now["text"].begins_with(evolve), now["text"])
	assert_true(_has_quake(page["coming"]), "the event is still coming: %s" % [page["coming"]])
	game.evolution_points = 2
	var save := "Save 3 more EP for %s: " % DangerGame.SHIELD_NAME
	assert_true(Happening.page(game)["now"]["text"].contains(save))


func test_right_now_reads_an_event_on_a_held_region_and_leaves_it_out_of_what_is_coming() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.events = [_quake_on(region, game.turn + 2)]
	var page := Happening.page(game)
	var now: Dictionary = page["now"]
	assert_true(now["text"].contains("Quake"), now["text"])
	assert_true(now["text"].contains(_name(game, region)), now["text"])
	assert_true(now["why"].contains(GameState.years_text(2)), now["why"])
	assert_eq(now["kind"], Happening.URGENT)
	assert_eq(now["target"], {"region": region})
	assert_true(not _has_quake(page["coming"]), str(page["coming"]))


func test_right_now_reads_an_answer_that_fades() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 100
	var biome := _biome(game, _held(game))
	_take_cold_answer(game, biome)
	game.three.last_stretch = {
		"fading": [{"biome": biome, "danger": "cold", "trait": "winter_down"}]
	}
	var now: Dictionary = Happening.page(game)["now"]
	assert_eq(now["text"], TurnHint.FADING_TEXT % ["Winter Down", _land_name(biome)])
	assert_eq(now["target"], {"trait": "winter_down", "biome": biome})
	assert_true(_has_number(now["why"], GroupAnswers.FADE_AFTER), now["why"])


func test_right_now_reads_the_spark_once_it_can_be_evolved() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 1000
	for step: int in 12:
		if game.three.can_unlock(game, HeldTraits.SPARK_ID, "") == "":
			break
		for choice: Dictionary in game.three.open_now(game):
			if ThreeTrees.trait_by_id(choice["id"]).get("tree", "") == "senses":
				game.three.unlock(game, choice["id"], "")
				break
	assert_eq(game.three.can_unlock(game, HeldTraits.SPARK_ID, ""), "", "the Spark is open")
	var page := Happening.page(game)
	assert_eq(page["now"]["text"], Happening.SPARK_NOW)
	assert_eq(page["now"]["target"], {"trait": HeldTraits.SPARK_ID})
	game.three.unlock(game, HeldTraits.SPARK_ID, "")
	assert_eq(Happening.page(game)["spark"], [], "no way to the Spark once it is held")


func test_right_now_reads_the_evolve_hint_and_else_nothing() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 100
	var now: Dictionary = Happening.page(game)["now"]
	assert_eq(now["text"], TurnHint.evolve_hint(game))
	assert_eq(now["target"], {"trait": ""})
	game.evolution_points = 0
	now = Happening.page(game)["now"]
	assert_eq(now["text"], Happening.NOTHING)
	assert_eq(now["target"], {})


func test_a_danger_reads_no_answer_then_the_answer_and_reading_counts_no_hunters() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 100
	var home := _held(game)
	var biome := _biome(game, home)
	game.three._present = {biome: ["cold"]}
	game.last_deaths = {home: {GameState.DEATH_PREDATORS: 50}}
	game.three._eaten_streak[biome] = game.three.HUNTERS_AFTER - 1
	var streak: Dictionary = game.three._eaten_streak.duplicate()
	assert_eq(_land_of(game, biome)["dangers"], ["Danger: cold. No answer yet."])
	_take_cold_answer(game, biome)
	game.three._present = {biome: ["cold"]}
	assert_eq(_land_of(game, biome)["dangers"], ["Danger: cold. Answered by Winter Down."])
	Happening.page(game)
	assert_eq(game.three._eaten_streak, streak, "the page counts up no streak")


func test_the_help_line_is_first_the_remedy_of_the_hex_with_the_most_life() -> void:
	var game := DangerGame.make()
	var biome := _biome(game, 0)
	var help: Dictionary = _land_of(game, biome)["help"]
	var remedy: Dictionary = Remedies.for_region(game, 0)[0]
	var name: String = game.three.name_of(remedy["entry"]["id"])
	assert_eq(
		help["text"], "%s would help · %d EP" % [name, game.three.cost(remedy["entry"]["id"])]
	)
	assert_eq(help["target"], {"trait": remedy["entry"]["id"], "biome": biome})
	game.evolution_points = 2
	help = _land_of(game, biome)["help"]
	assert_true(help["text"].ends_with("would help · needs 3 more EP"), help["text"])


func test_the_help_line_is_else_the_cheapest_open_offer_for_a_present_danger() -> void:
	var game := _game_of_seed_42()
	game.evolution_points = 4
	var biome := _biome(game, _held(game))
	_cold_comes(game, biome, ROOMY)
	var help: Dictionary = _land_of(game, biome)["help"]
	var first: Dictionary = game.three.groups.offers(biome)[0]
	var name: String = game.three.name_of(first["trait"])
	assert_eq(help["text"], "%s would help · needs %d more EP" % [name, first["cost"] - 4])
	assert_eq(help["target"], {"trait": first["trait"], "biome": biome})


func test_a_shrinking_land_is_helped_else_by_a_better_land_next_door() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	var neighbor := _richer_neighbor(game, region)
	_starve(game, region, 40)
	var help: Dictionary = _land_of(game, _biome(game, region))["help"]
	assert_eq(
		help["text"],
		"Better land next door: %s, fit %d%%" % [_name(game, neighbor), game.fit(neighbor)]
	)
	assert_eq(help["target"], {"region": neighbor})


func test_a_closed_offer_names_its_reason_and_has_no_tap() -> void:
	var game := _game_of_seed_42()
	var biome := _biome(game, _held(game))
	_cold_comes(game, biome, NO_PLACE)
	var help: Dictionary = _land_of(game, biome)["help"]
	var first: Dictionary = game.three.groups.offers(biome)[0]
	assert_true(not first["open"], "no free step")
	var tree: String = first["tree"].capitalize()
	assert_eq(
		help["text"],
		(
			"%s would help, but it needs a free step on the %s tree."
			% [game.three.name_of(first["trait"]), tree]
		)
	)
	assert_eq(help["target"], {})


## The page never names a trait the player cannot take or save for, at some turns of a
## played game on four seeds.
func test_every_trait_the_page_names_can_be_taken_or_is_a_closed_offer() -> void:
	var checked := 0
	for world_seed: int in [1, 2, 3, 42]:
		var game := GameState.new_game(world_seed, true)
		for turn: int in 40:
			game.end_turn()
			if turn % 3 != 0:
				continue
			var page := Happening.page(game)
			var named: Array[Dictionary] = [page["now"]]
			for land: Dictionary in page["lands"]:
				named.append(land["help"])
			for line: Dictionary in named:
				var target: Dictionary = line.get("target", {})
				if target.get("trait", "") == "" or not target.has("biome"):
					continue
				checked += 1
				var biome: String = target["biome"]
				var ids: Array = Remedies.three_candidates(game, biome).map(
					func(found: Dictionary) -> String: return found["id"]
				)
				assert_true(
					ids.has(target["trait"]),
					"seed %d turn %d: %s in %s" % [world_seed, game.turn, target["trait"], biome]
				)
			for land: Dictionary in page["lands"]:
				var closed: String = land["help"].get("text", "")
				if closed.contains("needs a free step"):
					var names: Array = game.three.groups.offers(land["biome"]).map(
						func(offer: Dictionary) -> String: return game.three.name_of(offer["trait"])
					)
					assert_true(names.any(closed.begins_with), closed)
	assert_true(checked >= 2, "help lines with a trait checked: %d" % checked)


func test_an_answer_tells_the_fit_the_heaviest_stats_and_the_causes() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.last_births = {region: 100}
	game.last_deaths = {
		region:
		{
			GameState.DEATH_HUNGER: 180,
			GameState.DEATH_RIVALS: 60,
			GameState.DEATH_EVENTS: 0,
			GameState.DEATH_AGE: 90,
		}
	}
	game.decline.last_losses = {
		region: {GameState.DEATH_HUNGER: 180, GameState.DEATH_RIVALS: 60, "event:quake": 90}
	}
	var answer := Happening.answer(game, region)
	assert_eq(answer["fit"], game.fit(region))
	assert_eq(answer["growth_fit"], GameState.GROWTH_FIT)
	assert_eq(answer["title"], "%s: hunger" % _name(game, region))
	assert_true(answer["summary"].contains("down 230"), answer["summary"])
	var stats: Array = answer["stats"]
	assert_eq(stats.size(), 3)
	var values := Bond.species_stats(game)
	for stat: Dictionary in stats:
		assert_eq(stat["value"], values[stat["id"]], stat["id"])
		# The bar's end is a value some life of this game has.
		var reached: Array[int] = [values[stat["id"]], TraitStats.BASE]
		for index: int in game.rivals.size():
			reached.append(Bond.rival_stats(game, index)[stat["id"]])
		assert_eq(stat["max"], reached.max(), str(stat))
	var causes: Array = answer["causes"].map(
		func(cause: Dictionary) -> Array: return [cause["cause"], cause["name"], cause["count"]]
	)
	assert_eq(
		causes,
		[
			[GameState.DEATH_HUNGER, "Hunger", 180],
			["event:quake", "Quake", 90],
			[GameState.DEATH_RIVALS, "Fights with rivals", 60],
		]
	)


func test_a_hungry_land_tells_its_fit_and_its_hunger() -> void:
	var game := _game_of_seed_42()
	var weak := FitTraits.at(25)
	weak.merge({"id": "weak", "name": "Weak", "tier": 1})
	game.trait_entries = [weak]
	game.unlocked = ["weak"] as Array[String]
	FightGame.changed(game)
	var region := _held(game)
	_starve(game, region, 40)
	var land := _land_of(game, _biome(game, region))
	assert_eq(land["trend"], Happening.SHRINKING)
	assert_true(land["why"].contains("%d%% fit" % game.fit(region)), land["why"])
	assert_true(land["why"].ends_with("40 died of hunger."), land["why"])


## The owner, 23 Dec 2026: a region shrinking because an event cuts its births read
## "shrinks: old age". Its loss under age is the event's.
func test_a_land_shrinking_under_an_event_names_the_event_in_its_card_and_answer() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.last_births = {region: 900}
	game.last_deaths = {region: {GameState.DEATH_AGE: 5100, GameState.DEATH_HUNGER: 0}}
	game.decline.last_losses = {region: {"event:ice_age": 4200}}
	game.last_population_change = -4200
	var land := _land_of(game, _biome(game, region))
	assert_eq(land["why"], "4,200 lost to the Ice Age, and 900 were born.")
	var answer := Happening.answer(game, region)
	assert_eq(answer["title"], "%s: Ice Age" % _name(game, region))
	assert_eq(
		answer["causes"].map(func(cause: Dictionary) -> String: return cause["name"]), ["Ice Age"]
	)
	for text: String in [land["why"], answer["title"], str(answer["causes"])]:
		assert_true(not text.contains("old age"), text)


func test_a_land_shrinking_without_an_event_reads_too_few_births() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	game.last_births = {region: 100}
	game.last_deaths = {region: {GameState.DEATH_AGE: 1300}}
	game.decline.last_losses = {region: {Decline.TOO_FEW_BIRTHS: 1200}}
	game.last_population_change = -1200
	var land := _land_of(game, _biome(game, region))
	assert_eq(land["why"], "1,200 lost to too few births, and 100 were born.")


func test_an_answer_helps_with_a_better_neighbour() -> void:
	var game := _game_of_seed_42()
	var region := _held(game)
	var neighbor := _richer_neighbor(game, region)
	var neighbors: Array = Happening.answer(game, region)["helps"].filter(
		func(line: Dictionary) -> bool: return line["target"].has("region")
	)
	assert_eq(neighbors.size(), 1, str(neighbors))
	if neighbors.size() == 1:
		var there: int = neighbors[0]["target"]["region"]
		assert_eq(there, neighbor)
		assert_true(game.fit(there) > game.fit(region), "%d" % game.fit(there))
		assert_true(neighbors[0]["why"].contains("%d%%" % game.fit(there)), neighbors[0]["why"])


func test_an_answer_in_trouble_names_the_traits_that_keep_more_alive() -> void:
	var game := DangerGame.make()
	var remedies := Remedies.for_region(game, 0)
	var traits: Array = Happening.answer(game, 0)["helps"].filter(
		func(line: Dictionary) -> bool: return line["target"].has("trait")
	)
	assert_eq(traits.size(), 2, "%s" % [traits])
	assert_eq(traits[0]["text"], "Evolve %s." % DangerGame.SHIELD_NAME)
	assert_eq(traits[0]["target"], {"trait": DangerGame.SHIELD, "biome": _biome(game, 0)})
	assert_eq(
		traits[0]["why"],
		(
			"%d EP. In %s about %s live here, not %s."
			% [
				game.cost(DangerGame.SHIELD),
				GameState.years_text(1),
				GameState.grouped(remedies[0]["left"]),
				GameState.grouped(remedies[0]["without"])
			]
		)
	)
	assert_eq(traits[1]["text"], "Evolve %s." % DangerGame.SECOND_NAME)
	game.evolution_points = 2
	assert_eq(
		Happening.answer(game, 0)["helps"][0]["text"],
		"Save 3 more EP for %s." % DangerGame.SHIELD_NAME
	)


## Seed 42 with no events and no births or deaths yet, so each test sets what it needs.
## On the old dealt paths: tests/game/test_part_tree_hints.gd checks the page on the parts.
func _game_of_seed_42() -> RefCounted:
	var game := GameState.new_game_on_paths(42, true)
	game.events = []
	game.pending_choice = -1
	game.last_births = {}
	game.last_deaths = {}
	return game


## Every land weighs the same, but one free neighbour's land weighs every stat more.
func _richer_neighbor(game: RefCounted, region: int) -> int:
	FitTraits.level_lands(game)
	var neighbor: int = game.region_map.regions[region]["neighbors"][0]
	assert_true(not game.populations.has(neighbor), "seed 42 does not hold the neighbour")
	var rich := {}
	for id: String in TraitStats.ids():
		rich[id] = 3
	PatchGame.reshape(game, neighbor, rich)
	return neighbor


## Cold comes to the group in biome, and opens an offer on every tree that has places.
func _cold_comes(game: RefCounted, biome: String, places: Dictionary) -> void:
	game.three.groups.settle(biome)
	game.three.groups.end_stretch({}, {biome: ["cold"]}, places, {})
	game.three._present = {biome: ["cold"]}


func _take_cold_answer(game: RefCounted, biome: String) -> void:
	_cold_comes(game, biome, ROOMY)
	game.three.groups.take(biome, "cold", "body")


func _lands(game: RefCounted) -> Array[Dictionary]:
	return Happening.lands(game, TurnHint.biome_names())


func _land_of(game: RefCounted, biome: String) -> Dictionary:
	for land: Dictionary in _lands(game):
		if land["biome"] == biome:
			return land
	assert_true(false, "no land %s" % biome)
	return {"dangers": [], "help": {"text": "", "target": {}}, "why": "", "trend": ""}


func _has_quake(lines: Array) -> bool:
	return lines.any(func(line: Dictionary) -> bool: return line["text"].contains("Quake"))


func _held(game: RefCounted) -> int:
	return game.populations.keys()[0]


func _biome(game: RefCounted, region_id: int) -> String:
	return game.region_map.regions[region_id]["biome"]


func _land_name(biome: String) -> String:
	return TurnHint.biome_names().get(biome, biome)


func _quake_on(region_id: int, start_turn: int) -> Dictionary:
	return {
		"event_id": "quake",
		"start_turn": start_turn,
		"end_turn": start_turn,
		"regions": [region_id]
	}


## As in a real step: old age kills many times more than hunger, and births replace the old.
func _starve(game: RefCounted, region_id: int, deaths: int) -> void:
	var old_age := deaths * 10
	game.last_births = {region_id: old_age}
	game.last_deaths = {region_id: {GameState.DEATH_HUNGER: deaths, GameState.DEATH_AGE: old_age}}
	game.decline.last_losses = {region_id: {GameState.DEATH_HUNGER: deaths}}
	game.last_population_change = -deaths


func _has_number(text: String, number: int) -> bool:
	return RegEx.create_from_string("\\b%d\\b" % number).search(text) != null


func _name(game: RefCounted, region_id: int) -> String:
	return TurnHint.region_name(game, region_id, TurnHint.biome_names())
