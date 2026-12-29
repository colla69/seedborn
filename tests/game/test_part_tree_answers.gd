## The answers of the part-tree screen, src/game/part_tree_answers.gd: the pills of all
## groups, each with its land, and the group the page opens on.
extends "res://tests/test_case.gd"

const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const PartTreeAnswers := preload("res://src/game/part_tree_answers.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const ScreenTests := preload("res://tests/game/test_part_tree_screen.gd")

const COLD_LAND := "highlands"
const DANGERS: Array[String] = ["hunters", "storm", "cold", "heat", "famine"]

var _screens := ScreenTests.new()


## Two groups facing the same dangers: each answer shows twice, once with each land, and a
## tap on the other group's pill shows its animal and grows the answer for it.
func test_the_answers_of_two_groups_show_and_grow_for_their_own_group() -> void:
	var game: RefCounted = _screens._game()
	var home: String = _screens._home(game)
	var groups: RefCounted = game.three.groups
	_offer_in(game, home)
	_offer_in(game, COLD_LAND)
	var screen := _open_on(game, [home, COLD_LAND] as Array[String])
	var tree := _tree_with_answers(groups, COLD_LAND)
	screen.show_tab(tree)
	var look: Dictionary = PartTreeRules.answer_looks(groups, COLD_LAND, tree)[0]
	var answers: Node = screen.get_node("%Answers")
	var here: Button = answers.get_node(PartTreeAnswers.pill_name(look["id"], home))
	var there: Button = answers.get_node(PartTreeAnswers.pill_name(look["id"], COLD_LAND))
	assert_true(here != null and there != null, "a pill in each group")
	var land: Label = there.find_child("LandLabel", true, false)
	assert_eq(land.text, game.biome_name(COLD_LAND), "with its land")
	assert_eq(screen.group(), home, "the page opens on home")
	here.pressed.emit()
	assert_eq(screen.get("_answer")["biome"], home, "the home pill opens the home answer")
	there.pressed.emit()
	assert_eq(screen.group(), COLD_LAND, "the other group")
	assert_eq(screen.shown_creature(), GroupCreature.of(game, COLD_LAND), "its animal")
	assert_true(screen.get_node("%CardPanel").visible, "the card opens")
	assert_eq(screen.get("_answer")["biome"], COLD_LAND, "the pill opens its own answer")
	screen.get_node("%UnlockButton").pressed.emit()
	assert_true(_holds(groups, COLD_LAND, tree, look["id"]), "grown for the other group")
	assert_true(not _holds(groups, home, tree, look["id"]), "not for home")
	screen.get_node("EvolutionMoment").finished.emit()
	assert_eq(screen.group(), COLD_LAND, "the page stays on that group")
	screen.free()


func test_the_page_opens_on_the_group_with_an_offer() -> void:
	var game: RefCounted = _screens._game()
	var home: String = _screens._home(game)
	game.three.groups._offers[home] = {}
	_offer_in(game, COLD_LAND)
	var screen := _open_on(game, [home, COLD_LAND] as Array[String])
	assert_eq(screen.call("_opening_biome"), COLD_LAND, "the group with an offer")
	_offer_in(game, home)
	assert_eq(screen.call("_opening_biome"), home, "home first when it has one")
	screen.free()


## Opens offers for the five dangers in the land's group, with room on every tree to take
## them.
func _offer_in(game: RefCounted, land: String) -> void:
	var groups: RefCounted = game.three.groups
	var places := {}
	for tree: String in PartTreeRules.TREE_IDS:
		places[tree] = DANGERS.size()
	groups.set_places(places)
	groups.settle(land)
	groups._open_offers(land, DANGERS, {"sprouted": []})


## Opens the screen as if the species lived in the lands.
func _open_on(game: RefCounted, lands: Array[String]) -> Control:
	var screen: Control = _screens._open(game)
	screen.set("_biomes", lands)
	screen.set("_biome", lands[0])
	screen.call("_show_all")
	return screen


func _tree_with_answers(groups: RefCounted, land: String) -> String:
	for tree: String in PartTreeRules.TREE_IDS:
		if not PartTreeRules.answer_looks(groups, land, tree).is_empty():
			return tree
	assert_true(false, "some tree has answers in " + land)
	return ""


func _holds(groups: RefCounted, land: String, tree: String, id: String) -> bool:
	for look: Dictionary in PartTreeRules.answer_looks(groups, land, tree):
		if look["id"] == id and look["role"] == ThreeTreeCard.ANSWER:
			return true
	return false
