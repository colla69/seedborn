## The pace of the game clock at 1×, in years per real second, as the owner sets it on the
## Debug screen to try paces on a phone. It is kept in the settings file, beside the voice
## settings; without a saved pace the clock runs at GameClock.YEARS_PER_SECOND.
##
##   ClockSettings.save_pace(ClockSettings.DEFAULT_PATH, 10.0)
##   clock.years_per_second = ClockSettings.pace(ClockSettings.DEFAULT_PATH)
extends RefCounted

const GameClock := preload("res://src/game/game_clock.gd")

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "clock"
const PACE_KEY := "years_per_second"
# A new key since the three trees became the default (24 Dec 2026), so an "off" saved
# while they were tried out is ignored once.
const THREE_TREES_KEY := "three_trees_default_on"


## The saved pace, or the default when none is saved or the saved one is not above 0.
static func pace(path: String) -> float:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return GameClock.YEARS_PER_SECOND
	var saved := float(file.get_value(SECTION, PACE_KEY, GameClock.YEARS_PER_SECOND))
	return saved if saved > 0.0 else GameClock.YEARS_PER_SECOND


## Whether the next new game runs on the three trees, as the Debug switch "Three trees"
## sets it. On without a saved value.
static func three_trees(path: String) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return bool(file.get_value(SECTION, THREE_TREES_KEY, true))


## Saves the Debug switch "Three trees". A running game keeps its kind.
static func save_three_trees(path: String, on: bool) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(SECTION, THREE_TREES_KEY, on)
	file.save(path)


## Saves the pace. Other sections of the file stay.
static func save_pace(path: String, years_per_second: float) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(SECTION, PACE_KEY, years_per_second)
	file.save(path)
