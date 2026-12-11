## The beats of the single-beat threads that a choice of the turn that ended starts: a
## trait shed, and a spread or move back into a land they had left, which the turn would
## otherwise tell as nothing, or as a new land. Each is told once, first in the passage
## after the choice. It lives beside narration.gd, which is at its limit of lines.
##
##   var beats: Array[Dictionary] = MomentBeats.of(narration, game)
extends RefCounted


## The caller keeps those that fit beside the choice beat, whose room comes first.
static func of(narration: RefCounted, game: RefCounted) -> Array[Dictionary]:
	var ended_turn: int = game.turn - 1
	var beats: Array[Dictionary] = []
	for entry: Dictionary in narration.record:
		if entry["kind"] != narration.RECORD_CHOICE or entry["turn"] != ended_turn:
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
