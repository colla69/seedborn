## The narrator's story threads. A thread follows one subject, a planet event, a region or
## the species, through four beats: open, build, peak, close. Each stretch of time (a turn
## in the code) tell() first moves the open threads on by one beat, the weightiest first,
## then opens new ones, within MAX_LINES sentences and MAX_CHARS characters: one or two
## short sentences, and a third for a new thread (MomentPassage). A thread marked "repeat"
## in data/threads.json builds over several stretches, up to that many times, until its
## peak holds. A stretch with no beat has no filler line: an open repeat thread goes on
## instead. Every line has a written form, "text", which names regions and events, and a spoken
## form, "spoken", for the voice, which names none. The threads and lines are in data/threads.json;
## the FACTS below are read from the game. Plain data, no nodes: the lines are picked with the
## seed, so the same seed and the same choices give the same story. The record keeps every beat
## told and every choice noted, oldest first, for the book (src/story/book.gd).
##
##   var narration := Narration.create(game, GameState.GROWTH_FIT, GameState.ANNOUNCE_TURNS)
##   game.end_turn()
##   var beats := narration.tell(game)
##   print(Narration.text_of(beats), " / ", Narration.spoken_of(beats))
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const EnemyFacts := preload("res://src/story/enemy_facts.gd")
const EventFacts := preload("res://src/story/event_facts.gd")
const ReachFacts := preload("res://src/story/reach_facts.gd")
const Passage := preload("res://src/story/passage.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const SteadyBeat := preload("res://src/story/steady_beat.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")
const DEFAULT_PATH := "res://data/threads.json"
const BEATS: Array[String] = ["open", "build", "peak", "close"]
const OPEN := 0
const BUILD := 1
const PEAK := 2
const CLOSE := 3
## The limit of sentences in a stretch's passage. A line is one short sentence.
const MAX_LINES := 2
const MAX_CHARS := 180
## A passage shorter than this goes on with the open threads: only an empty one (12 Dec 2026).
const MIN_SENTENCES := 1
const EVENT := "event"
const REGION := "region"
const SPECIES := "species"
## A thread on a rival, an index in game.rivals, which it names {rival}.
const RIVAL := "rival"
## The thread of the species' end, which closes every other thread.
const END_THREAD := "end"
## The thread of a spread or move back into a land the species left. It has a single beat,
## told first on the turn after the choice.
const RETURN_THREAD := "return"
const RETURN_FACT := "returned"
## The thread of a trait the species shed. It has a single beat, told first on the turn
## after the choice, as a return's.
const SHED_THREAD := "shed"
## The threads of a trait that drifts, announced and then lost or held, each told as a
## shed's. Their cases are facts of a part id, as trait_words.json names it, and ANY_PART.
const DRIFT_WARN_THREAD := "drift_warn"
const DRIFT_THREAD := "drift"
const DRIFT_HELD_THREAD := "drift_held"
const DRIFT_THREADS: Array[String] = [DRIFT_WARN_THREAD, DRIFT_THREAD, DRIFT_HELD_THREAD]
const ANY_PART := "any"
## The thread of a trait evolved, told as a shed's. The book tells the unlock instead.
const EVOLVED_THREAD := "evolved"
## The two forms of every beat, each held to the phone's limits.
const FORMS: Array[String] = ["text", "spoken"]
## The choices that take the species into a region, noted with {"region"} and "held".
const MOVE_CHOICES: Array[String] = ["spread", "move"]
## The choices that leave the event's land, noted with {"where"}, such as "the Plains".
const FLEE_CHOICES: Array[String] = ["flee", "flee_nearby", "flee_memory", "flee_memory_nearby"]
## The facts of the kept beats that tell the species gone from the event's land {where}.
## The build beat event_fled says it too, but only after a flee, which counts already.
const GONE_FACTS: Array[String] = ["event_struck_fled"]
## The facts of region threads that tell the species gone from their region. One passage
## tells it once: seed 5 said "None of them were left in the Plains" and then "The Plains
## emptied of them".
const REGION_GONE_FACTS: Array[String] = ["region_lost", "predator_left"]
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
## - region_kept: the species holds the region, with no fewer there than at the last turn;
## - region_lost: the species holds the region no more;
## - species_widest: the species holds more regions than ever before, and has passed one
##   of the WIDE marks for the first time;
## - species_spread / species_receded / species_steady: the species holds more / fewer /
##   as many regions as at the last turn, and at least one;
## - species_alive: the species holds a region;
## - species_gone: the species holds no region at all;
## - species_aging: some of them died of age in the stretch that ended;
## - species_aging_many: AGE_MANY or more of them died of age in it;
## - life_began: no time has passed yet: the opening tell of new_game();
## - life_confined: the species holds regions only of the biome where life began;
## - life_spread_out: the species holds a region of another biome;
## - region_boom: the species holds the region, with more there than at the last tell,
##   and births beyond the deaths of age of BOOM_PERCENT or more of those there at the
##   last tell;
## - region_hungry: the species holds the region, and some there died of hunger;
## - region_crashed: the species holds the region, and deaths there took CRASH_PERCENT or
##   more of those there at the last tell; deaths of age that births replaced do not count;
## - region_levelled: the species holds the region, within LEVEL_BAND of its number at
##   the last tell;
## - region_full: the species holds the region, as many there as GameState.cap() lets
##   live there: a rival neighbour shares it, and they cannot grow past it;
## - returned: the player spread or moved back into a land the story had told them gone
##   from, by a flee or a gone beat.
## The facts of the predators and the rivals are in src/story/enemy_facts.gd, those of
## whether the species can reach a region in src/story/reach_facts.gd.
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
	"region_kept",
	"region_lost",
	"species_widest",
	"species_spread",
	"species_receded",
	"species_steady",
	"species_alive",
	"species_gone",
	"species_aging",
	"species_aging_many",
	"life_began",
	"life_confined",
	"life_spread_out",
	"region_wanted",
	"region_closed",
	"region_opened",
	"region_out_of_reach",
	"region_boom",
	"region_hungry",
	"region_crashed",
	"region_levelled",
	"region_full",
	RETURN_FACT,
]
const NUMBERS_FACTS: Array[String] = [
	"region_boom", "region_hungry", "region_crashed", "region_levelled", "region_full"
]
const FEW := 5 * PopulationScale.POPULATION_SCALE
const THRIVING := 60 * PopulationScale.POPULATION_SCALE
const BOOM_PERCENT := 25
const CRASH_PERCENT := 25
const LEVEL_BAND := 2 * PopulationScale.POPULATION_SCALE
const AGE_MANY := 5 * PopulationScale.POPULATION_SCALE
## The counts of regions held at which the species' range is worth a thread. Every new
## record would open it again each time it closed.
const WIDE: Array[int] = [3, 6, 10, 15]
## The fact of the opening beat that hands the player an event's choice, and a rival's.
const CHOICE_FACT := "event_choice"
const RIVAL_CHOICE_FACT := "rival_choice"
const SENTENCE_END := Passage.SENTENCE_END
## What region_of() gives for a beat that is not about one region.
const NO_REGION := -1

