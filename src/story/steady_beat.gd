## The beat that fills a short passage when no open thread goes on: a held region whose
## numbers stayed level, as most do once they reach their food under the lifespan rule
## (issue #302). Without it, seed 47 told four one-sentence stretches out of six. It
## lives beside narration.gd, which is at its limit of lines.
##
##   beats.append_array(SteadyBeat.filling(narration, game, told))
extends RefCounted

const Passage := preload("res://src/story/passage.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")

const THREAD := "steady"
const NUMBERS_THREAD := "numbers"
const LEVELLED_FACT := "region_levelled"
## A beat that already says their numbers in a region held, such as "In the Volcanic
## Vents, the Ossapax held steady."
const HELD_FACT := "region_held"

## The cases of THREAD in data/threads.json, read once.
static var _cases: Array = []


## The steady beat, when the passage is told in fewer than MIN_SENTENCES and a held
## region's numbers stayed level, else none. A region the passage already tells of comes
## first, then the one with most of them. A region whose numbers the passage already tells
## of is left out, since the beat would say it twice: seed 27 told "In the Volcanic Vents,
## the Ossapax held steady. In the Volcanic Vents, their numbers stayed as they were."
## So is a region whose steady beat the skip told already: seed 3 told one twice.
static func filling(
	narration: RefCounted, game: RefCounted, told: Array[Dictionary]
) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	if narration._sentences(told) >= narration.MIN_SENTENCES:
		return beats
	var named: Array[int] = []
	var counted: Array[int] = []
	for beat: Dictionary in told:
		var region: int = narration.region_of(beat)
		if region != narration.NO_REGION:
			named.append(region)
			if beat["thread"] == NUMBERS_THREAD or beat["fact"] == HELD_FACT:
				counted.append(region)
	for region: int in _by_place(game, named):
		if counted.has(region):
			continue
		if not narration._holds_numbers_fact(LEVELLED_FACT, game, region):
			continue
		var slots: Dictionary = narration._slots(narration._kinds[NUMBERS_THREAD], region, game)
		var thread := {"id": THREAD, "subject": region, "slots": slots}
		# A skip tells a region's steady beat once, as it builds a thread once.
		if (
			narration._built_in_skip.has(narration._key(thread))
			or _name_taken_by_another(narration, region, slots)
		):
			continue
		var beat: Dictionary = narration._beat(thread, _case(narration), narration.BUILD)
		if narration._fits(told, beat):
			beats.append(beat)
		break
	return beats


## For a moment passage: the steady beat, when the passage and the one before it are told
## in one sentence each, else none. Only the steady beat, so the open threads do not bury
## the moment. Seed 688 told "And then the radiation storm was upon the Shallows." and then
## only "As time passed, the young of the Zorlith grew Shade Shell, …" (PR #308).
static func after_short(
	narration: RefCounted, game: RefCounted, told: Array[Dictionary]
) -> Array[Dictionary]:
	var last: Array = narration.record.filter(
		func(entry: Dictionary) -> bool:
			return (
				entry["kind"] == narration.RECORD_BEAT
				and entry["passage"] == narration._passages - 1
			)
	)
	var texts: Array = last.map(
		func(entry: Dictionary) -> String: return entry.get(MomentPassage.TOLD, entry["text"])
	)
	if narration._sentences(told) > 1 or Passage.count(" ".join(texts)) != 1:
		return [] as Array[Dictionary]
	return filling(narration, game, told)


## Whether the last thread the story opened on these names was about another region. Two
## lands can share a name, and the reader takes the name for the land told last: seed 42
## told the other Deep Caves shrink, and later that "the Deep Caves" held level.
static func _name_taken_by_another(narration: RefCounted, region: int, slots: Dictionary) -> bool:
	for index: int in range(narration.record.size() - 1, -1, -1):
		var entry: Dictionary = narration.record[index]
		if entry["kind"] != narration.RECORD_BEAT or entry["beat"] != "open":
			continue
		var opened_on: int = narration.region_of(entry)
		if opened_on != narration.NO_REGION and entry["slots"] == slots:
			return opened_on != region
	return false


## The held regions, those the passage names first, then by their numbers, most first.
static func _by_place(game: RefCounted, named: Array[int]) -> Array:
	var regions: Array = game.populations.keys()
	regions.sort_custom(
		func(a: int, b: int) -> bool:
			if named.has(a) != named.has(b):
				return named.has(a)
			return game.populations[a] > game.populations[b]
	)
	return regions


static func _case(narration: RefCounted) -> Dictionary:
	if _cases.is_empty():
		var text := FileAccess.get_file_as_string(narration.DEFAULT_PATH)
		_cases = JSON.parse_string(text)[THREAD]
	return _cases[0]
