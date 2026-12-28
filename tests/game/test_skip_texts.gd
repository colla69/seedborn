## Time runs on the clock, and the player never reads the word "turn" or "skip": not on
## the map screen, the tree screen, History or the book.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TreeScreenScene := preload("res://src/game/three_tree_screen.tscn")
const BookScreenScene := preload("res://src/story/book_screen.tscn")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const MapClock := preload("res://tests/game/map_clock.gd")

const SEEDS := 10
const TURNS := 30
const TURN_WORD := "(?i)\\bturns?\\b"
const SKIP_WORD := "(?i)\\bskip"


func test_the_map_screen_says_no_skip_before_or_after_one() -> void:
	var game := GameState.new_game_on_paths(42, true)
	var screen := _open(MapScreenScene, game)
	var voice := screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD)
	VoiceTestAudio.reset(voice)
	_expect_no_word(screen, SKIP_WORD, "before")
	screen.get_node("%StayButton").pressed.emit()
	MapClock.run_skip(screen)
	assert_eq(game.turn, 2, "the years passed")
	_expect_no_word(screen, SKIP_WORD, "after")
	screen.free()


func test_years_text_groups_the_digits() -> void:
	assert_eq(GameState.grouped(0), "0")
	assert_eq(GameState.grouped(999), "999")
	assert_eq(GameState.grouped(12000), "12,000")
	assert_eq(GameState.grouped(1234567), "1,234,567")
	assert_eq(GameState.years_text(3), "%s years" % GameState.grouped(3 * GameState.SKIP_YEARS))


func test_no_screen_says_turn() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game_on_paths(seed_value, seed_value % 2 == 0)
		for _turn: int in TURNS:
			if game.populations.is_empty():
				break
			ScriptedPlay.play_turn(game)
		var label := "seed %d" % seed_value
		var map := _open(MapScreenScene, game)
		var voice := map.get_tree().root.get_node(map.VOICE_AUTOLOAD)
		VoiceTestAudio.reset(voice)
		for region_id: int in game.region_map.regions.size():
			map.get_node("%Board").region_tapped.emit(region_id)
			_expect_no_turn(map, "%s, map, region %d" % [label, region_id])
			map.get_node("%Board").region_tapped.emit(region_id)
		for banner: Node in map.get_node("%EventBanners").get_children():
			(banner as Button).pressed.emit()
			_expect_no_turn(map, "%s, map, banner" % label)
		map.get_node("%HistoryButton").pressed.emit()
		assert_true(map.get_node("HistoryPanel").visible, label)
		_expect_no_turn(map, "%s, History" % label)
		map.free()
		var tree := _open(TreeScreenScene, game)
		_expect_no_turn(tree, "%s, tree" % label)
		tree.free()
		var book := _open(BookScreenScene, game)
		_expect_no_turn(book, "%s, book" % label)
		book.free()


func _expect_no_turn(screen: Control, label: String) -> void:
	_expect_no_word(screen, TURN_WORD, label)


func _expect_no_word(screen: Control, pattern: String, label: String) -> void:
	var word := RegEx.create_from_string(pattern)
	for node: Node in screen.find_children("*", "", true, false):
		var text := _visible_text(node)
		var found := word.search(text)
		assert_true(found == null, '%s: %s says "%s"' % [label, node.name, text])


static func _visible_text(node: Node) -> String:
	var control := node as Control
	if control == null or not control.is_visible_in_tree():
		return ""
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is RichTextLabel:
		return (control as RichTextLabel).get_parsed_text()
	return ""


func _open(scene: PackedScene, game: RefCounted) -> Control:
	var screen: Control = scene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
