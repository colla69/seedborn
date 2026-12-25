## The facts of the narrator's lines about the species' enemies, the predators and the
## rivals, each true or false for one thread's subject. narration.gd asks them through
## holds(). Plain data, no nodes.
##
## The predator facts, for a region:
## - predator_met: the species holds the region, and predators live there;
## - predator_ate: the species holds the region, and the predators there ate some of it in
##   the stretch that ended;
## - predator_feast: they ate FEAST_PERCENT or more of those there at the last tell;
## - predator_warded: the species holds the region, predators live there, and the group in
##   the region's land holds an answer to the danger "hunters" on one of the trees;
## - predator_starved: the species holds the region, and the predators there have starved
##   in the stretch that ended down to the fewest that live on, game.PREDATOR_MIN: there
##   were more of them at the last tell;
## - predator_left: the species holds the region no more.
## The rival facts, for a rival, hold only once its choice opened: the story tells a rival
## after the species met it.
## - rival_borders: the species holds a region next to one of the rival's;
## - rival_took_land: for the end thread, whose subject is none, rivals won a fight in the
##   stretch that ended for every region the species held at the last tell;
## - rival_fight_lost / rival_fight_won: the last fight with the rival in the stretch that
##   ended went against the species / its way, by its attack or the rival's;
## - rival_land_theirs / rival_land_ours: the last fight with the rival ever went against
##   the species / its way;
## - rival_apart: the species holds no region next to the rival's, and had no fight with it
##   in the stretch that ended.
##
##   EnemyFacts.holds("predator_ate", game, region_id, before, predators_before)
extends RefCounted

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
## The danger whose answers keep the predators off.
const HUNTERS := "hunters"

const FACTS: Array[String] = [
	"predator_met",
	"predator_ate",
	"predator_feast",
	"predator_warded",
	"predator_starved",
	"predator_left",
	"rival_borders",
	"rival_took_land",
	"rival_fight_lost",
	"rival_fight_won",
	"rival_land_theirs",
	"rival_land_ours",
	"rival_apart",
]
const FEAST_PERCENT := 15


## Whether the fact holds for the subject, a region id for a predator fact and an index in
## game.rivals for a rival fact. before is the population per region at the last tell, and
## predators_before the number of predators per region then.
static func holds(
	fact: String, game: RefCounted, subject: int, before: Dictionary, predators_before: Dictionary
) -> bool:
	if fact.begins_with("predator_"):
		return _holds_predator_fact(fact, game, subject, before, predators_before)
	if fact == "rival_took_land":
		return _rivals_took_all(game, before)
	if not game.contact.answers.has(subject):
		return false
	return _holds_rival_fact(fact, game, subject)


static func _holds_predator_fact(
	fact: String, game: RefCounted, subject: int, before: Dictionary, predators_before: Dictionary
) -> bool:
	var held: bool = game.populations.has(subject)
	if fact == "predator_left":
		return not held
	if not held or not game.predators.has(subject):
		return false
	var eaten: int = game.story.deaths.get(subject, {}).get(game.DEATH_PREDATORS, 0)
	match fact:
		"predator_met":
			return true
		"predator_ate":
			return eaten > 0
		"predator_feast":
			var was: int = before.get(subject, 0)
			return was > 0 and eaten * 100 >= was * FEAST_PERCENT
		"predator_warded":
			var biome: String = game.region_map.regions[subject]["biome"]
			return ThreeTrees.trees().any(
				func(tree: Dictionary) -> bool:
					return game.three.groups.held_level(biome, HUNTERS, tree["id"]) > 0
			)
		"predator_starved":
			var count: int = game.predators[subject]["count"]
			return count <= game.PREDATOR_MIN and predators_before.get(subject, 0) > count
	push_error("threads.json names an unknown fact: %s" % fact)
	return false


static func _holds_rival_fact(fact: String, game: RefCounted, subject: int) -> bool:
	var recent: Array[Dictionary] = game.story.fights_since(game).filter(
		func(fight: Dictionary) -> bool: return fight["rival"] == subject
	)
	var all := _fights(game, subject)
	match fact:
		"rival_borders":
			return not game.contact.borders(game, subject).is_empty()
		"rival_fight_lost":
			return not recent.is_empty() and not recent.back()["won"]
		"rival_fight_won":
			return not recent.is_empty() and recent.back()["won"]
		"rival_land_theirs":
			return not all.is_empty() and not all.back()["won"]
		"rival_land_ours":
			return not all.is_empty() and all.back()["won"]
		"rival_apart":
			return recent.is_empty() and game.contact.borders(game, subject).is_empty()
	push_error("threads.json names an unknown fact: %s" % fact)
	return false


## Rivals won, in the stretch that ended, a fight for every region the species held at the
## last tell: they took the last of their land.
static func _rivals_took_all(game: RefCounted, before: Dictionary) -> bool:
	var taken := {}
	for fight: Dictionary in game.story.fights_since(game):
		if not fight["won"]:
			taken[fight["region"]] = true
	return not before.is_empty() and before.keys().all(func(id: int) -> bool: return taken.has(id))


static func _fights(game: RefCounted, index: int) -> Array[Dictionary]:
	var fights: Array[Dictionary] = []
	for fight: Dictionary in game.contact.fights:
		if fight["rival"] == index:
			fights.append(fight)
	return fights
