## Chapter 1 of the player's book, built from the narration's record: the seed's arrival,
## then the beats that mattered, and one closing line when the species has died out. It
## keeps every thread's open, peak and close and every choice, and drops the builds and
## the end thread, whose place the closing line takes. It also drops a spread or move
## into a region that a thread tells them reaching in the same turn, since both would say
## the same thing,
## and tells up to MAX_TRAITS traits taken in a row in one sentence. A gap of JOIN_TURNS
## turns or more between two kept beats starts a new paragraph with a join, such as
## "Seasons went by."; a paragraph of PARAGRAPH_SENTENCES or more also ends where a turn
## does, when enough is left for the next one. The lines of data/book.json are picked
## with the seed, so the same seed and the same choices give the same book.
##
##   for paragraph: String in Book.chapter_one(game): print(paragraph)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Story := preload("res://src/evolution/story.gd")
const Narration := preload("res://src/story/narration.gd")
const DEFAULT_PATH := "res://data/book.json"
const JOIN_TURNS := 4
const DROPPED_BEATS: Array[String] = ["build"]
const MAX_TRAITS := 3
## A paragraph this long ends at the next turn's start, and only when at least
## PARAGRAPH_SENTENCES_MIN sentences are left before the next join or the end.
const PARAGRAPH_SENTENCES := 6
const PARAGRAPH_SENTENCES_MIN := 3
const UNLOCK := "unlock"
## The facts of the beats that tell the species reaching a region, as a spread does.
const ARRIVAL_FACTS: Array[String] = ["region_new_kind", "region_new_water"]
## The kinds of sentences the book adds to the record's.
const JOIN := "join"
const CLOSING := "closing"


## The chapter as paragraphs, for the book screen.
static func chapter_one(game: RefCounted, path: String = DEFAULT_PATH) -> Array[String]:
	var told := sentences(game, path)
	var paragraphs: Array[String] = []
	var texts: Array[String] = []
	for i: int in told.size():
		var sentence := told[i]
		if not texts.is_empty() and _starts_paragraph(told, i, texts.size()):
			paragraphs.append(" ".join(texts))
			texts = []
		texts.append(sentence["text"])
	if not texts.is_empty():
		paragraphs.append(" ".join(texts))
	return paragraphs


static func _starts_paragraph(told: Array[Dictionary], index: int, length: int) -> bool:
	var sentence := told[index]
	if sentence["kind"] == JOIN:
		return true
	if length < PARAGRAPH_SENTENCES or sentence["turn"] == told[index - 1]["turn"]:
		return false
	var left := 0
	for next: int in range(index, told.size()):
		if told[next]["kind"] == JOIN:
			break
		left += 1
	return left >= PARAGRAPH_SENTENCES_MIN


## The chapter's sentences in order, each {"kind", "turn", "text"}: kind is a record
## kind of narration.gd, JOIN or CLOSING, and turn that of its record entry, or of the
## entry after a join or before the closing line.
static func sentences(game: RefCounted, path: String = DEFAULT_PATH) -> Array[Dictionary]:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var lines := _Lines.new(SeedRng.new(SeedRng.derive(game.world_seed, "book")))
	var narration: RefCounted = game.narration
	var told: Array[Dictionary] = []
	var last_turn := -1
	for entry: Dictionary in _with_traits_merged(_kept(narration.record)):
		var turn: int = entry["turn"]
		if last_turn >= 0 and turn - last_turn >= JOIN_TURNS:
			told.append(_sentence(JOIN, turn, lines.pick(JOIN, data["joins"], {})))
		told.append(_sentence(entry["kind"], turn, _text_of(entry, data, lines, game)))
		last_turn = entry.get("last_turn", turn)
	if narration.has_ended():
		told.append(_sentence(CLOSING, last_turn, lines.pick(CLOSING, data["closing"], {})))
	return told


static func _sentence(kind: String, turn: int, text: String) -> Dictionary:
	return {"kind": kind, "turn": turn, "text": text}


static func word_count(paragraphs: Array[String]) -> int:
	var count := 0
	for paragraph: String in paragraphs:
		count += paragraph.split(" ", false).size()
	return count


## The record's entries that the book tells, in order.
static func _kept(record: Array[Dictionary]) -> Array[Dictionary]:
	var opened := {}
	for entry: Dictionary in record:
		if _is_beat(entry) and ARRIVAL_FACTS.has(entry["fact"]):
			opened[_place_key(entry)] = true
	var kept: Array[Dictionary] = []
	for entry: Dictionary in record:
		if _is_beat(entry):
			if entry["thread"] == Narration.END_THREAD or DROPPED_BEATS.has(entry["beat"]):
				continue
		elif entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] != UNLOCK:
			if opened.has(_place_key(entry)):
				continue
		kept.append(entry)
	return kept


static func _is_beat(entry: Dictionary) -> bool:
	return entry["kind"] == Narration.RECORD_BEAT


static func _place_key(entry: Dictionary) -> String:
	return "%d:%s" % [entry["turn"], entry["slots"].get("region", "")]


## The entries with each run of up to MAX_TRAITS unlocks, no join apart, made into one
## entry whose trait slot names them all: "Magnet Sense, Plated Hide and Rust Lungs". A
## merged entry keeps its first turn and adds "last_turn", that of its last unlock.
static func _with_traits_merged(entries: Array[Dictionary]) -> Array[Dictionary]:
	var merged: Array[Dictionary] = []
	var names: Array[String] = []
	for entry: Dictionary in entries:
		var last: Dictionary = merged[-1] if not merged.is_empty() else {}
		if (
			_is_unlock(entry)
			and _is_unlock(last)
			and names.size() < MAX_TRAITS
			and entry["turn"] - last.get("last_turn", last["turn"]) < JOIN_TURNS
		):
			names.append(entry["slots"]["trait"])
			last["slots"] = {"trait": _listed(names)}
			last["last_turn"] = entry["turn"]
			continue
		merged.append(entry.duplicate())
		names.clear()
		if _is_unlock(entry):
			names.append(entry["slots"]["trait"])
	return merged


static func _is_unlock(entry: Dictionary) -> bool:
	return entry.get("kind") == Narration.RECORD_CHOICE and entry["choice"] == UNLOCK


## "A", "A and B", "A, B and C".
static func _listed(names: Array[String]) -> String:
	if names.size() == 1:
		return names[0]
	return "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]


## The entry's sentence in the book.
static func _text_of(
	entry: Dictionary, data: Dictionary, lines: _Lines, game: RefCounted
) -> String:
	match entry["kind"]:
		Narration.RECORD_ARRIVAL:
			return lines.pick("opening", data["opening"], _arrival_slots(entry, game))
		Narration.RECORD_CHOICE:
			var choice: String = entry["choice"]
			return lines.pick(choice, data["choices"][choice], entry["slots"])
	return entry["text"]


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
