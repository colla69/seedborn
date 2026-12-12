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
## leads. A trait evolved or drifting, an event that arrives or ends, a fight that ends, new
## land reached, a rival or a predator met, numbers that rose or fell. Any other is QUIET.
const WEIGHTS := {
	"evolved": 0,
	"shed": 0,
	"drift_warn": 0,
	"drift": 0,
	"drift_held": 0,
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
	"first_life/peak": 3,
	"first_life/close": 3,
	"predator/open": 4,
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
## few of them, so what changed goes before a quiet line.
static func threads_by_weight(
	narration: RefCounted, threads: Array[Dictionary]
) -> Array[Dictionary]:
	var ordered: Array[Dictionary] = []
	for weight: int in QUIET + 1:
		for thread: Dictionary in threads:
			var beat: String = narration.BEATS[mini(thread["next"], narration.CLOSE)]
			if weight_of({"thread": thread["id"], "beat": beat}) == weight:
				ordered.append(thread)
	return ordered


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
