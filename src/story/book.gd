## Chapter 1 of the player's book, built from the narration's record: the seed's arrival,
## then the beats that mattered, and one closing line when the species has died out, from
## "closing_by_end" of data/book.json when it has lines for the end fact that held. It
## keeps every thread's open, peak and close and every unlock, flee and stay, and drops the
## builds and the end thread, whose place the closing line takes. A spread
## or move that opens a region thread on its region is told by that thread's open beat, in
## the choice's place. Any other spread or move is kept only into a region the book has not
## named yet. A line of data/book.json whose text the book told already is picked only
## when its list has no other. A thread with a
## "book" list in data/threads.json keeps only the beats it lists. A gap of JOIN_TURNS
## turns or more between two kept beats starts a new paragraph with a join, such as
## "Seasons went by.", and so does a thread's open beat, where a new strand of the story
## starts, so a chapter of 40 turns does not read as one block. An open beat right after
## a join or another open beat joins that paragraph.
## The lines of data/book.json are picked with the seed, so the same seed and the same
## choices give the same book.
##
##   for paragraph: String in Book.chapter_one(game): print(paragraph)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Story := preload("res://src/evolution/story.gd")
const Narration := preload("res://src/story/narration.gd")
const DEFAULT_PATH := "res://data/book.json"
const JOIN_TURNS := 4
const DROPPED_BEATS: Array[String] = ["build"]
## The end thread's place is the closing line's, and a return beat's is the return line
## of its choice.
const DROPPED_THREADS: Array[String] = [Narration.END_THREAD, Narration.RETURN_THREAD]
## The fact of the strike beat that tells the species stayed in the event's path.
const STAYED_STRIKE := "event_struck_stayed"
## The kinds of sentences the book adds to the record's.
const JOIN := "join"
const CLOSING := "closing"


## The chapter as paragraphs, for the book screen.
static func chapter_one(game: RefCounted, path: String = DEFAULT_PATH) -> Array[String]:
	var paragraphs: Array[String] = []
	var texts: Array[String] = []
	var after_start := false
	for sentence: Dictionary in sentences(game, path):
		# An open beat right after a join or another open beat stays in its paragraph, so
		# neither stands alone: two threads that open together are told together.
		var starts: bool = sentence["kind"] == JOIN or (sentence["opens"] and not after_start)
		if starts and not texts.is_empty():
			paragraphs.append(" ".join(texts))
			texts = []
		texts.append(sentence["text"])
		after_start = sentence["kind"] == JOIN or sentence["opens"]
	if not texts.is_empty():
		paragraphs.append(" ".join(texts))
	return paragraphs


## The chapter's sentences in order, each {"kind", "turn", "text", "opens"}: kind is a
## record kind of narration.gd, JOIN or CLOSING, turn that of its record entry, or of the
## entry after a join or before the closing line, and opens whether it is a thread's open
## beat or a choice told by one.
static func sentences(game: RefCounted, path: String = DEFAULT_PATH) -> Array[Dictionary]:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var lines := _Lines.new(SeedRng.new(SeedRng.derive(game.world_seed, "book")))
	var narration: RefCounted = game.narration
	var told: Array[Dictionary] = []
	var last_turn := -1
	var told_for_choice := _opens_told_for_choices(narration)
	var repeats := _repeated_moves(narration, told_for_choice)
	repeats.merge(_answers_told_twice(narration))
	var told_once := {}
	for index: int in narration.record.size():
		if repeats.has(index) or told_for_choice.values().has(index):
			continue
		var entry: Dictionary = narration.record[index]
		var told_entry: Dictionary = (
			narration.record[told_for_choice[index]] if told_for_choice.has(index) else entry
		)
		var text: String = (
			told_entry["text"] if told_for_choice.has(index) else _text_of(entry, data, lines, game)
		)
		var once_key := _once_key(entry, narration)
		if text.is_empty() or told_once.has(once_key):
			continue
		if not once_key.is_empty():
			told_once[once_key] = true
		lines.told[text] = true
		var turn: int = entry["turn"]
		if last_turn >= 0 and turn - last_turn >= JOIN_TURNS:
			told.append(_sentence(JOIN, turn, lines.pick(JOIN, data["joins"], {})))
		var sentence := _sentence(entry["kind"], turn, text)
		sentence["opens"] = told_entry.get("beat", "") == "open"
		told.append(sentence)
		last_turn = turn
	if narration.has_ended():
		var closings: Array = data["closing_by_end"].get(_end_fact(narration), data["closing"])
		told.append(_sentence(CLOSING, last_turn, lines.pick(CLOSING, closings, {})))
	return told


