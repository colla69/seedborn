## The book tells each happening once (issue #574, research/concept.md, 23 Dec 2026). It
## reads the narration's record and the book's thread instances, and returns what the book
## leaves out:
## - a trait is told gained only the first time, and lost only when that loss is its last
##   entry, so the species does not have it now;
## - a kind of hunter, by its name, gets each of its beats once, and "both stayed" never;
## - an event the species sat out is told in full the first time of its kind. A later one
##   is told in one sentence at its end, from "event_again" of data/book.json, or not at
##   all when it ended as the last one told of its kind, or has not ended yet. An event
##   they fled from or died of is always told in full.
## kept_names() then picks the at most MAX_NAMES traits a sentence names.
##
##   var once := BookOnce.plan(narration.record, instances)
##   if once["skip"].has(index): ...
extends RefCounted

const Narration := preload("res://src/story/narration.gd")

const MAX_NAMES := 3
const EVENT_THREAD := "planet_event"
const PREDATOR_THREAD := "predator"
## The close of a hunter thread in which nothing happened: "both stayed".
const NOTHING_HAPPENED := "predator_met"
const UNLOCK := "unlock"
const LOSS_CHOICES: Array[String] = ["shed", Narration.DRIFT_THREAD]


## {"skip": record indices left out, "again": record indices of the event closes told in
## one "event_again" sentence, "lost_told": names of the traits whose loss is told,
## "opens_land": names of the traits whose first unlock opened a land}. An instance of an
## event left out whole gets "dropped", and one told again gets "again". instances are
## the book's, each {"thread", "slots", "beats", "open", "peak", "close", "answer"}, and
## record is the narration's.
static func plan(record: Array[Dictionary], instances: Array[Dictionary]) -> Dictionary:
	var once := {"skip": {}, "again": {}, "lost_told": {}, "opens_land": {}}
	_plan_traits(once, record)
	_plan_hunters(once, record, instances)
	_plan_events(once, record, instances)
	return once


## Plans, into the book's plan, a later event of a kind told before: one sentence at its
## close, from "event_again", in place of its warning, answer and strike.
static func plan_event_again(
	book_plan: Dictionary, instance: Dictionary, record: Array[Dictionary]
) -> void:
	var close: int = instance["close"]
	var slots := {"event": instance["slots"]["event"], "where": instance["slots"]["where"]}
	var fact: String = record[close]["fact"]
	book_plan["texts"][close] = {"list": "event_again", "key": fact, "slots": slots}
	# The one sentence tells the whole event: it opens and ends it.
	book_plan["marks"][close] = {
		"event_open": instance["subject"],
		"event_end": instance["subject"],
		"lead": {"key": "event", "slots": {"event": slots["event"]}},
		"again_event": slots["event"],
	}
	instance["end"] = close


## Of traits, in the order they were gained, the at most MAX_NAMES a sentence names:
## first those whose loss the book tells later, then those that opened a land, then the
## earliest.
static func kept_names(traits: Array, once: Dictionary) -> Array:
	if traits.size() <= MAX_NAMES:
		return traits.duplicate()
	var ranked: Array = traits.duplicate()
	ranked.sort_custom(
		func(a: String, b: String) -> bool:
			var rank_a := _rank(a, once)
			var rank_b := _rank(b, once)
			if rank_a != rank_b:
				return rank_a < rank_b
			return traits.find(a) < traits.find(b)
	)
	var kept: Array = ranked.slice(0, MAX_NAMES)
	return traits.filter(func(name: String) -> bool: return kept.has(name))


static func _rank(trait_name: String, once: Dictionary) -> int:
	if once["lost_told"].has(trait_name):
		return 0
	if once["opens_land"].has(trait_name):
		return 1
	return 2


static func _plan_traits(once: Dictionary, record: Array[Dictionary]) -> void:
	var last := {}
	var gained := {}
	for index: int in record.size():
		var entry: Dictionary = record[index]
		if entry["kind"] != Narration.RECORD_CHOICE:
			continue
		var choice: String = entry["choice"]
		if choice != UNLOCK and not LOSS_CHOICES.has(choice):
			continue
		var trait_name: String = entry["slots"]["trait"]
		if choice == UNLOCK and not gained.has(trait_name):
			gained[trait_name] = true
			if not str(entry["slots"].get("lands", "")).is_empty():
				once["opens_land"][trait_name] = true
		else:
			once["skip"][index] = true
		last[trait_name] = index
	for trait_name: String in last:
		var index: int = last[trait_name]
		var entry: Dictionary = record[index]
		if entry["choice"] != UNLOCK and gained.has(trait_name):
			once["skip"].erase(index)
			once["lost_told"][trait_name] = true


## Each beat of a hunter thread once per kind of hunter, counted only on threads the book
## tells past their open, and never the close in which nothing happened.
static func _plan_hunters(
	once: Dictionary, record: Array[Dictionary], instances: Array[Dictionary]
) -> void:
	var finished := {}
	for instance: Dictionary in instances:
		if instance["thread"] == PREDATOR_THREAD:
			for index: int in instance["beats"]:
				finished[index] = instance["peak"] >= 0 or instance["close"] >= 0
	var told := {}
	for index: int in record.size():
		if not finished.has(index):
			continue
		var entry: Dictionary = record[index]
		if entry["beat"] == "close" and entry["fact"] == NOTHING_HAPPENED:
			once["skip"][index] = true
			continue
		if not finished[index]:
			continue
		var key := "%s|%s" % [entry["beat"], entry["slots"].get("predators", "")]
		if told.has(key):
			once["skip"][index] = true
		told[key] = true


static func _plan_events(
	once: Dictionary, record: Array[Dictionary], instances: Array[Dictionary]
) -> void:
	var died_on := _died_on(record)
	## Event name → the fact of the end of the last one of its kind the book told.
	var last_end := {}
	for instance: Dictionary in instances:
		if instance["thread"] != EVENT_THREAD or instance["open"] < 0:
			continue
		var end: int = instance["close"] if instance["close"] >= 0 else instance["peak"]
		if end < 0:
			continue
		var kind: String = instance["slots"]["event"]
		var fled: bool = (
			instance["answer"] >= 0
			and Narration.FLEE_CHOICES.has(record[instance["answer"]]["choice"])
		)
		var died_of: bool = (
			died_on >= record[instance["open"]]["turn"]
			and (instance["close"] < 0 or died_on <= record[instance["close"]]["turn"])
		)
		var fact: String = record[end]["fact"]
		if not last_end.has(kind) or fled or died_of:
			last_end[kind] = fact
			continue
		var told_again: bool = instance["close"] >= 0 and fact != last_end[kind]
		for index: int in instance["beats"]:
			if not told_again or index != instance["close"]:
				once["skip"][index] = true
		if instance["answer"] >= 0:
			once["skip"][instance["answer"]] = true
		if told_again:
			once["again"][instance["close"]] = true
			instance["again"] = true
			last_end[kind] = fact
		else:
			instance["dropped"] = true


## The turn of the end beat that told the species died out, or -1.
static func _died_on(record: Array[Dictionary]) -> int:
	for entry: Dictionary in record:
		if entry.get("thread", "") == Narration.END_THREAD:
			return entry["turn"]
	return -1
