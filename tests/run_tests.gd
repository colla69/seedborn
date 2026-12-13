## Runs every tests/**/test_*.gd file, or only the files and folders given after "--",
## and quits with 1 when a test fails. Run it with ./scripts/test.sh [path...].
## It prints each file's time as `TIME <path> <ms>`, and after the summary the time of
## all files and the slowest files.
extends SceneTree

const SelectedTests := preload("res://tests/selected_tests.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const RegionMap := preload("res://src/world/region_map.gd")

const SLOWEST_SHOWN := 5


func _initialize() -> void:
	# Deferred so the root is inside the tree: a scene test needs _ready to run.
	_run_all.call_deferred()


func _run_all() -> void:
	var selection: Dictionary = SelectedTests.select(OS.get_cmdline_user_args())
	if not String(selection["error"]).is_empty():
		printerr("run_tests: %s" % selection["error"])
		quit(1)
		return
	var paths: Array[String] = selection["files"]
	var failed := 0
	var passed := 0
	var times: Array[Dictionary] = []
	# A test must not wait for the voice because of audio the game ships in assets/voice/.
	VoiceTestAudio.take_away_audio(root.get_node("Voice"))
	for path: String in paths:
		var started := Time.get_ticks_msec()
		var script: GDScript = load(path)
		_use_map_size(script)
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
		var took := Time.get_ticks_msec() - started
		print("TIME %s %d" % [path, took])
		times.append({"path": path, "ms": took})
	print("%d passed, %d failed" % [passed, failed])
	_print_slowest(times)
	quit(1 if failed > 0 or passed == 0 else 0)


## A test file plays on a small map, so the suite stays fast, unless it declares
## `const FULL_MAP := true` because it tests the game's map itself.
static func _use_map_size(script: GDScript) -> void:
	if script.get_script_constant_map().has("FULL_MAP"):
		RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	else:
		RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)


func _print_slowest(times: Array[Dictionary]) -> void:
	var total := 0
	for entry: Dictionary in times:
		total += entry["ms"]
	print("All files: %d ms" % total)
	times.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ms"] > b["ms"])
	print("Slowest files:")
	for entry: Dictionary in times.slice(0, SLOWEST_SHOWN):
		print("  %6d ms  %s" % [entry["ms"], entry["path"]])