## What the game told and the player chose, oldest first. Each entry has "kind", one of
## the RECORD_ constants, and "turn". An arrival, always first, has "region", the start
## region's name. A beat holds the fields tell() returns, its turn the skip it belongs to,
## and "passage", the number of the tell() that told it, from 0. A choice has "choice"
## and "slots", as note_choice() got them.
var record: Array[Dictionary] = []
## Thread id → its entry in data/threads.json.
var _kinds: Dictionary = {}
## The ids of _kinds in file order, the order new threads open in.
var _kind_order: Array[String] = []
var _end: Array = []
var _return: Array = []
var _shed: Array = []
var _evolved: Array = []
## Each of DRIFT_THREADS → its cases.
var _drift: Dictionary = {}
## Each of MomentBeats.LOADED_THREADS → its cases.
var _ties: Dictionary = {}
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
## Number of predators per region at the last tell().
var _predators_before: Dictionary = {}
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
## Subject, EVENT or RIVAL → the id of the thread on it that opens with a choice, the one
## with "choice" in data/threads.json.
var _choice_kinds: Dictionary = {}
## "<thread>/<beat>/<fact>" → indices of the lines told since the last time all were.
var _used: Dictionary = {}
## The texts of every beat told so far, so a second event of one kind over one land is not
## told in the words of the first.
var _told_texts: Dictionary = {}
## The spoken sentences of the beats picked for this stretch's passage, as passage.gd keeps.
var _passage_said: Dictionary = {}
## The size of record after the last tell(): the choices after it are new.
var _record_told := 0
## How many times tell() has run: the number of the next passage. The first run is
## new_game()'s opening tell.
var _passages := 0
## The skip the last passage belongs to, the turn tell() files it under. A skip tells
## several passages, and a thread builds in at most one of them.
var _skip := -1
## The keys of the threads that built in this skip, and the threads closed in it, so a
## thread does not build twice, or close and open again, within one skip.
var _built_in_skip: Dictionary = {}
## The threads opened in the current skip. They build no sooner than the next skip, as a
## build of its own made a passage of one line in seed 175's 6th stretch. A passage that
## tells a choice may still build them, as its choice alone may be too short.
var _opened_in_skip: Dictionary = {}
var _closed_in_skip: Array[Dictionary] = []
## Whether a short passage goes on with the open threads: true for a quiet passage, false
## for one told for a moment, which has a moment of its own to tell.
var _fills_short := true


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


