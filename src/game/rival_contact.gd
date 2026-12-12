## The species' contact with the rivals of a GameState: the choice it gets when it first
## meets a rival, fight or move away, and every fight for land between them, which the
## narrator tells. It lives beside GameState and not in it, since GameState is at its
## limit of lines. Plain data, no nodes, and no random draw.
##
##   game.contact.open(game)
##   if game.contact.pending != GameState.NO_RIVAL and game.contact.can_fight(game):
##       game.contact.fight(game)
extends RefCounted

const RivalTurn := preload("res://src/game/rival_turn.gd")
const Niche := preload("res://src/game/niche.gd")

## The answers, as answers stores them. LET_PASS is a meeting whose choice the turn's end
## took away unanswered.
const FOUGHT := "fought"
const MOVED_AWAY := "moved_away"
const LET_PASS := ""

## The index in game.rivals of the rival the species has just met, whose choice waits:
## fight() or move_away(). NO_RIVAL (-1) when none waits.
var pending: int = -1
## Rival index → FOUGHT, MOVED_AWAY or LET_PASS, for every rival whose choice opened.
var answers: Dictionary = {}
## Every fight for a region between the species and a rival, oldest first:
## {"turn", "rival", "region", "won", "by_species", "count", "stats"}: won when the species
## won it, by_species when the species attacked, count the species that died or moved in,
## stats the deciding stats as FightRule.fight_text() gives them.
var fights: Array[Dictionary] = []
## Region id → the species' deaths in fights with rivals since the last end_turn().
var fight_deaths: Dictionary = {}


## Opens the choice of the first rival, in rival order, that borders the species for the
## first time and that the species can answer, unless an event's choice waits: the map
## screen shows one choice at a time, so the meeting waits for a later turn. A choice still
## waiting from the last turn is let pass. A neighbour, see niche.gd, opens no choice until
## it becomes a competitor.
func open(game: RefCounted) -> void:
	pending = game.NO_RIVAL
	if game.pending_choice != game.NO_CHOICE:
		return
	for index: int in game.rivals.size():
		if answers.has(index) or borders(game, index).is_empty():
			continue
		if Niche.is_neighbour(game, index):
			continue
		pending = index
		if can_fight(game) or can_move_away(game):
			answers[index] = LET_PASS
			return
		pending = game.NO_RIVAL


## Answers the waiting choice with a fight: half of the largest population on the border,
## if it has SPREAD_MIN_POPULATION, attacks the rival's region next to it, as a spread into
## it would, but at no cost. Returns false and changes nothing when can_fight() says no.
func fight(game: RefCounted) -> bool:
	if not can_fight(game):
		return false
	var front := _front(game)
	var rival_name: String = game.rivals[pending]["name"]
	game.narration.note_choice(game, "fight", {"rival": rival_name})
	answers[pending] = FOUGHT
	pending = game.NO_RIVAL
	# A lost attack is no action of its own, but the choice to fight was one: one action
	# entry for each choice the book tells.
	if not RivalTurn.attack(game, front[0], front[1]):
		game._log(game.HISTORY_ACTION, "Fought the %s" % rival_name, front[1])
	game.story.after_action(game)
	return true


func can_fight(game: RefCounted) -> bool:
	return pending != game.NO_RIVAL and not _front(game).is_empty()


## Answers the waiting choice by moving away: each population on the border moves, at no
## cost, into its neighbor with the best fit that is open, has room, and neither the rival
## holds nor borders. Those with no such neighbor stay. Returns false and changes nothing
## when can_move_away() says no.
func move_away(game: RefCounted) -> bool:
	if not can_move_away(game):
		return false
	var rival_name: String = game.rivals[pending]["name"]
	game.narration.note_choice(game, "move_away", {"rival": rival_name})
	var moved := 0
	var first_refuge: int = game.NO_REGION
	for region_id: int in borders(game, pending):
		var refuge := _refuge(game, region_id)
		if refuge != game.NO_REGION:
			moved += game._relocate(region_id, refuge)
			first_refuge = refuge if first_refuge == game.NO_REGION else first_refuge
	# One action entry, as for every choice the book tells.
	var text := "Moved away from the %s: %s went" % [rival_name, game.grouped(moved)]
	game._log(game.HISTORY_ACTION, text, first_refuge)
	answers[pending] = MOVED_AWAY
	pending = game.NO_RIVAL
	game.story.after_action(game)
	return true


## Some population on the border has a neighbor to move to.
func can_move_away(game: RefCounted) -> bool:
	if pending == game.NO_RIVAL:
		return false
	return borders(game, pending).any(
		func(id: int) -> bool: return _refuge(game, id) != game.NO_REGION
	)


## The regions the species holds next to a region of the rival, in id order.
func borders(game: RefCounted, index: int) -> Array[int]:
	var held: Dictionary = game.rivals[index]["populations"]
	var regions: Array[int] = []
	for region_id: int in game.populations:
		if game.region_map.regions[region_id]["neighbors"].any(_in.bind(held)):
			regions.append(region_id)
	regions.sort()
	return regions


## Called by every fight for a region between the species and the rival.
## outcome holds all of fights' keys but "turn", as fights describes them.
func note_fight(game: RefCounted, outcome: Dictionary) -> void:
	var noted := outcome.duplicate()
	noted["turn"] = game.turn
	fights.append(noted)


## [from, to]: the largest population on the border with SPREAD_MIN_POPULATION or more,
## the lowest id on a tie, and the rival's region next to it with the lowest id. Empty
## when no population on the border is large enough.
func _front(game: RefCounted) -> Array[int]:
	var from: int = game.NO_REGION
	for region_id: int in borders(game, pending):
		var size: int = game.populations[region_id]
		if (
			size >= game.SPREAD_MIN_POPULATION
			and (from == game.NO_REGION or size > game.populations[from])
		):
			from = region_id
	if from == game.NO_REGION:
		return []
	var targets: Array[int] = []
	for neighbor: int in game.region_map.regions[from]["neighbors"]:
		if game.rivals[pending]["populations"].has(neighbor):
			targets.append(neighbor)
	targets.sort()
	return [from, targets[0]]


func _refuge(game: RefCounted, region_id: int) -> int:
	var held: Dictionary = game.rivals[pending]["populations"]
	var best: int = game.NO_REGION
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		var near_rival: bool = game.region_map.regions[neighbor]["neighbors"].any(_in.bind(held))
		if near_rival or Niche.competitor_at(game, neighbor) or not game.is_open(neighbor):
			continue
		if game.populations.get(neighbor, 0) >= game.cap(neighbor):
			continue
		var better: bool = best == game.NO_REGION or game.fit(neighbor) > game.fit(best)
		if better or (game.fit(neighbor) == game.fit(best) and neighbor < best):
			best = neighbor
	return best


static func _in(region_id: int, held: Dictionary) -> bool:
	return held.has(region_id)
