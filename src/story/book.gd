## Chapter 1 of the player's book, built from the narration's record: the seed's arrival,
## then the beats that mattered, and one closing line when the species has died out, from
## "closing_by_end" of data/book.json when it has lines for the end fact that held, or from
## WOKE when it evolved the Spark of Mind. It
## keeps every thread's open, peak and close, every flee, stay, spread and move, and every
## unlock, and drops the builds and the end thread, whose place the closing line takes. A
## spread or move that opens a region thread on its region is told by that thread's open
## beat, in the choice's place. Any other spread or move is kept only into a region the
## book has not named yet. A line of data/book.json whose text the book told already is
## picked only when its list has no other; a shed or drift is then told in the narration's
## own line, or left out when that was told too. A thread with a "book" list in data/threads.json
## keeps only the beats it lists.
##
## So the chapter reads as a story and not a list (issue #185):
## - An event is told in two sentences: its open with the answer to it, from "event_opens"
##   by answer, and its close, from "event_ends" by close fact, in place of its peak.
## - A fight is told in one sentence, from "fights": the rival's peak, which also says who
##   the rival is. The fight choices on that rival are left out.
## - A thread of UNFINISHED_DROPPED that the book never tells past its open, such as a
##   drought still to come when the chapter ends, is left out, its answer too.
## - An unlock is told as the answer to what it answered, when the record keeps a reason
##   (src/story/unlock_reasons.gd): before the close of the event it helped them bear, or
##   of the hunters it kept off, or before the first sentence that takes them into the land
##   it opened, when that comes within JOIN_TURNS turns. Every other unlock waits, and
##   those of a paragraph are told together in one sentence at its end, or after the close
##   of the event told in it.
## - A paragraph starts at a gap of JOIN_TURNS turns or more, or at a thread's open beat,
##   unless an open beat just started one. Every paragraph after the first starts with a
##   lead from "leads", tied to the sentence before: "Years after the fight with the
##   Quopax, ...". A first word a lead cannot put in lower case takes a join instead.
## The lines of data/book.json are picked with the seed, so the same seed and the same
## choices give the same book.
##
##   for paragraph: String in Book.chapter_one(game): print(paragraph)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Story := preload("res://src/evolution/story.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const Split := preload("res://src/game/split.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const BookOnce := preload("res://src/story/book_once.gd")
const DEFAULT_PATH := "res://data/book.json"
const JOIN_TURNS := 4
const DROPPED_BEATS: Array[String] = ["build"]
## The end thread's place is the closing line's, and a return beat's is the return line
## of its choice. A drift is told by its loss's choice line; its passages, told again each
## time a trait drifts, would repeat. A neighbour met or land shared is a small moment; the
## book keeps the bond and the turn to competitors.
const DROPPED_THREADS: Array[String] = [
	MomentBeats.NEIGHBOUR_THREAD,
	Narration.END_THREAD,
	Narration.RETURN_THREAD,
	Narration.SHED_THREAD,
	MomentBeats.SPLIT_THREAD,
	MomentBeats.KIN_THREAD,
	Narration.DRIFT_WARN_THREAD,
	Narration.DRIFT_THREAD,
	Narration.DRIFT_HELD_THREAD,
]
## The fact of the strike beat that tells the species stayed in the event's path.
const STAYED_STRIKE := "event_struck_stayed"
const EVENT_THREAD := "planet_event"
const RIVAL_THREAD := "rival"
const PREDATOR_THREAD := "predator"
const WANT_THREAD := "want"
## The threads the book leaves out when it tells neither their peak nor their close, so no
## strand of the story stops halfway: "They braced for the drought." as the last line.
const UNFINISHED_DROPPED: Array[String] = [EVENT_THREAD, PREDATOR_THREAD, WANT_THREAD]
## The answers to an event, as "event_opens" of data/book.json names them.
const ANSWERS: Array[String] = ["flee", "flee_nearby", "flee_memory", "flee_memory_nearby", "stay"]
## The answers that name their refuge in {"region"}, as "They left for the Highlands".
const NAMED_FLEES: Array[String] = ["flee", "flee_memory"]
const NO_ANSWER := "none"
## The choices that take a trait away: the player's shed and the land's drift.
const LOSS_CHOICES: Array[String] = ["shed", Narration.DRIFT_THREAD]
## The choices the book leaves out: a drift announced may yet be stopped, and a stopped
## one changed nothing.
const UNTOLD_CHOICES: Array[String] = [Narration.DRIFT_WARN_THREAD, Narration.DRIFT_HELD_THREAD]
## The lists of data/book.json that tell an unlock as the trait that opened a land.
const LAND_LISTS: Array[String] = ["unlocks_for_wanted", "unlocks_for_land"]
## The kinds of sentences the book adds to the record's.
const JOIN := "join"
const CLOSING := "closing"
## The list of data/book.json for the line that names the kin that outlived the species.
const KIN_LIVED_ON := "kin_lived_on"
## The list of data/book.json for the closing line of a species that evolved the Spark of
## Mind: it woke, and its story goes on.
const WOKE := "closing_woke"
const TRAITS := "traits"
## The first words of a sentence that a lead may put in lower case: "Over the Plains, ..."
## becomes "Years after the volcano, over the Plains, ...". A name, such as a trait's,
## keeps its capital, so a paragraph that starts with one takes a join instead.
const LOWER_WORDS: Array[String] = [
	"A",
	"An",
	"Across",
	"Another",
	"At",
	"Behind",
	"Beyond",
	"From",
	"In",
	"It",
	"Many",
	"Next",
	"None",
	"Nothing",
	"One",
	"Over",
	"Part",
	"Signs",
	"Some",
	"Something",
	"The",
	"Their",
	"They",
	"This",
	"With",
]