## The beats of one passage, in the order they are told: each is {"thread", "subject",
## "beat", "fact", "slots", "text", "turn"}, turn the skip the passage belongs to, which
## the record files it under, subject an index in game.events for an event thread and a
## region id for a region thread. When game.pending_choice has just opened, its event's
## thread opens with a beat of fact CHOICE_FACT that also has "flee" and "stay", the
## texts of its answers, "flee", "no_flee" and "stay", and whose "spoken" is that of its
## "text" alone. That beat always finds room.
func tell(game: RefCounted, turn: int) -> Array[Dictionary]:
	# What new_game() tells before any turn has ended belongs to the arrival's turn.
	turn = maxi(turn, record[0]["turn"])
	if turn != _skip:
		_skip = turn
		_built_in_skip.clear()
		_opened_in_skip.clear()
		_closed_in_skip.clear()
	var told: Array[Dictionary] = MomentPassage.told(self, game, _tell(game))
	for beat: Dictionary in told:
		beat["turn"] = turn
		var entry := beat.duplicate()
		entry["kind"] = RECORD_BEAT
		entry["passage"] = _passages
		MomentPassage.keep_own_line(entry)
		record.append(entry)
		_told_texts[entry["text"]] = true
		if GONE_FACTS.has(beat["fact"]) and is_in_book(beat["thread"], beat["beat"]):
			_left[beat["slots"]["where"]] = true
	# The opening is told before the first skip, though filed under its turn: the threads
	# it opened may build in that skip, or seed 7's first skip tells nothing.
	if _passages == 0:
		_opened_in_skip.clear()
	_record_told = record.size()
	_passages += 1
	return told


## As tell(), for a passage told for a moment: a short one stays short, since the open
## threads going on would bury the moment under lines told before.
func tell_moment(game: RefCounted, turn: int) -> Array[Dictionary]:
	_fills_short = false
	var told := tell(game, turn)
	_fills_short = true
	return told


## Adds the player's choice on this turn to the record: choice is "spread", "move", "unlock",
## "shed", a flee of FLEE_CHOICES ("_nearby" into land of the name they left, "flee_memory"
## by instinct) or "stay", slots the names its line may use, {"region"}, {"trait"} or
## {"event"}, and for a flee also {"where"}, the land they left; extra goes into the entry:
## an unlock's "why", or "to", the region id a spread, move or flee went into. Call it for a
## move before it changes game.populations: those note "held", whether they held a region of
## that name, and "returning", whether the story told them gone from such a land.
func note_choice(game: RefCounted, choice: String, slots: Dictionary, extra := {}) -> void:
	var entry := {"kind": RECORD_CHOICE, "turn": game.turn, "choice": choice, "slots": slots}
	entry.merge(extra)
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
	return thread_id != EVOLVED_THREAD and _kinds.get(thread_id, {}).get("book", BEATS).has(beat)


## Whether the book keeps only the first beat it keeps of each subject of the thread, as
## "book_once" in data/threads.json asks: a rival fights often, but the book tells one fight.
func is_once_in_book(thread_id: String) -> bool:
	return _kinds.get(thread_id, {}).get("book_once", false)


## The region a beat tells of, the subject of a region thread, or NO_REGION for any
## other beat.
func region_of(beat: Dictionary) -> int:
	if _kinds.get(beat["thread"], {}).get("subject", "") == REGION:
		return beat["subject"]
	return NO_REGION


