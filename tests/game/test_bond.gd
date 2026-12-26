## A bond between neighbours: BOND_TURNS turns in a row that end with a shared region as
## neighbours bond the species and a rival, and each gets +1 in the other's highest stat
## in every rule, while the niche ignores it.
extends "res://tests/test_case.gd"

const Bond := preload("res://src/game/bond.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const FightRule := preload("res://src/game/fight_rule.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION
## The Loners: neighbours of the species, whose highest stat is Stealth.
const LONERS := 1
const LONER_STATS := {"stealth": 100, "senses": 90, "speed": 80}


func test_the_count_rises_on_each_turn_that_ends_with_a_shared_region_as_neighbours() -> void:
	var game := _game(LONER_STATS)
	assert_true(Niche.is_neighbour(game, LONERS), "the Loners are neighbours")
	for turn: int in Bond.BOND_TURNS - 1:
		game.bond.count_turn(game)
	assert_eq(game.bond.turns[LONERS], Bond.BOND_TURNS - 1)
	assert_true(not game.bond.holds(LONERS), "one turn short")
	game.bond.count_turn(game)
	assert_true(game.bond.holds(LONERS), "the bond starts at BOND_TURNS")
	assert_eq(game.bond.turns[0], 0, "the competitor in its own region has no count")


func test_the_count_resets_on_a_turn_that_ends_without_a_shared_region() -> void:
	var game := _game(LONER_STATS)
	for turn: int in Bond.BOND_TURNS:
		game.bond.count_turn(game)
	game.rivals[LONERS]["populations"] = {RIVAL_REGION + 1: 10}
	game.bond.count_turn(game)
	assert_eq(game.bond.turns[LONERS], 0)
	assert_true(not game.bond.holds(LONERS), "the bond ends")


func test_the_count_resets_on_a_turn_that_ends_with_the_two_as_competitors() -> void:
	var game := _game(LONER_STATS)
	for turn: int in Bond.BOND_TURNS:
		game.bond.count_turn(game)
	FightGame.set_rival_traits(game, LONERS, ["fits"])
	assert_true(not Niche.is_neighbour(game, LONERS), "now competitors")
	game.bond.count_turn(game)
	assert_eq(game.bond.turns[LONERS], 0)


func test_a_turn_counts_once_at_its_end() -> void:
	var game := _game(LONER_STATS)
	game.end_turn()
	assert_eq(game.bond.turns.get(LONERS, 0), 1)


func test_each_side_gets_one_in_the_partners_highest_stat() -> void:
	var game := _game(LONER_STATS)
	var species_before := Bond.species_stats(game)
	var rival_before := Bond.rival_stats(game, LONERS)
	_bond(game, LONERS)
	var species_after := species_before.duplicate()
	species_after["stealth"] += 1
	assert_eq(Bond.species_stats(game), species_after, "the Loners' Stealth")
	var rival_after := rival_before.duplicate()
	rival_after["toughness"] += 1
	assert_eq(Bond.rival_stats(game, LONERS), rival_after, "the species' Toughness")
	assert_eq(Bond.rival_stats(game, 0), TraitStats.of(game.rival_traits(0)), "no bond")


func test_several_bonds_add_up() -> void:
	var game := _game(LONER_STATS)
	game.rivals.append(game.rivals[LONERS].duplicate(true))
	FightGame.give_trees(game)
	_bond(game, LONERS)
	_bond(game, LONERS + 1)
	assert_eq(
		Bond.species_stats(game)["stealth"], TraitStats.of(game.species_traits())["stealth"] + 2
	)


func test_a_bond_wins_a_fight_that_was_a_tie() -> void:
	var game := _game(LONER_STATS)
	assert_true(not FightRule.species_wins(game, RIVAL_REGION), "a tie: the rival holds")
	_bond(game, LONERS)
	assert_true(FightRule.species_wins(game, RIVAL_REGION), "+1 Stealth in the attack")


func test_the_growth_score_includes_the_bond() -> void:
	var game := _game(LONER_STATS)
	# A Cunning of 159 is a growth score of 159 in a level land: fit 99, and 100 with +1.
	var stats := {}
	for id: String in TraitStats.ids():
		stats[id] = -TraitStats.BASE
	stats["cunning"] = game.FIT_REFERENCE - 1 - TraitStats.BASE
	game.trait_entries.append(
		{"id": "almost", "name": "Almost", "tier": 1, "requires": {}, "stats": stats}
	)
	game.unlocked = ["almost"] as Array[String]
	FightGame.changed(game)
	assert_true(Niche.is_neighbour(game, LONERS), "still neighbours")
	assert_eq(game.fit(SPECIES_REGION), game.FIT_MAX - 1)
	_bond(game, LONERS)
	assert_eq(game.fit(SPECIES_REGION), game.FIT_MAX)


func test_the_niche_ignores_the_bond() -> void:
	# With +1 Stealth the species' niche would hold Stealth and Toughness, both the Edgers'.
	var game := _game({"stealth": 100, "toughness": 90, "senses": 80})
	_bond(game, LONERS)
	var with_bonds := Niche.neighbours(Bond.species_stats(game), Bond.rival_stats(game, LONERS))
	assert_true(not with_bonds, "the bonus alone would make them competitors")
	assert_true(Niche.is_neighbour(game, LONERS), "they stay neighbours")
	game.bond.count_turn(game)
	assert_true(game.bond.holds(LONERS), "the bond goes on")


func test_the_species_sheet_shows_the_bond_under_the_stat_it_raises() -> void:
	var game := _game(LONER_STATS)
	_bond(game, LONERS)
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.get_node("%TopBar").stats_pressed.emit()
	var sheet: Control = screen.get_node("SpeciesSheet")
	assert_eq(sheet.bond_lines("stealth"), ["+1 from the bond with the Loners"] as Array[String])
	assert_eq(sheet.bond_lines("toughness"), [] as Array[String])
	assert_eq(sheet.shown_values()["stealth"], TraitStats.of(game.species_traits())["stealth"] + 1)
	screen.free()


## The species with "fits" in SPECIES_REGION, a competitor with "fits" in RIVAL_REGION as
## rival 0, and the Loners, rival LONERS, with the stats beside the species.
func _game(loner_stats: Dictionary) -> RefCounted:
	var game := FightGame.make(["fits"], ["fits"])
	var loner := {"id": "loner", "name": "Loner", "tier": 1, "requires": {}}
	loner["stats"] = loner_stats
	game.trait_entries.append(loner)
	(
		game
		. rivals
		. append(
			{
				"name": "Loners",
				"traits": ["loner"],
				"home": SPECIES_REGION,
				"populations": {SPECIES_REGION: 10},
			}
		)
	)
	FightGame.give_trees(game)
	return game


func _bond(game: RefCounted, index: int) -> void:
	game.bond.turns[index] = Bond.BOND_TURNS
