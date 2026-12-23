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
	var game := GameState.new_game(5, true)
	var longest: Array[Dictionary] = []
	for turn: int in STORY_TURNS:
		ScriptedPlay.play_turn(game)
		if Narration.text_of(game.last_story).length() > Narration.text_of(longest).length():
			longest = game.last_story
	# Three passages in one, longer than any real last passage.
	game.last_story = longest + longest + longest
	game.populations = {}
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	assert_true(screen.get_node("%EndPanel").visible, "the panel shows")
	assert_true(screen.get_node("%EndStory").visible, "the passage shows")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	var button: Control = screen.get_node("%EndBookButton")
	assert_true(button.size.y >= Phone.MIN_TAP_HEIGHT, "the button is %.0f high" % button.size.y)
	phone.free()
