extends "res://tests/test_case.gd"

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")

const SEEDS := 10
const TURNS := 40


func test_every_line_has_its_own_id() -> void:
	var seen := {}
	for line: Dictionary in VoiceLines.all(VoiceLines.THREADS_PATH):
		assert_true(not seen.has(line["id"]), "twice: %s" % line["id"])
		assert_true(not str(line["text"]).is_empty(), "no text: %s" % line["id"])
		seen[line["id"]] = true


## The tool makes the files from all(); the game looks them up by id_of(). Both must
## agree on every line the game tells, with the same text.
func test_every_told_line_is_listed_with_its_spoken_text() -> void:
	var listed := {}
	for line: Dictionary in VoiceLines.all(VoiceLines.THREADS_PATH):
		listed[line["id"]] = line["text"]
	var told := 0
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		for turn: int in TURNS:
			for beat: Dictionary in game.last_story:
				var id := VoiceLines.id_of(beat)
				assert_eq(listed.get(id, "<missing>"), beat["spoken"], id)
				told += 1
			if game.populations.is_empty():
				break
			ScriptedPlay.play_turn(game)
	assert_true(told > 0, "the games told lines")


func test_the_audio_path_is_named_by_the_id() -> void:
	assert_eq(
		VoiceLines.audio_path("quiet-close-quiet-0"), "res://assets/voice/quiet-close-quiet-0.mp3"
	)
