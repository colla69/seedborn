## The groups of the species and their answers to dangers, as in "Groups and dangers" of
## "Evolution: three trees" in research/concept.md. A group is everyone of the species in
## one biome. A stretch is one skip. Nothing in the game feeds it yet.
##
##   var groups := GroupAnswers.new()
##   groups.settle("ice_sheet")
##   var happened := groups.end_stretch(
##       {"ice_sheet": ["cold"]}, {"ice_sheet": ["cold"]},
##       {"body": 2, "senses": 1, "metabolism": 1}, {})
##   var cost := groups.take("ice_sheet", "cold", "body")
extends RefCounted

const ThreeTrees := preload("res://src/evolution/three_trees.gd")

const LEVEL_COST := {1: 10, 2: 25}
const MAX_LEVEL := 2
const HARM_PER_LEVEL := 20
const LEAST_HARM := 20
const FULL_HARM := 100
## Stretches a danger stays away before its answers are announced as fading, and gone.
const WARN_AFTER := 2
const FADE_AFTER := 3
const NEEDS_PLACE := "Needs a free step on this tree"
const NO_STEP := 0

var _trees: Array[String] = []
## Number of steps each tree has taken.
var _places: Dictionary = {}
## biome -> {answer key -> {"danger", "tree", "level", "paid", "calm"}}, where calm counts
## the stretches its danger has stayed away while the group held it.
var _answers: Dictionary = {}
## biome -> {answer key -> {"danger", "tree", "level"}}
var _offers: Dictionary = {}
## biome -> {danger -> stretches since it was last there}
var _away: Dictionary = {}
## tree -> {danger -> {"step", "holders"}}: one side branch however many groups hold it.
var _branches: Dictionary = {}


func _init() -> void:
	for tree: Dictionary in ThreeTrees.trees():
		_trees.append(tree["id"])
		_branches[tree["id"]] = {}


## Starts an empty group in the biome, such as the first one at home.
func settle(biome: String) -> void:
	if has_group(biome):
		return
	_answers[biome] = {}
	_offers[biome] = {}
	_away[biome] = {}


func has_group(biome: String) -> bool:
	return _answers.has(biome)


## A copy that changes apart from this one, such as to try an answer for one calculation.
func copy() -> RefCounted:
	var other: RefCounted = get_script().new()
	other._places = _places.duplicate(true)
	other._answers = _answers.duplicate(true)
	other._offers = _offers.duplicate(true)
	other._away = _away.duplicate(true)
	other._branches = _branches.duplicate(true)
	return other


## Everything that a take, a shed or a stretch changes, such as for the key of a cache.
func state() -> Array:
	return [_places, _answers, _offers, _away, _branches]


## The abilities the answers of the group in the biome give, each once; none without a
## group.
func abilities(biome: String) -> Array[String]:
	var found: Array[String] = []
	for held: Dictionary in _answers.get(biome, {}).values():
		for ability: String in _abilities(held):
			if not found.has(ability):
				found.append(ability)
	return found


## places is tree -> number of steps taken. A side branch above the top step moves to the
## lowest free step.
func set_places(places: Dictionary) -> void:
	_places = places.duplicate()
	for tree_id: String in _trees:
		_refit(tree_id)


## Runs once per skip. present and came are biome -> dangers, needed is biome -> abilities
## of which the group needs one to live there, given is biome -> abilities the trees
## already give the group. Returns biome, danger and trait of what "sprouted", "withered",
## is "fading" or "faded".
func end_stretch(
	present: Dictionary,
	came: Dictionary,
	places: Dictionary,
	needed: Dictionary,
	given: Dictionary = {},
) -> Dictionary:
	set_places(places)
	var happened := {"sprouted": [], "withered": [], "fading": [], "faded": []}
	for biome: String in _answers:
		var new_here: Array = came.get(biome, [])
		var here: Array = present.get(biome, []) + new_here
		_close_offers(biome, here, happened)
		_age(biome, here, needed.get(biome, []), given.get(biome, []), happened)
		_open_offers(biome, new_here, happened)
	return happened


## The open offers of the group, each with "danger", "tree", "level", "trait", "cost",
## "open" and the "reason" it is closed.
func offers(biome: String) -> Array[Dictionary]:
	var listed: Array[Dictionary] = []
	for offer: Dictionary in _offers.get(biome, {}).values():
		var level: int = offer["level"]
		var has_place := _has_place(offer["tree"], offer["danger"], level)
		(
			listed
			. append(
				{
					"danger": offer["danger"],
					"tree": offer["tree"],
					"level": level,
					"trait": ThreeTrees.answer(offer["danger"], offer["tree"], level)["id"],
					"cost": LEVEL_COST[level],
					"open": has_place,
					"reason": "" if has_place else NEEDS_PLACE,
				}
			)
		)
	return listed


## The level the group holds of the answer of the tree to the danger, 0 when none.
func held_level(biome: String, danger: String, tree_id: String) -> int:
	var held: Dictionary = _answers.get(biome, {}).get(_key(danger, tree_id), {})
	return held.get("level", 0)


