## A split species, "A split species: the player leads one line" in research/concept.md:
## right after a reshape step, the regions whose growth fit falls by SPLIT_FIT_DROP or more
## are the old line, and the others the new line. When both hold land, the species splits,
## and a choice waits: follow the new line or the old one. The other line becomes kin, a
## rival with "kin": true, run by the instinct like any rival. It lives beside GameState and
## not in it, since GameState is at its limit of lines. Plain data, no nodes, no draw.
##
##   game.split.open(game, trait_id)  # in GameState.unlock(), after the trait is added
##   if game.split.waits():
##       game.split.follow_new(game)
extends RefCounted

const Bond := preload("res://src/game/bond.gd")
const Forms := preload("res://src/game/forms.gd")
const SituationFit := preload("res://src/game/situation_fit.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

## The fall in growth fit, of FIT_MAX, that puts a region in the old line.
const SPLIT_FIT_DROP := 25
## No split while the game has this many kin.
const MAX_KIN := 2
## The choice note_choice() records, and the thread of its passage in data/threads.json.
const CHOICE := "split"
## The key that marks a rival as kin.
const KIN := "kin"
## The key of the turn a kin split off.
const SINCE := "since"
## The card's one line, the narrator's.
const CARD_TITLE := "Their kind is parting in two."
## Why no trait can be evolved or shed while the split waits: the answer must find the
## traits as they were when the split opened.
const WAITS_REASON := "First choose the line to follow."

## The split that waits for the player, or empty: {"trait": the id of the reshape step,
## "old": the id of the trait it reshaped away, "before": the unlocked ids before the step,
## "old_regions" and "new_regions": the region ids of each line, in id order}.
var pending: Dictionary = {}


## Opens the split of the reshape step trait_id, just added to game.unlocked, when it
## parts the species' land into two lines and the game has fewer than MAX_KIN kin.
func open(game: RefCounted, trait_id: String) -> void:
	if game.three != null:
		return
	var old_id: String = game.tree_index.entry(game.tree, trait_id).get(TraitCatalog.RESHAPES, "")
	if waits() or old_id == "" or kin_count(game) >= MAX_KIN:
		return
	var before: Array[String] = game.unlocked.duplicate()
	before.erase(trait_id)
	var old_regions: Array[int] = []
	var new_regions: Array[int] = []
	for region_id: int in game.populations:
		# A region shared with a rival stays with the player's line: it holds one rival at most.
		if game.rival_at(region_id) != game.NO_RIVAL:
			continue
		var drop := _fit(game, before, region_id) - _fit(game, game.unlocked, region_id)
		if drop >= SPLIT_FIT_DROP:
			old_regions.append(region_id)
		else:
			new_regions.append(region_id)
	if old_regions.is_empty() or new_regions.is_empty():
		return
	old_regions.sort()
	new_regions.sort()
	pending = {
		"trait": trait_id,
		"old": old_id,
		"before": before,
		"old_regions": old_regions,
		"new_regions": new_regions,
	}


func waits() -> bool:
	return not pending.is_empty()


## The name of the reshape step, the new line's trait.
func new_name(game: RefCounted) -> String:
	return _name(game, pending["trait"])


## The name of the trait it reshaped away, the old line's trait.
func old_name(game: RefCounted) -> String:
	return _name(game, pending["old"])


## The species follows the new line: it keeps the new line's regions and its traits. The
## old line's regions become kin with the traits before the step. Returns false when no
## split waits.
func follow_new(game: RefCounted) -> bool:
	if not waits():
		return false
	var kin := _kin(game, pending["old_regions"], pending["before"], pending["old"])
	_answer(game, kin, new_name(game), old_name(game))
	return true


## The species follows the old line: it keeps the old line's regions, and loses the step,
## whose points stay spent, since the step went to the kin. The new line's regions become
## kin with the traits after the step. Returns false when no split waits.
func follow_old(game: RefCounted) -> bool:
	if not waits():
		return false
	var after: Array[String] = game.unlocked.duplicate()
	var kin := _kin(game, pending["new_regions"], after, pending["trait"])
	game.unlocked.erase(pending["trait"])
	game.paid.erase(pending["trait"])
	_answer(game, kin, old_name(game), new_name(game))
	return true


static func is_kin(rival: Dictionary) -> bool:
	return rival.get(KIN, false) == true


static func kin_count(game: RefCounted) -> int:
	return game.rivals.filter(is_kin).size()


## Makes the kin of the regions, which leave the species with their populations unchanged.
## Its name is the species' name and the noun of the kept trait's part, in plural, such as
## "Vorrin Swimmers". Its home is its largest region, the lowest id on a tie.
func _kin(game: RefCounted, regions: Array, traits: Array[String], kept: String) -> Dictionary:
	var held := {}
	var home: int = regions[0]
	for region_id: int in regions:
		held[region_id] = game.populations[region_id]
		game.populations.erase(region_id)
		if held[region_id] > held[home]:
			home = region_id
	return {
		"name": "%s %s" % [game.species_name, _kin_noun(game, kept)],
		"traits": traits,
		"home": home,
		"populations": held,
		KIN: true,
		SINCE: game.turn,
	}


func _answer(game: RefCounted, kin: Dictionary, followed: String, parted: String) -> void:
	game.rivals.append(kin)
	var slots := {"followed": followed, "parted": parted, "kin": kin["name"]}
	game.narration.note_choice(game, CHOICE, slots)
	var text := "Followed the %s; the %s went their own way" % [followed, kin["name"]]
	game._log(game.HISTORY_EVOLVE, text)
	pending = {}
	game.story.after_action(game)


## The growth fit in the region of a species that holds the ids, with the bonds' bonus.
static func _fit(game: RefCounted, ids: Array, region_id: int) -> int:
	var entries: Array = Forms.active_ids(game, ids).map(
		func(id: String) -> Dictionary: return game.tree_index.entry(game.tree, id)
	)
	var stats := TraitStats.of(entries)
	for bonus: Dictionary in Bond.species_bonuses(game):
		stats[bonus["stat"]] += Bond.BONUS
	return SituationFit.growth(game, entries, stats, region_id)


## The plural of the noun of the trait's part, such as "Swimmers". An entry with no part,
## such as a handmade one, gives the last word of its name.
static func _kin_noun(game: RefCounted, trait_id: String) -> String:
	var entry: Dictionary = game.tree_index.entry(game.tree, trait_id)
	var noun := TraitGenerator.part_noun(entry.get("part", ""))
	if noun.is_empty():
		return Array(String(entry["name"]).split(" ")).back()
	return noun.capitalize() + "s"


static func _name(game: RefCounted, trait_id: String) -> String:
	return game.tree_index.entry(game.tree, trait_id)["name"]
