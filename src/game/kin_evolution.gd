## Kin keep evolving, "Evolution changes form" in research/concept.md: every
## KIN_EVOLVE_TURNS turns, counted from the split, each living kin takes one trait of the
## game's tree that it may take, at no cost. The draw leans toward traits that raise the
## kin's growth fit in its home region. A reshape step reshapes for kin as for the species,
## see forms.gd. Kin do not split. It lives beside GameState and not in it, since GameState
## is at its limit of lines. Plain data, no nodes; every draw goes through SeedRng.
##
##   KinEvolution.evolve_all(game)  # in GameState.finish_skip(), after the turn's count
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Forms := preload("res://src/game/forms.gd")
const Split := preload("res://src/game/split.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const KIN_EVOLVE_TURNS := 6
## The key of the names of the traits a kin took after the split, oldest first.
const GROWN := "grown"


## Lets each living kin whose turn has come take one trait.
static func evolve_all(game: RefCounted) -> void:
	for index: int in game.rivals.size():
		var kin: Dictionary = game.rivals[index]
		if not Split.is_kin(kin) or kin["populations"].is_empty():
			continue
		var since: int = game.turn - int(kin.get(Split.SINCE, game.turn))
		if since > 0 and since % KIN_EVOLVE_TURNS == 0:
			evolve(game, index)


## The kin at index takes one trait it may take, drawn with weights from weight(). Returns
## its id, or "" when it may take none.
static func evolve(game: RefCounted, index: int) -> String:
	var choices := candidates(game, game.rivals[index]["traits"])
	if choices.is_empty():
		return ""
	var weights: Array[int] = []
	var total := 0
	for id: String in choices:
		weights.append(weight(game, index, id))
		total += weights.back()
	var label := "%d:%d" % [index, game.turn]
	var rng := SeedRng.new(SeedRng.derive(SeedRng.derive(game.world_seed, "kin"), label))
	var roll := rng.next_int(total)
	var picked: String = choices.back()
	for at: int in choices.size():
		if roll < weights[at]:
			picked = choices[at]
			break
		roll -= weights[at]
	var kin: Dictionary = game.rivals[index]
	kin["traits"] = _with(kin["traits"], picked)
	kin.get_or_add(GROWN, []).append(game.tree_index.entry(game.tree, picked)["name"])
	return picked


## The ids of the tree, in tree order, that held may take: not held, not the Spark of Mind,
## its parents met by held, and no exclusion between it and a held trait.
static func candidates(game: RefCounted, held: Array) -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in game.tree:
		var id: String = entry["id"]
		if held.has(id) or int(entry.get("tier", 0)) == TraitCatalog.SPARK_TIER:
			continue
		if not Forms.parents_met(entry, held) or _excluded(game, entry, held):
			continue
		ids.append(id)
	return ids


## 1 plus the rise in the kin's growth fit in its home region that the trait would give,
## at least 1.
static func weight(game: RefCounted, index: int, trait_id: String) -> int:
	var kin: Dictionary = game.rivals[index]
	var held: Array = kin["traits"]
	var before: int = game.rival_fit(index, kin["home"])
	kin["traits"] = _with(held, trait_id)
	var after: int = game.rival_fit(index, kin["home"])
	kin["traits"] = held
	return maxi(1, 1 + after - before)


static func _excluded(game: RefCounted, entry: Dictionary, held: Array) -> bool:
	var excludes: Array = entry.get("excludes", [])
	for id: String in held:
		if excludes.has(id):
			return true
		if game.tree_index.entry(game.tree, id).get("excludes", []).has(entry["id"]):
			return true
	return false


static func _with(held: Array, trait_id: String) -> Array[String]:
	var ids: Array[String] = []
	ids.assign(held)
	ids.append(trait_id)
	return ids
