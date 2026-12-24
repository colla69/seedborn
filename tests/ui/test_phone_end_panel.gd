## The map's end panel on a phone, apart from test_phone_screens.gd, which is at the
## linter's limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Narration := preload("res://src/story/narration.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const STORY_TURNS := 20


## The panel after the species died out, with a long last passage, on the map.
func test_the_end_panel_with_a_long_last_passage_fits_a_phone() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(5, true, false)
	var longest: Array[Dictionary] = []
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
		if Narration.text_of(game.last_story).length() > Narration.text_of(longest).length():
			longest = game.last_story
	# Three passages in one, longer than any real last passage.
	game.last_story = longest + longest + longest
	game.populations = {}
	var losses := {"event:ice_age": 80, GameState.DEATH_HUNGER: 15, GameState.DEATH_RIVALS: 5}
	game.decline.skips.append({"population": 9_999_999, "regions": 99, "end": 0, "losses": losses})
	var remedies: Array[Dictionary] = []
	for entry: Dictionary in game.tree.filter(_not_held.bind(game)).slice(0, 2):
		remedies.append({"entry": entry, "left": 9_999_999, "without": 9_999_999, "short": 0})
	game.decline.remedies[game.decline.skips.size() - 1] = {"region_id": 0, "remedies": remedies}
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	assert_true(screen.get_node("%EndPanel").visible, "the panel shows")
	assert_true(screen.get_node("%EndStory").visible, "the passage shows")
	var scroll: ScrollContainer = screen.get_node("%EndStoryScroll")
	assert_true(screen.get_node("%EndStory").size.y > scroll.size.y, "the long passage scrolls")
	assert_eq(screen.get_node("%EndCauses").text.count("\n"), 3, "the heading and 3 causes")
	var viewport := Rect2(Vector2.ZERO, Vector2(Phone.SIZE))
	for path: String in ["%EndFall", "%EndCauses", "%EndWhy"]:
		var label: Label = screen.get_node(path)
		assert_true(label.visible, "%s shows" % path)
		assert_true(viewport.encloses(label.get_global_rect()), "%s fits the screen" % path)
		assert_true(label.size.y >= label.get_minimum_size().y - Phone.SLACK, "%s is whole" % path)
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	assert_true(screen.get_node("%EndMissedTitle").visible, "the heading of the traits shows")
	var buttons: Array[Control] = [screen.get_node("%EndBookButton")]
	buttons.append_array(screen.get_node("%EndMissed").get_children())
	assert_eq(buttons.size(), 3, "the book and 2 traits")
	for button: Control in buttons:
		assert_true(
			button.size.y >= Phone.MIN_TAP_HEIGHT, "%s is %.0f high" % [button, button.size.y]
		)
		assert_true(viewport.encloses(button.get_global_rect()), "%s fits the screen" % button)
	phone.free()


static func _not_held(entry: Dictionary, game: RefCounted) -> bool:
	return not game.unlocked.has(entry["id"])
