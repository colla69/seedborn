## The narrator's story threads. A thread follows one subject, a planet event, a region or
## the species, through four beats: open, build, peak, close. Each turn tell() first moves
## the open threads on by one beat, oldest first, then opens new ones, within the phone's
## limit of MAX_LINES lines and MAX_CHARS characters. A turn with no beat tells a quiet
## line, so every turn has something to say. Every line has a written form, "text", which
## names regions and events, and a spoken form, "spoken", for the voice, which names none.
## The threads and their lines are in data/threads.json; the facts they name are the FACTS
## below, read from the game state.
## Plain data, no nodes: the lines are picked with the seed, so the same seed and the same
## choices give the same story. The record keeps every beat told and every choice noted,
## oldest first, for the book (src/story/book.gd).
##
##   var narration := Narration.create(game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS)
##   game.end_turn()
##   var beats := narration.tell(game)
##   print(Narration.text_of(beats), " / ", Narration.spoken_of(beats))
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const DEFAULT_PATH := "res://data/threads.json"
const BEATS: Array[String] = ["open", "build", "peak", "close"]
const OPEN := 0
const BUILD := 1
const CLOSE := 3
## The limit of sentences in a turn. Every line is one sentence, but a choice's may be two.
const MAX_LINES := 3
const MAX_CHARS := 240
const EVENT := "event"
const REGION := "region"
const SPECIES := "species"
## The thread of the species' end, which closes every other thread.
const END_THREAD := "end"
## The thread of a turn where no other thread has a beat. It has a single beat.
const QUIET_THREAD := "quiet"
## The thread of a spread or move back into a land the species left. It has a single beat,
## told first on the turn after the choice.
const RETURN_THREAD := "return"
const RETURN_FACT := "returned"
## The two forms of every beat, each held to the phone's limits.
const FORMS: Array[String] = ["text", "spoken"]
## The choices that take the species into a region, noted with {"region"} and "held".
const MOVE_CHOICES: Array[String] = ["spread", "move"]
## The choices that leave the event's land, noted with {"where"}, such as "the Plains".
const FLEE_CHOICES: Array[String] = ["flee", "flee_nearby"]
## The facts of the kept beats that tell the species gone from the event's land {where}.
## The build beat event_fled says it too, but only after a flee, which counts already.
const GONE_FACTS: Array[String] = ["event_struck_fled"]
## The kinds of record entries.
const RECORD_ARRIVAL := "arrival"
const RECORD_BEAT := "beat"
const RECORD_CHOICE := "choice"
## The facts a line may state, each true or false for one thread's subject:
## - event_announced: the event is announced and still to come, and it hits the whole
##   planet or a region the species holds;
## - event_coming: the event is still to come;
## - event_struck: the event has started;
## - event_survived: the event is over and the species holds a region it hit;
## - event_over: the event is over;
## - event_fled / event_stayed: the player answered the event's choice with Flee / Stay,
##   and the event is still to come; after Flee the species holds none of the regions it
##   hits, after Stay some;
## - event_struck_fled / event_struck_stayed: the event has started, after that answer,
##   with the same rule on its regions;
## - event_over_fled: the event is over, the player had answered with Flee, and the
##   species holds none of the regions it hit;
## - event_over_returned: the event is over, the player had answered with Flee, and the
##   species holds a region it hit again, so its close must not say they never left;
## - region_new_kind: the species holds the region, and held no region of its biome before;
## - region_thriving: the species holds the region, fits it well enough to grow, and has
##   THRIVING or more there, after fewer than THRIVING at the last turn;
## - region_came_to_fit: the species holds the region and fits it well enough to grow, and
##   with no event counted it fits it better than at the last turn: a trait paid off;
## - region_barely_fits: the species holds the region, fits it less than well enough to
##   grow, and has fewer there than at the last turn;
## - region_grew / region_shrank: the species holds the region, with more / fewer there
##   than at the last turn;
## - region_few: the species holds the region, with fewer than FEW there;
## - region_held: the species holds the region;
## - region_lost: the species holds the region no more;
## - species_widest: the species holds more regions than ever before, and has passed one
##   of the WIDE marks for the first time;
## - species_spread / species_receded / species_steady: the species holds more / fewer /
##   as many regions as at the last turn, and at least one;
## - species_alive: the species holds a region;
## - species_gone: the species holds no region at all;
## - quiet: no other thread has a beat this turn, and the player made no choice in it;
## - quiet_after_choice: no other thread has a beat this turn, but the player spread,
##   moved or unlocked a trait in it;
## - returned: the player spread or moved back into a land the story had told them gone
##   from, by a flee or a gone beat.
const FACTS: Array[String] = [
	"event_announced",
	"event_coming",
	"event_struck",
	"event_survived",
	"event_over",
	"event_fled",
	"event_stayed",
	"event_struck_fled",
	"event_struck_stayed",
	"event_over_fled",
	"event_over_returned",
	"region_new_kind",
	"region_thriving",
	"region_came_to_fit",
	"region_barely_fits",
	"region_grew",
	"region_shrank",
	"region_few",
	"region_held",
	"region_lost",
	"species_widest",
	"species_spread",
	"species_receded",
	"species_steady",
	"species_alive",
	"species_gone",
	"quiet",
	"quiet_after_choice",
	RETURN_FACT,
]
const QUIET_FACT := "quiet"
const QUIET_AFTER_CHOICE_FACT := "quiet_after_choice"
const FEW := 5
const THRIVING := 60
## The counts of regions held at which the species' range is worth a thread. Every new
## record would open it again each time it closed.
const WIDE: Array[int] = [3, 6, 10, 15]
## The fact of the opening beat that hands the player an event's choice.
const CHOICE_FACT := "event_choice"
const SENTENCE_END := "[.!?](\\s|$)"
## What region_of() gives for a beat that is not about one region.
const NO_REGION := -1