## "<thread>:<subject>" for a beat of a "book_once" thread, of which the book tells one beat
## per subject, or "" for any other entry.
static func _once_key(entry: Dictionary, narration: RefCounted) -> String:
	if entry["kind"] != Narration.RECORD_BEAT or not narration.is_once_in_book(entry["thread"]):
		return ""
	return "%s:%d" % [entry["thread"], entry["subject"]]


## The fact of the end beat that told why the species died out, such as "rival_took_land".
static func _end_fact(narration: RefCounted) -> String:
	for entry: Dictionary in narration.record:
		if entry.get("thread", "") == Narration.END_THREAD:
			return entry["fact"]
	return ""


## The record indices of the lines that tell an answer to an event a second time, which
## seed 175's book needed to stay within its length once flee and stay were choices:
## the open beat of the land a flee reached on its turn, after "They escaped the volcano
## into the Open Sea.", and a stay whose event's strike tells it, as "The ice age struck
## the whole planet, and they took it where they stood."
static func _answers_told_twice(narration: RefCounted) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var twice := {}
	for i: int in record.size():
		var choice: Dictionary = record[i]
		if choice["kind"] != Narration.RECORD_CHOICE:
			continue
		if choice["choice"] == "flee":
			for j: int in range(i + 1, record.size()):
				var beat: Dictionary = record[j]
				if beat["turn"] != choice["turn"]:
					break
				if (
					beat["kind"] == Narration.RECORD_BEAT
					and beat["beat"] == "open"
					and beat["slots"].get("region", "") == choice["slots"]["region"]
				):
					twice[j] = true
		elif choice["choice"] == "stay":
			var strike := _strike_after(narration, i, choice["slots"]["event"])
			if strike.get("fact", "") == STAYED_STRIKE:
				twice[i] = true
	return twice


## The first kept strike beat of the event named event after the record entry at index,
## or empty.
static func _strike_after(narration: RefCounted, index: int, event: String) -> Dictionary:
	for entry: Dictionary in narration.record.slice(index + 1):
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and (entry["fact"] as String).begins_with("event_struck")
			and entry["slots"].get("event", "") == event
			and _is_kept_beat(entry, narration)
		):
			return entry
	return {}


## Index of a spread or move choice in the record → index of the kept open beat of the
## region thread it starts on the same turn. The open beat is told in the choice's place,
## since both say the same: "They spread across the Shallows. Some of them crossed into the
## Shallows, a new kind of land." An open beat the book leaves out as a flee's is told by
## no choice: seed 15 spread into the Volcanic Vents and fled the dust storm into them on
## the same turn, and its book told "In the Volcanic Vents, a few of them settled on new
## ground. The dust storm drove them into the Volcanic Vents." The flee line tells both.
static func _opens_told_for_choices(narration: RefCounted) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var flee_opens := _answers_told_twice(narration)
	var pairs := {}
	for i: int in record.size():
		var choice: Dictionary = record[i]
		if choice["kind"] != Narration.RECORD_CHOICE:
			continue
		if not Narration.MOVE_CHOICES.has(choice["choice"]):
			continue
		for j: int in range(i + 1, record.size()):
			var beat: Dictionary = record[j]
			if beat["turn"] != choice["turn"]:
				break
			if (
				beat["kind"] == Narration.RECORD_BEAT
				and beat["beat"] == "open"
				and beat["slots"].get("region", "") == choice["slots"]["region"]
				and _is_kept_beat(beat, narration)
				and not flee_opens.has(j)
				and not pairs.values().has(j)
			):
				pairs[i] = j
				break
	return pairs


## The record indices of the spread and move notes the book leaves out: those into a
## region the book has named already while the species still held a land of that name,
## and those into a region a kept beat of the same turn names, since that beat tells the
## move. Without them, a book of 40 turns ran past its length with "Some of them spread
## into the Plains." again and again. A return into a land they had left is kept, or the
## book would jump from "none of them there" to "they were still there". So is a spread
## or a move into a land a kept event beat or a flee told them gone from: "held" counts lands by
## name, and seed 175 held one Plains while it spread back into the other one, which the
## volcano had found empty. A choice told by its open beat (told_for_choice) is never left
## out, since the open beat is then told in its place. Narration notes the return as
## "returning".
static func _repeated_moves(narration: RefCounted, told_for_choice: Dictionary) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var named := {}
	var repeats := {}
	for index: int in record.size():
		var entry: Dictionary = record[index]
		match entry["kind"]:
			Narration.RECORD_ARRIVAL:
				named[entry["region"]] = true
			Narration.RECORD_BEAT:
				if _is_kept_beat(entry, narration) and entry["slots"].has("region"):
					named[entry["slots"]["region"]] = true
			Narration.RECORD_CHOICE:
				if not Narration.MOVE_CHOICES.has(entry["choice"]):
					continue
				var region: String = entry["slots"]["region"]
				var told_and_held: bool = named.has(region) and entry["held"]
				var repeated: bool = (
					(told_and_held and not entry["returning"])
					or _beat_names_in_turn(record, index, region, narration)
				)
				if repeated and not told_for_choice.has(index):
					repeats[index] = true
				named[region] = true
	return repeats


