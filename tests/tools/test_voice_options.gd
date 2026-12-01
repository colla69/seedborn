extends "res://tests/test_case.gd"

const VoiceOptions := preload("res://tools/voice/voice_options.gd")


func test_kokoro_is_the_default_engine() -> void:
	var options := VoiceOptions.parse(PackedStringArray(["--voice=af_heart"]))
	assert_eq(options["engine"], "kokoro")
	assert_eq(options["model"], "kokoro-v1.0")
	assert_eq(options["python"], "python3")
	assert_eq(options["limit"], VoiceOptions.NO_LIMIT)
	assert_eq(options["error"], "")


func test_elevenlabs_is_picked_with_its_own_model() -> void:
	var options := VoiceOptions.parse(PackedStringArray(["--engine=elevenlabs", "--voice=abc"]))
	assert_eq(options["engine"], "elevenlabs")
	assert_eq(options["model"], "eleven_multilingual_v2")
	assert_eq(options["error"], "")


func test_values_and_bare_flags_are_read() -> void:
	var options := VoiceOptions.parse(
		PackedStringArray(
			["--voice=bm_george", "--limit=5", "--dry-run", "--python=/venv/bin/python"]
		)
	)
	assert_eq(options["voice"], "bm_george")
	assert_eq(options["limit"], 5)
	assert_true(options["dry_run"])
	assert_true(not options["preview"])
	assert_eq(options["python"], "/venv/bin/python")


func test_the_kokoro_dir_expands_home() -> void:
	var options := VoiceOptions.parse(PackedStringArray(["--voice=v"]))
	assert_eq(
		options["kokoro_dir"], OS.get_environment("HOME").path_join(".cache/seedborn/kokoro")
	)


func test_a_voice_is_needed_except_for_the_preview() -> void:
	assert_true(not VoiceOptions.parse(PackedStringArray(["--dry-run"]))["error"].is_empty())
	assert_eq(VoiceOptions.parse(PackedStringArray(["--preview"]))["error"], "")


func test_an_unknown_engine_is_an_error() -> void:
	var options := VoiceOptions.parse(PackedStringArray(["--engine=other", "--voice=v"]))
	assert_true(options["error"].contains("unknown --engine=other"), options["error"])


func test_the_preview_needs_kokoro() -> void:
	var options := VoiceOptions.parse(PackedStringArray(["--engine=elevenlabs", "--preview"]))
	assert_true(options["error"].contains("--preview"), options["error"])
