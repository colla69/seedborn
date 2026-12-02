## Finds the test files the runner runs: every tests/**/test_*.gd file, or only the files and
## folders given on the command line, such as tests/game/test_game_state.gd or tests/story.
extends RefCounted

const TESTS_DIR := "res://tests"


## Returns {"files": Array[String], "error": String}. The error is empty when every path
## holds a test. Example: select(["tests/story"]) gives
## {"files": ["res://tests/story/test_book.gd", ...], "error": ""}.
static func select(paths: PackedStringArray) -> Dictionary:
	var files: Array[String] = []
	if paths.is_empty():
		files = find_in(TESTS_DIR)
		return {"files": files, "error": ""}
	for given: String in paths:
		var found: Array[String] = _files_at(_as_resource_path(given))
		if found.is_empty():
			return {"files": files, "error": "no test file at %s" % given}
		for file: String in found:
			if not files.has(file):
				files.append(file)
	return {"files": files, "error": ""}


static func find_in(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	for sub: String in DirAccess.get_directories_at(dir_path):
		found.append_array(find_in(dir_path.path_join(sub)))
	for file: String in DirAccess.get_files_at(dir_path):
		if _is_test_file(file):
			found.append(dir_path.path_join(file))
	return found


static func _files_at(path: String) -> Array[String]:
	if DirAccess.dir_exists_absolute(path):
		return find_in(path)
	var single: Array[String] = []
	if FileAccess.file_exists(path) and _is_test_file(path.get_file()):
		single.append(path)
	return single


static func _is_test_file(file_name: String) -> bool:
	return file_name.begins_with("test_") and file_name.ends_with(".gd")


static func _as_resource_path(given: String) -> String:
	if given.begins_with("res://"):
		return given.trim_suffix("/")
	return "res://" + given.trim_prefix("./").trim_suffix("/")
