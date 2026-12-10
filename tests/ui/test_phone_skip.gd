## The clock played out on a phone. It sits apart from test_phone_screens.gd, which already
## holds the most public methods gdlint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const MapClock := preload("res://tests/game/map_clock.gd")

## Real-time slices a skip is cut into: more than its inner steps, so the numbers can be
## seen between them.
const SLICES := 16


## 1,000 years on the map screen: the board's numbers move between the inner steps, not
## only on them, and stop at the skip's result.
func test_the_numbers_move_smoothly_during_a_skip_on_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	VoiceTestAudio.reset(screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD))
	screen.get_node("%StayButton").pressed.emit()
	var board: Control = screen.get_node("%Board")
	# The answer slides the numbers first; the clock's numbers wait for the slide.
	board.blend = 1.0
	var slice: float = (
		MapClock.step_seconds(screen) * GameState.SKIP_STEPS * MapClock.SLACK / SLICES
	)
	var seen: Array[Dictionary] = []
	for _slice: int in SLICES:
		screen.pass_time(slice)
		var aim: Dictionary = board.get("_to")
		if seen.is_empty() or seen[-1] != aim:
			seen.append(aim)
	assert_eq(game.turn, 2, "the skip ran")
	await Phone.lay_out()
	assert_true(
		seen.size() > GameState.SKIP_STEPS, "more numbers than inner steps: %d" % seen.size()
	)
	assert_eq(_rounded(board.get("_to")), game.populations, "the numbers stop at the result")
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
