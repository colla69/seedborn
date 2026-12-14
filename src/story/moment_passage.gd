## Tells the beats picked for one passage as one moment, cause and effect, like a written
## book and not a stack of thread lines (issue #266): the lead moment first, then the beats
## it led to, each in its "follows" form when its case in data/threads.json has one, then at
## most one hook. A passage with no {species} in its lines names the species once, in place
## of its first "they". Only the written form changes: the spoken form keeps its recorded
## lines and names nothing. It lives beside narration.gd, which is at its limit of lines.
##
##   var told: Array[Dictionary] = MomentPassage.told(narration, game, beats)
extends RefCounted

const Passage := preload("res://src/story/passage.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const WANT := "want"
## The thread of a trait evolved, as narration.gd names it; that file preloads this one.
const EVOLVED := "evolved"
## The facts a trait evolved leads to, by the slot they share with it and their thread.
## These are the only causes the game holds (UnlockReasons): the land the trait opened,
## opened or held, and the predators it wards off. Sharing a land with a storm or a fight
## is no cause, and neither is a land lost or a predator that fed. Only these cases carry
## a "follows" form in data/threads.json.
const CAUSES := {
	"region": {"thread": WANT, "facts": ["region_opened", "region_held"]},
	"predators": {"thread": "predator", "facts": ["predator_warded"]},
}
## The weight of a beat's moment, by "<thread>/<beat>" or else by "<thread>": the lowest
## leads. A trait evolved or drifting, the species split in two, an event that arrives or
## ends, a fight that ends, new land reached, a rival or a predator met, numbers that rose
## or fell. Any other is QUIET.
const WEIGHTS := {
	"evolved": 0,
	"shed": 0,
	"split": 0,
	"drift_warn": 0,
	"drift": 0,
	"drift_held": 0,
	"planet_event/build": 2,
	"planet_event/peak": 1,
	"planet_event/close": 1,
	"rival/open": 2,
	"rival/peak": 2,
	"rival/close": 2,
	"ties": 2,
	"neighbour": 3,
	"new_ground": 3,
	"return": 3,
	"wide_range": 3,
	"want/peak": 3,
	"want/close": 3,
	"first_life/open": 0,
	"first_life/peak": 3,
	"first_life/close": 3,
	"predator/open": 4,
	"predator/build": QUIET,
	"predator": 5,
	"numbers": 5,
	"thriving": 5,
	"thin_ground": 5,
	"trait_payoff": 5,
	"generations": 5,
}
const QUIET := 6
## The beat a hook is told as. No thread lists it in its "book", so the book leaves it out.
const HOOK := "hook"
const THEY := "\\b([Tt])hey\\b"
## A beat whose text the passage changed keeps its own line here, for the book.
const ALONE := "alone"
## A record entry's text as its passage told it, when that differs from its own line.
const TOLD := "told"
## A passage holds one or two sentences, plus a third only when a new thread opens: the new
## thread takes it, so it is always told (13 Dec 2026). Such a passage runs to about 35
## words. A second new thread that finds no room waits for the next passage.
const OPENING_LINES := 3
const OPENING_CHARS := 270
## The passages an open thread may go untold before it goes first.
const LONG_WAIT := 4
## The weight of a thread that waited long: that of new land reached, so it goes before the
## quiet threads but not before an event, whose build tells what the player chose.
const LONG_WAIT_WEIGHT := 3


## The beats in the order they are told, with their written forms as the passage tells
## them. A beat whose text changed keeps its own line in ALONE, for the book.
static func told(
	narration: RefCounted, game: RefCounted, beats: Array[Dictionary]
) -> Array[Dictionary]:
	var ordered := _ordered(narration, beats)
	_tell_opened_land_once(narration, ordered)
	for index: int in range(1, ordered.size()):
		if not is_linked(ordered[0], ordered[index]):
			break
		_follow(narration, ordered[index])
	var hook := _hook(narration, ordered)
	if not hook.is_empty() and narration._fits(ordered, hook):
		ordered.append(hook)
	_name_species(ordered, game.species_name)
	return ordered


## Gives a record entry its own line in "text", as the book tells it, and the passage's
## form in TOLD.
static func keep_own_line(entry: Dictionary) -> void:
	if entry.has(ALONE):
		entry[TOLD] = entry["text"]
		entry["text"] = entry[ALONE]
		entry.erase(ALONE)


## The beats by weight, the lead first, in the order picked within one weight, but with the
## beats linked to the lead right after it: a cause opener points at the beat before it.
## A choice the game hands the player stays last: it is the passage's question.
static func _ordered(narration: RefCounted, beats: Array[Dictionary]) -> Array[Dictionary]:
	var by_weight: Array[Dictionary] = []
	for weight: int in QUIET + 1:
		for beat: Dictionary in beats:
			if not _is_choice(narration, beat) and weight_of(beat) == weight:
				by_weight.append(beat)
	var ordered: Array[Dictionary] = by_weight.slice(0, 1)
	for linked: bool in [true, false]:
		for beat: Dictionary in by_weight.slice(1):
			if is_linked(by_weight[0], beat) == linked:
				ordered.append(beat)
	ordered.append_array(
		beats.filter(func(beat: Dictionary) -> bool: return _is_choice(narration, beat))
	)
	return ordered


## The open threads by the weight of their next beat, the most important first and the
## oldest first within one weight: a passage of two sentences (12 Dec 2026) has room for
## few of them, so what changed goes before a quiet line. A thread is weighed by the beat
## due now, not the one it waits on: a rival's fight is its peak, told in place of a build.
## A thread untold for LONG_WAIT passages takes LONG_WAIT_WEIGHT, so a quiet one still
## reaches its end when a trait evolves in nearly every passage, as on seed 10.
static func threads_by_weight(
	narration: RefCounted, threads: Array[Dictionary], game: RefCounted
) -> Array[Dictionary]:
	var weights: Array[int] = []
	for thread: Dictionary in threads:
		var due: Dictionary = narration._due(thread, game)
		var beat: String = narration.BEATS[mini(due.get("index", thread["next"]), narration.CLOSE)]
		var told_at: int = thread.get("told_at", thread.get("opened_at", narration._passages))
		var waits_long: bool = narration._passages - told_at >= LONG_WAIT
		var weight := weight_of({"thread": thread["id"], "beat": beat})
		weights.append(mini(weight, LONG_WAIT_WEIGHT) if waits_long else weight)
	var ordered: Array[Dictionary] = []
	for weight: int in QUIET + 1:
		for index: int in threads.size():
			if weights[index] == weight:
				ordered.append(threads[index])
	return ordered


## The beats the choices since the last passage start, less the traits evolved that give up
## their sentence to an open thread untold for LONG_WAIT passages (13 Dec 2026). A trait
## evolves in nearly every passage late in a game, and new threads open in the third
## sentence, so without this a running thread could wait to the end, as on seed 12. The
## trait is not lost: the tree and the History show it.
static func yielding_to_long_waits(
	narration: RefCounted, game: RefCounted, returns: Array[Dictionary], reserved: Array
) -> Array[Dictionary]:
	var waiting := 0
	for thread: Dictionary in narration._open:
		var told_at: int = thread.get("told_at", thread.get("opened_at", narration._passages))
		if (
			narration._passages - told_at >= LONG_WAIT
			and not narration._due(thread, game).is_empty()
		):
			waiting += 1
	if waiting == 0:
		return returns
	var kept: Array[Dictionary] = returns.duplicate()
	for index: int in range(kept.size() - 1, -1, -1):
		var room: int = narration.MAX_LINES - narration._sentences(kept + reserved)
		if room >= waiting:
			break
		if kept[index]["thread"] == EVOLVED:
			kept.remove_at(index)
	return kept


## The kinds of thread in the order they open, by the weight of their open beat and in
## data/threads.json's order within one weight: a passage has room for few new threads, so
## the first life and numbers that fell go before a land they cannot reach.
static func kinds_by_weight(kinds: Array[String]) -> Array[String]:
	var ordered: Array[String] = []
	for weight: int in QUIET + 1:
		for id: String in kinds:
			if weight_of({"thread": id, "beat": "open"}) == weight:
				ordered.append(id)
	return ordered


## Whether the opening beat of a new thread fits the passage, with the one more sentence a
## new thread may take. A passage that hands the player a choice has opened its new thread,
## and keeps to two sentences beside the answers.
static func fits_opening(
	narration: RefCounted, passage: Array[Dictionary], beat: Dictionary
) -> bool:
	if passage.any(func(other: Dictionary) -> bool: return _is_choice(narration, other)):
		return narration._fits(passage, beat)
	var beats: Array = passage + [beat]
	var fits: bool = (
		not str(beat["spoken"]).is_empty() and narration._sentences(beats) <= OPENING_LINES
	)
	for form: String in narration.FORMS:
		fits = fits and narration._joined(beats, form).length() <= OPENING_CHARS
	return fits


static func weight_of(beat: Dictionary) -> int:
	var by_beat := "%s/%s" % [beat["thread"], beat["beat"]]
	return WEIGHTS.get(by_beat, WEIGHTS.get(beat["thread"], QUIET))


static func _is_choice(narration: RefCounted, beat: Dictionary) -> bool:
	return [narration.CHOICE_FACT, narration.RIVAL_CHOICE_FACT].has(beat["fact"])


## Whether the game links the beat to the lead as its effect: the lead is a trait evolved,
## and the beat tells the land it opened as opened or held, or the predators it wards off
## as warded. Most "follows" forms open with a cause, such as "Because of it,", so any
## other beat keeps its own line.
static func is_linked(lead: Dictionary, beat: Dictionary) -> bool:
	if lead["thread"] != EVOLVED:
		return false
	for slot: String in CAUSES:
		var value: String = lead["slots"].get(slot, "")
		var cause: Dictionary = CAUSES[slot]
		if (
			not value.is_empty()
			and beat["thread"] == cause["thread"]
			and cause["facts"].has(beat["fact"])
			and beat["slots"].get(slot, "") == value
		):
			return true
	return false


## When the trait evolved opens a land whose own peak is in the passage, the trait is told
## without the land, and the peak tells it as the trait's effect: no fact is told twice.
static func _tell_opened_land_once(narration: RefCounted, beats: Array[Dictionary]) -> void:
	for evolved: Dictionary in beats:
		if evolved["thread"] != narration.EVOLVED_THREAD or evolved["fact"] != MomentBeats.OPENS:
			continue
		var land: String = evolved["slots"]["region"]
		var peaks := beats.filter(
			func(beat: Dictionary) -> bool:
				return (
					beat["thread"] == WANT
					and beat["beat"] == "peak"
					and beat["slots"].get("region", "") == land
				)
		)
		if not peaks.is_empty():
			MomentBeats.tell_as_any(narration, evolved)


## Tells the beat in its "follows" form, when its case has one and the beat tells the case's
## line, not its "again" line.
static func _follow(narration: RefCounted, beat: Dictionary) -> void:
	for case: Dictionary in _cases_of(narration, beat):
		if not case.has("follows") or case["fact"] != beat["fact"]:
			continue
		var line: int = beat["line"]
		if narration._filled(case["lines"][line], beat["slots"]) != beat["text"]:
			continue
		beat[ALONE] = beat["text"]
		beat["text"] = narration._filled(case["follows"][line], beat["slots"])
		return


static func _cases_of(narration: RefCounted, beat: Dictionary) -> Array:
	if beat["thread"] == narration.RETURN_THREAD:
		return narration._return
	var kind: Dictionary = narration._kinds.get(beat["thread"], {})
	return kind.get("beats", {}).get(beat["beat"], [])


## The hook of the newest thread the passage opened that has one, or empty. A passage that
## hands the player a choice ends on it, and has no hook. The hooks of a thread take turns.
static func _hook(narration: RefCounted, beats: Array[Dictionary]) -> Dictionary:
	if beats.any(func(beat: Dictionary) -> bool: return _is_choice(narration, beat)):
		return {}
	for index: int in range(beats.size() - 1, -1, -1):
		var opened: Dictionary = beats[index]
		var kind: Dictionary = narration._kinds.get(opened["thread"], {})
		if opened["beat"] != "open" or not kind.has(HOOK):
			continue
		var told_before: Array = narration.record.filter(
			func(entry: Dictionary) -> bool:
				return entry.get("thread", "") == opened["thread"] and entry["beat"] == HOOK
		)
		var hook: Dictionary = kind[HOOK]
		var line: int = told_before.size() % hook["lines"].size()
		var spoken: String = hook["spoken"][line]
		var said := Passage.say(spoken, narration._passage_said)
		return {
			"thread": opened["thread"],
			"subject": opened["subject"],
			"beat": HOOK,
			"fact": HOOK,
			"slots": opened["slots"],
			"text": narration._filled(hook["lines"][line], opened["slots"]),
			"spoken": said,
			"line": line,
		}
	return {}


## Names the species in the first "they" of the passage that means them, unless a line
## names it already.
static func _name_species(beats: Array[Dictionary], species: String) -> void:
	if (
		species.is_empty()
		or beats.any(func(beat: Dictionary) -> bool: return beat["text"].contains(species))
	):
		return
	for beat: Dictionary in beats:
		var found := _their_they(beat)
		if found == null:
			continue
		var the := "The" if found.get_string(1) == "T" else "the"
		beat[ALONE] = beat.get(ALONE, beat["text"])
		var text: String = beat["text"]
		beat["text"] = (
			text.left(found.get_start()) + "%s %s" % [the, species] + text.substr(found.get_end())
		)
		return


## The first "they" of the beat that means the species, or null. A "they" after the
## predators in its sentence means them: "The cinder maws were still out there, and they
## were still hungry."
static func _their_they(beat: Dictionary) -> RegExMatch:
	var predators: String = beat["slots"].get("predators", "")
	var text: String = beat["text"]
	for found: RegExMatch in RegEx.create_from_string(THEY).search_all(text):
		var sentence_start := text.rfind(". ", found.get_start()) + 1
		var before := text.substr(sentence_start, found.get_start() - sentence_start)
		if predators.is_empty() or not before.contains(predators):
			return found
	return null