## What the game told and the player chose, oldest first. Each entry has "kind", one of
## the RECORD_ constants, and "turn". An arrival, always first, has "region", the start
## region's name. A beat holds the fields tell() returns, its turn the one that ended. A
## choice has "choice" and "slots", as note_choice() got them.
var record: Array[Dictionary] = []
## Thread id → its entry in data/threads.json.
var _kinds: Dictionary = {}
## The ids of _kinds in file order, the order new threads open in.
var _kind_order: Array[String] = []
var _end: Array = []
var _quiet: Array = []
var _return: Array = []
## The {where} of the lands the story last told them gone from, such as "the Plains".
var _left: Dictionary = {}
## The open threads, oldest first: {"id", "subject", "next" (index in BEATS), "slots"}.
var _open: Array[Dictionary] = []
## "<thread>:<slots>" of every thread opened so far, for the threads marked "once". It
## keys on the names told, not the subject: two regions of one biome share a name, and
## the reader cannot tell them apart.
var _ever_opened: Dictionary = {}
var _rng: SeedRng
## Population per region at the last tell().
var _before: Dictionary = {}
## Biomes of every region the species has held, at the last tell().
var _biomes_held: Dictionary = {}
## The species' fit per region with no event counted, at the last tell().
var _fit_before: Dictionary = {}
## The most regions the species has held at once, up to the last tell().
var _most_regions := 0
var _region_names: Dictionary = {}
var _growth_fit: int
var _announce_turns: int
var _ended := false
## Whether tell() has run before: the first run is new_game()'s opening tell.
var _has_told := false
## The id of the event thread that opens with a choice, the one with "choice" in
## data/threads.json.
var _choice_kind := ""
## "<thread>/<beat>/<fact>" → indices of the lines told since the last time all were.
var _used: Dictionary = {}
## The texts of every beat told so far, so a second event of one kind over one land is not
## told in the words of the first.
var _told_texts: Dictionary = {}


## growth_fit and announce_turns are the game's GROWTH_FIT and ANNOUNCE_TURNS.
static func create(
	game: RefCounted, growth_fit: int, announce_turns: int, path: String = DEFAULT_PATH
) -> RefCounted:
	var narration: RefCounted = load("res://src/story/narration.gd").new()
	narration._load(path)
	narration._rng = SeedRng.new(SeedRng.derive(game.world_seed, "narration"))
	narration._growth_fit = growth_fit
	narration._announce_turns = announce_turns
	var biome_names := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		biome_names[biome["id"]] = biome["name"]
	for region: Dictionary in game.region_map.regions:
		narration._region_names[region["id"]] = biome_names.get(region["biome"], region["biome"])
	for region_id: int in game.populations:
		var arrival := {"kind": RECORD_ARRIVAL, "turn": game.turn}
		arrival["region"] = narration._region_names[region_id]
		narration.record.append(arrival)
	narration._remember(game)
	return narration


