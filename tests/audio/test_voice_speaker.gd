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


func _speaker() -> Node:
	var speaker: Node = VoiceSpeaker.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(speaker)
	speaker.finished.connect(func() -> void: _finished += 1)
	return speaker