## The chapter as paragraphs, for the book screen.
static func chapter_one(game: RefCounted, path: String = DEFAULT_PATH) -> Array[String]:
	var paragraphs: Array[String] = []
	var texts: Array[String] = []
	for sentence: Dictionary in sentences(game, path):
		if sentence["starts"] and not texts.is_empty():
			paragraphs.append(" ".join(texts))
			texts = []
		texts.append(sentence["text"])
	if not texts.is_empty():
		paragraphs.append(" ".join(texts))
	return paragraphs


## The chapter's sentences in order, each {"kind", "turn", "text", "opens", "starts"}:
## kind is a record kind of narration.gd, JOIN, TRAITS or CLOSING, turn that of its record
## entry, opens whether it is a thread's open beat or a choice told by one, and starts
## whether it starts a paragraph. A sentence that tells a land closed has "closed_land",
## and one that tells the traits that opened a land has "opened_land", the land's name.
static func sentences(game: RefCounted, path: String = DEFAULT_PATH) -> Array[Dictionary]:
	return _written(game, path).told


## The writer once it has written the chapter: its sentences in told, and the traits it
## left out of them in untold_traits.
static func _written(game: RefCounted, path: String) -> _Writer:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var lines := _Lines.new(SeedRng.new(SeedRng.derive(game.world_seed, "book")))
	var narration: RefCounted = game.narration
	var plan := _plan(narration)
	var told_for_choice: Dictionary = plan["told_for_choice"]
	var writer := _Writer.new(data, lines, plan["once"])
	var told_once := {}
	for index: int in narration.record.size():
		if plan["skip"].has(index):
			continue
		var entry: Dictionary = narration.record[index]
		if plan["plain"].has(index):
			var trait_name: String = entry["slots"]["trait"]
			if trait_name == TraitCatalog.SPARK_NAME:
				# The chapter's last step gets a sentence of its own: in a list, "Mist Fronds
				# and Spark of Mind took shape" (seed 27), it read as one more trait.
				writer.flush()
				writer.tell_alone(trait_name, entry["turn"])
			else:
				writer.hold(trait_name, entry["turn"])
			continue
		if LOSS_CHOICES.has(entry.get("choice", "")):
			# A held unlock told after the loss would grow the trait back: seed 42 read "Then
			# Lodestone Arms faded from their young. ... Bit by bit, Lodestone Arms took
			# shape." One the paragraph cannot tell came and went unseen, and a trait the
			# book never named cannot be told lost.
			writer.flush()
			var lost: String = entry["slots"]["trait"]
			if writer.is_held(lost):
				writer.forget(lost)
				continue
			if not writer.told_traits.has(lost):
				continue
		var told_entry: Dictionary = (
			narration.record[told_for_choice[index]] if told_for_choice.has(index) else entry
		)
		var text := ""
		if plan["texts"].has(index):
			text = _picked(plan["texts"][index], data, lines)
		elif told_for_choice.has(index):
			text = told_entry["text"]
		else:
			text = _text_of(entry, data, lines, game)
		if lines.told.has(text) and LOSS_CHOICES.has(entry.get("choice", "")):
			text = _untold_loss_beat(narration, index, lines)
		var once_key := _once_key(entry, narration)
		if text.is_empty() or told_once.has(once_key):
			continue
		if not once_key.is_empty():
			told_once[once_key] = true
		lines.told[text] = true
		var opens: bool = told_entry.get("beat", "") == "open"
		for group: Dictionary in plan["before"].get(index, []):
			var traits := _sentence(TRAITS, entry["turn"], writer.group_text(group))
			traits["opens"] = opens
			if LAND_LISTS.has(group["list"]):
				traits["opened_land"] = group["slots"]["region"]
			writer.add(traits)
			opens = false
		var sentence := _sentence(entry["kind"], entry["turn"], text)
		sentence["opens"] = opens
		sentence.merge(plan["marks"].get(index, {}))
		writer.add(sentence)
	writer.flush()
	writer.drop_held()
	if narration.has_ended():
		var closings: Array = data["closing_by_end"].get(_end_fact(narration), data["closing"])
		writer.add(_sentence(CLOSING, writer.last_turn, lines.pick(CLOSING, closings, {})))
		var kin_text := _kin_lived_on(game, data, lines)
		if not kin_text.is_empty():
			writer.add(_sentence(CLOSING, writer.last_turn, kin_text))
	elif game.chapter_done():
		writer.add(_sentence(CLOSING, writer.last_turn, lines.pick(WOKE, data[WOKE], {})))
	return writer


