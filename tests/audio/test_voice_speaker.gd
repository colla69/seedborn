## The headless test run has no text-to-speech and no audio files, so the speaker takes
## its "no voice" path; the checks are on when it sends finished.
extends "res://tests/test_case.gd"

const VoiceSpeaker := preload("res://src/audio/voice_speaker.gd")

const LINE := {"id": "quiet-close-quiet-0", "text": "A quiet stretch went by for them."}

var _finished := 0


func test_a_line_with_no_voice_finishes_once_and_a_late_report_is_ignored() -> void:
	var speaker := _speaker()
	speaker.speak(LINE, 1.0)
	await speaker.get_tree().process_frame
	assert_eq(_finished, 1, "finished")
	# Such as the time limit of the line, or a late text-to-speech report.
	speaker._finish(speaker._line)
	assert_eq(_finished, 1, "not twice")
	speaker.free()


func test_a_stopped_line_does_not_finish() -> void:
	var speaker := _speaker()
	speaker.speak(LINE, 1.0)
	speaker.stop()
	await speaker.get_tree().process_frame
	assert_eq(_finished, 0)
	speaker.free()


func test_the_status_tells_what_became_of_the_last_line() -> void:
	var speaker := _speaker()
	assert_eq(speaker.status()["last_line"], "none")
	assert_eq(speaker.status()["voice"], "none")
	speaker.speak(LINE, 1.0)
	assert_eq(speaker.status()["last_line"], VoiceSpeaker.STATE_NO_VOICE)
	# As if a browser had taken the line and never reported its end.
	speaker._done = false
	speaker._on_time_out(speaker._line)
	assert_eq(speaker.status()["last_line"], VoiceSpeaker.STATE_TIMED_OUT)
	assert_true(not speaker.status()["unlocked"], "no tap yet")
	speaker.unlock()
	assert_true(speaker.status()["unlocked"], "unlocked")
	speaker.free()


func test_each_report_of_a_line_sets_its_state_and_the_unlock_reports_touch_nothing() -> void:
	var speaker := _speaker()
	speaker.speak(LINE, 1.0)
	await speaker.get_tree().process_frame
	_finished = 0
	var line: int = speaker._line
	# As if a browser had taken the line.
	speaker._done = false
	speaker._on_started(line)
	assert_eq(speaker.status()["last_line"], VoiceSpeaker.STATE_STARTED)
	speaker._on_ended(VoiceSpeaker.UNLOCK_UTTERANCE)
	speaker._on_cancelled(VoiceSpeaker.UNLOCK_UTTERANCE)
	assert_eq(speaker.status()["last_line"], VoiceSpeaker.STATE_STARTED, "unlock reports")
	assert_eq(_finished, 0, "the unlock's reports do not end the line")
	speaker._on_cancelled(line)
	assert_eq(speaker.status()["last_line"], VoiceSpeaker.STATE_CANCELLED)
	speaker._done = false
	speaker._on_ended(line)
	assert_eq(speaker.status()["last_line"], VoiceSpeaker.STATE_ENDED)
	assert_eq(_finished, 2)
	speaker.free()


func test_the_picked_voice_is_used_while_listed_and_default_when_not() -> void:
	var speaker := _speaker()
	speaker.list_voices = func() -> Array[Dictionary]:
		return [{"id": "first", "name": "First"}, {"id": "second", "name": "Second"}]
	assert_eq(speaker.status()["voice"], "first", "Default takes the first English voice")
	speaker.voice = "second"
	assert_eq(speaker.status()["voice"], "second", "the picked voice")
	speaker.voice = "gone"
	assert_eq(speaker.status()["voice"], "first", "a voice no longer listed gives Default")
	speaker.free()


func _speaker() -> Node:
	var speaker: Node = VoiceSpeaker.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(speaker)
	speaker.finished.connect(func() -> void: _finished += 1)
	return speaker
