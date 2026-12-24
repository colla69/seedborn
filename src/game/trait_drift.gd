## Drift: a trait the land does not need fades by itself, as cave life loses its eyes. Each
## skip, on the lands the player left it with, a held trait is unneeded when no region the
## species lives in weighs its main stat ×2. It counts at the start of the skip, so the
## skip's passages tell it before the player can evolve the trait back. After
## DRIFT_WARN_SKIPS unneeded skips in a row the story announces it ("their eyes grow
## dim"); after DRIFT_SKIPS the trait is lost, by the checks of shedding. One trait
## drifts at a time: the first unlocked of those that can. No random draws.
## It lives beside GameState and not in it, since GameState is at its limit of lines.
##
##   game.drift.count_skip(game)  # at the start of a skip
##   game.drift.warned("fin_tail")  # true while the tree marks it
extends RefCounted

const TraitShedding := preload("res://src/game/trait_shedding.gd")
const Narration := preload("res://src/story/narration.gd")
const WORDS_PATH := "res://data/trait_words.json"

const DRIFT_WARN_SKIPS := 3
const DRIFT_SKIPS := 5
## A land weight that makes a stat needed there.
const NEEDED_WEIGHT := 2
const NONE := ""

## Part id → its "up" stat, from data/trait_words.json, loaded once.
static var _part_up: Dictionary = {}

## The id of the trait that drifts, or NONE.
var trait_id: String = NONE
## The unneeded skips in a row of trait_id.
var skips: int = 0


## Counts the skip: the first trait that can drift goes on drifting, or starts at one.
## At DRIFT_WARN_SKIPS the story announces it, and at DRIFT_SKIPS it is lost. An announced
## drift that stops while the trait is held is told too, so the story closes what it opened.
## A trait reshaped away is not held: its part became another.
func count_skip(game: RefCounted) -> void:
	if game.three != null:
		return
	var drifting := _first_drifting(game)
	if drifting != trait_id:
		if skips >= DRIFT_WARN_SKIPS and game.active_ids().has(trait_id):
			_note(game, Narration.DRIFT_HELD_THREAD)
		trait_id = drifting
		skips = 0
	if trait_id == NONE:
		return
	skips += 1
	if skips == DRIFT_WARN_SKIPS:
		_note(game, Narration.DRIFT_WARN_THREAD)
	elif skips >= DRIFT_SKIPS:
		_lose(game)


## True when trait_id drifts and the story has announced it.
func warned(id: String) -> bool:
	return id == trait_id and skips >= DRIFT_WARN_SKIPS


## The skips left before the drifting trait is lost.
func skips_left() -> int:
	return DRIFT_SKIPS - skips


## The stat a trait stands for: its part's "up" stat, or for a handwritten trait the first
## stat it raises. NONE for a trait that raises none, such as the seed of life.
static func main_stat(entry: Dictionary) -> String:
	if entry.has("part"):
		return _part_ups().get(entry["part"], NONE)
	var own: Dictionary = entry.get("stats", {})
	for id: String in own:
		if int(own[id]) > 0:
			return id
	return NONE


## True when a region the species lives in weighs the stat NEEDED_WEIGHT or more.
static func is_needed(game: RefCounted, stat: String) -> bool:
	for region_id: int in game.populations:
		if int(game.weights_of(region_id).get(stat, 1)) >= NEEDED_WEIGHT:
			return true
	return false


## The first unlocked trait that is unneeded and could be shed now, or NONE. A trait with
## a held child cannot be shed, so unlocking a child stops its drift.
static func _first_drifting(game: RefCounted) -> String:
	for id: String in game.unlocked:
		var stat := main_stat(game.tree_index.entry(game.tree, id))
		if stat == NONE or is_needed(game, stat):
			continue
		if TraitShedding.why_not(game, id) == "":
			return id
	return NONE


func _lose(game: RefCounted) -> void:
	var trait_name: String = _name_of(game)
	_note(game, Narration.DRIFT_THREAD)
	game.unlocked.erase(trait_id)
	game.paid.erase(trait_id)
	game._log(game.HISTORY_EVOLVE, "Lost %s to drift" % trait_name)
	trait_id = NONE
	skips = 0


## Records the drift for the story, as a choice of the thread's id with the trait's name
## and part, so a passage of this skip tells it once. When another held trait has the same
## part, the part stays, and the story tells it as any trait: seed 5 read "Their shell was
## gone" while it still held Basalt Shell, the parent of the lost Basalt Dome.
func _note(game: RefCounted, choice: String) -> void:
	var part: String = game.tree_index.entry(game.tree, trait_id).get("part", NONE)
	if _part_held_elsewhere(game, part):
		part = NONE
	var slots := {"trait": _name_of(game)}
	game.narration.note_choice(game, choice, slots, {"part": part})


func _part_held_elsewhere(game: RefCounted, part: String) -> bool:
	for id: String in game.unlocked:
		if id != trait_id and game.tree_index.entry(game.tree, id).get("part", NONE) == part:
			return true
	return false


## The trait's name; a trait a test builds by hand may have none, then its id.
func _name_of(game: RefCounted) -> String:
	return game.tree_index.entry(game.tree, trait_id).get("name", trait_id)


static func _part_ups() -> Dictionary:
	if _part_up.is_empty():
		var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
		for kind: String in words["parts"]:
			for part: Dictionary in words["parts"][kind]:
				_part_up[part["id"]] = part["up"]
		# A fusion trait names its fusion as its part.
		for fusion: Dictionary in words["fusions"]:
			_part_up[fusion["id"]] = fusion["up"]
	return _part_up
