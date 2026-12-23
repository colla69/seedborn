## The eight stats of a species, from data/stats.json, and how traits change them. A
## trait's "stats" maps stat ids to its own change. A generated trait gets them from its
## part and its material in data/trait_words.json: the part's "up" stat rises by the tier
## plus one, the material's "up" stat by one, and the part's "down" stat falls by the tier
## plus one. A higher tier softens its parent: it gets back half of each of the parent's
## falls, rounded up. A species starts at BASE in each stat and adds the changes of its traits.
##
##   var stats := TraitStats.of(game.species_traits())  # {"fertility": 7, ...}
##   TraitStats.label(entry["stats"])  # "TGH+3 SPD−2"
extends RefCounted

const PATH := "res://data/stats.json"
const BASE := 5
const FLOOR := 0
const FIELD := "stats"
## The real minus sign, so a fall reads as wide as a rise.
const MINUS := "−"
## Every situation a stat counts in, each with its weight in data/stats.json.
const SITUATIONS: Array[String] = [
	"growth", "attack", "defence", "predator", "event", "spread", "move"
]
const WEIGHTS := "weights"
const LIGHTEST := 1
const HEAVIEST := 3

## The shipped stats, loaded once.
static var _stats: Array = []
static var _ids: Array[String] = []
## Situation → {stat id: its weight there}.
static var _weights: Dictionary = {}


## The stats of data/stats.json in their order, each {"id", "name", "short", "color",
## "icon", "line", "weights"}. "icon" is a file name in assets/icons. "line" says what the
## stat does, for the Species sheet. "weights" maps each of
## SITUATIONS to how much the stat counts there, from LIGHTEST to HEAVIEST.
static func all() -> Array:
	if _stats.is_empty():
		_stats = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _stats


## The weight of the stat with id in situation, such as "growth".
static func weight_in(id: String, situation: String) -> int:
	return weights_for(situation).get(id, LIGHTEST)


## Stat id → its weight in situation, in the order of the stats. Read-only.
static func weights_for(situation: String) -> Dictionary:
	if not _weights.has(situation):
		var weights := {}
		for stat: Dictionary in all():
			weights[stat["id"]] = int(stat[WEIGHTS][situation])
		weights.make_read_only()
		_weights[situation] = weights
	return _weights[situation]


## The situations of SITUATIONS where stat weighs HEAVIEST, in that order.
static func weighs_most(stat: Dictionary) -> Array[String]:
	var found: Array[String] = []
	for situation: String in SITUATIONS:
		if int(stat[WEIGHTS][situation]) == HEAVIEST:
			found.append(situation)
	return found


## The ids of all(), in its order. Read-only.
static func ids() -> Array[String]:
	if _ids.is_empty():
		for stat: Dictionary in all():
			_ids.append(stat["id"])
		_ids.make_read_only()
	return _ids


## The changes of a trait of part and material at tier, by the rule at the top. An empty
## material gives no material change. Stats that end at zero are left out.
static func changes(part: Dictionary, material: Dictionary, tier: int) -> Dictionary:
	var step := tier + 1
	var raw := {}
	raw[part["up"]] = step
	if not material.is_empty():
		raw[material["up"]] = raw.get(material["up"], 0) + 1
	if part.has("down"):
		raw[part["down"]] = raw.get(part["down"], 0) - step
	return _ordered(raw)


## own plus the give-back of a child whose parent has the changes parent: half of each of
## the parent's falls, rounded up, on the same stat. "Ways out of a bad trade" in
## research/concept.md.
static func softened(own: Dictionary, parent: Dictionary) -> Dictionary:
	var raw := own.duplicate()
	for id: String in parent:
		var fall := -int(parent[id])
		if fall > 0:
			raw[id] = int(raw.get(id, 0)) + ceili(fall / 2.0)
	return _ordered(raw)


## The changes in the order of the stats, without those that end at zero.
static func _ordered(raw: Dictionary) -> Dictionary:
	var ordered := {}
	for id: String in ids():
		if raw.get(id, 0) != 0:
			ordered[id] = raw[id]
	return ordered


## Each stat of a species with traits: BASE plus every trait's change, never below FLOOR.
## Works for the species and for a rival alike, given their traits as tree entries.
static func of(traits: Array) -> Dictionary:
	var totals := {}
	for id: String in ids():
		totals[id] = BASE
	for entry: Dictionary in traits:
		var own: Dictionary = entry.get(FIELD, {})
		for id: String in own:
			totals[id] += int(own[id])
	for id: String in totals:
		totals[id] = maxi(totals[id], FLOOR)
	return totals


## The changes as short text, rises first, then falls, each in the order of the stats:
## "TGH+3 SPD−2", with no space inside a change so three of them fit one line of a tree
## node. Empty when there are none.
static func label(own: Dictionary) -> String:
	var rises: Array[String] = []
	var falls: Array[String] = []
	for stat: Dictionary in all():
		var change := int(own.get(stat["id"], 0))
		if change > 0:
			rises.append("%s+%d" % [stat["short"], change])
		elif change < 0:
			falls.append("%s%s%d" % [stat["short"], MINUS, -change])
	rises.append_array(falls)
	return " ".join(rises)