func _tell(game: RefCounted) -> Array[Dictionary]:
	var told: Array[Dictionary] = []
	_passage_said.clear()
	if _ended:
		return told
	if game.populations.is_empty():
		_ended = true
		_open.clear()
		var end_thread := {"id": END_THREAD, "subject": -1, "next": CLOSE, "slots": {}}
		# The first end that holds tells the cause, such as a rival that took their last land.
		told.append(_beat(end_thread, _holding(_end, game, end_thread)))
		return told
	var returns: Array[Dictionary] = MomentBeats.of(self, game)
	var choice_thread := _choice_thread(game)
	# Told after the open threads' beats, as every new thread is, but its room is kept.
	var reserved: Array[Dictionary] = []
	if not choice_thread.is_empty():
		reserved.append(_choice_beat(choice_thread))
		_silence_clashes(choice_thread)
	for beat: Dictionary in MomentPassage.yielding_to_long_waits(self, game, returns, reserved):
		if _fits(told + reserved, beat):
			told.append(beat)
	MomentBeats.put_back_untold(game, returns, told)
	for thread: Dictionary in MomentPassage.threads_by_weight(self, _open, game):
		if _sentences(told + reserved) >= MAX_LINES:
			break
		if _names_a_return(thread, told):
			continue
		var due := _due(thread, game)
		if due.is_empty():
			continue
		var key := _key(thread)
		var waits := _opened_in_skip.has(key) and choice_thread.is_empty()
		if due["index"] == BUILD and (_built_in_skip.has(key) or waits):
			continue
		var beat := _beat(thread, due["case"], due["index"])
		if _is_told_gone(beat, told):
			_open.erase(thread)
			_closed_in_skip.append(thread)
			continue
		if not _fits(told + reserved, beat):
			continue
		told.append(beat)
		_advance(thread, due["index"])
		if due["index"] == BUILD:
			_built_in_skip[_key(thread)] = true
		if due["index"] == PEAK:
			thread["peak"] = due["case"]["fact"]
		if due["index"] == CLOSE:
			_open.erase(thread)
			_closed_in_skip.append(thread)
	var going_on_at := told.size()
	told.append_array(reserved)
	if not choice_thread.is_empty():
		choice_thread["next"] = BUILD
		_open.append(choice_thread)
	_open_new(game, told, _closed_in_skip)
	# Nothing goes on before the opening. The open threads go on before the new ones open.
	if _passages > 0 and _sentences(told) < MIN_SENTENCES:
		for beat: Dictionary in _going_on(game, told):
			told.insert(going_on_at, beat)
			going_on_at += 1
			_built_in_skip["%s:%d" % [beat["thread"], beat["subject"]]] = true
	_remember(game)
	return told


## Whether the beat tells them gone from a region that the passage already told them gone
## from. Its thread then closes without its line.
func _is_told_gone(beat: Dictionary, told: Array[Dictionary]) -> bool:
	if not REGION_GONE_FACTS.has(beat["fact"]):
		return false
	var region := region_of(beat)
	return told.any(
		func(b: Dictionary) -> bool:
			return REGION_GONE_FACTS.has(b["fact"]) and region_of(b) == region
	)


## A thread marked "repeat" stays on its build beat while it builds, up to that many times.
func _advance(thread: Dictionary, index: int) -> void:
	thread["told_at"] = _passages
	if index == BUILD and _kinds[thread["id"]].has("repeat"):
		thread["builds"] = thread.get("builds", 0) + 1
		return
	thread["next"] = index + 1


## For a short stretch: builds of the open repeat threads not told yet, oldest first, past
## their limit, then a steady region's beat. A moment takes only SteadyBeat.after_short().
func _going_on(game: RefCounted, told: Array[Dictionary]) -> Array[Dictionary]:
	if not _fills_short:
		return SteadyBeat.after_short(self, game, told)
	var beats: Array[Dictionary] = []
	for thread: Dictionary in _open:
		if _sentences(told + beats) >= MIN_SENTENCES:
			break
		var kind: Dictionary = _kinds[thread["id"]]
		if not kind.has("repeat") or thread["next"] != BUILD or _names_a_return(thread, told):
			continue
		var is_told := told.any(
			func(b: Dictionary) -> bool:
				return b["thread"] == thread["id"] and b["subject"] == thread["subject"]
		)
		var case := _holding(kind["beats"]["build"], game, thread)
		if is_told or case.is_empty() or _built_in_skip.has(_key(thread)):
			continue
		var beat := _beat(thread, case, BUILD)
		# Past its limit the thread goes on through its lines in turn, not its "again" line
		# told stretch after stretch, as seed 117 did from its 13th stretch.
		beat["text"] = _filled(case["lines"][beat["line"]], thread["slots"])
		if _fits(told + beats, beat):
			beats.append(beat)
	beats.append_array(SteadyBeat.filling(self, game, told + beats))
	return beats