## The beats of this turn, in the order they are told: each is {"thread", "subject",
## "beat", "fact", "slots", "text"}, subject an index in game.events for an event thread and a
## region id for a region thread. When game.pending_choice has just opened, its event's
## thread opens with a beat of fact CHOICE_FACT that also has "flee" and "stay", the
## texts of its answers, "flee", "no_flee" and "stay", and whose "spoken" is that of its
## "text" alone. That beat always finds room. Call once after each end_turn().
func tell(game: RefCounted) -> Array[Dictionary]:
	var told := _tell(game)
	for beat: Dictionary in told:
		var entry := beat.duplicate()
		entry["kind"] = RECORD_BEAT
		# What new_game() tells before any turn has ended belongs to the arrival's turn.
		entry["turn"] = maxi(game.turn - 1, record[0]["turn"])
		record.append(entry)
		_told_texts[beat["text"]] = true
		if GONE_FACTS.has(beat["fact"]) and is_in_book(beat["thread"], beat["beat"]):
			_left[beat["slots"]["where"]] = true
	return told


## Adds the player's choice on this turn to the record: choice is "spread", "move",
## "unlock", "flee", "flee_nearby" (a flee into land of the name they left) or "stay",
## slots the names its line may use, {"region"}, {"trait"} or {"event"}, and for a flee
## also {"where"}, the land they left. Call it for a spread or a move before the choice
## changes game.populations: those also note "held", whether the species held a region of
## that name already, and "returning", whether the story told them gone from a land of
## that name since they last went into one, so the book and the turn after tell a return.
func note_choice(game: RefCounted, choice: String, slots: Dictionary) -> void:
	var entry := {"kind": RECORD_CHOICE, "turn": game.turn, "choice": choice, "slots": slots}
	if choice in FLEE_CHOICES:
		_left[slots["where"]] = true
	if choice in MOVE_CHOICES:
		entry["held"] = game.populations.keys().any(
			func(id: int) -> bool: return _region_names[id] == slots["region"]
		)
		entry["returning"] = _left.erase("the %s" % slots["region"])
	record.append(entry)


## Counts where, such as "the Plains", as a land the story told them gone from, so a
## later spread or move into a land of that name is told as a return.
func note_left(where: String) -> void:
	_left[where] = true


func has_ended() -> bool:
	return _ended


## Whether the book keeps the thread's beat: those its "book" lists in data/threads.json,
## or every beat when it has no "book". Small moments, such as a thriving region, list
## none: the turn tells them, but they would push the book past its length.
func is_in_book(thread_id: String, beat: String) -> bool:
	return _kinds.get(thread_id, {}).get("book", BEATS).has(beat)


## The region a beat tells of, the subject of a region thread, or NO_REGION for any
## other beat.
func region_of(beat: Dictionary) -> int:
	if _kinds.get(beat["thread"], {}).get("subject", "") == REGION:
		return beat["subject"]
	return NO_REGION


## Whether a beat starts a new thread in the story: its opening beat, or the single beat
## of the quiet and end threads.
static func starts_thread(beat: Dictionary) -> bool:
	return beat["beat"] == BEATS[OPEN] or beat["thread"] in [QUIET_THREAD, END_THREAD]


func _tell(game: RefCounted) -> Array[Dictionary]:
	var told: Array[Dictionary] = []
	if _ended:
		return told
	if game.populations.is_empty():
		_ended = true
		_open.clear()
		var end_thread := {"id": END_THREAD, "subject": -1, "next": CLOSE, "slots": {}}
		told.append(_beat(end_thread, _end[0]))
		return told
	var returns := _return_beats(game)
	var choice_thread := _choice_thread(game)
	# Told after the open threads' beats, as every new thread is, but its room is kept.
	var reserved: Array[Dictionary] = []
	if not choice_thread.is_empty():
		reserved.append(_choice_beat(choice_thread))
		_silence_clashes(choice_thread)
	for beat: Dictionary in returns:
		if _fits(told + reserved, beat):
			told.append(beat)
	var closed: Array[Dictionary] = []
	for thread: Dictionary in _open.duplicate():
		if _sentences(told + reserved) >= MAX_LINES:
			break
		if _names_a_return(thread, told):
			continue
		var due := _due(thread, game)
		if due.is_empty():
			continue
		var beat := _beat(thread, due["case"], due["index"])
		if not _fits(told + reserved, beat):
			continue
		told.append(beat)
		thread["next"] = due["index"] + 1
		if due["index"] == CLOSE:
			_open.erase(thread)
			closed.append(thread)
	told.append_array(reserved)
	if not choice_thread.is_empty():
		choice_thread["next"] = BUILD
		_open.append(choice_thread)
	_open_new(game, told, closed)
	# The opening tell comes before any time has passed, so it has nothing quiet to say.
	if told.is_empty() and _has_told:
		var quiet_thread := {"id": QUIET_THREAD, "subject": -1, "next": CLOSE, "slots": {}}
		told.append(_beat(quiet_thread, _quiet_case(game)))
	_has_told = true
	_remember(game)
	return told