## The book's last line when the species died out and kin live: one sentence from
## KIN_LIVED_ON for each living kin, in rival order, with {kin}, its name, and {land}, the
## land of its largest region, the lowest id on a tie. Empty when the species lives or no
## kin does.
static func _kin_lived_on(game: RefCounted, data: Dictionary, lines: _Lines) -> String:
	if not game.populations.is_empty():
		return ""
	var texts: Array[String] = []
	for rival: Dictionary in game.rivals:
		var held: Dictionary = rival["populations"]
		if not Split.is_kin(rival) or held.is_empty():
			continue
		var ids: Array = held.keys()
		ids.sort()
		var largest: int = ids[0]
		for region_id: int in ids:
			if held[region_id] > held[largest]:
				largest = region_id
		var slots := {"kin": rival["name"], "land": game._region_names[largest]}
		texts.append(lines.pick(KIN_LIVED_ON, data[KIN_LIVED_ON], slots))
	return " ".join(texts)


## What the book does with each record entry, by record index:
## - "skip": left out;
## - "texts": told with a line of data/book.json, as {"list", "key", "slots"};
## - "marks": fields its sentence gets, "event_open" or "event_end" with the event's
##   subject, and "lead", the lead the next paragraph takes from it;
## - "before": groups of unlocks told right before it, each {"list", "slots", "traits"};
## - "plain": unlocks told with no reason, in the paragraph's group;
## - "told_for_choice": as _opens_told_for_choices() gives it.
static func _plan(narration: RefCounted) -> Dictionary:
	var told_for_choice := _opens_told_for_choices(narration)
	var skip := _repeated_moves(narration, told_for_choice)
	skip.merge(_answers_told_twice(narration))
	for index: int in told_for_choice.values():
		skip[index] = true
	var plan := {
		"skip": skip,
		"texts": {},
		"marks": {},
		"before": {},
		"plain": {},
		"answer_open": {},
		"events_told": {},
		"told_for_choice": told_for_choice,
	}
	var instances := _instances(narration)
	plan["once"] = BookOnce.plan(narration.record, instances)
	skip.merge(plan["once"]["skip"])
	for instance: Dictionary in instances:
		if not instance.get("dropped", false):
			_plan_instance(plan, instance, narration)
	_plan_unlocks(plan, instances, narration)
	return plan


