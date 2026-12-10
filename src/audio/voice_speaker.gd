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
##
## WebKit, the engine of every browser on an iPhone, speaks only after a page has started
## speech inside a tap. The voice player calls unlock() on the first tap for that.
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
## How long fade_out() takes, and how far it lowers a file before it stops it.
const FADE_SECONDS := 0.6
const FADED_DB := -40.0
## The utterance id of unlock(). Lines count from 1, so its reports never match a line.
const UNLOCK_UTTERANCE := -1
## What became of the last line, for the Debug screen.
const STATE_NONE := "none"
const STATE_SENT := "sent, not started"
const STATE_STARTED := "started"
const STATE_ENDED := "ended"
const STATE_CANCELLED := "cancelled"
const STATE_TIMED_OUT := "dropped by the time-out"
const STATE_NO_VOICE := "not spoken, no voice"

## The id of the voice the player picked, or "" for Default. A voice the device no longer
## lists counts as Default.
var voice := ""
## Gives the device's English voices as [{"id", "name"}]. The headless test run has no
## text-to-speech, so a test points it at made-up voices.
var list_voices: Callable = _device_english_voices
var _player := AudioStreamPlayer.new()
## The number of the line that speaks now, counted from 1. It is also the line's
## utterance id, so a late report of a stopped line is told apart.
var _line := 0
var _done := true
var _last_state := STATE_NONE
var _unlocked := false
## The fade of fade_out(), while it runs.
var _fade: Tween


func _ready() -> void:
	_player.bus = BUS
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)
	_player.finished.connect(func() -> void: _on_ended(_line))
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_STARTED, _on_started)
		DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _on_ended)
		DisplayServer.tts_set_utterance_callback(
			DisplayServer.TTS_UTTERANCE_CANCELED, _on_cancelled
		)


## line is {"id", "text", "audio"}, "audio" the path of its file or "" with none; speed is
## from VoiceSettings.MIN_SPEED to MAX_SPEED.
func speak(line: Dictionary, speed: float) -> void:
	_line += 1
	_done = false
	var path: String = line.get("audio", "")
	var stream: AudioStream = null if path.is_empty() else load(path)
	var tts_voice := _tts_voice()
	var longest := SLACK_SECONDS
	if stream != null:
		_last_state = STATE_STARTED
		_play_file(stream, speed)
		longest += stream.get_length() / speed
	elif not tts_voice.is_empty():
		_last_state = STATE_SENT
		DisplayServer.tts_speak(line["text"], tts_voice, TTS_VOLUME, TTS_PITCH, speed, _line)
		longest += str(line["text"]).length() * SECONDS_PER_CHAR / speed
	else:
		_last_state = STATE_NO_VOICE
		_finish.call_deferred(_line)
		return
	get_tree().create_timer(longest).timeout.connect(_on_time_out.bind(_line))


## Speaks a silent utterance, so WebKit lets the page speak from then on. Call it inside
## a tap's input handler. A device without text-to-speech has nothing to unlock.
func unlock() -> void:
	_unlocked = true
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return
	# With an empty voice list the browser takes its default voice. The next line asks
	# for the list again, as every line does.
	DisplayServer.tts_speak(" ", _tts_voice(), 0, TTS_PITCH, 1.0, UNLOCK_UTTERANCE)


## {"text_to_speech", "voices", "english_voices", "voice", "last_line", "unlocked"} for the
## Debug screen. "voice" is the voice the next line would use, or "none".
func status() -> Dictionary:
	var tts := DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH)
	var tts_voice := _tts_voice()
	var voices: Array = DisplayServer.tts_get_voices() if tts else []
	return {
		"text_to_speech": tts,
		"voices": voices.size(),
		"english_voices": english_voices().size(),
		"voice": "none" if tts_voice.is_empty() else tts_voice,
		"last_line": _last_state,
		"unlocked": _unlocked,
	}


func stop() -> void:
	_done = true
	_player.stop()
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()


## Ends the line as stop() does, but a file fades out over FADE_SECONDS. Text-to-speech
## has no volume to lower once it speaks, so it stops at once.
func fade_out() -> void:
	if not _player.playing or not is_inside_tree():
		stop()
		return
	_done = true
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		DisplayServer.tts_stop()
	_fade = create_tween()
	_fade.tween_property(_player, "volume_db", FADED_DB, FADE_SECONDS)
	_fade.tween_callback(_player.stop)


func _on_started(line: int) -> void:
	if line == _line and not _done:
		_last_state = STATE_STARTED


func _on_ended(line: int) -> void:
	_end_with(line, STATE_ENDED)


func _on_cancelled(line: int) -> void:
	_end_with(line, STATE_CANCELLED)


func _on_time_out(line: int) -> void:
	_end_with(line, STATE_TIMED_OUT)


func _end_with(line: int, state: String) -> void:
	if line == _line and not _done:
		_last_state = state
	_finish(line)


## Sends finished once for line number line, and not for a line stopped or done before.
func _finish(line: int) -> void:
	if line != _line or _done:
		return
	_done = true
	finished.emit()


func _play_file(stream: AudioStream, speed: float) -> void:
	if _fade != null:
		_fade.kill()
	_player.volume_db = 0.0
	_player.stream = stream
	_player.pitch_scale = speed
	var bus := AudioServer.get_bus_index(BUS)
	if bus >= 0 and AudioServer.get_bus_effect_count(bus) > PITCH_SHIFT_SLOT:
		var shift := AudioServer.get_bus_effect(bus, PITCH_SHIFT_SLOT) as AudioEffectPitchShift
		shift.pitch_scale = 1.0 / speed
		# The shift costs an FFT on the web's main thread, so it runs only when needed.
		AudioServer.set_bus_effect_enabled(bus, PITCH_SHIFT_SLOT, not is_equal_approx(speed, 1.0))
	_player.play()


## The device's English voices, [{"id", "name"}], in the device's order.
func english_voices() -> Array[Dictionary]:
	var listed: Array[Dictionary] = list_voices.call()
	return listed


## The picked voice while the device lists it, else the first English voice, else any
## voice, or "" with no text-to-speech. A browser may list its voices only some time
## after the page loads, so it is asked on every line.
func _tts_voice() -> String:
	var english := english_voices()
	for listed: Dictionary in english:
		if not voice.is_empty() and listed["id"] == voice:
			return voice
	if not english.is_empty():
		return english[0]["id"]
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return ""
	var voices := DisplayServer.tts_get_voices()
	if voices.is_empty():
		return ""
	return str(voices[0].get("id", ""))


static func _device_english_voices() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		return found
	var names := {}
	for listed: Dictionary in DisplayServer.tts_get_voices():
		names[listed.get("id", "")] = listed.get("name", "")
	for id: String in DisplayServer.tts_get_voices_for_language(TTS_LANGUAGE):
		var name_of := str(names.get(id, ""))
		found.append({"id": id, "name": id if name_of.is_empty() else name_of})
	return found
