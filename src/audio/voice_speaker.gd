## Speaks one line for the voice player. When the line's audio file exists, it plays the
## file on the Voice bus; until then it reads the line with the device's text-to-speech,
## so the pacing can be tried before any file is made. A device with neither says
## nothing and finishes at once, so the queue never waits on it.
##
## The speed-up of a file raises pitch_scale and lowers the pitch back with the Voice
## bus's AudioEffectPitchShift. Issue #115 found that this works on the web only in
## stream playback, not in the web's default sample playback, so the player uses stream.
##
##   var speaker := VoiceSpeaker.new()
##   add_child(speaker)
##   speaker.finished.connect(_next)
##   var id := "quiet-close-quiet-0"
##   var line := {"id": id, "text": "A quiet stretch.", "audio": VoiceLines.audio_path(id)}
##   speaker.speak(line, 1.25)
extends Node

signal finished

const BUS := "Voice"
## The bus's effect slot that holds the AudioEffectPitchShift (default_bus_layout.tres).
const PITCH_SHIFT_SLOT := 0
const TTS_LANGUAGE := "en"
## Out of 100: Godot's default.
const TTS_VOLUME := 50
const TTS_PITCH := 1.0
## A text-to-speech line at 1× takes at most this long per character, and a file its
## length; past that, plus SLACK_SECONDS, the line counts as done. A browser may drop a
## line and never report its end, as Safari may for speech that did not start from a tap,
## and the queue must not wait on it for ever.
const SECONDS_PER_CHAR := 0.1
const SLACK_SECONDS := 2.0

var _player := AudioStreamPlayer.new()
## The number of the line that speaks now, counted from 1. It is also the line's
## utterance id, so a late report of a stopped line is told apart.
var _line := 0
var _done := true


func _ready() -> void:
	_player.bus = BUS
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)
	_player.finished.connect(func() -> void: _finish(_line))
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _finish)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _finish)


## line is {"id", "text", "audio"}, "audio" the path of its file or "" with none; speed is
## from VoiceSettings.MIN_SPEED to MAX_SPEED.
func speak(line: Dictionary, speed: float) -> void:
	_line += 1
	_done = false
	var path: String = line.get("audio", "")
	var stream: AudioStream = null if path.is_empty() else load(path)
	var voice := _tts_voice()
	var longest := SLACK_SECONDS
	if stream != null:
		_play_file(stream, speed)
		longest += stream.get_length() / speed
	elif not voice.is_empty():
		DisplayServer.tts_speak(line["text"], voice, TTS_VOLUME, TTS_PITCH, speed, _line)
		longest += str(line["text"]).length() * SECONDS_PER_CHAR / speed
	else:
		_finish.call_deferred(_line)
		return
	get_tree().create_timer(longest).timeout.connect(_finish.bind(_line))


func stop() -> void:
	_done = true
	_player.stop()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


## Sends finished once for line number line, and not for a line stopped or done before.
func _finish(line: int) -> void:
	if line != _line or _done:
		return
	_done = true
	finished.emit()


func _play_file(stream: AudioStream, speed: float) -> void:
	_player.stream = stream
	_player.pitch_scale = speed
	var bus := AudioServer.get_bus_index(BUS)
	if bus >= 0 and AudioServer.get_bus_effect_count(bus) > PITCH_SHIFT_SLOT:
		var shift := AudioServer.get_bus_effect(bus, PITCH_SHIFT_SLOT) as AudioEffectPitchShift
		shift.pitch_scale = 1.0 / speed
		# The shift costs an FFT on the web's main thread, so it runs only when needed.
		AudioServer.set_bus_effect_enabled(bus, PITCH_SHIFT_SLOT, not is_equal_approx(speed, 1.0))
	_player.play()


## An English voice of the device, any voice if it has none, or "" with no text-to-speech.
## A browser may list its voices only some time after the page loads, so it is asked on
## every line.
func _tts_voice() -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var english := DisplayServer.tts_get_voices_for_language(TTS_LANGUAGE)
	if not english.is_empty():
		return english[0]
	var voices := DisplayServer.tts_get_voices()
	if voices.is_empty():
		return ""
	return str(voices[0].get("id", ""))
