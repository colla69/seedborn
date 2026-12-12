## The narrator's spoken lines and their ids. Every spoken line in data/threads.json has
## an id, "<thread>-<beat>-<fact>-<index>", the same whether the game tells it or the
## voice tool (tools/voice/make_voice.gd) lists it, so the game finds the line's audio
## file by its id. Plain data, no nodes.
##
##   for line: Dictionary in VoiceLines.all(VoiceLines.THREADS_PATH):
##       print(line["id"], ": ", line["text"])
##   var path := VoiceLines.audio_path(VoiceLines.id_of(beat))
extends RefCounted

const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const MomentBeats := preload("res://src/story/moment_beats.gd")
const SteadyBeat := preload("res://src/story/steady_beat.gd")
const THREADS_PATH := Narration.DEFAULT_PATH
const AUDIO_DIR := "res://assets/voice"
## Compressed and playable by Godot on every platform without an import step of its own.
const AUDIO_EXTENSION := "mp3"
## The beat that the single-beat threads, the end and the return line, are told in.
const SINGLE_BEAT := "close"


## The id of a beat that Narration.tell() returned.
static func id_of(beat: Dictionary) -> String:
	return _id(beat["thread"], beat["beat"], beat["fact"], beat["line"])


static func audio_path(id: String) -> String:
	return "%s/%s.%s" % [AUDIO_DIR, id, AUDIO_EXTENSION]


## Every spoken line of the threads file, in file order: {"id", "text"}.
static func all(path: String) -> Array[Dictionary]:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var lines: Array[Dictionary] = []
	for thread: Dictionary in data["threads"]:
		var choice: Array = thread.get("choice", [])
		for index: int in choice.size():
			var id := _id(
				thread["id"], Narration.BEATS[Narration.OPEN], Narration.choice_fact(thread), index
			)
			lines.append({"id": id, "text": choice[index]["spoken"]})
		for beat: String in thread["beats"]:
			_add_cases(lines, thread["id"], beat, thread["beats"][beat])
		if thread.has(MomentPassage.HOOK):
			var hook := {"fact": MomentPassage.HOOK, "spoken": thread[MomentPassage.HOOK]["spoken"]}
			_add_cases(lines, thread["id"], MomentPassage.HOOK, [hook])
	_add_cases(lines, Narration.END_THREAD, SINGLE_BEAT, data["end"])
	_add_cases(lines, Narration.EVOLVED_THREAD, SINGLE_BEAT, data[Narration.EVOLVED_THREAD])
	_add_cases(lines, Narration.RETURN_THREAD, SINGLE_BEAT, data[Narration.RETURN_THREAD])
	_add_cases(lines, Narration.SHED_THREAD, SINGLE_BEAT, data[Narration.SHED_THREAD])
	# Told as a build, so the book leaves it out as it does every build.
	var steady_beat: String = Narration.BEATS[Narration.BUILD]
	_add_cases(lines, SteadyBeat.THREAD, steady_beat, data[SteadyBeat.THREAD])
	for id: String in Narration.DRIFT_THREADS + MomentBeats.TIE_THREADS:
		_add_cases(lines, id, SINGLE_BEAT, data[id])
	return lines


static func _add_cases(
	lines: Array[Dictionary], thread: String, beat: String, cases: Array
) -> void:
	for case: Dictionary in cases:
		var spoken: Array = case["spoken"]
		for index: int in spoken.size():
			lines.append({"id": _id(thread, beat, case["fact"], index), "text": spoken[index]})


static func _id(thread: String, beat: String, fact: String, index: int) -> String:
	return "%s-%s-%s-%d" % [thread, beat, fact, index]
