## With "Part trees" on, "What's happening?" and its answer page as a phone shows them,
## while a land's help is the longest way of three names to grow. It lives beside
## test_phone_screens.gd, which is at its limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Hints := preload("res://tests/game/test_part_tree_hints.gd")
const Remedies := preload("res://src/game/remedies.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")


func test_the_longest_way_of_three_names_and_more_fits_a_phone() -> void:
	# No seed from 1 to 359 starts with a way of three names, and for_region() gives a way
	# only in a crisis no test sets up. So the land gets a way remedy of the three longest
	# trait names, with "then more", in the place where for_region() keeps its answer.
	var found: Dictionary = Hints.new()._harsh(Hints.WAY)
	var game: RefCounted = found["game"]
	var region: int = found["region"]
	var remedies: Array[Dictionary] = Remedies._way_remedy(game, region, 0)
	assert_eq(remedies.size(), 1, "a way remedy")
	if remedies.is_empty():
		return
	remedies[0]["way"] = _longest_names()
	var longest := Remedies.way_text(remedies[0]["way"])
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	Remedies.for_region(game, region)
	Remedies._by_region[region] = remedies
	screen.get_node("%HintButton").pressed.emit()
	await Phone.lay_out()
	var panel: Control = screen.get_node("HintPanel")
	assert_true(_shows(panel, longest), "a land card shows the way: " + longest)
	var found_lands := Phone.problems(phone)
	assert_true(found_lands.is_empty(), "lands: " + "; ".join(found_lands.slice(0, 3)))
	panel.show_answer(region)
	await Phone.lay_out()
	assert_true(_shows(panel, longest), "the answer page shows the way: " + longest)
	var found_answer := Phone.problems(phone)
	assert_true(found_answer.is_empty(), "answer: " + "; ".join(found_answer.slice(0, 3)))
	phone.free()


## The three longest trait names of the parts, then Remedies.WAY_MORE.
static func _longest_names() -> Array[String]:
	var names: Array[String] = []
	for entry: Dictionary in PartTraits.all():
		names.append(entry["name"])
	names.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())
	var longest: Array[String] = names.slice(0, PartGrowth.MOST_NAMED)
	longest.append(Remedies.WAY_MORE)
	return longest


## Whether a label or button under node that is visible shows text.
static func _shows(node: Node, text: String) -> bool:
	if (node is Label or node is Button) and (node as CanvasItem).is_visible_in_tree():
		if (node.text as String).contains(text):
			return true
	for child: Node in node.get_children():
		if _shows(child, text):
			return true
	return false