## One telling of a thread on one subject in the record: {"thread", "subject", "slots",
## "beats" (record indices of its kept beats), "open", "peak", "close" (record indices of
## those kept beats, or -1), "answer" (record index of the answer to its event, or -1)}.
static func _instances(narration: RefCounted) -> Array[Dictionary]:
	var record: Array[Dictionary] = narration.record
	var going := {}
	var all: Array[Dictionary] = []
	for index: int in record.size():
		var entry: Dictionary = record[index]
		if entry["kind"] != Narration.RECORD_BEAT or not _is_kept_beat(entry, narration):
			continue
		var key := "%s:%d" % [entry["thread"], entry["subject"]]
		var instance: Dictionary = going.get(key, {})
		if entry["beat"] == "open" or instance.is_empty():
			instance = {
				"thread": entry["thread"],
				"subject": entry["subject"],
				"slots": entry["slots"],
				"beats": [],
				"open": -1,
				"peak": -1,
				"close": -1,
				"answer": -1,
			}
			going[key] = instance
			all.append(instance)
		(instance["beats"] as Array).append(index)
		# The first peak, the one "book_once" tells: a rival fights often, and seed 27 told
		# its first fight in the old words while "fights" went to the last one.
		if entry["beat"] in ["open", "close"] or (entry["beat"] == "peak" and instance["peak"] < 0):
			instance[entry["beat"]] = index
		if entry["beat"] == "close":
			going.erase(key)
	for instance: Dictionary in all:
		if instance["thread"] == EVENT_THREAD and instance["open"] >= 0:
			instance["answer"] = _answer_to(narration, instance)
	return all


## The record index of the first flee or stay after the event's open beat that names the
## event, before its close, or -1.
static func _answer_to(narration: RefCounted, instance: Dictionary) -> int:
	var record: Array[Dictionary] = narration.record
	var last: int = instance["close"] if instance["close"] >= 0 else record.size() - 1
	for index: int in range(instance["open"] + 1, last + 1):
		var entry: Dictionary = record[index]
		if (
			entry["kind"] == Narration.RECORD_CHOICE
			and ANSWERS.has(entry["choice"])
			and entry["slots"].get("event", "") == instance["slots"]["event"]
		):
			return index
	return -1


static func _plan_instance(plan: Dictionary, instance: Dictionary, narration: RefCounted) -> void:
	var skip: Dictionary = plan["skip"]
	var finished: bool = instance["peak"] >= 0 or instance["close"] >= 0
	if UNFINISHED_DROPPED.has(instance["thread"]) and not finished:
		for index: int in instance["beats"]:
			skip[index] = true
		if instance["answer"] >= 0:
			skip[instance["answer"]] = true
		instance["dropped"] = true
		return
	match instance["thread"]:
		EVENT_THREAD:
			if instance.get("again", false):
				_plan_event_again(plan, instance, narration)
			else:
				_plan_event(plan, instance, narration)
		RIVAL_THREAD:
			_plan_fight(plan, instance, narration)
		WANT_THREAD:
			# The want's open tells the map, not something that happened: "Long after, the
			# Plains began where the Open Sea ended." read as if the Plains came late.
			if instance["open"] >= 0:
				plan["marks"][instance["open"]] = {
					"no_lead": true, "closed_land": instance["slots"]["region"]
				}


## An event in two sentences: its open with its answer, and its close in place of its peak.
static func _plan_event(plan: Dictionary, instance: Dictionary, narration: RefCounted) -> void:
	if instance["open"] < 0:
		return
	var record: Array[Dictionary] = narration.record
	var slots: Dictionary = {
		"event": instance["slots"]["event"], "where": instance["slots"]["where"]
	}
	var answer := NO_ANSWER
	if instance["answer"] >= 0:
		var choice: Dictionary = record[instance["answer"]]
		answer = choice["choice"]
		if choice["slots"].has("region"):
			slots["region"] = choice["slots"]["region"]
		plan["skip"][instance["answer"]] = true
		plan["answer_open"][instance["answer"]] = instance["open"]
	# The same event over the same land again is told in "again" words, so four dust storms
	# over the Highlands do not run out of lines.
	var seen := "%s|%s" % [slots["event"], slots["where"]]
	var list := "event_opens_again" if plan["events_told"].has(seen) else "event_opens"
	plan["events_told"][seen] = true
	plan["texts"][instance["open"]] = {"list": list, "key": answer, "slots": slots}
	plan["marks"][instance["open"]] = {"event_open": instance["subject"]}
	var end: int = instance["peak"]
	if instance["close"] >= 0:
		end = instance["close"]
		if instance["peak"] >= 0:
			plan["skip"][instance["peak"]] = true
		var fact: String = record[end]["fact"]
		plan["texts"][end] = {"list": "event_ends", "key": fact, "slots": slots}
	instance["end"] = end
	plan["marks"][end] = {
		"event_end": instance["subject"],
		"lead": {"key": "event", "slots": {"event": slots["event"]}},
	}


