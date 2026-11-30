## Speaks the narrator's lines, turn after turn. The game's autoload "Voice" (sound.tscn)
## runs it, so it keeps speaking while screens swap. say() queues a turn's spoken lines
## behind those still waiting: a line is never cut, and the next turn's lines wait for
## it. The speaker, voice_speaker.gd unless a test sets another, speaks one line at a
## time and sends finished when it is done.
##
##   var voice: Node = get_tree().root.get_node("Voice")
##   voice.say(game.last_story)
extends Node

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const VoiceSettings := preload("res://src/audio/voice_settings.gd")
const VoiceSpeaker := preload("res://src/audio/voice_speaker.gd")

## The file the settings load from and save to. Set it before the node enters the tree.
var settings_path := VoiceSettings.DEFAULT_PATH
## Speaks a line {"id", "text"} with speak(line, speed), sends finished when it is done,
## and stops with stop(). Set it before the node enters the tree to replace the default.
var speaker: Node
var settings: RefCounted
var _queue: Array[Dictionary] = []
var _speaking := false
## The last beats said, so a screen that shows the same story again does not repeat it.
var _last_said: Array[Dictionary] = []


func _ready() -> void:
	settings = VoiceSettings.load_from(settings_path)
	if speaker == null:
		speaker = VoiceSpeaker.new()
	if speaker.get_parent() == null:
		add_child(speaker)
	speaker.finished.connect(_on_line_finished)


## Queues the spoken lines of beats, as Narration.tell() returned them. The same beats
## again, the same array, are not said twice.
func say(beats: Array[Dictionary]) -> void:
	if is_same(beats, _last_said):
		return
	_last_said = beats
	if not settings.enabled:
		return
	for beat: Dictionary in beats:
		_queue.append({"id": VoiceLines.id_of(beat), "text": beat["spoken"]})
	_speak_next()


## Turning the voice off stops the line that speaks and drops those waiting.
func set_enabled(on: bool) -> void:
	settings.enabled = on
	settings.save()
	if not on:
		_queue.clear()
		_speaking = false
		speaker.stop()


## Takes effect from the next line.
func set_speed(speed: float) -> void:
	settings.speed = speed
	settings.save()


func is_speaking() -> bool:
	return _speaking


func waiting_lines() -> int:
	return _queue.size()


func _speak_next() -> void:
	if _speaking or _queue.is_empty():
		return
	_speaking = true
	speaker.speak(_queue.pop_front(), settings.speed)


func _on_line_finished() -> void:
	_speaking = false
	_speak_next()
