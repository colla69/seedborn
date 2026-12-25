## The clock played out on a phone. It sits apart from test_phone_screens.gd, which already
## holds the most public methods gdlint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const Narration := preload("res://src/story/narration.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")

## Real-time slices a skip is cut into: more than its inner steps, so the numbers can be
## seen between them.
const SLICES := 16
## The most slices a skip may take before the test counts the clock as stopped: well
## beyond the SLICES it needs.
const MAX_SLICES := SLICES * 4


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
	# The slices end right on the skip's end and the board is read before a frame passes:
	# the clock runs on into the next skip, where a growing species' numbers move on.
	var step := MapClock.step_seconds(screen)
	var slice: float = step * GameState.SKIP_STEPS / SLICES
	var seen: Array[Dictionary] = []
	# A stopped clock must fail the test at "the skip ran", not hang it.
	var passes := 0
	while game.turn == 1 and passes < MAX_SLICES:
		passes += 1
		var left: float = (
			step * GameState.SKIP_STEPS
			- screen.get("_clock").years_into_skip() / (GameClock.YEARS_PER_STEP / step)
		)
		screen.pass_time(minf(slice, left + step / 100000.0))
		var aim: Dictionary = board.get("_to")
		if seen.is_empty() or seen[-1] != aim:
			seen.append(aim)
	assert_eq(game.turn, 2, "the skip ran")
	assert_true(
		seen.size() > GameState.SKIP_STEPS, "more numbers than inner steps: %d" % seen.size()
	)
	assert_eq(_rounded(board.get("_to")), game.populations, "the numbers stop at the result")
	await Phone.lay_out()
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()


## A passage told at an inner step shows in the story strip before the skip ends, so a later
## passage of the same skip does not replace it unseen.
func test_a_passage_told_at_an_inner_step_shows_before_the_skip_ends() -> void:
	var game := GameState.new_game(5, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	VoiceTestAudio.reset(screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD))
	var board: Control = screen.get_node("%Board")
	var slice: float = (
		MapClock.step_seconds(screen) * GameState.SKIP_STEPS * MapClock.SLACK / SLICES
	)
	var inner_passages := 0
	for _slice: int in SLICES * 3:
		_answer_any_choice(screen)
		# Stands in for an action's moment, which a passive game lacks: told at an inner step.
		game.story.moment = true
		board.blend = 1.0
		var turn: int = game.turn
		var told: int = game.story.count
		screen.pass_time(slice)
		if game.turn == turn and game.story.count != told and not game.populations.is_empty():
			inner_passages += 1
			assert_eq(
				screen.get_node("%Story").text,
				Narration.text_of(game.last_story),
				"turn %d: the inner-step passage shows" % turn
			)
	assert_true(inner_passages > 0, "a passage was told at an inner step")
	phone.free()


## An answer that tells a passage shows it at once: the clock waits on the choice it opens,
## so no inner step comes to show it.
func test_a_passage_told_by_an_answer_shows_at_once() -> void:
	var game := ChoiceGame.new_game()
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	VoiceTestAudio.reset(screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD))
	assert_true(not game.rivals.is_empty(), "seed 42 has a rival")
	# A rival meeting waits behind the event's choice, untold until the event is answered.
	game.contact.pending = 0
	var told: int = game.story.count
	screen.get_node("%StayButton").pressed.emit()
	assert_true(game.story.count != told, "the answer told a passage")
	assert_eq(
		screen.get_node("%Story").text,
		Narration.text_of(game.last_story),
		"the answer's passage shows"
	)
	phone.free()


static func _answer_any_choice(screen: Control) -> void:
	if not screen.get_node("%ChoiceCard").visible:
		return
	var stay: Button = screen.get_node("%StayButton")
	var answer: Button = stay if not stay.disabled else screen.get_node("%FleeButton")
	answer.pressed.emit()


static func _rounded(populations: Dictionary) -> Dictionary:
	var rounded := {}
	for region_id: int in populations:
		var size := roundi(populations[region_id])
		if size > 0:
			rounded[region_id] = size
	return rounded
