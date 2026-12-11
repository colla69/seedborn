## The beats of the single-beat threads that a choice since the last passage starts: a
## trait shed, and a spread or move back into a land they had left, which the story would
## otherwise tell as nothing, or as a new land. Each is told once, first in the passage
## after the choice. It lives beside narration.gd, which is at its limit of lines.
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
		elif entry.get("returning", false):
			thread["id"] = narration.RETURN_THREAD
			thread["slots"] = {"region": entry["slots"]["region"]}
			beats.append(narration._beat(thread, narration._return[0]))
	return beats
