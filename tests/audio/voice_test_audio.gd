## Gives every voice line the test recording in assets/test/ as its audio file, and
## takes it away again, so a test can play a game that waits for the voice.
extends RefCounted

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const PATH := "res://assets/test/speech_owl.mp3"


static func give_every_line_audio(voice: Node) -> void:
	voice.audio_path_of = func(_id: String) -> String: return PATH


## Silences the voice and gives back the game's own audio files.
static func reset(voice: Node) -> void:
	voice.skip_rest()
	voice.audio_path_of = VoiceLines.audio_path