## Whether the thread is on the land of a return told this turn. Two lands can share a
## name, so a region thread there may be about the other one: seed 275 told "Some of them
## found their way back to the Lava Field. The Lava Field had become their stronghold."
static func _names_a_return(thread: Dictionary, told: Array[Dictionary]) -> bool:
	return told.any(
		func(beat: Dictionary) -> bool:
			return beat["thread"] == RETURN_THREAD and beat["slots"] == thread["slots"]
	)


## The thread of the event or, when none waits, the rival whose choice has just opened, not
## yet open, or empty.
func _choice_thread(game: RefCounted) -> Dictionary:
	var subject: int = game.pending_choice
	var id: String = _choice_kinds.get(EVENT, "")
	if subject == game.NO_CHOICE:
		subject = game.contact.pending
		id = _choice_kinds.get(RIVAL, "")
	if subject == game.NO_RIVAL or id.is_empty():
		return {}
	var thread := {"id": id, "subject": subject, "next": OPEN, "slots": {}, "opened_at": _passages}
	if _open.any(func(other: Dictionary) -> bool: return _key(other) == _key(thread)):
		return {}
	thread["slots"] = _slots(_kinds[id], subject, game)
	return thread


## The fact of the opening beat of the choice of the thread kind: CHOICE_FACT for an event,
## RIVAL_CHOICE_FACT for a rival.
static func choice_fact(kind: Dictionary) -> String:
	return RIVAL_CHOICE_FACT if kind["subject"] == RIVAL else CHOICE_FACT


## Drops the open threads on the choice thread's names, untold. The choice must open,
## since the game hands it, and two threads on the same names would read as one story
## that contradicts itself.
func _silence_clashes(choice_thread: Dictionary) -> void:
	_open = _open.filter(
		func(other: Dictionary) -> bool: return other["slots"] != choice_thread["slots"]
	)


## The choice's opening beat, with the texts of its answers, the option's other fields: for
## an event flee, no_flee and stay, for a rival fight, no_fight, move_away, no_move_away.
## Both labels of an answer, since a move or spread before it can open or close the way.
func _choice_beat(thread: Dictionary) -> Dictionary:
	var kind: Dictionary = _kinds[thread["id"]]
	var options: Array = kind["choice"]
	var texts: Array = options.map(func(option: Dictionary) -> String: return option["text"])
	var spoken: Array = options.map(func(option: Dictionary) -> String: return option["spoken"])
	var case := {
		"fact": choice_fact(kind),
		"lines": texts,
		"spoken": spoken,
		"again": kind.get("choice_again", ""),
	}
	var beat := _beat(thread, case, OPEN)
	var option: Dictionary = options[beat["line"]]
	for label: String in option:
		if not FORMS.has(label):
			beat[label] = _filled(option[label], thread["slots"])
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
	return " ".join(texts.filter(func(text: String) -> bool: return not text.is_empty()))


## Opens a thread for every subject whose open fact holds, while there is room, unless it
## clashes with an open thread or one closed in this skip. A thread marked "single" in
## data/threads.json opens on one subject at a time, so it does not crowd the story. One
## marked "once" opens on each subject once a game: a trait pays off in a region once.
func _open_new(game: RefCounted, told: Array[Dictionary], closed: Array[Dictionary]) -> void:
	for id: String in MomentPassage.kinds_by_weight(_kind_order):
		var kind: Dictionary = _kinds[id]
		for subject: int in _subjects(kind, game):
			if _sentences(told) >= MomentPassage.OPENING_LINES:
				return
			if kind.get("single", false) and _open.any(_of_kind.bind(id)):
				break
			var thread := {"id": id, "subject": subject, "next": OPEN, "slots": {}}
			var case := _holding(kind["beats"]["open"], game, thread)
			if case.is_empty():
				continue
			var told_as := "%s:%s" % [id, _slots(kind, subject, game)]
			if kind.get("once", false) and _ever_opened.has(told_as):
				continue
			thread["slots"] = _slots(kind, subject, game)
			if _clashes(thread, _open + closed) or _names_a_return(thread, told):
				continue
			var beat := _beat(thread, case, OPEN)
			if not MomentPassage.fits_opening(self, told, beat):
				continue
			told.append(beat)
			thread["next"] = BUILD
			thread["opened_at"] = _passages
			_opened_in_skip[_key(thread)] = true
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
	if kind.has("repeat") and thread["next"] == BUILD:
		return _due_repeat(thread, game)
	var index: int = thread["next"]
	while index < BEATS.size():
		var case := _holding(beats[BEATS[index]], game, thread)
		if not case.is_empty():
			return {"index": index, "case": case}
		if index != BUILD:
			return {}
		index += 1
	return {}