## A beat for each spread or move of the turn that ended that went back into a land they
## had left: without it the turn told the step back as nothing, or as a new land. The
## caller keeps those that fit beside the choice beat, whose room comes first.
func _return_beats(game: RefCounted) -> Array[Dictionary]:
	var ended_turn: int = game.turn - 1
	var beats: Array[Dictionary] = []
	for entry: Dictionary in record:
		if entry["kind"] != RECORD_CHOICE or entry["turn"] != ended_turn:
			continue
		if not entry.get("returning", false):
			continue
		var thread := {
			"id": RETURN_THREAD,
			"subject": -1,
			"next": CLOSE,
			"slots": {"region": entry["slots"]["region"]}
		}
		beats.append(_beat(thread, _return[0]))
	return beats


## Whether the thread is on the land of a return told this turn. Two lands can share a
## name, so a region thread there may be about the other one: seed 275 told "Some of them
## found their way back to the Lava Field. The Lava Field had become their stronghold."
static func _names_a_return(thread: Dictionary, told: Array[Dictionary]) -> bool:
	return told.any(
		func(beat: Dictionary) -> bool:
			return beat["thread"] == RETURN_THREAD and beat["slots"] == thread["slots"]
	)


## The quiet case of the turn that ended: after a spread, a move or an unlock, one whose
## lines do not say that nothing happened.
func _quiet_case(game: RefCounted) -> Dictionary:
	var ended_turn: int = game.turn - 1
	var chose := record.any(
		func(entry: Dictionary) -> bool:
			return entry["kind"] == RECORD_CHOICE and entry["turn"] == ended_turn
	)
	var fact := QUIET_AFTER_CHOICE_FACT if chose else QUIET_FACT
	for case: Dictionary in _quiet:
		if case["fact"] == fact:
			return case
	return _quiet[0]


## The thread of the event whose choice has just opened, not yet open, or empty.
func _choice_thread(game: RefCounted) -> Dictionary:
	var subject: int = game.pending_choice
	if subject == game.NO_CHOICE:
		return {}
	var thread := {"id": _choice_kind, "subject": subject, "next": OPEN, "slots": {}}
	if _open.any(func(other: Dictionary) -> bool: return _key(other) == _key(thread)):
		return {}
	thread["slots"] = _slots(_kinds[_choice_kind], subject, game)
	return thread


## Drops the open threads on the choice thread's names, untold. The choice must open,
## since the game hands it, and two threads on the same names would read as one story
## that contradicts itself.
func _silence_clashes(choice_thread: Dictionary) -> void:
	_open = _open.filter(
		func(other: Dictionary) -> bool: return other["slots"] != choice_thread["slots"]
	)


## The choice's opening beat, with the texts of its answers: flee, no_flee and stay.
func _choice_beat(thread: Dictionary) -> Dictionary:
	var options: Array = _kinds[_choice_kind]["choice"]
	var texts: Array = options.map(func(option: Dictionary) -> String: return option["text"])
	var spoken: Array = options.map(func(option: Dictionary) -> String: return option["spoken"])
	var case := {
		"fact": CHOICE_FACT,
		"lines": texts,
		"spoken": spoken,
		"again": _kinds[_choice_kind].get("choice_again", ""),
	}
	var beat := _beat(thread, case, OPEN)
	var option: Dictionary = options[beat["line"]]
	# Both flee labels, since a move or spread before the answer can open or close the way.
	beat["flee"] = _filled(option["flee"], thread["slots"])
	beat["no_flee"] = _filled(option["no_flee"], thread["slots"])
	beat["stay"] = _filled(option["stay"], thread["slots"])
	return beat