## Whether a kept beat of the same turn as the choice at index names region.
static func _beat_names_in_turn(
	record: Array[Dictionary], index: int, region: String, narration: RefCounted
) -> bool:
	var turn: int = record[index]["turn"]
	for entry: Dictionary in record.slice(index + 1):
		if entry["turn"] != turn:
			return false
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and _is_kept_beat(entry, narration)
			and entry["slots"].get("region", "") == region
		):
			return true
	return false


static func _is_kept_beat(entry: Dictionary, narration: RefCounted) -> bool:
	return (
		not DROPPED_THREADS.has(entry["thread"])
		and not DROPPED_BEATS.has(entry["beat"])
		and narration.is_in_book(entry["thread"], entry["beat"])
	)


static func _sentence(kind: String, turn: int, text: String) -> Dictionary:
	return {"kind": kind, "turn": turn, "text": text, "opens": false}


static func word_count(paragraphs: Array[String]) -> int:
	var count := 0
	for paragraph: String in paragraphs:
		count += paragraph.split(" ", false).size()
	return count


## The entry's sentence in the book, or "" when the book leaves it out.
static func _text_of(
	entry: Dictionary, data: Dictionary, lines: _Lines, game: RefCounted
) -> String:
	match entry["kind"]:
		Narration.RECORD_ARRIVAL:
			return lines.pick("opening", data["opening"], _arrival_slots(entry, game))
		Narration.RECORD_CHOICE:
			var choice: String = entry["choice"]
			if entry.get("returning", false):
				var list_name := "%s_back" % choice
				return lines.pick(list_name, data["returns"][choice], entry["slots"])
			return lines.pick(choice, data["choices"][choice], entry["slots"])
		Narration.RECORD_BEAT:
			return entry["text"] if _is_kept_beat(entry, game.narration) else ""
	return ""


## The planet and its life in the words of story.gd: "warm", "bright", "water seas".
static func _arrival_slots(entry: Dictionary, game: RefCounted) -> Dictionary:
	return {
		"temperature": Story.LEVEL_WORDS["temperature"][game.planet.temperature],
		"light": Story.LEVEL_WORDS["light"][game.planet.light],
		"seas": Story.LIQUID_WORDS[game.planet.liquid],
		"chemistry": (game.chemistry["name"] as String).to_lower(),
		"region": entry["region"],
	}


## Picks a line of a list among those not told yet, so the book repeats a line only after
## it has told all of its list, and fills in its slots. When a list starts over, its last
## line is left out of the first pick, so no line follows itself. A line whose filled-in text
## is in told is picked only when the list has no other, so a second flee from a volcano
## into the Deep Caves is not told in the words of the first.
class _Lines:
	extends RefCounted

	## The texts the book has told so far.
	var told: Dictionary = {}
	var _rng: SeedRng
	## List name → indices told since the last time all were.
	var _used: Dictionary = {}

	func _init(rng: SeedRng) -> void:
		_rng = rng

	func pick(list_name: String, list: Array, slots: Dictionary) -> String:
		var used: Array = _used.get(list_name, [])
		if used.size() >= list.size():
			used = [used[-1]] if list.size() > 1 else []
		var fresh: Array = range(list.size()).filter(func(i: int) -> bool: return not used.has(i))
		var untold: Array = range(list.size()).filter(
			func(i: int) -> bool: return not told.has(_filled(list[i], slots))
		)
		var choices: Array = fresh.filter(func(i: int) -> bool: return untold.has(i))
		if choices.is_empty():
			choices = untold if not untold.is_empty() else fresh
		var picked: int = _rng.pick(choices)
		used.append(picked)
		_used[list_name] = used
		return _filled(list[picked], slots)

	static func _filled(line: String, slots: Dictionary) -> String:
		var text := line
		for slot: String in slots:
			text = text.replace("{%s}" % slot, slots[slot])
		return text