## The beat due of a repeat thread on its build: the peak as soon as it holds, else
## another build while the thread has built fewer times than its "repeat", else its close
## if one holds, else none. A want with no close that holds stays open while they wait.
## A thread marked "close_after" may also close once it has been open that many passages:
## a predator that eats too little to build lives beside them (issue #240, seeds 9 and 11).
func _due_repeat(thread: Dictionary, game: RefCounted) -> Dictionary:
	var kind: Dictionary = _kinds[thread["id"]]
	var peak := _holding(kind["beats"]["peak"], game, thread)
	if not peak.is_empty():
		return {"index": PEAK, "case": peak}
	var is_old: bool = (
		_passages - int(thread.get("opened_at", _passages)) >= kind.get("close_after", INF)
	)
	if thread.get("builds", 0) >= int(kind["repeat"]) or is_old:
		var close := _holding(kind["beats"]["close"], game, thread)
		return {} if close.is_empty() else {"index": CLOSE, "case": close}
	var build := _holding(kind["beats"]["build"], game, thread)
	if build.is_empty():
		return {}
	return {"index": BUILD, "case": build}


## The first case that holds. A case that lists peaks in "after" holds only once the thread
## told one of them, and a case marked "no_peak" only while it told none.
func _holding(cases: Array, game: RefCounted, thread: Dictionary) -> Dictionary:
	for case: Dictionary in cases:
		if case.has("after") and not case["after"].has(thread.get("peak", "")):
			continue
		if case.get("no_peak", false) and thread.has("peak"):
			continue
		if _holds(case, game, thread):
			return case
	return {}


func _holds(case: Dictionary, game: RefCounted, thread: Dictionary) -> bool:
	var fact: String = case["fact"]
	var subject: int = thread["subject"]
	if EnemyFacts.FACTS.has(fact):
		return EnemyFacts.holds(fact, game, subject, _before, _predators_before)
	if fact.begins_with("event_"):
		return EventFacts.holds(fact, game, subject, _announce_turns)
	if fact.begins_with("species_"):
		return _holds_species_fact(fact, game)
	if fact.begins_with("life_"):
		return _holds_life_fact(fact, game)
	if fact in NUMBERS_FACTS:
		return _holds_numbers_fact(fact, game, subject)
	return _holds_region_fact(fact, game, subject)


func _holds_life_fact(fact: String, game: RefCounted) -> bool:
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var beyond: bool = game.populations.keys().any(
		func(id: int) -> bool: return game.region_map.regions[id]["biome"] != home
	)
	match fact:
		"life_began":
			return _passages == 0
		"life_confined":
			return not game.populations.is_empty() and not beyond
		"life_spread_out":
			return beyond
	push_error("threads.json names an unknown fact: %s" % fact)
	return false


## The facts of what the stretch that ended did to the numbers in the region.
func _holds_numbers_fact(fact: String, game: RefCounted, subject: int) -> bool:
	# 0 when the species holds the region no more, and then no fact holds.
	var size: int = game.populations.get(subject, 0)
	var before: int = _before.get(subject, 0)
	var deaths: Dictionary = game.story.deaths.get(subject, {})
	var births: int = game.story.births.get(subject, 0)
	match fact:
		"region_boom":
			var gained: int = births - deaths.get(game.DEATH_AGE, 0)
			return before > 0 and size > before and gained * 100 >= before * BOOM_PERCENT
		"region_hungry":
			return size > 0 and deaths.get(game.DEATH_HUNGER, 0) > 0
		"region_crashed":
			var died: int = deaths.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0)
			# Those who died on the way to the region never reached it.
			died -= deaths.get(game.DEATH_TRAVEL, 0)
			# A short life dies of age many times over in a stretch, and births replace them.
			# Only the deaths of age that no birth replaced shrink the region.
			died -= mini(deaths.get(game.DEATH_AGE, 0), births)
			return size > 0 and before > 0 and died * 100 >= before * CRASH_PERCENT
		"region_levelled":
			return size > 0 and before > 0 and absi(size - before) <= LEVEL_BAND
		"region_full":
			var shared: bool = game.rival_at(subject) != game.NO_RIVAL
			return shared and size > 0 and size >= game.cap(subject)
	push_error("threads.json names an unknown fact: %s" % fact)
	return false