## The beats' lines as one text, for the screen.
static func text_of(beats: Array[Dictionary]) -> String:
	return _joined(beats, "text")


## The beats' spoken lines as one text, for the voice.
static func spoken_of(beats: Array[Dictionary]) -> String:
	return _joined(beats, "spoken")


static func _joined(beats: Array, form: String) -> String:
	var texts: Array[String] = []
	for beat: Dictionary in beats:
		texts.append(beat[form])
	return " ".join(texts)


## Opens a thread for every subject whose open fact holds, while there is room, unless it
## clashes with an open thread or one closed this turn. A thread marked "single" in
## data/threads.json opens on one subject at a time, so it does not crowd the story. One
## marked "once" opens on each subject once a game: a trait pays off in a region once.
func _open_new(game: RefCounted, told: Array[Dictionary], closed: Array[Dictionary]) -> void:
	for id: String in _kind_order:
		var kind: Dictionary = _kinds[id]
		for subject: int in _subjects(kind, game):
			if _sentences(told) >= MAX_LINES:
				return
			if kind.get("single", false) and _open.any(_of_kind.bind(id)):
				break
			var thread := {"id": id, "subject": subject, "next": OPEN, "slots": {}}
			var told_as := "%s:%s" % [id, _slots(kind, subject, game)]
			if kind.get("once", false) and _ever_opened.has(told_as):
				continue
			var case := _holding(kind["beats"]["open"], game, thread)
			if case.is_empty():
				continue
			thread["slots"] = _slots(kind, subject, game)
			if _clashes(thread, _open + closed) or _names_a_return(thread, told):
				continue
			var beat := _beat(thread, case, OPEN)
			if not _fits(told, beat):
				continue
			told.append(beat)
			thread["next"] = BUILD
			_open.append(thread)
			_ever_opened[told_as] = true


## The next beat of the thread that its facts allow now, as {"index", "case"}, or empty
## when none does. A build whose fact no longer holds gives way to the peak, and a fact
## the thread lists as early_close closes it at once.
func _due(thread: Dictionary, game: RefCounted) -> Dictionary:
	var kind: Dictionary = _kinds[thread["id"]]
	var beats: Dictionary = kind["beats"]
	if thread["next"] < CLOSE:
		for case: Dictionary in beats["close"]:
			if kind.get("early_close", []).has(case["fact"]) and _holds(case, game, thread):
				return {"index": CLOSE, "case": case}
	var index: int = thread["next"]
	while index < BEATS.size():
		var case := _holding(beats[BEATS[index]], game, thread)
		if not case.is_empty():
			return {"index": index, "case": case}
		if index != BUILD:
			return {}
		index += 1
	return {}


func _holding(cases: Array, game: RefCounted, thread: Dictionary) -> Dictionary:
	for case: Dictionary in cases:
		if _holds(case, game, thread):
			return case
	return {}


func _holds(case: Dictionary, game: RefCounted, thread: Dictionary) -> bool:
	var fact: String = case["fact"]
	var subject: int = thread["subject"]
	if fact.begins_with("event_"):
		return _holds_event_fact(fact, game, subject)
	if fact.begins_with("species_"):
		return _holds_species_fact(fact, game)
	return _holds_region_fact(fact, game, subject)


func _holds_event_fact(fact: String, game: RefCounted, subject: int) -> bool:
	match fact:
		"event_announced":
			return _is_coming(game, subject) and _is_announced(game, subject)
		"event_coming":
			return _is_coming(game, subject)
		"event_struck":
			return game.events[subject]["start_turn"] <= game.turn
		"event_survived":
			return _is_over(game, subject) and _holds_any(game, game.events[subject]["regions"])
		"event_over":
			return _is_over(game, subject)
	return _holds_answer_fact(fact, game, subject)


