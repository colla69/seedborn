## How long the map's story strip shows a passage. The strip fades in with a passage and
## fades out STORY_SHOW_SECONDS of real time later, or once the voice has finished the
## passage, whichever comes later. The countdown runs in real seconds, also while the game
## is paused. A new passage shows the strip again and starts the countdown afresh.
##
##   var fade := StoryFade.new(%StoryStrip, 0.5, func() -> Node: return voice)
##   add_child(fade)
##   fade.restart()
extends Node

const STORY_SHOW_SECONDS := 6.0

## The strip faded out, and stays hidden until the next passage.
var faded := false
var _strip: Control
var _fade_seconds: float
## Gives the voice player, voice_player.gd.
var _voice: Callable
var _left := 0.0
var _tween: Tween


func _init(strip: Control, fade_seconds: float, voice: Callable) -> void:
	name = "StoryFade"
	_strip = strip
	_fade_seconds = fade_seconds
	_voice = voice


func _process(delta: float) -> void:
	count_down(delta)


## A new passage: the strip fades in, if it shows, and the countdown starts again.
func restart() -> void:
	_kill_tween()
	_left = STORY_SHOW_SECONDS
	faded = false
	_strip.modulate.a = 1.0
	if _strip.visible and _strip.is_inside_tree():
		_strip.modulate.a = 0.0
		_tween = _strip.create_tween()
		_tween.tween_property(_strip, "modulate:a", 1.0, _fade_seconds)


## Puts the text on the label. Only a new text restarts the countdown, so showing the same
## passage again does not keep the strip up.
func tell(label: Label, text: String) -> void:
	var told := text.strip_edges()
	if told == label.text:
		return
	label.text = told
	restart()


## Runs the countdown on by seconds of real time. Once it is over and the voice has
## finished the passage, the strip fades out and hides. The countdown waits while the strip
## is hidden, such as behind a choice's card, so the passage still shows after the answer.
func count_down(seconds: float) -> void:
	if faded or not _strip.visible:
		return
	_left -= seconds
	if _left > 0.0 or _voice_speaks():
		return
	faded = true
	_kill_tween()
	if not _strip.is_inside_tree():
		_strip.hide()
		return
	_tween = _strip.create_tween()
	_tween.tween_property(_strip, "modulate:a", 0.0, _fade_seconds)
	_tween.tween_callback(_strip.hide)


func _voice_speaks() -> bool:
	var voice: Node = _voice.call()
	return voice.is_speaking() or voice.waiting_lines() > 0


func _kill_tween() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