## Takes an open offer and returns the EP it costs, or 0 when nothing was taken.
func take(biome: String, danger: String, tree_id: String) -> int:
	var key := _key(danger, tree_id)
	var offer: Dictionary = _offers.get(biome, {}).get(key, {})
	if offer.is_empty() or not _has_place(tree_id, danger, offer["level"]):
		return 0
	var cost: int = LEVEL_COST[offer["level"]]
	_offers[biome].erase(key)
	_hold(biome, danger, tree_id, offer["level"], cost)
	return cost


## Sheds the side branch of the group, both levels, and returns half of what it paid. An
## open offer for it goes back to level 1, since the danger is still there.
func shed(biome: String, danger: String, tree_id: String) -> int:
	var key := _key(danger, tree_id)
	var held: Dictionary = _answers.get(biome, {}).get(key, {})
	if held.is_empty():
		return 0
	_drop(biome, key)
	var open: Dictionary = _offers[biome]
	if open.has(key):
		open[key]["level"] = 1
	return floori(held["paid"] / 2.0)


## The step of the tree the side branch grows on, NO_STEP when nobody holds it.
func branch_step(tree_id: String, danger: String) -> int:
	var branch: Dictionary = _branches[tree_id].get(danger, {})
	return branch.get("step", NO_STEP)


## Danger → the step of the tree each held side branch grows on, NO_STEP when it has none.
func branch_steps(tree_id: String) -> Dictionary:
	var steps := {}
	for danger: String in _branches[tree_id]:
		steps[danger] = _branches[tree_id][danger]["step"]
	return steps


## Whether the group's answer to the danger on the tree has gone unused so long that it
## fades soon. False when the group holds none.
func fades_soon(biome: String, danger: String, tree_id: String) -> bool:
	var held: Dictionary = _answers.get(biome, {}).get(_key(danger, tree_id), {})
	return int(held.get("calm", 0)) >= WARN_AFTER


## How many stretches ago the danger was last in the biome, -1 when never.
func stretches_away(biome: String, danger: String) -> int:
	return _away.get(biome, {}).get(danger, -1)


## How much of the danger's harm reaches the group, in percent.
func harm_percent(biome: String, danger: String) -> int:
	var levels := 0
	for tree_id: String in _trees:
		levels += held_level(biome, danger, tree_id)
	return maxi(LEAST_HARM, FULL_HARM - HARM_PER_LEVEL * levels)


## Some of the group goes from one biome to another. In an empty biome the new group
## brings the answers of the group it left, with nothing paid.
func join(from_biome: String, to_biome: String) -> void:
	if has_group(to_biome):
		return
	settle(to_biome)
	for key: String in _answers.get(from_biome, {}):
		var held: Dictionary = _answers[from_biome][key].duplicate()
		held["paid"] = 0
		_answers[to_biome][key] = held
		_attach(held["tree"], held["danger"])
	_away[to_biome] = _away.get(from_biome, {}).duplicate()


## The group has nobody left.
func leave(biome: String) -> void:
	if not has_group(biome):
		return
	for key: String in _answers[biome].keys():
		_drop(biome, key)
	_answers.erase(biome)
	_offers.erase(biome)
	_away.erase(biome)


## The level 1 answers a mutation can give the group: not held, and with a place.
func free_answers(biome: String) -> Array[String]:
	var free: Array[String] = []
	for found: Dictionary in ThreeTrees.answers():
		if int(found["level"]) != 1 or held_level(biome, found["danger"], found["tree"]) > 0:
			continue
		if _has_place(found["tree"], found["danger"], 1):
			free.append(found["id"])
	return free


## A mutation gives the group a level 1 answer for free.
func give(biome: String, answer_id: String) -> void:
	if not free_answers(biome).has(answer_id):
		return
	var found := ThreeTrees.trait_by_id(answer_id)
	_offers[biome].erase(_key(found["danger"], found["tree"]))
	_hold(biome, found["danger"], found["tree"], 1, 0)


## Whether the tree can shed its top step: not while a side branch grows there and no
## other step is free. Returns "ok" and the "reason".
func can_shed_step(tree_id: String, places: Dictionary) -> Dictionary:
	var top: int = places.get(tree_id, 0)
	var branches: Dictionary = _branches[tree_id]
	for danger: String in branches:
		if branches[danger]["step"] == top and branches.size() >= top:
			return {"ok": false, "reason": "Shed %s first" % _held_name(tree_id, danger)}
	return {"ok": true, "reason": ""}


func _close_offers(biome: String, here: Array, happened: Dictionary) -> void:
	var open: Dictionary = _offers[biome]
	for key: String in open.keys():
		var offer: Dictionary = open[key]
		if here.has(offer["danger"]):
			continue
		open.erase(key)
		var withered: Dictionary = ThreeTrees.answer(offer["danger"], offer["tree"], offer["level"])
		happened["withered"].append(_entry(biome, offer["danger"], withered["id"]))