## A later event of a kind told before, in one sentence at its end from "event_again".
## Its warning, answer and strike are left out (book_once.gd).
static func _plan_event_again(
	plan: Dictionary, instance: Dictionary, narration: RefCounted
) -> void:
	var close: int = instance["close"]
	var slots := {"event": instance["slots"]["event"], "where": instance["slots"]["where"]}
	var fact: String = narration.record[close]["fact"]
	plan["texts"][close] = {"list": "event_again", "key": fact, "slots": slots}
	plan["marks"][close] = {
		"event_end": instance["subject"],
		"lead": {"key": "event", "slots": {"event": slots["event"]}},
	}
	instance["end"] = close


## A fight in one sentence: the rival's peak, which says who the rival is, in place of the
## fight choices on it.
static func _plan_fight(plan: Dictionary, instance: Dictionary, narration: RefCounted) -> void:
	if instance["peak"] < 0:
		return
	var record: Array[Dictionary] = narration.record
	var peak: Dictionary = record[instance["peak"]]
	var slots := {"rival": instance["slots"]["rival"]}
	if not plan["texts"].has(instance["peak"]):
		plan["texts"][instance["peak"]] = {"list": "fights", "key": peak["fact"], "slots": slots}
		plan["marks"][instance["peak"]] = {"lead": {"key": "rival", "slots": slots}}
	for index: int in record.size():
		var entry: Dictionary = record[index]
		if entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == "fight":
			if entry["slots"]["rival"] == slots["rival"]:
				plan["skip"][index] = true


## Where each unlock is told: before the sentence it answers, or with the plain ones.
static func _plan_unlocks(
	plan: Dictionary, instances: Array[Dictionary], narration: RefCounted
) -> void:
	var record: Array[Dictionary] = narration.record
	for index: int in record.size():
		var entry: Dictionary = record[index]
		if entry["kind"] != Narration.RECORD_CHOICE or entry["choice"] != "unlock":
			continue
		if plan["skip"].has(index):
			continue
		var why: Dictionary = entry.get("why", {})
		var group := _answered_by(why, index, instances, narration, plan)
		# Moved to a later entry past its shed, the trait would grow back after it was lost.
		if (
			group.is_empty()
			or _shed_before(record, entry["slots"]["trait"], index, group["target"])
		):
			plan["plain"][index] = true
			continue
		plan["skip"][index] = true
		var target: int = group["target"]
		var groups: Array = plan["before"].get(target, [])
		var same: Array = groups.filter(
			func(other: Dictionary) -> bool: return other["list"] == group["list"]
		)
		if same.is_empty():
			group["traits"] = [entry["slots"]["trait"]]
			groups.append(group)
		else:
			(same[0]["traits"] as Array).append(entry["slots"]["trait"])
		plan["before"][target] = groups


## True when the trait is shed or lost to drift between the record entries from and to.
static func _shed_before(record: Array[Dictionary], trait_name: String, from: int, to: int) -> bool:
	for index: int in range(from + 1, to):
		var entry: Dictionary = record[index]
		if entry["kind"] == Narration.RECORD_CHOICE and LOSS_CHOICES.has(entry["choice"]):
			if entry["slots"]["trait"] == trait_name:
				return true
	return false


## The group an unlock at index joins for its reason, {"target", "list", "slots"}, or
## empty when the book tells none of what it answered.
static func _answered_by(
	why: Dictionary,
	index: int,
	instances: Array[Dictionary],
	narration: RefCounted,
	plan: Dictionary
) -> Dictionary:
	for instance: Dictionary in instances:
		if instance.get("dropped", false):
			continue
		if (
			instance["thread"] == EVENT_THREAD
			and why.get("event", -1) == instance["subject"]
			and instance.get("end", -1) > index
			and not _fled(instance, narration)
		):
			return {
				"target": instance["end"],
				"list": "unlocks_for_event",
				"slots": {"event": instance["slots"]["event"]},
			}
		if (
			instance["thread"] == PREDATOR_THREAD
			and why.get("hunters", Narration.NO_REGION) == instance["subject"]
			and instance["close"] > index
			and not plan["skip"].has(instance["close"])
			and instance["slots"].has("predators")
		):
			return {
				"target": instance["close"],
				"list": "unlocks_for_hunters",
				"slots": {"predators": instance["slots"]["predators"]},
			}
	var land: int = why.get("opens", Narration.NO_REGION)
	if land == Narration.NO_REGION:
		return {}
	var target := _first_into(land, index, narration, plan)
	if target < 0:
		return {}
	var wants: Array = instances.filter(
		func(instance: Dictionary) -> bool:
			return (
				instance["thread"] == WANT_THREAD
				and not instance.get("dropped", false)
				and instance["subject"] == land
				and instance["open"] >= 0
				and instance["open"] < index
			)
	)
	# The traits come before the sentence that takes them in. When that sentence comes
	# before the want's open, as an event's warning with the flee into the land does, the
	# want would tell the land closed after the traits that opened it: seed 42.
	for want: Dictionary in wants.filter(
		func(instance: Dictionary) -> bool: return instance["open"] > target
	):
		_drop(plan, want)
	var wanted := wants.any(
		func(instance: Dictionary) -> bool: return not instance.get("dropped", false)
	)
	return {
		"target": target,
		"list": "unlocks_for_wanted" if wanted else "unlocks_for_land",
		"slots": {"region": why["opens_name"]},
	}