## The facts that follow the player's answer to the event's choice. The stay lines say
## they are in the event's path, so they hold only while some of them still are: a
## species that stayed and then moved away, or died, gets the plain event lines. The fled
## lines say they are out of it, so a species that fled and went back gets them too.
func _holds_answer_fact(fact: String, game: RefCounted, subject: int) -> bool:
	var holds := false
	var in_path := _holds_any(game, game.events[subject]["regions"])
	var fled := _answered(game, subject, game.FLED) and not in_path
	var stayed := _answered(game, subject, game.STAYED) and in_path
	match fact:
		"event_fled":
			holds = _is_coming(game, subject) and fled
		"event_stayed":
			holds = _is_coming(game, subject) and stayed
		"event_struck_fled":
			holds = not _is_coming(game, subject) and fled
		"event_struck_stayed":
			holds = not _is_coming(game, subject) and stayed
		"event_over_fled":
			holds = _is_over(game, subject) and fled
		"event_over_returned":
			holds = _is_over(game, subject) and _answered(game, subject, game.FLED) and in_path
		_:
			push_error("threads.json names an unknown fact: %s" % fact)
	return holds


func _holds_region_fact(fact: String, game: RefCounted, subject: int) -> bool:
	var held: bool = game.populations.has(subject)
	var holds := false
	match fact:
		"region_new_kind":
			var biome: String = game.region_map.regions[subject]["biome"]
			holds = held and not _biomes_held.has(biome)
		"region_thriving":
			holds = (
				held
				and game.fit(subject) >= _growth_fit
				and game.populations[subject] >= THRIVING
				and _before.get(subject, 0) < THRIVING
			)
		"region_came_to_fit":
			holds = (
				held
				and game.fit(subject) >= _growth_fit
				and game.fit_with(subject, []) > _fit_before[subject]
			)
		"region_barely_fits":
			holds = _shrank(game, subject) and game.fit(subject) < _growth_fit
		"region_grew":
			holds = game.populations.get(subject, 0) > _before.get(subject, 0)
		"region_shrank":
			holds = _shrank(game, subject)
		"region_few":
			holds = held and game.populations[subject] < FEW
		"region_held":
			holds = held
		"region_lost":
			holds = not held
		_:
			push_error("threads.json names an unknown fact: %s" % fact)
	return holds


func _holds_species_fact(fact: String, game: RefCounted) -> bool:
	var count: int = game.populations.size()
	var holds := false
	match fact:
		"species_widest":
			holds = WIDE.any(func(mark: int) -> bool: return _most_regions < mark and mark <= count)
		"species_spread":
			holds = count > _before.size()
		"species_receded":
			holds = count > 0 and count < _before.size()
		"species_steady":
			holds = count > 0 and count == _before.size()
		"species_alive":
			holds = count > 0
		"species_gone":
			holds = count == 0
		_:
			push_error("threads.json names an unknown fact: %s" % fact)
	return holds


func _is_coming(game: RefCounted, event_index: int) -> bool:
	return game.turn < game.events[event_index]["start_turn"]


static func _answered(game: RefCounted, event_index: int, answer: String) -> bool:
	return game.choices.get(event_index, "") == answer


func _is_over(game: RefCounted, event_index: int) -> bool:
	return game.events[event_index]["end_turn"] < game.turn


## Announced, and it hits the whole planet or a region the species holds.
func _is_announced(game: RefCounted, event_index: int) -> bool:
	var event: Dictionary = game.events[event_index]
	if event["start_turn"] > game.turn + _announce_turns:
		return false
	return _is_global(game, event) or _holds_any(game, event["regions"])


func _shrank(game: RefCounted, region_id: int) -> bool:
	return (
		game.populations.has(region_id) and game.populations[region_id] < _before.get(region_id, 0)
	)


static func _holds_any(game: RefCounted, region_ids: Array) -> bool:
	return region_ids.any(func(id: int) -> bool: return game.populations.has(id))


static func _is_global(game: RefCounted, event: Dictionary) -> bool:
	return game.event_types[event["event_id"]]["scope"] == EventCatalog.GLOBAL


func _subjects(kind: Dictionary, game: RefCounted) -> Array[int]:
	var count := 1
	match kind["subject"]:
		EVENT:
			count = game.events.size()
		REGION:
			count = game.region_map.regions.size()
	var subjects: Array[int] = []
	subjects.assign(range(count))
	return subjects


