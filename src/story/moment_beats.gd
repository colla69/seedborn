## The beats of the single-beat threads that a choice since the last passage starts: a
## trait shed, a drift announced or ended in a loss, and a spread or move back into a land
## they had left, which the story would otherwise tell as nothing, or as a new land. Each
## is told once, first in the passage after the choice. It lives beside narration.gd,
## which is at its limit of lines.
##
##   var beats: Array[Dictionary] = MomentBeats.of(narration)
extends RefCounted


## The caller keeps those that fit beside the choice beat, whose room comes first.
static func of(narration: RefCounted) -> Array[Dictionary]:
	var beats: Array[Dictionary] = []
	for entry: Dictionary in narration.record.slice(narration._record_told):
		if entry["kind"] != narration.RECORD_CHOICE:
			continue
		var thread := {"subject": -1, "next": narration.CLOSE}
		if entry["choice"] == narration.SHED_THREAD:
			thread["id"] = narration.SHED_THREAD
			thread["slots"] = entry["slots"]
			beats.append(narration._beat(thread, narration._shed[0]))
		elif narration.DRIFT_THREADS.has(entry["choice"]):
			thread["id"] = entry["choice"]
			thread["slots"] = entry["slots"]
			beats.append(narration._beat(thread, _drift_case(narration, entry)))
		elif entry.get("returning", false):
			thread["id"] = narration.RETURN_THREAD
			thread["slots"] = {"region": entry["slots"]["region"]}
			beats.append(narration._beat(thread, narration._return[0]))
	return beats


## The case of the drift's part, or of any part for a trait that has none of its own.
static func _drift_case(narration: RefCounted, entry: Dictionary) -> Dictionary:
	var any: Dictionary = {}
	for case: Dictionary in narration._drift[entry["choice"]]:
		if case["fact"] == entry.get("part", ""):
			return case
		if case["fact"] == narration.ANY_PART:
			any = case
	return any
