## Gives every voice line the test recording in assets/test/ as its audio file, or
## takes every file away, so a test decides itself whether the game waits for the voice.
extends RefCounted

const PATH := "res://assets/test/speech_owl.mp3"
const NO_AUDIO_PATH := "res://assets/test/no_such_line.mp3"


static func give_every_line_audio(voice: Node) -> void:
	voice.audio_path_of = func(_id: String) -> String: return PATH


## Points every line at a file that does not exist, so no line holds the game,
## whatever audio the game ships in assets/voice/.
static func take_away_audio(voice: Node) -> void:
	voice.audio_path_of = func(_id: String) -> String: return NO_AUDIO_PATH


## Silences the voice and leaves it with no audio, so the tests after it never wait.
static func reset(voice: Node) -> void:
	voice.skip_rest()
	take_away_audio(voice)
