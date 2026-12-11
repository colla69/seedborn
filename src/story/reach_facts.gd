## The facts of whether the species can reach a region it does not hold, each true or
## false for one thread's subject. narration.gd asks them through holds(). Plain data, no
## nodes.
##
## - region_wanted: the region is closed to the species, a trait of the tree would open
##   it, the species does not hold it but holds a neighbor of it;
## - region_closed: the region is closed to the species, which does not hold it;
## - region_opened: the region is open to the species, which does not hold it;
## - region_out_of_reach: the species holds neither the region nor any neighbor of it.
##
##   ReachFacts.holds("region_wanted", game, region_id, has_near)
extends RefCounted

const FACTS: Array[String] = [
	"region_wanted",
	"region_closed",
	"region_opened",
	"region_out_of_reach",
]


## Whether the fact holds for the region subject. has_near tells whether the species holds
## a neighbor of it that has another name, as narration.gd's _near() finds it.
static func holds(fact: String, game: RefCounted, subject: int, has_near: bool) -> bool:
	if game.populations.has(subject):
		return false
	var next_to: bool = game.region_map.regions[subject]["neighbors"].any(
		func(id: int) -> bool: return game.populations.has(id)
	)
	match fact:
		"region_wanted":
			return (
				not game.is_open(subject) and has_near and not game.openers_of(subject).is_empty()
			)
		"region_closed":
			return not game.is_open(subject)
		"region_opened":
			return game.is_open(subject)
		"region_out_of_reach":
			return not next_to
	push_error("threads.json names an unknown fact: %s" % fact)
	return false
