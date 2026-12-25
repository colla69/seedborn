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
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")

## The chance, in percent, that a skip ends with a mutation.
const MUTATION_PERCENT := 10
## The beat that offers the mutation.
const OFFER := "offer"
## The story thread of the beats the voice says, as VoiceLines builds their ids.
const THREAD := "mutation"
const BEAT := "close"
## The answers, as answers stores them.
const KEPT := "kept"
const LET_GO := "let_go"
## Each kind of beat → its line in ThreeTreeWords.
const THREE_TREE_LINES := {
	OFFER: "mutation_offer", KEPT: "mutation_kept", LET_GO: "mutation_let_go"
}
## pending when no mutation waits.
const NONE := ""

## The id of the trait offered and not answered yet, or NONE.
var pending: String = NONE
## The biome of the group that pending is offered to: a mutation is a free level 1
## answer, the group drawn first, then the answer.
var pending_biome: String = ""
## The narrator's line on this skip's mutation, its trait's name filled in: the offer
## while it waits, then the line that follows the answer. "" with none.
var passage: String = ""
## passage as the one beat the voice says. The same array until passage changes, so the
## voice does not say it twice.
var told: Array[Dictionary] = []
## Skip → {"trait": id, "answer": KEPT, LET_GO or NONE}, for every mutation offered. NONE
## is one the next skip took away unanswered.
var offers: Dictionary = {}
## KEPT and LET_GO → the beat that follows that answer, drawn with the offer.
var _answers: Dictionary = {}
## game.story.count when the answer was given: the answer's line shows only until the
## next passage is told.
var _answered_at := -1


## Draws the mutation of the skip that has just ended, game.turn - 1, if any. One still
## waiting from an earlier skip is let pass first.
func open(game: RefCounted) -> void:
	pending = NONE
	_tell({})
	var skip: int = game.turn - 1
	var rng := SeedRng.new(SeedRng.derive(game.world_seed, "mutation:%d" % skip))
	if rng.next_range(1, 100) > MUTATION_PERCENT:
		return
	var biomes: Array[String] = game.three.mutable_biomes(game)
	if biomes.is_empty():
		return
	pending_biome = biomes[rng.next_int(biomes.size())]
	var candidates := _offered(game)
	if candidates.is_empty():
		return
	pending = candidates[rng.next_int(candidates.size())]
	offers[skip] = {"trait": pending, "answer": NONE}
	_tell_three_trees(game, _name(game, pending))


## A mutation waits and no other choice does: an event's or a rival's comes first. A
## rival's choice waits only while one of its answers can be given, as on the map. A
## mutation the species took or closed in the tree meanwhile no longer waits.
func waits(game: RefCounted) -> bool:
	return (
		pending != NONE
		and _offered(game).has(pending)
		and game.pending_choice == game.NO_CHOICE
		and not game.contact.can_fight(game)
		and not game.contact.can_move_away(game)
	)


## What a mutation can offer now: the free level 1 answers of the group in pending_biome.
func _offered(game: RefCounted) -> Array[String]:
	return game.three.groups.free_answers(pending_biome)


## The species keeps the mutation: the trait is unlocked at no cost, and counts for the
## next trait's cost as any unlock does. Returns false when no mutation waits.
func keep(game: RefCounted) -> bool:
	if not waits(game):
		return false
	game.three.give(pending_biome, pending)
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
	_answered_at = game.story.count
	_tell(_answers[answer])


## The beat the story strip shows after the story: the offer while it waits, then the
## line that follows the answer, until the next passage is told. None while another
## choice comes first, or once the species took or closed the trait in the tree.
func shown(game: RefCounted) -> Array[Dictionary]:
	if pending != NONE and not waits(game):
		return []
	if pending == NONE and game.story.count != _answered_at:
		return []
	return told


## Sets passage and told to beat, a beat as _tell_three_trees() builds it, or to none when
## it is empty.
func _tell(beat: Dictionary) -> void:
	passage = beat.get("text", "")
	told = []
	if not beat.is_empty():
		told.append(beat)


## The lines of ThreeTreeWords that name the group's land, each
## variant drawn with the label of its line and the turn.
func _tell_three_trees(game: RefCounted, trait_name: String) -> void:
	var filled := {"trait": trait_name, "land": "the " + game.biome_name(pending_biome)}
	for kind: String in THREE_TREE_LINES:
		var variants := ThreeTreeWords.variants(THREE_TREE_LINES[kind])
		var label := "three_tree_line:%s:%d" % [THREE_TREE_LINES[kind], game.turn]
		var index := SeedRng.new(SeedRng.derive(game.world_seed, label)).next_int(variants.size())
		var beat := {
			"thread": THREAD,
			"beat": BEAT,
			"fact": kind,
			"line": index,
			"text": (variants[index]["text"] as String).format(filled),
			"spoken": (variants[index]["spoken"] as String).format(filled),
		}
		if kind == OFFER:
			_tell(beat)
		else:
			_answers[kind] = beat


func _name(game: RefCounted, trait_id: String) -> String:
	return game.three.name_of(trait_id)