func _age(biome: String, here: Array, needed: Array, given: Array, happened: Dictionary) -> void:
	var away: Dictionary = _away[biome]
	for danger: String in away:
		away[danger] += 1
	for danger: String in here:
		away[danger] = 0
	var held: Dictionary = _answers[biome]
	for key: String in held.keys():
		var answer: Dictionary = held[key]
		answer["calm"] = 0 if here.has(answer["danger"]) else answer["calm"] + 1
		if answer["calm"] < WARN_AFTER:
			continue
		# A kept answer waits just short of the warning, so it is always announced first.
		if _is_only_need(biome, key, needed, given):
			answer["calm"] = WARN_AFTER - 1
			continue
		var entry := _entry(biome, answer["danger"], _answer_id(answer))
		if answer["calm"] >= FADE_AFTER:
			_drop(biome, key)
			happened["faded"].append(entry)
		else:
			happened["fading"].append(entry)


func _open_offers(biome: String, new_here: Array, happened: Dictionary) -> void:
	for danger: String in new_here:
		for tree_id: String in _trees:
			var next_level := held_level(biome, danger, tree_id) + 1
			if next_level > MAX_LEVEL:
				continue
			_offers[biome][_key(danger, tree_id)] = {
				"danger": danger, "tree": tree_id, "level": next_level
			}
			var sprouted := ThreeTrees.answer(danger, tree_id, next_level)
			happened["sprouted"].append(_entry(biome, danger, sprouted["id"]))


## Whether the answer is the only thing giving the group an ability it needs to live there.
func _is_only_need(biome: String, key: String, needed: Array, given: Array) -> bool:
	if needed.is_empty() or _gives_any(given, needed):
		return false
	var held: Dictionary = _answers[biome]
	if not _gives_any(_abilities(held[key]), needed):
		return false
	for other: String in held:
		if other != key and _gives_any(_abilities(held[other]), needed):
			return false
	return true


func _hold(biome: String, danger: String, tree_id: String, to_level: int, cost: int) -> void:
	var key := _key(danger, tree_id)
	var held: Dictionary = _answers[biome]
	if not held.has(key):
		_attach(tree_id, danger)
		held[key] = {"danger": danger, "tree": tree_id, "level": to_level, "paid": cost, "calm": 0}
		return
	held[key]["level"] = to_level
	held[key]["paid"] += cost


func _drop(biome: String, key: String) -> void:
	var held: Dictionary = _answers[biome][key]
	_answers[biome].erase(key)
	_detach(held["tree"], held["danger"])


func _attach(tree_id: String, danger: String) -> void:
	var branches: Dictionary = _branches[tree_id]
	if branches.has(danger):
		branches[danger]["holders"] += 1
	else:
		branches[danger] = {"step": _free_step(tree_id), "holders": 1}


func _detach(tree_id: String, danger: String) -> void:
	var branches: Dictionary = _branches[tree_id]
	branches[danger]["holders"] -= 1
	if branches[danger]["holders"] <= 0:
		branches.erase(danger)


func _refit(tree_id: String) -> void:
	var top: int = _places.get(tree_id, 0)
	var branches: Dictionary = _branches[tree_id]
	for danger: String in branches:
		var branch: Dictionary = branches[danger]
		if branch["step"] > top or branch["step"] == NO_STEP:
			var step := _free_step(tree_id)
			if step != NO_STEP:
				branch["step"] = step


## The lowest step of the tree with no side branch, or NO_STEP.
func _free_step(tree_id: String) -> int:
	var taken: Array[int] = []
	for branch: Dictionary in _branches[tree_id].values():
		taken.append(branch["step"])
	for step: int in range(1, int(_places.get(tree_id, 0)) + 1):
		if not taken.has(step):
			return step
	return NO_STEP


func _has_place(tree_id: String, danger: String, at_level: int) -> bool:
	if at_level > 1 or _branches[tree_id].has(danger):
		return true
	return _free_step(tree_id) != NO_STEP


## The name of the highest level any group holds of the side branch.
func _held_name(tree_id: String, danger: String) -> String:
	var highest := 1
	for biome: String in _answers:
		highest = maxi(highest, held_level(biome, danger, tree_id))
	return ThreeTrees.answer(danger, tree_id, highest)["name"]


func _abilities(held: Dictionary) -> Array:
	return ThreeTrees.answer(held["danger"], held["tree"], held["level"])["abilities"]


func _answer_id(held: Dictionary) -> String:
	return ThreeTrees.answer(held["danger"], held["tree"], held["level"])["id"]


static func _gives_any(gives: Array, needed: Array) -> bool:
	for ability: String in gives:
		if needed.has(ability):
			return true
	return false


static func _entry(biome: String, danger: String, trait_id: String) -> Dictionary:
	return {"biome": biome, "danger": danger, "trait": trait_id}


static func _key(danger: String, tree_id: String) -> String:
	return "%s/%s" % [danger, tree_id]