func _holds_region_fact(fact: String, game: RefCounted, subject: int) -> bool:
	if ReachFacts.FACTS.has(fact):
		return ReachFacts.holds(fact, game, subject, _near(game, subject) != NO_REGION)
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
				held and game.fit(subject) >= _growth_fit and _fit_before[subject] < _growth_fit
			)
		"region_barely_fits":
			holds = _shrank(game, subject) and game.fit(subject) < _growth_fit
		"region_grew":
			holds = game.populations.get(subject, 0) > _before.get(subject, 0)
		"region_shrank":
			holds = _shrank(game, subject)
		"region_few":
			holds = held and game.populations[subject] < FEW
		"region_held", "region_kept":
			holds = held and (fact == "region_held" or not _shrank(game, subject))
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
		"species_aging":
			holds = game.story.deaths_of(game.DEATH_AGE) > 0
		"species_aging_many":
			holds = game.story.deaths_of(game.DEATH_AGE) >= AGE_MANY
		_:
			push_error("threads.json names an unknown fact: %s" % fact)
	return holds


func _shrank(game: RefCounted, region_id: int) -> bool:
	return (
		game.populations.has(region_id) and game.populations[region_id] < _before.get(region_id, 0)
	)


## The first region in the region's neighbor order that the species holds and that has
## another name, or NO_REGION. A want on land named like their own reads as nonsense:
## "Next to the Volcanic Vents lay the Volcanic Vents, and it was closed to them."
func _near(game: RefCounted, region_id: int) -> int:
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		if game.populations.has(neighbor) and _region_names[neighbor] != _region_names[region_id]:
			return neighbor
	return NO_REGION


func _subjects(kind: Dictionary, game: RefCounted) -> Array[int]:
	var count := 1
	match kind["subject"]:
		EVENT:
			count = game.events.size()
		REGION:
			# A region thread's open facts all need the species in the region or next to it.
			return game.region_map.near(game.populations.keys())
		RIVAL:
			count = game.rivals.size()
	var subjects: Array[int] = []
	subjects.assign(range(count))
	return subjects


## The names a thread's lines may use: {region}, such as "Plains", for a region thread;
## {event}, such as "dust storm", and {where}, such as "the Plains" or "the whole planet",
## for an event thread; none for a species thread, but {home}, the land where life
## began, for one marked "home". A region thread marked "near" also has {near}, the land
## they hold next to the region, from _near(). One marked "hunted" has {predators}, such as
## "reef snappers", when predators live there. A rival thread has {rival}, its name.
func _slots(kind: Dictionary, subject: int, game: RefCounted) -> Dictionary:
	if kind["subject"] == SPECIES:
		if kind.get("home", false):
			return {"home": _region_names[game.start_region]}
		return {}
	if kind["subject"] == RIVAL:
		return {"rival": game.rivals[subject]["name"]}
	if kind["subject"] == REGION:
		var slots := {"region": _region_names[subject]}
		var near := _near(game, subject)
		if kind.get("near", false) and near != NO_REGION:
			slots["near"] = _region_names[near]
		if kind.get("hunted", false) and game.predators.has(subject):
			var hunter: String = game.predator_kinds[game.predators[subject]["kind"]]["name"]
			slots["predators"] = "%ss" % hunter.to_lower()
		return slots
	var event: Dictionary = game.events[subject]
	var where := "the whole planet"
	if not EventFacts.is_global(game, event):
		var regions: Array = event["regions"]
		var held := regions.filter(func(id: int) -> bool: return game.populations.has(id))
		where = "the %s" % _region_names[held[0] if not held.is_empty() else regions[0]]
	# Lower case, since the name stands inside a sentence: "the radiation storm".
	var name: String = game.event_types[event["event_id"]]["name"]
	return {"event": name.to_lower(), "where": where}