## The names a thread's lines may use: {region}, such as "Plains", for a region thread;
## {event}, such as "dust storm", and {where}, such as "the Plains" or "the whole planet",
## for an event thread; none for the species thread.
func _slots(kind: Dictionary, subject: int, game: RefCounted) -> Dictionary:
	if kind["subject"] == SPECIES:
		return {}
	if kind["subject"] == REGION:
		return {"region": _region_names[subject]}
	var event: Dictionary = game.events[subject]
	var where := "the whole planet"
	if not _is_global(game, event):
		var regions: Array = event["regions"]
		var held := regions.filter(func(id: int) -> bool: return game.populations.has(id))
		where = "the %s" % _region_names[held[0] if not held.is_empty() else regions[0]]
	# Lower case, since the name stands inside a sentence: "the radiation storm".
	var name: String = game.event_types[event["event_id"]]["name"]
	return {"event": name.to_lower(), "where": where}


## A beat of the thread with a line of the case, picked with the seed among the lines not
## told yet, so a game repeats a line only after it has told all of them.
## A beat of the case, in a line whose text this game has not told yet. When the case has
## told every line with these names, as for a second radiation storm over the Open Sea, it
## tells the case's "again" line, which says it happened once more. The spoken form keeps
## its line, since it names no land and can repeat.
func _beat(thread: Dictionary, case: Dictionary, index: int = CLOSE) -> Dictionary:
	var lines: Array = case["lines"]
	var slots: Dictionary = thread["slots"]
	var used_key := "%s/%s/%s" % [thread["id"], BEATS[index], case["fact"]]
	var used: Array = _used.get(used_key, [])
	if used.size() >= lines.size():
		used = []
	var untold: Array = range(lines.size()).filter(
		func(i: int) -> bool: return not _told_texts.has(_filled(lines[i], slots))
	)
	var fresh: Array = range(lines.size()).filter(func(i: int) -> bool: return not used.has(i))
	var choices: Array = fresh.filter(func(i: int) -> bool: return untold.has(i))
	if choices.is_empty():
		choices = untold if not untold.is_empty() else fresh
	var picked: int = _rng.pick(choices)
	used.append(picked)
	_used[used_key] = used
	var text := _filled(lines[picked], slots)
	var again: String = case.get("again", "")
	if _told_texts.has(text) and not again.is_empty():
		text = _filled(again, slots)
	return {
		"thread": thread["id"],
		"subject": thread["subject"],
		"beat": BEATS[index],
		"fact": case["fact"],
		"slots": thread["slots"],
		"text": text,
		"spoken": case["spoken"][picked],
		"line": picked,
	}


static func _filled(line: String, slots: Dictionary) -> String:
	var text := line
	for slot: String in slots:
		text = text.replace("{%s}" % slot, slots[slot])
	return text


## Both forms of the beats, with the beat added, stay within the phone's limits.
static func _fits(told: Array, beat: Dictionary) -> bool:
	var beats := told + [beat]
	var fits := _sentences(beats) <= MAX_LINES
	for form: String in FORMS:
		fits = fits and _joined(beats, form).length() <= MAX_CHARS
	return fits


## The sentences of the beats, in the form that has more of them.
static func _sentences(beats: Array) -> int:
	var sentence_end := RegEx.create_from_string(SENTENCE_END)
	var most := 0
	for form: String in FORMS:
		most = maxi(most, sentence_end.search_all(_joined(beats, form)).size())
	return most


## A thread clashes with another of the same subject, such as one event told twice, or
## with the same names, such as two volcanoes over the Plains or two threads on the
## Highlands: both would read as one story that contradicts itself.
static func _clashes(thread: Dictionary, others: Array[Dictionary]) -> bool:
	var key := _key(thread)
	return others.any(
		func(other: Dictionary) -> bool:
			return _key(other) == key or other["slots"] == thread["slots"]
	)


static func _of_kind(thread: Dictionary, id: String) -> bool:
	return thread["id"] == id


static func _key(thread: Dictionary) -> String:
	return "%s:%d" % [thread["id"], thread["subject"]]


func _remember(game: RefCounted) -> void:
	_before = game.populations.duplicate()
	_most_regions = maxi(_most_regions, game.populations.size())
	for region: Dictionary in game.region_map.regions:
		_fit_before[region["id"]] = game.fit_with(region["id"], [])
	for region_id: int in game.populations:
		_biomes_held[game.region_map.regions[region_id]["biome"]] = true


func _load(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for kind: Dictionary in data["threads"]:
		_kinds[kind["id"]] = kind
		_kind_order.append(kind["id"])
		if kind.has("choice"):
			_choice_kind = kind["id"]
	_end = data["end"]
	_quiet = data["quiet"]
	_return = data["return"]
