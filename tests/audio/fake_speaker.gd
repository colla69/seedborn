## A speaker for tests: it records each line it is given and finishes only on finish().
extends Node

signal finished

## [line, speed] of every speak(), oldest first.
var spoken: Array = []
var stops := 0
var speaking := false
var unlocks := 0
## How many lines were spoken before the first unlock(), or -1 with none.
var lines_before_unlock := -1


func unlock() -> void:
	if unlocks == 0:
		lines_before_unlock = spoken.size()
	unlocks += 1


func speak(line: Dictionary, speed: float) -> void:
	assert(not speaking, "a line started while another spoke")
	spoken.append([line, speed])
	speaking = true


func stop() -> void:
	stops += 1
	speaking = false


func finish() -> void:
	speaking = false
	finished.emit()
