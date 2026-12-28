## The Debug switch "Part trees": whether the next new game grows on the parts of the animal
## instead of the dealt paths. It is kept in the settings file, beside the pace of the
## clock. A game that runs keeps its kind; only the screens that start a game read this.
##
##   PartTreeSetting.save(PartTreeSetting.DEFAULT_PATH, true)
##   GameState.new_game(seed, mild, PartTreeSetting.is_on(PartTreeSetting.DEFAULT_PATH))
extends RefCounted

const ClockSettings := preload("res://src/game/clock_settings.gd")

const DEFAULT_PATH := ClockSettings.DEFAULT_PATH
const SECTION := "evolution"
const KEY := "part_trees"


## The saved switch, off when the file or the key is missing.
static func is_on(path: String) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return bool(file.get_value(SECTION, KEY, false))


## Saves the switch. Other sections of the file stay.
static func save(path: String, on: bool) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(SECTION, KEY, on)
	file.save(path)
