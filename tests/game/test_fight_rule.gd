## A fight for a region is the attacker's attack score against the defender's defence score
## in the region's land, for the species' attacks and a rival's alike, and the text of a
## fight shows the three heaviest stats side by side.
extends "res://tests/test_case.gd"

const FightRule := preload("res://src/game/fight_rule.gd")
const FightGame := preload("res://tests/game/fight_game.gd")
const RivalTurn := preload("res://src/game/rival_turn.gd")
const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const SPECIES_REGION := FightGame.SPECIES_REGION
const RIVAL_REGION := FightGame.RIVAL_REGION
## A land that weighs Stealth double: it leads both the attack and the defence there.
const STEALTHY_LAND := {"stealth": 2}


func test_a_tie_goes_to_the_side_that_holds_the_region() -> void:
	# At BASE on a level land: attack 75, defence 70. Fertility weighs 1 in defence.
	var attacker := TraitStats.of([])
	var defender := TraitStats.of([])
	defender["fertility"] += 5
	assert_eq(StatScore.score(attacker, StatScore.ATTACK, {}), 75)
	assert_eq(StatScore.score(defender, StatScore.DEFENCE, {}), 75)
	assert_true(not FightRule.attacker_wins(attacker, defender, {}), "75 vs 75: a tie")
	defender["fertility"] -= 1
	assert_true(FightRule.attacker_wins(attacker, defender, {}), "75 vs 74")
	defender["fertility"] += 2
	assert_true(not FightRule.attacker_wins(attacker, defender, {}), "75 vs 76")


func test_a_stronger_species_wins_an_attack_it_lost_with_the_same_fit() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	var fit_before: int = game.fit(RIVAL_REGION)
	assert_true(not FightRule.species_wins(game, RIVAL_REGION), "a tie: the rival holds")
	_give_species(game, {"strength": 1})
	assert_eq(game.fit(RIVAL_REGION), fit_before, "the same fit")
	assert_true(game.spread(SPECIES_REGION, RIVAL_REGION))
	assert_eq(game.populations, {SPECIES_REGION: 1000, RIVAL_REGION: 1000}, "won the region")
	assert_eq(game.rival_at(RIVAL_REGION), game.NO_RIVAL)


func test_a_rival_with_a_higher_attack_score_takes_the_species_region() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	_give_rival(game, {"cunning": 1})
	RivalTurn.fight(game, 0, SPECIES_REGION, 700)
	assert_true(not game.populations.has(SPECIES_REGION), "the species lost the region")
	assert_eq(game.rivals[0]["populations"][SPECIES_REGION], 700, "the attackers moved in")
	assert_eq(game.contact.fight_deaths[SPECIES_REGION], 2000, "all who lived there died")


func test_a_rival_with_a_lower_attack_score_loses_its_attackers() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	_give_species(game, {"toughness": 1})
	RivalTurn.fight(game, 0, SPECIES_REGION, 700)
	assert_eq(game.populations, {SPECIES_REGION: 2000}, "the species held")
	assert_eq(game.rivals[0]["populations"], {RIVAL_REGION: 1000}, "the 700 attackers are gone")
	assert_true(game.contact.fights[-1]["won"], "the species won its defense")


func test_the_shown_stats_are_the_three_heaviest_in_the_land() -> void:
	var base := TraitStats.of([])
	# Attack in STEALTHY_LAND: Stealth 2 × 2, then Strength 3 and Speed 3 before Cunning 3.
	# Defence: Stealth 3 × 2, Toughness 3, Strength 2. The rest: 85 - 50 and 85 - 55.
	assert_eq(
		FightRule.fight_text(base, base, STEALTHY_LAND),
		"STL 5 vs STL 5 · STR 5 vs TGH 5 · SPD 5 vs STR 5 · rest 35 vs 30"
	)


func test_the_shown_stats_follow_each_land_of_the_game() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	for biome: String in game.land_weights:
		var land: Dictionary = game.land_weights[biome]
		var text := FightRule.fight_text(TraitStats.of([]), TraitStats.of([]), land)
		var attacks := StatScore.heaviest(StatScore.ATTACK, land, FightRule.SHOWN)
		var defences := StatScore.heaviest(StatScore.DEFENCE, land, FightRule.SHOWN)
		var pairs := text.split(" · ")
		for rank: int in FightRule.SHOWN:
			var expected := "%s 5 vs %s 5" % [attacks[rank]["short"], defences[rank]["short"]]
			assert_eq(pairs[rank], expected, biome)


func test_the_rest_adds_up_to_the_whole_score() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var land := {"speed": 2, "fertility": 2}
	var attacker := TraitStats.of(game.species_traits())
	var defender := TraitStats.of(game.rival_traits(0))
	var text := FightRule.fight_text(attacker, defender, land)
	var shown_attack := 0
	for stat: Dictionary in StatScore.heaviest(StatScore.ATTACK, land, FightRule.SHOWN):
		shown_attack += attacker[stat["id"]] * StatScore.weight(stat["id"], StatScore.ATTACK, land)
	var rest := StatScore.score(attacker, StatScore.ATTACK, land) - shown_attack
	assert_true(text.contains("rest %d vs " % rest), text)


## Adds a trait with the stat changes to the species.
func _give_species(game: RefCounted, stats: Dictionary) -> void:
	game.trait_entries.append(
		{"id": "boost", "name": "Boost", "tier": 1, "requires": {}, "stats": stats}
	)
	game.unlocked.append("boost")
	FightGame.changed(game)


## Adds a trait with the stat changes to the rival.
func _give_rival(game: RefCounted, stats: Dictionary) -> void:
	game.trait_entries.append(
		{"id": "boost", "name": "Boost", "tier": 1, "requires": {}, "stats": stats}
	)
	game.rivals[0]["traits"].append("boost")
