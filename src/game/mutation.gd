## Now and then, at the end of a skip, a trait the player did not pick appears: a
## mutation, offered as a choice, keep it or let it go. It lives beside GameState and not
## in it, since GameState is at its limit of lines. Plain data, no nodes; each draw comes
## from the world seed and the skip, so it never depends on the clock's speed.
##
##   game.mutation.open(game)  # at the end of a skip
##   if game.mutation.waits(game):
##       game.mutation.keep(game)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")

## The chance, in percent, that a skip ends with a mutation.
const MUTATION_PERCENT := 10
const LINES_PATH := "res://data/mutations.json"
## The answers, as answers stores them.
const KEPT := "kept"
const LET_GO := "let_go"
## pending when no mutation waits.
const NONE := ""

## The id of the trait offered and not answered yet, or NONE.
var pending: String = NONE
## The narrator's line that offers pending, its trait's name filled in.
var passage: String = ""
## Skip → {"trait": id, "answer": KEPT, LET_GO or NONE}, for every mutation offered. NONE
## is one the next skip took away unanswered.
var offers: Dictionary = {}
var _lines: Array = []


## Draws the mutation of the skip that has just ended, game.turn - 1, if any. One still
## waiting from an earlier skip is let pass first.
func open(game: RefCounted) -> void:
	pending = NONE
	var skip: int = game.turn - 1
	var rng := SeedRng.new(SeedRng.derive(game.world_seed, "mutation:%d" % skip))
	if rng.next_range(1, 100) > MUTATION_PERCENT:
		return
	var candidates := candidates_of(game)
	if candidates.is_empty():
		return
	pending = candidates[rng.next_int(candidates.size())]
	offers[skip] = {"trait": pending, "answer": NONE}
	var line: String = rng.pick(_load_lines())
	passage = line.format({"trait": _name(game, pending)})


## A mutation waits and no other choice does: an event's or a rival's comes first. A
## rival's choice waits only while one of its answers can be given, as on the map.
func waits(game: RefCounted) -> bool:
	return (
		pending != NONE
		and game.pending_choice == game.NO_CHOICE
		and not game.contact.can_fight(game)
		and not game.contact.can_move_away(game)
	)


## The traits of the tree the species could unlock next, in tree order: not unlocked, not
## closed by an "or" choice, and with no parent or a parent unlocked. Points and regions do
## not count: a mutation needs neither.
static func candidates_of(game: RefCounted) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in game.tree:
		if game.unlocked.has(entry["id"]):
			continue
		if entry.get("excludes", []).any(func(id: String) -> bool: return game.unlocked.has(id)):
			continue
		var parents: Array = entry.get("after", [])
		if (
			parents.is_empty()
			or parents.any(func(id: String) -> bool: return game.unlocked.has(id))
		):
			ids.append(entry["id"])
	return ids


## The species keeps the mutation: the trait is unlocked at no cost, and counts for the
## next trait's cost as any unlock does. Returns false when no mutation waits.
func keep(game: RefCounted) -> bool:
	if not waits(game):
		return false
	game.unlocked.append(pending)
	game._log(game.HISTORY_EVOLVE, "Kept a mutation: %s" % _name(game, pending))
	_answer(game, KEPT)
	return true


## The species lets the mutation go: nothing changes but the history. Returns false when
## no mutation waits.
func let_go(game: RefCounted) -> bool:
	if not waits(game):
		return false
	game._log(game.HISTORY_EVOLVE, "Let a mutation go: %s" % _name(game, pending))
	_answer(game, LET_GO)
	return true


func _answer(game: RefCounted, answer: String) -> void:
	offers[game.turn - 1]["answer"] = answer
	pending = NONE
	passage = ""


func _name(game: RefCounted, trait_id: String) -> String:
	return game.tree_index.entry(game.tree, trait_id)["name"]


func _load_lines() -> Array:
	if _lines.is_empty():
		_lines = JSON.parse_string(FileAccess.get_file_as_string(LINES_PATH))["lines"]
	return _lines
