extends "res://tests/test_case.gd"

const VoiceBuild := preload("res://tools/voice/voice_build.gd")
const VoiceLines := preload("res://src/audio/voice_lines.gd")

const DIR := "user://test_voice_build"
const LINES: Array[Dictionary] = [
	{"id": "a-open-x-0", "text": "One."},
	{"id": "a-open-x-1", "text": "Two."},
	{"id": "a-open-x-2", "text": "Three."},
]

const MAKER := {"engine": "kokoro", "voice": "v", "model": "m"}


func test_with_no_files_every_line_is_to_make() -> void:
	_empty_dir()
	assert_eq(VoiceBuild.to_make(LINES, {}, DIR, MAKER), LINES)


func test_a_file_made_from_the_same_text_engine_voice_and_model_is_skipped() -> void:
	_empty_dir()
	_touch(LINES[0])
	_touch(LINES[1])
	var manifest := {
		"a-open-x-0": VoiceBuild.fingerprint(LINES[0], MAKER),
		# Made from another text: the line was edited since.
		"a-open-x-1": VoiceBuild.fingerprint({"text": "Old."}, MAKER),
	}
	var ids: Array = VoiceBuild.to_make(LINES, manifest, DIR, MAKER).map(
		func(line: Dictionary) -> String: return line["id"]
	)
	assert_eq(ids, ["a-open-x-1", "a-open-x-2"])
	var other_voice := MAKER.merged({"voice": "other voice"}, true)
	assert_eq(VoiceBuild.to_make(LINES, manifest, DIR, other_voice).size(), 3, "new voice")


func test_a_change_of_engine_remakes_every_file() -> void:
	_empty_dir()
	_touch(LINES[0])
	var manifest := {"a-open-x-0": VoiceBuild.fingerprint(LINES[0], MAKER)}
	var elevenlabs := MAKER.merged({"engine": "elevenlabs"}, true)
	assert_true(VoiceBuild.fingerprint(LINES[0], elevenlabs) != manifest["a-open-x-0"])
	assert_eq(VoiceBuild.to_make(LINES, manifest, DIR, elevenlabs), LINES)


## The dry run as the owner runs it: no key, no network, no Kokoro, a list of every line.
func test_the_dry_run_lists_every_line_without_a_key() -> void:
	var output: Array = []
	var godot := OS.get_executable_path()
	# No Python at that path: a dry run must not need Kokoro.
	var code := OS.execute(
		godot,
		[
			"--headless",
			"--path",
			ProjectSettings.globalize_path("res://"),
			"--script",
			"res://tools/voice/make_voice.gd",
			"--",
			"--voice=test-voice",
			"--python=/no/such/python",
			"--dry-run"
		],
		output,
		true
	)
	var text: String = "".join(output)
	assert_eq(code, 0, text.left(500))
	var lines := VoiceLines.all(VoiceLines.THREADS_PATH)
	var count := lines.size()
	assert_true(text.contains("%d of %d lines to make." % [count, count]), text.left(500))
	var listed := "%s\t%s" % [lines[0]["id"], lines[0]["text"]]
	assert_true(text.contains(listed), "a listed line: %s" % listed)


func _empty_dir() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


func _touch(line: Dictionary) -> void:
	var file := FileAccess.open("%s/%s.mp3" % [DIR, line["id"]], FileAccess.WRITE)
	file.store_string("not audio")
