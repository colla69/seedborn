## Runs every tests/**/test_*.gd file and quits with 1 when a test fails.
## Run it with ./scripts/test.sh.
extends SceneTree

const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")


func _initialize() -> void:
	# Deferred so the root is inside the tree: a scene test needs _ready to run.
	_run_all.call_deferred()


func _run_all() -> void:
	var failed := 0
	var passed := 0
	# A test must not wait for the voice because of audio the game ships in assets/voice/.
	VoiceTestAudio.take_away_audio(root.get_node("Voice"))
	for path in _find_tests("res://tests"):
		var script: GDScript = load(path)
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var test_case: RefCounted = script.new()
			# Awaited, so a test can wait for frames, such as for a layout.
			await test_case.call(name)
			if test_case.failures.is_empty():
				passed += 1
			else:
				failed += 1
				for failure: String in test_case.failures:
					printerr("FAIL %s:%s: %s" % [path, name, failure])
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)


func _find_tests(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for sub in DirAccess.get_directories_at(dir_path):
		found.append_array(_find_tests(dir_path.path_join(sub)))
	for file in DirAccess.get_files_at(dir_path):
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(dir_path.path_join(file))
	return found
