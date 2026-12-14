## The moments of the species' ties with its rivals, "Rivals that live differently share
## the land" in research/concept.md, which the narrator tells: a neighbour met, a region
## first shared, a bond that forms or ends, neighbours that turn competitors, and kin met
## again after they took a trait of their own. check()
## runs before the rivals' turns, so a turn to competitors is told before the fight it
## starts, and at the end of a turn, after the bond's count. Each moment is noted at most
## once per rival, on the
## check where it happens, in game.history and in moments. It lives beside GameState and
## not in it, since GameState is at its limit of lines. Plain data, no nodes, and no draw.
##
##   game.ties.check(game)
##   for moment: Dictionary in game.ties.take_untold(): print(moment["fact"])
extends RefCounted

const KinEvolution := preload("res://src/game/kin_evolution.gd")
const Niche := preload("res://src/game/niche.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

## The first time the species and a neighbour border each other or share a region.
const NEIGHBOUR_MET := "neighbour_met"
## The first time they share a region. Once per rival, not per region.
const SHARED := "shared"
const BOND_FORMED := "bond_formed"
## A bond ends because they share no region anymore, or because they became competitors.
const BOND_ENDED_APART := "bond_ended_apart"
const BOND_ENDED_RIVALS := "bond_ended_rivals"
## A neighbour met turns competitor: their niches overlap now.
const TURNED_COMPETITOR := "turned_competitor"
## Kin met, sharing land or bordering, after they took a trait of their own. Once per kin.
const KIN_CHANGED := "kin_changed"
## Each fact's history text, with the rival's name.
const HISTORY := {
	KIN_CHANGED: "Met the %s again, changed",
	NEIGHBOUR_MET: "Met the %s as neighbours",
	SHARED: "Shared land with the %s",
	BOND_FORMED: "Bonded with the %s",
	BOND_ENDED_APART: "The bond with the %s ended",
	BOND_ENDED_RIVALS: "The bond with the %s ended",
	TURNED_COMPETITOR: "The %s became competitors",
}

## Every moment, oldest first: {"turn", "fact", "rival" (an index in game.rivals), "slots"}.
## slots has {rival}, its name, and for a bond formed {gain}, the stat the species gains, and
## {give}, the stat the rival gains, as lower-case names such as "toughness".
var moments: Array[Dictionary] = []
var _untold: Array[Dictionary] = []
## Rival index → true, for the rivals met as neighbours and those that shared a region.
var _met: Dictionary = {}
var _shared: Dictionary = {}
## Rival index → true once its turn to competitors is told. A rival can turn back and forth,
## but the book tells each sentence once, so the turn is told once.
var _turned: Dictionary = {}
## Rival index → the last bond fact told. A bond is told forming once and ending once.
var _bond_told: Dictionary = {}
## Rival index → whether it was a neighbour, and whether the bond held, at the last check.
var _was_neighbour: Dictionary = {}
var _was_bonded: Dictionary = {}
## Kin index → true once its change is told.
var _kin_told: Dictionary = {}


func check(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		_check_rival(game, index)


## The moments not taken yet, oldest first. Each is taken once, unless put back.
func take_untold() -> Array[Dictionary]:
	var untold := _untold
	_untold = []
	return untold


## Puts back the moment of a rival's fact that a full passage left out, so the next one
## tells it. Each fact is noted once per rival, so the two find the moment.
func put_back(index: int, fact: String) -> void:
	for moment: Dictionary in moments:
		if moment["rival"] == index and moment["fact"] == fact and not _untold.has(moment):
			var waiting := _untold + [moment]
			_untold.assign(moments.filter(func(each: Dictionary) -> bool: return waiting.has(each)))
			return


func _check_rival(game: RefCounted, index: int) -> void:
	var held: Dictionary = game.rivals[index]["populations"]
	var sharing: bool = held.keys().any(func(id: int) -> bool: return game.populations.has(id))
	var near: bool = sharing or not game.contact.borders(game, index).is_empty()
	var neighbour := Niche.is_neighbour(game, index)
	var bonded: bool = game.bond.holds(index)
	var was_neighbour: bool = _was_neighbour.get(index, false)
	if _met.has(index) and was_neighbour and not neighbour:
		if _turned.has(index):
			_log(game, index, TURNED_COMPETITOR)
		else:
			_turned[index] = true
			_note(game, index, TURNED_COMPETITOR)
	if neighbour and near and not _met.has(index):
		_met[index] = true
		_note(game, index, NEIGHBOUR_MET)
	if neighbour and sharing and not _shared.has(index):
		_shared[index] = true
		_note(game, index, SHARED)
	var was_bonded: bool = _was_bonded.get(index, false)
	if bonded and not was_bonded:
		if _bond_told.has(index):
			_log(game, index, BOND_FORMED)
		else:
			_bond_told[index] = BOND_FORMED
			_note(game, index, BOND_FORMED)
	if was_bonded and not bonded:
		var ended := BOND_ENDED_APART if neighbour else BOND_ENDED_RIVALS
		if _bond_told.get(index, "") == BOND_FORMED:
			_bond_told[index] = ended
			_note(game, index, ended)
		else:
			_log(game, index, ended)
	_was_neighbour[index] = neighbour
	_was_bonded[index] = bonded
	var grown: Array = game.rivals[index].get(KinEvolution.GROWN, [])
	if near and not grown.is_empty() and not _kin_told.has(index):
		_kin_told[index] = true
		_note(game, index, KIN_CHANGED)


func _note(game: RefCounted, index: int, fact: String) -> void:
	var rival_name: String = game.rivals[index]["name"]
	var slots := {"rival": rival_name}
	if fact == BOND_FORMED:
		slots["gain"] = _stat_name(Niche.of(TraitStats.of(game.rival_traits(index)))[0])
		slots["give"] = _stat_name(Niche.of(TraitStats.of(game.species_traits()))[0])
	if fact == KIN_CHANGED:
		slots["trait"] = game.rivals[index][KinEvolution.GROWN].back()
	var moment := {"turn": game.turn, "fact": fact, "rival": index, "slots": slots}
	moments.append(moment)
	_untold.append(moment)
	_log(game, index, fact)


## Only the history line, for a bond or a turn told before: the story tells it once.
func _log(game: RefCounted, index: int, fact: String) -> void:
	game._log(game.HISTORY_EVENT, HISTORY[fact] % game.rivals[index]["name"])


static func _stat_name(id: String) -> String:
	for stat: Dictionary in TraitStats.all():
		if stat["id"] == id:
			return str(stat["name"]).to_lower()
	return id
