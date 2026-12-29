## The story strip fades out STORY_SHOW_SECONDS of real time after a passage, or once the
## voice has finished it, whichever comes later. The history keeps every passage.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const VoiceTestAudio := preload("res://tests/audio/voice_test_audio.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const Book := preload("res://src/story/book.gd")
const StoryFade := preload("res://src/game/story_fade.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")


func test_without_the_voice_the_strip_fades_after_the_show_seconds() -> void:
	var screen := _open_screen(_still_game())
	var voice := _silent_voice(screen)
	var strip: Control = screen.get_node("%StoryStrip")
	MapClock.run_skip(screen)
	assert_true(strip.visible, "the passage shows")
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS - 0.5)
	_finish_fade(screen)
	assert_true(strip.visible, "still there before the show seconds are over")
	_count_down(screen, 0.5)
	_finish_fade(screen)
	assert_true(not strip.visible, "faded once they are over")
	_restore(voice)
	screen.free()


func test_the_strip_stays_while_the_voice_speaks_the_passage() -> void:
	var screen := _open_screen(_still_game())
	var voice := screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD)
	voice.settings.enabled = true
	VoiceTestAudio.give_every_line_audio(voice)
	var strip: Control = screen.get_node("%StoryStrip")
	MapClock.run_skip(screen)
	assert_true(voice.is_speaking(), "the voice speaks the passage")
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS * 2.0)
	_finish_fade(screen)
	assert_true(strip.visible, "stays while the voice speaks")
	voice.skip_rest()
	_count_down(screen, 0.0)
	_finish_fade(screen)
	assert_true(not strip.visible, "fades once the voice has finished")
	VoiceTestAudio.reset(voice)
	screen.free()


func test_the_countdown_runs_while_the_game_is_paused() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var voice := _silent_voice(screen)
	var strip: Control = screen.get_node("%StoryStrip")
	MapClock.run_skip(screen)
	var pause: Button = screen.get("_speed_buttons")[GameClock.SPEED_PAUSED]
	pause.button_pressed = true
	pause.pressed.emit()
	assert_true(not screen.clock_runs(), "the game is paused")
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS)
	_finish_fade(screen)
	assert_true(not strip.visible, "faded while paused")
	_restore(voice)
	screen.free()


func test_a_new_passage_shows_the_strip_again() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var voice := _silent_voice(screen)
	var strip: Control = screen.get_node("%StoryStrip")
	MapClock.run_skip(screen)
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS)
	_finish_fade(screen)
	assert_true(not strip.visible, "the first passage faded")
	# A later action or a closed panel shows the choice again, and must not bring it back.
	screen.call("_show_choice")
	assert_true(not strip.visible, "a faded passage stays hidden")
	var told: int = game.story.count
	while game.story.count == told:
		MapClock.run_skip(screen)
	_finish_fade(screen)
	assert_true(strip.visible, "the next passage shows")
	assert_eq(strip.modulate.a, 1.0, "fully faded in")
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS - 0.5)
	_finish_fade(screen)
	assert_true(strip.visible, "the countdown started again")
	_restore(voice)
	screen.free()


## ChoiceGame's seed asks a choice before the first turn. Its card hides the strip, so the
## strip's time does not run out behind it, and the passage stays once the choice is answered.
func test_the_countdown_waits_while_a_choice_card_hides_the_strip() -> void:
	var game := ChoiceGame.new_game()
	var screen := _open_screen(game)
	var voice := _silent_voice(screen)
	var strip: Control = screen.get_node("%StoryStrip")
	assert_true(screen.get_node("%ChoiceCard").visible, "a choice waits")
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS * 2.0)
	var told: int = game.story.count
	screen.get_node("%StayButton").pressed.emit()
	assert_eq(game.story.count, told, "the answer tells no new passage")
	_finish_fade(screen)
	assert_true(strip.visible, "the passage shows after the answer")
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS)
	_finish_fade(screen)
	assert_true(not strip.visible, "and fades after its own time")
	_restore(voice)
	screen.free()


func test_the_history_keeps_the_passage_after_the_strip_faded() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var voice := _silent_voice(screen)
	MapClock.run_skip(screen)
	# History shows the book so far, which leaves the small beats out.
	var told: String = Book.chapter_one(game)[-1]
	_count_down(screen, StoryFade.STORY_SHOW_SECONDS)
	_finish_fade(screen)
	assert_true(not screen.get_node("%StoryStrip").visible, "the strip faded")
	screen.get_node("%HistoryButton").pressed.emit()
	var list := screen.get_node("HistoryPanel").find_child("HistoryList", true, false)
	var paragraphs: Array[Node] = list.get_children()
	var last: RichTextLabel = paragraphs[-1]
	assert_true(last.get_parsed_text().contains(told), "the history tells: %s" % told)
	_restore(voice)
	screen.free()


## The game's Voice autoload, off, so no line keeps the strip on the screen.
func _silent_voice(screen: Control) -> Node:
	var voice := screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD)
	VoiceTestAudio.reset(voice)
	voice.set_meta("was_enabled", voice.settings.enabled)
	voice.settings.enabled = false
	return voice


func _restore(voice: Node) -> void:
	voice.settings.enabled = voice.get_meta("was_enabled")
	voice.remove_meta("was_enabled")


## Runs the strip's countdown on by seconds, as the frames would.
func _count_down(screen: Control, seconds: float) -> void:
	screen.get_node("StoryFade").count_down(seconds)


## Runs the strip's fade to its end, as the frames would.
func _finish_fade(screen: Control) -> void:
	var tween: Tween = screen.get_node("StoryFade").get("_tween")
	if tween != null and tween.is_valid():
		tween.custom_step(1.0)


## Seed 42, still: its species would spread into a new event's path, whose choice card
## hides the strip.
func _still_game() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.instinct_acts = false
	return game


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
