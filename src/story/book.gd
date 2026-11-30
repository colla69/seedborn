## Chapter 1 of the player's book, built from the narration's record: the seed's arrival,
## then the beats that mattered, and one closing line when the species has died out. It
## keeps every thread's open, peak and close and every unlock, and drops the builds, the
## quiet lines and the end thread, whose place the closing line takes. It keeps a spread or
## a move only into a region it has not named yet. A thread with a
## "book" list in data/threads.json keeps only the beats it lists. A gap of JOIN_TURNS
## turns or more between two kept beats starts a new paragraph with a join, such as
## "Seasons went by."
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
## The end thread's place is the closing line's, and a quiet turn's is a join's.
const DROPPED_THREADS: Array[String] = [Narration.END_THREAD, Narration.QUIET_THREAD]
## The choices that take the species into a region, noted with {"region"}.
const MOVE_CHOICES: Array[String] = ["spread", "move"]
## The facts of event beats that tell the species gone from the event's land.
const GONE_FACTS: Array[String] = ["event_fled", "event_struck_fled"]
## The kinds of sentences the book adds to the record's.
const JOIN := "join"
const CLOSING := "closing"


## The chapter as paragraphs, for the book screen.
static func chapter_one(game: RefCounted, path: String = DEFAULT_PATH) -> Array[String]:
	var paragraphs: Array[String] = []
	var texts: Array[String] = []
	for sentence: Dictionary in sentences(game, path):
		if sentence["kind"] == JOIN and not texts.is_empty():
			paragraphs.append(" ".join(texts))
			texts = []
		texts.append(sentence["text"])
	if not texts.is_empty():
		paragraphs.append(" ".join(texts))
	return paragraphs


## The chapter's sentences in order, each {"kind", "turn", "text"}: kind is a record
## kind of narration.gd, JOIN or CLOSING, and turn that of its record entry, or of the
## entry after a join or before the closing line.
static func sentences(game: RefCounted, path: String = DEFAULT_PATH) -> Array[Dictionary]:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var lines := _Lines.new(SeedRng.new(SeedRng.derive(game.world_seed, "book")))
	var narration: RefCounted = game.narration
	var told: Array[Dictionary] = []
	var last_turn := -1
	var repeats := _repeated_moves(narration)
	for index: int in narration.record.size():
		if repeats.has(index):
			continue
		var entry: Dictionary = narration.record[index]
		var text := _text_of(entry, data, lines, game)
		if text.is_empty():
			continue
		var turn: int = entry["turn"]
		if last_turn >= 0 and turn - last_turn >= JOIN_TURNS:
			told.append(_sentence(JOIN, turn, lines.pick(JOIN, data["joins"], {})))
		told.append(_sentence(entry["kind"], turn, text))
		last_turn = turn
	if narration.has_ended():
		told.append(_sentence(CLOSING, last_turn, lines.pick(CLOSING, data["closing"], {})))
	return told


## The record indices of the spread and move notes the book leaves out: those into a
## region the book has named already while the species still held a land of that name,
## and those into a region a kept beat of the same turn names, since that beat tells the
## move. Without them, a book of 40 turns ran past its length with "Some of them spread
## into the Plains." again and again. A return into a land they had left is kept, or the
## book would jump from "none of them there" to "they were still there". So is a spread
## or a move into a land a kept event beat told them gone from: "held" counts lands by
## name, and seed 175 held one Plains while it spread back into the other one, which the
## volcano had found empty.
static func _repeated_moves(narration: RefCounted) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var named := {}
	var repeats := {}
	# The {where} of the lands the book last told them gone from, such as "the Plains".
	var left := {}
	for index: int in record.size():
		var entry: Dictionary = record[index]
		match entry["kind"]:
			Narration.RECORD_ARRIVAL:
				named[entry["region"]] = true
			Narration.RECORD_BEAT:
				if not _is_kept_beat(entry, narration):
					continue
				if entry["slots"].has("region"):
					named[entry["slots"]["region"]] = true
				if GONE_FACTS.has(entry["fact"]):
					left[entry["slots"]["where"]] = true
			Narration.RECORD_CHOICE:
				if not MOVE_CHOICES.has(entry["choice"]):
					continue
				var region: String = entry["slots"]["region"]
				var told_and_held: bool = named.has(region) and entry["held"]
				var returning: bool = left.erase("the %s" % region)
				if (
					(told_and_held and not returning)
					or _beat_names_in_turn(record, index, region, narration)
				):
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
	return {"kind": kind, "turn": turn, "text": text}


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
## line is left out of the first pick, so no line follows itself.
class _Lines:
	extends RefCounted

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
		var picked: int = _rng.pick(fresh)
		used.append(picked)
		_used[list_name] = used
		var text: String = list[picked]
		for slot: String in slots:
			text = text.replace("{%s}" % slot, slots[slot])
		return text