static func _drop(plan: Dictionary, instance: Dictionary) -> void:
	for index: int in instance["beats"]:
		plan["skip"][index] = true
	instance["dropped"] = true


static func _fled(instance: Dictionary, narration: RefCounted) -> bool:
	if instance["answer"] < 0:
		return false
	return Narration.FLEE_CHOICES.has(narration.record[instance["answer"]]["choice"])


## The record index of the first entry after index that the book tells and that takes
## them into the region land, by id: a spread, move or flee into it, or a kept beat of a
## region thread on it. -1 when none comes within JOIN_TURNS turns of the unlock, since a
## trait told as the answer to a land is told where the land comes, and seed 12 told
## Stubby Legs, grown in the solar flare, after a fight long after it.
static func _first_into(land: int, index: int, narration: RefCounted, plan: Dictionary) -> int:
	var record: Array[Dictionary] = narration.record
	var unlocked: int = record[index]["turn"]
	for later: int in range(index + 1, record.size()):
		var entry: Dictionary = record[later]
		if entry["turn"] - unlocked >= JOIN_TURNS:
			return -1
		var into_it: bool = entry.get("to", Narration.NO_REGION) == land
		if plan["answer_open"].has(later):
			if into_it:
				return plan["answer_open"][later]
			continue
		if plan["skip"].has(later) and not plan["told_for_choice"].has(later):
			continue
		match entry["kind"]:
			Narration.RECORD_CHOICE:
				if into_it and Narration.MOVE_CHOICES.has(entry["choice"]):
					return later
			Narration.RECORD_BEAT:
				if narration.region_of(entry) == land and _is_kept_beat(entry, narration):
					return later
	return -1


## The narration's own line for the loss choice at index: the beat of its thread on the same
## turn, for the same trait. "" when there is none or the book told it already. A trait lost
## more often than its list has lines would else be told lost in the same words twice: seed
## 5 lost Mist Dome to drift five times.
static func _untold_loss_beat(narration: RefCounted, index: int, lines: _Lines) -> String:
	var loss: Dictionary = narration.record[index]
	for entry: Dictionary in narration.record.slice(index + 1):
		if entry["turn"] != loss["turn"]:
			break
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and entry["thread"] == loss["choice"]
			and entry["slots"].get("trait", "") == loss["slots"]["trait"]
		):
			return "" if lines.told.has(entry["text"]) else entry["text"]
	return ""


