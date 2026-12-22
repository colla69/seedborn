## What a trait of the skill tree is tied to, in words: the opposites it cannot be held
## together with ("excludes"), and the two parents of a fusion. The tree card shows a short
## tie line, the bubble names every opposite, and the sheet links to each tied trait.
##
##   for line: Dictionary in TraitTies.card_lines(game, "brine_knob"):
##       label.text = line["text"]
##   bubble.text = TraitTies.bubble_text(game, "brine_knob")
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const Forms := preload("res://src/game/forms.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

## The kinds of a card line, which the card colours.
const PAIR := "pair"
const CLOSED := "closed"
const PARENT := "parent"
const HELD_PARENT := "held_parent"

const PAIR_TEXT := "Either this or %s"
const PAIRS_TEXT := "Either this or %d others"
const CLOSED_TEXT := "Closed by %s"
const FIRST_PARENT_TEXT := "Needs %s"
const SECOND_PARENT_TEXT := "and %s"
const BUBBLE_TEXT := "You can't hold this together with %s."
const SHED_TEXT := " Shed %s to open this again."
const OPPOSITES_HEADING := "You can't hold this together with:"
const PARENTS_HEADING := "Needs both:"
const LINK_TEXT := "%s · tier %d"


## The ids of the traits in the tree that the trait cannot be held together with.
static func opposites(game: RefCounted, trait_id: String) -> Array[String]:
	var found: Array[String] = []
	for other: String in _entry(game, trait_id).get("excludes", []):
		if _in_tree(game, other):
			found.append(other)
	return found


## The two parents of a fusion in the tree, or none for any other trait.
static func fusion_parents(game: RefCounted, trait_id: String) -> Array[String]:
	var entry := _entry(game, trait_id)
	var found: Array[String] = []
	if not Forms.is_fusion(entry):
		return found
	for parent: String in entry.get("after", []):
		if _in_tree(game, parent):
			found.append(parent)
	return found if found.size() >= 2 else ([] as Array[String])


## The tie line of the trait's tree card, as lines {"text", "kind"}: none for a trait
## without ties, one line for a pair or a closed trait, two for a fusion.
static func card_lines(game: RefCounted, trait_id: String) -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	var others := opposites(game, trait_id)
	var held := _held(game, others)
	if game.node_state(trait_id) == GameState.NodeState.CLOSED and not held.is_empty():
		lines.append({"text": CLOSED_TEXT % join_names(_names(game, held)), "kind": CLOSED})
		return lines
	var parents := fusion_parents(game, trait_id)
	if not parents.is_empty():
		for index: int in 2:
			var text := FIRST_PARENT_TEXT if index == 0 else SECOND_PARENT_TEXT
			var kind := HELD_PARENT if game.unlocked.has(parents[index]) else PARENT
			lines.append({"text": text % _name(game, parents[index]), "kind": kind})
		return lines
	if others.size() == 1:
		lines.append({"text": PAIR_TEXT % _name(game, others[0]), "kind": PAIR})
	elif others.size() > 1:
		lines.append({"text": PAIRS_TEXT % others.size(), "kind": PAIR})
	return lines


## The text of the bubble that names every opposite, or "" for a trait without one. On a
## closed trait it also says which held opposite to shed, unless the rules never let one of
## them be shed.
static func bubble_text(game: RefCounted, trait_id: String) -> String:
	var others := opposites(game, trait_id)
	if others.is_empty():
		return ""
	if game.node_state(trait_id) != GameState.NodeState.CLOSED:
		return BUBBLE_TEXT % join_names(_names(game, others))
	var held := _held(game, others)
	var names := join_names(_names(game, held))
	var text := BUBBLE_TEXT % names
	if not held.any(func(id: String) -> bool: return _never_shed(game, id)):
		text += SHED_TEXT % names
	return text


## The traits the sheet links to, as groups {"heading", "ids"}: the opposites, and the two
## parents of a fusion.
static func link_groups(game: RefCounted, trait_id: String) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	var others := opposites(game, trait_id)
	if not others.is_empty():
		groups.append({"heading": OPPOSITES_HEADING, "ids": others})
	var parents := fusion_parents(game, trait_id)
	if not parents.is_empty():
		groups.append({"heading": PARENTS_HEADING, "ids": parents})
	return groups


## The text of a link to the trait: its name and tier.
static func link_text(game: RefCounted, trait_id: String) -> String:
	return LINK_TEXT % [_name(game, trait_id), int(_entry(game, trait_id)["tier"])]


## "A", "A and B", or "A, B and C".
static func join_names(names: Array[String]) -> String:
	if names.size() <= 1:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


static func _held(game: RefCounted, ids: Array[String]) -> Array[String]:
	var held: Array[String] = []
	for id: String in ids:
		if game.unlocked.has(id):
			held.append(id)
	return held


## The seed of life stays, so nothing it closes ever opens again.
static func _never_shed(game: RefCounted, trait_id: String) -> bool:
	return int(_entry(game, trait_id)["tier"]) == TraitCatalog.ROOT_TIER


static func _names(game: RefCounted, ids: Array[String]) -> Array[String]:
	var names: Array[String] = []
	for id: String in ids:
		names.append(_name(game, id))
	return names


static func _name(game: RefCounted, trait_id: String) -> String:
	return _entry(game, trait_id)["name"]


static func _in_tree(game: RefCounted, trait_id: String) -> bool:
	return game.tree.any(func(entry: Dictionary) -> bool: return entry["id"] == trait_id)


static func _entry(game: RefCounted, trait_id: String) -> Dictionary:
	for entry: Dictionary in game.tree:
		if entry["id"] == trait_id:
			return entry
	return {}
