## A skip played out on a phone. It sits apart from test_phone_screens.gd, which already
## holds the most public methods gdlint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")


## A skip on the map screen: the skip button lies on the screen, and the board's numbers
## pass through the inner steps of the skip and stop at its result.
func test_the_map_screen_plays_a_skip_out_on_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var button: Button = screen.get_node("%EndTurnButton")
	assert_eq(button.text, GameState.skip_text())
	var area := Rect2(Vector2.ZERO, Vector2(phone.size))
	var place := button.get_global_rect()
	assert_true(area.encloses(place), "the skip button at %s" % place)
	screen.get_node("%StayButton").pressed.emit()
	var voice := screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD)
	VoiceTestAudio.reset(voice)
	button.pressed.emit()
	assert_eq(game.turn, 2, "the skip ran")
	var board: Control = screen.get_node("%Board")
	# The population each step aims at; the board slides the numbers toward it.
	var aims: Array[Dictionary] = []
	var tree := screen.get_tree()
	for _tick: int in GameState.SKIP_STEPS * 2 + 2:
		var aim: Dictionary = board.get("_to")
		if aims.is_empty() or aims[-1] != aim:
			aims.append(aim)
		await tree.create_timer(screen.STEP_SECONDS / 2.0).timeout
	assert_eq(aims, game.last_steps, "the board plays each inner step in turn")
	assert_true(aims.size() > 2, "the numbers change during the skip: %s" % [aims])
	var drawn := _rounded(board.drawn_populations())
	assert_eq(drawn, game.populations, "the numbers stop at the skip's result")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()


static func _rounded(populations: Dictionary) -> Dictionary:
	var rounded := {}
	for region_id: int in populations:
		var size := roundi(populations[region_id])
		if size > 0:
			rounded[region_id] = size
	return rounded
