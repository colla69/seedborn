## The beats of the single-beat threads that a choice since the last passage starts: a
## trait evolved or shed, a drift announced or ended in a loss, and a spread or move back
## into a land they had left, which the story would otherwise tell as nothing, or as a new
## land. Each is told once, first in the passage after the choice. So are the moments of
## the species' ties with its rivals, such as a bond formed. It lives beside
## narration.gd, which is at its limit of lines.
##
##   var beats: Array[Dictionary] = MomentBeats.of(narration, game)
extends RefCounted

const Passage := preload("res://src/story/passage.gd")
const TraitDoes := preload("res://src/story/trait_does.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
## The threads of the rivals' ties in data/threads.json, each a list of cases by fact. The
## book keeps the bond's and the turn to competitors, and leaves out the neighbour's.
const NEIGHBOUR_THREAD := "neighbour"
const TIES_THREAD := "ties"
## The thread of kin met again after they evolved, src/game/kin_evolution.gd: one beat per
## kin. Its slots are {rival} and {trait}, the last trait the kin took.
const KIN_THREAD := "kin"
const TIE_THREADS: Array[String] = [NEIGHBOUR_THREAD, TIES_THREAD, KIN_THREAD]
## The thread of the species split in two, src/game/split.gd: one beat when the player
## picks the line to follow. Its slots are {followed}, {parted} and {kin}.
const SPLIT_THREAD := "split"
## The threads narration.gd loads into its _ties, each a list of cases by fact.
const LOADED_THREADS: Array[String] = [NEIGHBOUR_THREAD, TIES_THREAD, KIN_THREAD, SPLIT_THREAD]
const OPENS := "opens"
const HUNTERS := "hunters"
const ANY := "any"


## The caller keeps those that fit beside the choice beat, whose room comes first.
static func of(narration: RefCounted, game: RefCounted) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	for entry: Dictionary in narration.record.slice(narration._record_told):
		if entry["kind"] != narration.RECORD_CHOICE:
			continue
		var thread := {"subject": -1, "next": narration.CLOSE}
		if entry["choice"] == "unlock" and entry.has("id"):
			var evolved := _evolved_beat(narration, game, entry, beats)
			if not evolved.is_empty():
				beats.append(evolved)
		elif entry["choice"] == narration.SHED_THREAD:
			thread["id"] = narration.SHED_THREAD
			thread["slots"] = entry["slots"]
			beats.append(narration._beat(thread, narration._shed[0]))
		elif entry["choice"] == SPLIT_THREAD:
			thread["id"] = SPLIT_THREAD
			thread["slots"] = entry["slots"]
			beats.append(narration._beat(thread, narration._ties[SPLIT_THREAD][0]))
		elif narration.DRIFT_THREADS.has(entry["choice"]):
			thread["id"] = entry["choice"]
			thread["slots"] = entry["slots"]
			beats.append(narration._beat(thread, _drift_case(narration, entry)))
		elif entry.get("returning", false):
			thread["id"] = narration.RETURN_THREAD
			thread["slots"] = {"region": entry["slots"]["region"]}
			beats.append(narration._beat(thread, narration._return[0]))
	beats.append_array(_tie_beats(narration, game))
	return beats


## Puts the tie moments of the beats a full passage left out back in game.ties, so the
## next passage tells them, and a bond or a turn to competitors is not lost.
static func put_back_untold(game: RefCounted, beats: Array[Dictionary], told: Array) -> void:
	for beat: Dictionary in beats:
		if beat["thread"] in TIE_THREADS and not told.has(beat):
			game.ties.put_back(beat["subject"], beat["fact"])


## The beats of the moments of the species' ties with its rivals since the last passage,
## from game.ties (src/game/rival_ties.gd), in TIE_THREADS. Each line is picked with its
## own label, so the lines the rest of the story picks stay as they were.
static func _tie_beats(narration: RefCounted, game: RefCounted) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	for moment: Dictionary in game.ties.take_untold():
		var thread := _tie_thread(narration, moment["fact"])
		var case := _case(narration._ties[thread], moment["fact"])
		var label := "rival_ties:%d:%d:%s" % [moment["turn"], moment["rival"], moment["fact"]]
		var rng := SeedRng.new(SeedRng.derive(game.world_seed, label))
		var line := rng.next_int(case["lines"].size())
		(
			beats
			. append(
				{
					"thread": thread,
					"subject": moment["rival"],
					"beat": narration.BEATS[narration.CLOSE],
					"fact": moment["fact"],
					"slots": moment["slots"],
					"text": narration._filled(case["lines"][line], moment["slots"]),
					"spoken": Passage.say(case["spoken"][line], narration._passage_said),
					"line": line,
				}
			)
		)
	return beats


static func _tie_thread(narration: RefCounted, fact: String) -> String:
	for thread: String in TIE_THREADS:
		if narration._ties[thread].any(func(case: Dictionary) -> bool: return case["fact"] == fact):
			return thread
	push_error("threads.json has no line for the moment: %s" % fact)
	return TIES_THREAD


## The beat of a trait evolved: the trait, what it lets them do, and what it answered, a
## land it opened or hunters it wards off, from UnlockReasons. Its lines take turns, with
## no draw of the seed, so the lines the rest of the story picks stay as they were. Empty
## for a trait with nothing to say it does, and for one they no longer have, such as a trait
## shed in the same turn: its shed is the moment, not the trait it took away.
static func _evolved_beat(
	narration: RefCounted, game: RefCounted, entry: Dictionary, picked: Array[Dictionary]
) -> Dictionary:
	var does := TraitDoes.of(game, entry["id"])
	if does.is_empty() or not game.unlocked.has(entry["id"]):
		return {}
	var slots := {"species": game.species_name, "trait": entry["slots"]["trait"]}
	slots["trait_does"] = does
	var why: Dictionary = entry.get("why", {})
	var fact := ANY
	if why.has("opens"):
		fact = OPENS
		slots["region"] = why["opens_name"]
	elif why.has("hunters") and game.predators.has(why["hunters"]):
		fact = HUNTERS
		var hunter: String = game.predator_kinds[game.predators[why["hunters"]]["kind"]]["name"]
		slots["predators"] = "%ss" % hunter.to_lower()
	var case := _case(narration._evolved, fact)
	var told: Array = (narration.record + picked).filter(
		func(beat: Dictionary) -> bool: return beat.get("thread", "") == narration.EVOLVED_THREAD
	)
	var line: int = told.size() % case["lines"].size()
	return {
		"thread": narration.EVOLVED_THREAD,
		"subject": -1,
		"beat": narration.BEATS[narration.CLOSE],
		"fact": fact,
		"slots": slots,
		"text": narration._filled(case["lines"][line], slots),
		"spoken": Passage.say(case["spoken"][line], narration._passage_said),
		"line": line,
	}


## Tells the evolved beat in its line of the ANY case, which leaves out the land it opened.
## Its slots keep the land, so the beat that tells the land opened stays linked to it.
static func tell_as_any(narration: RefCounted, beat: Dictionary) -> void:
	var case := _case(narration._evolved, ANY)
	var line: int = beat["line"] % case["lines"].size()
	var spoken: String = case["spoken"][line]
	Passage.say(spoken, narration._passage_said)
	beat["fact"] = ANY
	beat["line"] = line
	beat["text"] = narration._filled(case["lines"][line], beat["slots"])
	beat["spoken"] = spoken


static func _case(cases: Array, fact: String) -> Dictionary:
	for case: Dictionary in cases:
		if case["fact"] == fact:
			return case
	return cases.back()


## The case of the drift's part, or of any part for a trait that has none of its own.
static func _drift_case(narration: RefCounted, entry: Dictionary) -> Dictionary:
	var any: Dictionary = {}
	for case: Dictionary in narration._drift[entry["choice"]]:
		if case["fact"] == entry.get("part", ""):
			return case
		if case["fact"] == narration.ANY_PART:
			any = case
	return any