static func _picked(text: Dictionary, data: Dictionary, lines: _Lines) -> String:
	var list_name := "%s/%s" % [text["list"], text["key"]]
	return lines.pick(list_name, data[text["list"]][text["key"]], text["slots"])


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
## the whole planet, and they took it where they stood." A predator's open beat is kept:
## it tells who hunts there, and without it seed 5 told "In the Highlands, they learned to
## live beside the shard wings." of hunters the book had never named.
static func _answers_told_twice(narration: RefCounted) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var twice := {}
	for i: int in record.size():
		var choice: Dictionary = record[i]
		if choice["kind"] != Narration.RECORD_CHOICE:
			continue
		if NAMED_FLEES.has(choice["choice"]):
			for j: int in range(i + 1, record.size()):
				var beat: Dictionary = record[j]
				if beat["turn"] != choice["turn"]:
					break
				if (
					beat["kind"] == Narration.RECORD_BEAT
					and beat["beat"] == "open"
					and beat["thread"] != PREDATOR_THREAD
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
		# A return keeps its line, or the book loses the step back: seed 36 told "They were
		# not alone in the Open Sea." in place of its return to the Open Sea.
		if not Narration.MOVE_CHOICES.has(choice["choice"]) or choice.get("returning", false):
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
## "returning". A spread into a land they spread into before is left out too, unless it
## is a return the story tells or a kept beat told them gone from it since ("No one was
## left in the Open Sea."): with fights by stats, seed 27 lost the Open Sea to the Quopax
## again and again, and spread back into it six times.
static func _repeated_moves(narration: RefCounted, told_for_choice: Dictionary) -> Dictionary:
	var record: Array[Dictionary] = narration.record
	var named := {}
	var entered := {}
	var repeats := {}
	for index: int in record.size():
		var entry: Dictionary = record[index]
		match entry["kind"]:
			Narration.RECORD_ARRIVAL:
				named[entry["region"]] = true
			Narration.RECORD_BEAT:
				if _is_kept_beat(entry, narration) and entry["slots"].has("region"):
					named[entry["slots"]["region"]] = true
					if Narration.REGION_GONE_FACTS.has(entry["fact"]):
						entered.erase(entry["slots"]["region"])
			Narration.RECORD_CHOICE:
				if not Narration.MOVE_CHOICES.has(entry["choice"]):
					continue
				var region: String = entry["slots"]["region"]
				var told_and_held: bool = named.has(region) and entry["held"]
				var repeated: bool = (
					not entry["returning"]
					and (
						told_and_held
						or entered.has(region)
						or _beat_names_in_turn(record, index, region, narration)
					)
				)
				if repeated and not told_for_choice.has(index):
					repeats[index] = true
				named[region] = true
				entered[region] = true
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
	return {"kind": kind, "turn": turn, "text": text, "opens": false, "starts": false}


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
			if UNTOLD_CHOICES.has(choice):
				return ""
			if entry.get("returning", false):
				var list_name := "%s_back" % choice
				var returns: Array = data["returns"][choice]
				# A return is never left out, or the book jumps from "none of them there" to
				# "they were still there". Once every return line for that land is told, a
				# plain move line still puts them back in it without a repeat.
				if not lines.all_told(returns, entry["slots"]):
					return lines.pick(list_name, returns, entry["slots"])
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


## Lays the sentences out in paragraphs: marks where each starts, gives it its lead, and
## holds the plain unlocks until the paragraph's end or the close of the event told in it.
class _Writer:
	extends RefCounted

	var told: Array[Dictionary] = []
	var last_turn := -1
	## Names of the traits the book has told gained, and of those it left out: cut from a
	## list, gained and lost while held, or still held when the chapter ended.
	var told_traits := {}
	var untold_traits := {}
	var _data: Dictionary
	var _lines: _Lines
	var _once: Dictionary
	## Whether the paragraph has told its one sentence of plain unlocks.
	var _plain_told := false
	## Names of the plain unlocks not told yet.
	var _held: Array[String] = []
	var _after_start := false
	## Whether the held unlocks are told before the next sentence: an event's end was told,
	## and the unlocks of its time follow it.
	var _flush_due := false
	## Subjects of the events whose open is told and whose end is not yet.
	var _events_going := {}
	## The lead the next paragraph takes, from the last sentence that was not a trait group.
	var _lead: Dictionary = {}

	func _init(data: Dictionary, lines: _Lines, once: Dictionary) -> void:
		_data = data
		_lines = lines
		_once = once

	func hold(trait_name: String, turn: int) -> void:
		_held.append(trait_name)
		if last_turn < 0:
			last_turn = turn

	func is_held(trait_name: String) -> bool:
		return _held.has(trait_name)

	func forget(trait_name: String) -> void:
		_held.erase(trait_name)
		untold_traits[trait_name] = true

	func drop_held() -> void:
		for trait_name: String in _held:
			untold_traits[trait_name] = true
		_held.clear()

	## Tells one unlock in a sentence of its own, which is not the paragraph's plain one.
	func tell_alone(trait_name: String, turn: int) -> void:
		if last_turn < 0:
			last_turn = turn
		var sentence := _traits_sentence({"list": "unlocks", "slots": {}, "traits": [trait_name]})
		sentence["plain"] = false
		told.append(sentence)

	func add(sentence: Dictionary) -> void:
		if _flush_due and _events_going.is_empty():
			flush()
		var turn: int = sentence["turn"]
		var gap := last_turn >= 0 and turn - last_turn >= JOIN_TURNS
		var starts: bool = told.is_empty() or gap or (sentence["opens"] and not _after_start)
		# An event told in a paragraph ends in it: its open and its close stay together.
		starts = starts and (told.is_empty() or _events_going.is_empty())
		if starts and not told.is_empty():
			if _events_going.is_empty():
				flush()
			_plain_told = false
			starts = _lead_into(sentence)
		sentence["starts"] = starts
		told.append(sentence)
		_after_start = starts or sentence["opens"] or told.size() == 1
		last_turn = turn
		if sentence.has("event_open"):
			_events_going[sentence["event_open"]] = true
		if sentence["kind"] != TRAITS:
			_lead = sentence.get("lead", {})
		if sentence.has("event_end"):
			_events_going.erase(sentence["event_end"])
			_flush_due = true

	## Tells the held unlocks in one sentence at the end of the paragraph. A paragraph that
	## told its plain unlocks already keeps them held for the next one.
	func flush() -> void:
		_flush_due = false
		if _held.is_empty() or _plain_told:
			return
		var group := {"list": "unlocks", "slots": {}, "traits": _held.duplicate()}
		_held.clear()
		told.append(_traits_sentence(group))
		_plain_told = true

	## A sentence of TRAITS, with "plain" true when it tells unlocks with no reason.
	func _traits_sentence(group: Dictionary) -> Dictionary:
		return {
			"kind": TRAITS,
			"turn": maxi(last_turn, 0),
			"text": group_text(group),
			"opens": false,
			"starts": told.is_empty(),
			"plain": group["list"] == "unlocks",
		}

	## The sentence of a group of unlocks: one trait in "unlock" of "choices" when the
	## group is plain, else the group's list, with {traits} and the group's slots. It names
	## at most BookOnce.MAX_NAMES traits, and the rest are not told.
	func group_text(group: Dictionary) -> String:
		var traits: Array = BookOnce.kept_names(group["traits"], _once)
		for trait_name: String in group["traits"]:
			if traits.has(trait_name):
				told_traits[trait_name] = true
			else:
				untold_traits[trait_name] = true
		var slots: Dictionary = group["slots"].duplicate()
		slots["traits"] = trait_list(traits)
		if group["list"] == "unlocks":
			if traits.size() == 1:
				return _lines.pick("unlock", _data["choices"]["unlock"], {"trait": traits[0]})
			return _lines.pick("unlocks_grouped", _data["unlocks_grouped"], slots)
		return _lines.pick(group["list"], _data[group["list"]], slots)

	## "Fin Tail", "Fin Tail and Echo Horn", "Fin Tail, Echo Horn and Sun Sail".
	static func trait_list(traits: Array) -> String:
		if traits.size() == 1:
			return traits[0]
		var first: Array[String] = []
		first.assign(traits.slice(0, -1))
		return "%s and %s" % [", ".join(first), traits[-1]]

	## Puts a lead in front of the paragraph's first sentence, "Years after the volcano,
	## ...", and returns true. When its first word must keep its capital, or the sentence
	## tells the land and not something that happened ("no_lead"), a join starts the
	## paragraph instead, and it returns false: the sentence no longer starts it.
	func _lead_into(sentence: Dictionary) -> bool:
		var text: String = sentence["text"]
		var first_word := text.get_slice(" ", 0).trim_suffix(",")
		if not LOWER_WORDS.has(first_word) or sentence.get("no_lead", false):
			var join := _lines.pick(JOIN, _data["joins"], {})
			told.append(
				{
					"kind": JOIN,
					"turn": sentence["turn"],
					"text": join,
					"opens": false,
					"starts": true
				}
			)
			return false
		var key: String = _lead.get("key", "default")
		var lead := _lines.pick("lead_" + key, _data["leads"][key], _lead.get("slots", {}))
		sentence["text"] = lead + text.left(1).to_lower() + text.substr(1)
		return true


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

	func all_told(list: Array, slots: Dictionary) -> bool:
		return list.all(func(line: String) -> bool: return told.has(_filled(line, slots)))

	static func _filled(line: String, slots: Dictionary) -> String:
		var text := line
		for slot: String in slots:
			text = text.replace("{%s}" % slot, slots[slot])
		return text
