## With "Part trees" on, "What's happening?" and its answer page as a phone shows them,
## while a land's help is the longest way of names to grow. It lives beside
## test_phone_screens.gd, which is at its limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Hints := preload("res://tests/game/test_part_tree_hints.gd")
const Happening := preload("res://src/game/happening.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const Remedies := preload("res://src/game/remedies.gd")


func test_a_way_of_three_names_fits_a_phone() -> void:
	# No seed from 1 to 359 starts with a way of three names, so this takes two, the longest.
	var found: Dictionary = Hints.new()._harsh(Hints.WAY, 2)
	var game: RefCounted = found["game"]
	var names: Array = found["help"]["names"]
	var said := JSON.stringify(Happening.lands(game, TurnHint.biome_names()))
	assert_true(said.contains(Remedies.way_text(names)), said)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	screen.get_node("%HintButton").pressed.emit()
	await Phone.lay_out()
	var found_lands := Phone.problems(phone)
	assert_true(found_lands.is_empty(), "lands: " + "; ".join(found_lands.slice(0, 3)))
	var panel: Control = screen.get_node("HintPanel")
	panel.show_answer(found["region"])
	await Phone.lay_out()
	var found_answer := Phone.problems(phone)
	assert_true(found_answer.is_empty(), "answer: " + "; ".join(found_answer.slice(0, 3)))
	phone.free()
