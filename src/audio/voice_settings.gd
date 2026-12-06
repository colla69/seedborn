## The player's voice settings: on or off, the speed and the device's text-to-speech
## voice. They are kept in a file under user://, so they stick between games and restarts.
##
##   var settings := VoiceSettings.load_from(VoiceSettings.DEFAULT_PATH)
##   settings.speed = 1.25
##   settings.save()
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const MIN_SPEED := 1.0
const MAX_SPEED := 1.5
const SECTION := "voice"
## The voice id that stands for Default: the speaker picks a voice by itself.
const DEFAULT_VOICE := ""

var enabled := true
## From MIN_SPEED to MAX_SPEED; a value outside is clamped.
var speed := MIN_SPEED:
	set(value):
		speed = clampf(value, MIN_SPEED, MAX_SPEED)
## The id of the text-to-speech voice the player picked, or DEFAULT_VOICE.
var voice := DEFAULT_VOICE
var _path := DEFAULT_PATH


## The settings saved at path, or the defaults when there are none.
static func load_from(path: String) -> RefCounted:
	var settings: RefCounted = load("res://src/audio/voice_settings.gd").new()
	settings._path = path
	var file := ConfigFile.new()
	if file.load(path) == OK:
		settings.enabled = bool(file.get_value(SECTION, "enabled", true))
		settings.speed = float(file.get_value(SECTION, "speed", MIN_SPEED))
		settings.voice = str(file.get_value(SECTION, "tts_voice", DEFAULT_VOICE))
	return settings


## Writes the settings to the file they came from. Other sections in it stay.
func save() -> void:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, "enabled", enabled)
	file.set_value(SECTION, "speed", speed)
	file.set_value(SECTION, "tts_voice", voice)
	file.save(_path)
