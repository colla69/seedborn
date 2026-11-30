## The player's voice settings: on or off, and the speed. They are kept in a file under
## user://, so they stick between games and restarts.
##
##   var settings := VoiceSettings.load_from(VoiceSettings.DEFAULT_PATH)
##   settings.speed = 1.25
##   settings.save()
extends RefCounted

const DEFAULT_PATH := "user://settings.cfg"
const MIN_SPEED := 1.0
const MAX_SPEED := 1.5
const SECTION := "voice"

var enabled := true
## From MIN_SPEED to MAX_SPEED; a value outside is clamped.
var speed := MIN_SPEED:
	set(value):
		speed = clampf(value, MIN_SPEED, MAX_SPEED)
var _path := DEFAULT_PATH


## The settings saved at path, or the defaults when there are none.
static func load_from(path: String) -> RefCounted:
	var settings: RefCounted = load("res://src/audio/voice_settings.gd").new()
	settings._path = path
	var file := ConfigFile.new()
	if file.load(path) == OK:
		settings.enabled = bool(file.get_value(SECTION, "enabled", true))
		settings.speed = float(file.get_value(SECTION, "speed", MIN_SPEED))
	return settings


## Writes the settings to the file they came from. Other sections in it stay.
func save() -> void:
	var file := ConfigFile.new()
	file.load(_path)
	file.set_value(SECTION, "enabled", enabled)
	file.set_value(SECTION, "speed", speed)
	file.save(_path)
