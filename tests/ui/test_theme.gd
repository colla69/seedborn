## Every screen takes its font sizes from the one shared theme, and no scene sets its own.
extends "res://tests/test_case.gd"

const THEME_PATH := "res://src/ui/theme.tres"
const SCREENS: Array[String] = [
	"res://src/main.tscn",
	"res://src/game/map_screen.tscn",
	"res://src/game/three_tree_screen.tscn",
	"res://src/render/globe_preview.tscn",
]
const OWN_SIZE_KEYS: Array[String] = ["default_font_size", "theme_override_font_sizes"]


func test_the_theme_has_a_default_and_a_small_size() -> void:
	var theme: Theme = load(THEME_PATH)
	assert_eq(theme.default_font_size, 22, "default size")
	assert_eq(theme.get_font_size("font_size", "SmallLabel"), 19, "SmallLabel")
	assert_eq(theme.get_font_size("normal_font_size", "SmallRichText"), 19, "SmallRichText")
	assert_eq(theme.get_font_size("font_size", "SmallButton"), 19, "SmallButton")
	assert_eq(theme.get_font_size("font_size", "NarrowButton"), 17, "NarrowButton")
	assert_eq(theme.get_font_size("font_size", "TitleLabel"), 30, "TitleLabel")


func test_every_screen_uses_the_shared_theme() -> void:
	for path: String in SCREENS:
		var theme := _root_theme(load(path) as PackedScene)
		assert_true(theme != null, path)
		if theme != null:
			assert_eq(theme.resource_path, THEME_PATH, path)


## The theme set on the scene's root, read from the scene itself: a screen made and freed
## before it enters the tree would leak the nodes it adds in _ready.
func _root_theme(scene: PackedScene) -> Theme:
	var state := scene.get_state()
	for index: int in state.get_node_property_count(0):
		if state.get_node_property_name(0, index) == &"theme":
			return state.get_node_property_value(0, index) as Theme
	return null


func test_no_scene_sets_a_font_size_of_its_own() -> void:
	for path: String in _scenes_in("res://src"):
		var text := FileAccess.get_file_as_string(path)
		for key: String in OWN_SIZE_KEYS:
			assert_true(not text.contains(key), "%s sets %s" % [path, key])


func _scenes_in(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() == "tscn":
			found.append(folder.path_join(file))
	for child: String in DirAccess.get_directories_at(folder):
		found.append_array(_scenes_in(folder.path_join(child)))
	return found
