## Picks a line of a list among those not told yet, so the book repeats a line only after
## it has told all of its list, and fills in its slots. When a list starts over, its last
## line is left out of the first pick, so no line follows itself. A line whose filled-in text
## is in told is picked only when the list has no other, so a second flee from a volcano
## into the Deep Caves is not told in the words of the first.
##
##   var lines := BookLines.new(SeedRng.new(seed_value))
##   lines.pick("joins", data["joins"], {})
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")

## The texts the book has told so far.
var told: Dictionary = {}
var _rng: SeedRng
## List name → indices told since the last time all were.
var _used: Dictionary = {}


func _init(rng: SeedRng) -> void:
	_rng = rng


func pick(list_name: String, list: Array, slots: Dictionary) -> String:
	var used: Array = _used.get(list_name, [])
	if used.size() >= list.size():
		used = [used[-1]] if list.size() > 1 else []
	var fresh: Array = range(list.size()).filter(func(i: int) -> bool: return not used.has(i))
	var untold: Array = range(list.size()).filter(
		func(i: int) -> bool: return not told.has(_filled(list[i], slots))
	)
	var choices: Array = fresh.filter(func(i: int) -> bool: return untold.has(i))
	if choices.is_empty():
		choices = untold if not untold.is_empty() else fresh
	var picked: int = _rng.pick(choices)
	used.append(picked)
	_used[list_name] = used
	return _filled(list[picked], slots)


func all_told(list: Array, slots: Dictionary) -> bool:
	return list.all(func(line: String) -> bool: return told.has(_filled(line, slots)))


static func _filled(line: String, slots: Dictionary) -> String:
	var text := line
	for slot: String in slots:
		text = text.replace("{%s}" % slot, slots[slot])
	return text
