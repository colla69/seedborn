extends "res://tests/test_case.gd"

const SelectedTests := preload("res://tests/selected_tests.gd")


func test_no_path_selects_every_test_file() -> void:
	var selection: Dictionary = SelectedTests.select(PackedStringArray())
	var files: Array[String] = selection["files"]
	assert_eq(selection["error"], "")
	assert_true(files.has("res://tests/story/test_book.gd"), "a test in a folder")
	assert_true(files.has("res://tests/test_main.gd"), "a test at the top")
	assert_true(not files.has("res://tests/selected_tests.gd"), "the helper is not a test")


func test_a_file_selects_only_that_file() -> void:
	var selection: Dictionary = SelectedTests.select(
		PackedStringArray(["tests/story/test_book.gd"])
	)
	assert_eq(selection["files"], ["res://tests/story/test_book.gd"])
	assert_eq(selection["error"], "")


func test_a_folder_selects_the_test_files_in_it() -> void:
	var selection: Dictionary = SelectedTests.select(PackedStringArray(["./tests/story/"]))
	var files: Array[String] = selection["files"]
	assert_true(files.has("res://tests/story/test_book.gd"))
	for file: String in files:
		assert_true(file.begins_with("res://tests/story/"), "%s is outside the folder" % file)


func test_a_missing_path_is_an_error() -> void:
	var selection: Dictionary = SelectedTests.select(PackedStringArray(["tests/story/test_bok.gd"]))
	assert_eq(selection["error"], "no test file at tests/story/test_bok.gd")


func test_a_file_that_is_not_a_test_is_an_error() -> void:
	var selection: Dictionary = SelectedTests.select(PackedStringArray(["tests/run_tests.gd"]))
	assert_eq(selection["error"], "no test file at tests/run_tests.gd")
