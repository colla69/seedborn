extends "res://tests/test_case.gd"

const VoiceBuild := preload("res://tools/voice/voice_build.gd")
const VoiceLines := preload("res://src/audio/voice_lines.gd")

const DIR := "user://test_voice_build"
const LINES: Array[Dictionary] = [
	{"id": "a-open-x-0", "text": "One."},
	{"id": "a-open-x-1", "text": "Two."},
	{"id": "a-open-x-2", "text": "Three."},
]


func test_with_no_files_every_line_is_to_make() -> void:
	_empty_dir()
	assert_eq(VoiceBuild.to_make(LINES, {}, DIR, "v", "m"), LINES)


func test_a_file_made_from_the_same_text_voice_and_model_is_skipped() -> void:
	_empty_dir()
	_touch(LINES[0])
	_touch(LINES[1])
	var manifest := {
		"a-open-x-0": VoiceBuild.fingerprint(LINES[0], "v", "m"),
		# Made from another text: the line was edited since.
		"a-open-x-1": VoiceBuild.fingerprint({"text": "Old."}, "v", "m"),
	}
	var ids: Array = VoiceBuild.to_make(LINES, manifest, DIR, "v", "m").map(
		func(line: Dictionary) -> String: return line["id"]
	)
	assert_eq(ids, ["a-open-x-1", "a-open-x-2"])
	assert_eq(VoiceBuild.to_make(LINES, manifest, DIR, "other voice", "m").size(), 3, "new voice")


## The dry run as the owner runs it: no key, no network, a list of every line.
func test_the_dry_run_lists_every_line_without_a_key() -> void:
	var output: Array = []
	var godot := OS.get_executable_path()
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
			"--dry-run"
		],
		output,
		true
	)
	var text: String = "".join(output)
	assert_eq(code, 0, text.left(500))
	var count := VoiceLines.all(VoiceLines.THREADS_PATH).size()
	assert_true(text.contains("%d of %d lines to make." % [count, count]), text.left(500))
	assert_true(
		text.contains("quiet-close-quiet-0\tA quiet stretch went by for them."), "a listed line"
	)


func _empty_dir() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file: String in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


func _touch(line: Dictionary) -> void:
	var file := FileAccess.open("%s/%s.mp3" % [DIR, line["id"]], FileAccess.WRITE)
	file.store_string("not audio")
