## The rule of every fight for a region, "Decided on 10 Dec 2026" in research/concept.md:
## the attacker's attack score in the region's land against the defender's defence score
## there, both by StatScore. The attacker wins only with the higher score; on a tie the
## side that holds the region keeps it. The loser of an attack loses those who attacked;
## the loser of a defense loses the region and all who lived there. The same rule holds
## when the species attacks a rival and when a rival attacks the species.
##
##   FightRule.species_wins(game, region_id)       # the species attacks the rival there
##   FightRule.species_attack_text(game, region_id)  # "STR 9 vs TGH 7 · … · rest 41 vs 38"
extends RefCounted

const StatScore := preload("res://src/game/stat_score.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

## How many of the heaviest stats a fight shows side by side; the rest is one number.
const SHOWN := 3


## Whether the species wins its attack on the rival that holds region_id.
static func species_wins(game: RefCounted, region_id: int) -> bool:
	var rival_stats := _rival_stats(game, game.rival_at(region_id))
	return attacker_wins(_species_stats(game), rival_stats, game.weights_of(region_id))


## Whether the rival at index wins its attack on the species' region_id.
static func rival_wins(game: RefCounted, index: int, region_id: int) -> bool:
	return attacker_wins(
		_rival_stats(game, index), _species_stats(game), game.weights_of(region_id)
	)


## fight_text() for the species attacking the rival that holds region_id.
static func species_attack_text(game: RefCounted, region_id: int) -> String:
	var rival_stats := _rival_stats(game, game.rival_at(region_id))
	return fight_text(_species_stats(game), rival_stats, game.weights_of(region_id))


## fight_text() for the rival at index attacking the species' region_id.
static func rival_attack_text(game: RefCounted, index: int, region_id: int) -> String:
	return fight_text(_rival_stats(game, index), _species_stats(game), game.weights_of(region_id))


static func attacker_wins(attacker: Dictionary, defender: Dictionary, land: Dictionary) -> bool:
	var attack := StatScore.score(attacker, StatScore.ATTACK, land)
	return attack > StatScore.score(defender, StatScore.DEFENCE, land)


## The SHOWN heaviest attack stats in the land, each against the defence stat of the
## same rank, then the rest of both scores: "STR 9 vs TGH 7 · SPD 5 vs STL 4 · CUN 3 vs
## SEN 2 · rest 41 vs 38". The values are stat values; the rest is score.
static func fight_text(attacker: Dictionary, defender: Dictionary, land: Dictionary) -> String:
	var attacks := StatScore.heaviest(StatScore.ATTACK, land, SHOWN)
	var defences := StatScore.heaviest(StatScore.DEFENCE, land, SHOWN)
	var attack_rest := StatScore.score(attacker, StatScore.ATTACK, land)
	var defence_rest := StatScore.score(defender, StatScore.DEFENCE, land)
	var parts: Array[String] = []
	for rank: int in attacks.size():
		var attack_id: String = attacks[rank]["id"]
		var defence_id: String = defences[rank]["id"]
		var attack_value := int(attacker.get(attack_id, 0))
		var defence_value := int(defender.get(defence_id, 0))
		attack_rest -= attack_value * StatScore.weight(attack_id, StatScore.ATTACK, land)
		defence_rest -= defence_value * StatScore.weight(defence_id, StatScore.DEFENCE, land)
		parts.append(
			(
				"%s %d vs %s %d"
				% [attacks[rank]["short"], attack_value, defences[rank]["short"], defence_value]
			)
		)
	parts.append("rest %d vs %d" % [attack_rest, defence_rest])
	return " · ".join(parts)


static func _species_stats(game: RefCounted) -> Dictionary:
	return TraitStats.of(game.species_traits())


static func _rival_stats(game: RefCounted, index: int) -> Dictionary:
	return TraitStats.of(game.rival_traits(index))
