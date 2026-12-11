## Speaks the narrator's lines, turn after turn. The game's autoload "Voice" (sound.tscn)
## runs it, so it keeps speaking while screens swap. say() queues a turn's spoken lines
## behind those still waiting: a line is never cut, and the next turn's lines wait for
## it. The speaker, voice_speaker.gd unless a test sets another, speaks one line at a
## time and sends finished when it is done.
##
## The game waits for the voice: while a line with an audio file speaks or waits,
## holds_game() is true, and quiet is sent once none does. A line without a file, read by
## the device's text-to-speech or not at all, never holds the game.
##
##   var voice: Node = get_tree().root.get_node("Voice")
##   voice.say(game.last_story)
##   if voice.holds_game():
##       voice.quiet.connect(_go_on, CONNECT_ONE_SHOT)
extends Node

## Sent when a line ends or the rest is skipped and no line with audio speaks or waits.
signal quiet

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const VoiceSettings := preload("res://src/audio/voice_settings.gd")
const VoiceSpeaker := preload("res://src/audio/voice_speaker.gd")

## The line a newly picked voice speaks. It has no audio file, so text-to-speech reads it.
const SAMPLE_ID := "voice-sample"
const SAMPLE_TEXT := "The seed fell on a cold world. Life took hold."
## How many beats arrays say() remembers, so as not to say one again.
const SAID_KEPT := 3

## The file the settings load from and save to. Set it before the node enters the tree.
var settings_path := VoiceSettings.DEFAULT_PATH
## Speaks a line {"id", "text", "audio"} with speak(line, speed), sends finished when it
## is done, stops with stop(), unlocks speech with unlock() and reports with status().
## It speaks text-to-speech in the voice of its "voice" and lists the device's English
## voices with english_voices(). Set it before the node enters the tree to replace the default.
var speaker: Node
## Gives the path of a line's audio file from its id. A test points it at test audio.
var audio_path_of: Callable = VoiceLines.audio_path
var settings: RefCounted
var _queue: Array[Dictionary] = []
var _speaking := false
## The line that speaks now, while _speaking.
var _current: Dictionary = {}
## The last beats arrays said, newest last, so a screen that shows the same story again
## does not repeat it. A skip says up to three: its story, a mutation's offer and the line
## after the answer.
var _said: Array = []
var _unlocked := false


func _ready() -> void:
	settings = VoiceSettings.load_from(settings_path)
	if speaker == null:
		speaker = VoiceSpeaker.new()
	if speaker.get_parent() == null:
		add_child(speaker)
	speaker.voice = settings.voice
	speaker.finished.connect(_on_line_finished)


## The first tap unlocks speech inside its input handler, as WebKit on an iPhone needs.
## _input runs before any button sees the tap. The tap counts on release, as a browser's
## touchend or click does.
func _input(event: InputEvent) -> void:
	if _unlocked or not _is_tap_end(event):
		return
	_unlocked = true
	speaker.unlock()


## What the speaker found on this device, for the Debug screen: see VoiceSpeaker.status().
func status() -> Dictionary:
	return speaker.status()


## Queues the spoken lines of beats, as Narration.tell() returned them. The same beats
## again, the same array, are not said twice while it is one of the last SAID_KEPT said.
func say(beats: Array[Dictionary]) -> void:
	if _said.any(func(said: Array) -> bool: return is_same(said, beats)):
		return
	_said.append(beats)
	if _said.size() > SAID_KEPT:
		_said.pop_front()
	if not settings.enabled:
		return
	for beat: Dictionary in beats:
		# A beat whose every sentence the passage already said speaks nothing.
		if not (beat["spoken"] as String).is_empty():
			_queue.append(_line_of(beat))
	_speak_next()


## Stops the line that speaks, drops those waiting and lets the game go on.
func skip_rest() -> void:
	_queue.clear()
	_speaking = false
	speaker.stop()
	quiet.emit()


## Fades out the line that speaks and drops those waiting, as when time runs faster than
## the voice can follow.
func fade_out() -> void:
	_queue.clear()
	_speaking = false
	speaker.fade_out()
	quiet.emit()


## Turning the voice off skips the rest.
func set_enabled(on: bool) -> void:
	settings.enabled = on
	settings.save()
	if not on:
		skip_rest()


## Takes effect from the next line.
func set_speed(speed: float) -> void:
	settings.speed = speed
	settings.save()


## The device's English voices, [{"id", "name"}], for the player to pick from.
func english_voices() -> Array[Dictionary]:
	return speaker.english_voices()


## voice is an id from english_voices(), or VoiceSettings.DEFAULT_VOICE. The sample line
## speaks in the new voice, so the player hears it.
func set_voice(voice: String) -> void:
	settings.voice = voice
	settings.save()
	speaker.voice = voice
	play_sample()


## Drops the lines still waiting and speaks the sample line in the voice now chosen.
func play_sample() -> void:
	skip_rest()
	_queue.append({"id": SAMPLE_ID, "text": SAMPLE_TEXT, "audio": ""})
	_speak_next()


func is_speaking() -> bool:
	return _speaking


## True while a line with an audio file speaks or waits, so the game must wait for it.
func holds_game() -> bool:
	if _speaking and _has_audio(_current):
		return true
	return _queue.any(_has_audio)


func waiting_lines() -> int:
	return _queue.size()


## {"id", "text", "audio"}; "audio" is the path of the line's file, or "" with none.
func _line_of(beat: Dictionary) -> Dictionary:
	var id := VoiceLines.id_of(beat)
	var path: String = audio_path_of.call(id)
	var audio := path if ResourceLoader.exists(path) else ""
	return {"id": id, "text": beat["spoken"], "audio": audio}


static func _is_tap_end(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return not event.pressed
	if event is InputEventMouseButton:
		return not event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	return false


static func _has_audio(line: Dictionary) -> bool:
	return not str(line.get("audio", "")).is_empty()


func _speak_next() -> void:
	if _speaking or _queue.is_empty():
		return
	_speaking = true
	_current = _queue.pop_front()
	speaker.speak(_current, settings.speed)


func _on_line_finished() -> void:
	_speaking = false
	_speak_next()
	if not holds_game():
		quiet.emit()
