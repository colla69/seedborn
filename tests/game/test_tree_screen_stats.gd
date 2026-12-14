## The stat changes on the tree screen: one line under each trait's name.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const GameState := preload("res://src/game/game_state.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")


## Every stat line a part or a fusion and a material can give, at every tier it grows at,
## fits the stat line of a node, measured in the node's own font.
func test_every_stat_line_the_trait_words_can_make_fits_a_node() -> void:
	var words: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH)
	)
	var screen := _open_screen(GameState.new_game(1, false))
	var stats: RichTextLabel = screen.get_node("%Canvas").get_child(1).get_node("Stats")
	var grown: Array = []
	for kind: String in words["parts"]:
		for part: Dictionary in words["parts"][kind]:
			grown.append([part, range(1, TraitGenerator.TOP_TIER + 1)])
	for fusion: Dictionary in words["fusions"]:
		grown.append([fusion, range(TraitGenerator.FUSION_TIER, TraitGenerator.TOP_TIER + 1)])
	for material: Dictionary in words["materials"]:
		for part_and_tiers: Array in grown:
			for tier: int in part_and_tiers[1]:
				stats.text = _line(TraitStats.changes(part_and_tiers[0], material, tier))
				_expect_fits(stats, stats.text)
	screen.free()


func test_each_node_shows_its_stat_changes_under_its_name() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var canvas: Control = screen.get_node("%Canvas")
	for entry: Dictionary in game.tree:
		var stats: RichTextLabel = canvas.get_node(NodePath(entry["id"])).get_node("Stats")
		assert_eq(stats.text, _line(entry.get(TraitStats.FIELD, {})), entry["id"])
		# The seed of life and the Spark of Mind change no stat.
		var no_stats: bool = [TraitGenerator.ROOT_ID, TraitCatalog.SPARK_ID].has(entry["id"])
		assert_eq(stats.text.is_empty(), no_stats, entry["id"])
		_expect_fits(stats, entry["id"])
	screen.free()


func test_names_fit_above_the_stat_line_in_the_nodes_own_font_for_10_seeds() -> void:
	for seed_value: int in 10:
		var screen := _open_screen(GameState.new_game(seed_value, seed_value % 2 == 0))
		for button: Button in screen.get_node("%Canvas").get_children():
			var font := button.get_theme_font("font")
			var font_size := button.get_theme_font_size("font_size")
			var room := TreeScreen.NODE_SIZE.x - 2 * TreeScreen.SIDE_PADDING
			var height := (
				font
				. get_multiline_string_size(
					button.text, HORIZONTAL_ALIGNMENT_CENTER, room, font_size
				)
				. y
			)
			var label := "seed %d: %s is %d px high" % [seed_value, button.name, height]
			assert_true(height <= TreeScreen.NODE_SIZE.y - TreeScreen.STATS_ROOM, label)
		screen.free()


func _line(own: Dictionary) -> String:
	return StatIcons.bbcode(own, TreeScreen.STATS_ICON_SIZE)


## The line's text and icons fit the node, as the label lays them out.
func _expect_fits(stats: RichTextLabel, label: String) -> void:
	var needed := Vector2(stats.get_content_width(), stats.get_content_height())
	var room := Vector2(TreeScreen.NODE_SIZE.x - 2 * TreeScreen.STATS_INSET, TreeScreen.STATS_ROOM)
	assert_true(needed.x <= room.x and needed.y <= room.y, "%s needs %s" % [label, needed])


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