## A beat of the case, in a line whose text this game has not told yet. When the case has
## told every line with these names, as for a second radiation storm over the Open Sea, it
## tells the case's "again" line, which says it happened once more. The spoken form keeps its
## line, since it names no land, or is empty if the passage said one of its sentences.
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
	var unsaid := Passage.unsaid(case["spoken"], _passage_said)
	var unsaid_choices: Array = choices.filter(func(i: int) -> bool: return unsaid.has(i))
	if not unsaid_choices.is_empty():
		choices = unsaid_choices
	elif not unsaid.is_empty():
		choices = unsaid
	var picked: int = _rng.pick(choices)
	used.append(picked)
	_used[used_key] = used
	# Cut short, the line would match no recorded voice line, so _fits leaves it untold.
	var spoken := Passage.say(case["spoken"][picked], _passage_said) if unsaid.has(picked) else ""
	var text := _filled(lines[picked], slots)
	if _told_texts.has(text) and case.has("again"):
		text = _again_text(case["again"], slots)
	return {
		"thread": thread["id"],
		"subject": thread["subject"],
		"beat": BEATS[index],
		"fact": case["fact"],
		"slots": thread["slots"],
		"text": text,
		"spoken": spoken,
		"line": picked,
	}


## The first of a case's "again" lines this game has not told yet, or the last when all are
## told. A case whose beat comes back often, such as a rival winning the same border fight
## again and again, has a list, so seed 27 no longer told one fight sentence three times.
func _again_text(again: Variant, slots: Dictionary) -> String:
	var lines: Array = again if again is Array else [again]
	for line: String in lines:
		if not _told_texts.has(_filled(line, slots)):
			return _filled(line, slots)
	return _filled(lines.back(), slots)


static func _filled(line: String, slots: Dictionary) -> String:
	var text := line
	for slot: String in slots:
		text = text.replace("{%s}" % slot, slots[slot])
	return text


## Both forms of the beats, with the beat added, fit the phone, and the beat says something.
static func _fits(told: Array, beat: Dictionary) -> bool:
	var beats := told + [beat]
	var fits := not str(beat["spoken"]).is_empty() and _sentences(beats) <= MAX_LINES
	for form: String in FORMS:
		fits = fits and _joined(beats, form).length() <= MAX_CHARS
	return fits


## The sentences of the beats, in the form that has more of them.
static func _sentences(beats: Array) -> int:
	var most := 0
	for form: String in FORMS:
		most = maxi(most, Passage.count(_joined(beats, form)))
	return most


## A thread clashes with another of the same subject, such as one event told twice, or
## with the same names, such as two volcanoes over the Plains or two threads on the
## Highlands: both would read as one story that contradicts itself. Threads that name
## nothing, such as the species' range and its generations, do not clash by names.
## The land a want lies next to is not what it is about, so {near} takes no part.
static func _clashes(thread: Dictionary, others: Array[Dictionary]) -> bool:
	var key := _key(thread)
	var names := subject_names(thread["slots"])
	return others.any(
		func(other: Dictionary) -> bool:
			return (
				_key(other) == key
				or (not names.is_empty() and subject_names(other["slots"]) == names)
			)
	)


## The slots that name what a thread is about: all but {near} and {home}.
static func subject_names(slots: Dictionary) -> Dictionary:
	var names := slots.duplicate()
	names.erase("near")
	names.erase("home")
	return names


static func _of_kind(thread: Dictionary, id: String) -> bool:
	return thread["id"] == id


static func _key(thread: Dictionary) -> String:
	return "%s:%d" % [thread["id"], thread["subject"]]


func _remember(game: RefCounted) -> void:
	_before = game.populations.duplicate()
	for region_id: int in game.predators:
		_predators_before[region_id] = game.predators[region_id]["count"]
	_most_regions = maxi(_most_regions, game.populations.size())
	_fit_before = game.region_map.by_biome(game.fit)
	for region_id: int in game.populations:
		_biomes_held[game.region_map.regions[region_id]["biome"]] = true


func _load(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for kind: Dictionary in data["threads"]:
		_kinds[kind["id"]] = kind
		_kind_order.append(kind["id"])
		if kind.has("choice"):
			_choice_kinds[kind["subject"]] = kind["id"]
	_end = data["end"]
	_return = data["return"]
	_shed = data[SHED_THREAD]
	_evolved = data[EVOLVED_THREAD]
	for id: String in DRIFT_THREADS:
		_drift[id] = data[id]
	for id: String in MomentBeats.LOADED_THREADS:
		_ties[id] = data[id]
