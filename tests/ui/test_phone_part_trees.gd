## With "Part trees" on, "What's happening?" and its answer page as a phone shows them,
## while a land's help is the longest way of three names to grow, and the Evolve screen on
## each tab, with a card open, several groups and many answers. It lives beside
## test_phone_screens.gd, which is at its limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const Hints := preload("res://tests/game/test_part_tree_hints.gd")
const Remedies := preload("res://src/game/remedies.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const EvolveScene := preload("res://src/game/part_tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")

const SEED := 42
const RICH := 100000
const DANGERS: Array[String] = ["hunters", "storm", "cold", "heat", "famine"]
const OTHER_LAND := "highlands"
## The pieces of the Evolve screen that must not cover each other.
const PIECES: Array[String] = [
	"%TopBar",
	"%Tabs",
	"%ZoomBar",
	"%AnswerScroll",
	"%WayButton",
	"%Parts",
	"%TilesBox",
	"%CardPanel",
	"%SparkPanel",
]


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


func test_each_tab_of_the_evolve_screen_fits_a_phone() -> void:
	var phone := _open_evolve()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	for tab_id: String in ["body", "senses", "metabolism", "spark"]:
		screen.show_tab(tab_id)
		await Phone.lay_out()
		_assert_fits(phone, tab_id)
	phone.free()


func test_the_card_of_a_trait_and_of_an_answer_fit_a_phone() -> void:
	var phone := _open_evolve()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	screen.show_tab("body")
	var part := String(screen.open_part())
	screen.open(part)
	var first: Node = screen.get_node("%Tiles").get_child(0)
	screen.try_on(String(first.name))
	await Phone.lay_out()
	assert_true(screen.get_node("%CardPanel").is_visible_in_tree(), "the card shows")
	assert_true(screen.get_node("%UnlockButton").is_visible_in_tree(), "with Grow it")
	_assert_fits(phone, "the trait's card")
	var pills: Node = screen.get_node("%Answers")
	assert_true(pills.get_child_count() > 0, "the body has answers")
	(pills.get_child(0) as Button).pressed.emit()
	await Phone.lay_out()
	assert_eq(screen.trying(), "", "the answer takes the trait off")
	assert_true(screen.get_node("%CardPanel").is_visible_in_tree(), "the answer's card shows")
	_assert_fits(phone, "the answer's card")
	phone.free()


## The answers of two groups show together, each with its land; more answers than three
## scroll in their column.
func test_several_groups_and_many_answers_fit_a_phone() -> void:
	var phone := _open_evolve()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var game: RefCounted = screen.get("_game")
	var biome: String = screen.group()
	var groups: RefCounted = game.three.groups
	if not groups._offers.has(OTHER_LAND):
		groups._offers[OTHER_LAND] = {}
	groups._open_offers(OTHER_LAND, DANGERS, {"sprouted": []})
	screen.set("_biomes", [biome, OTHER_LAND] as Array[String])
	screen.call("_show_all")
	await Phone.lay_out()
	for land: String in [biome, OTHER_LAND]:
		var found := false
		for pill: Node in screen.get_node("%Answers").get_children():
			found = found or String(pill.name).ends_with("_" + land)
		assert_true(found, "an answer of " + land)
	assert_true(screen.get_node("%ZoomBar").is_visible_in_tree(), "the zoom bar shows")
	_assert_fits(phone, "several groups")
	for tab_id: String in ["body", "senses", "metabolism"]:
		screen.show_tab(tab_id)
		await Phone.lay_out()
		var answers: ScrollContainer = screen.get_node("%AnswerScroll")
		assert_true(screen.get_node("%Answers").get_child_count() > 3, tab_id + ": many answers")
		assert_true(answers.size.y <= 3 * 72 + 2 * 8 + 1, tab_id + ": three pills high at most")
		_assert_fits(phone, tab_id + " with many answers")
	assert_true(game != null, "the game")
	phone.free()


## The Evolve screen on a phone, with the species rich and five dangers offering answers.
func _open_evolve() -> SubViewport:
	var game: RefCounted = GameState.new_game(SEED, true)
	game.evolution_points = RICH
	var groups: RefCounted = game.three.groups
	var home: String = game.region_map.regions[game.start_region]["biome"]
	if not groups._offers.has(home):
		groups._offers[home] = {}
	groups._open_offers(home, DANGERS, {"sprouted": []})
	return Phone.open(EvolveScene, func(screen: Control) -> void: screen.start_with(game))


## Nothing reaches past the phone or is too small, nothing covers anything else, and the
## page itself is no higher than the phone, so only the panels scroll.
func _assert_fits(phone: SubViewport, what: String) -> void:
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "%s: %s" % [what, "; ".join(found.slice(0, 3))])
	var screen := Phone.screen_of(phone)
	var page: Control = screen.get_node("Margin")
	assert_true(
		page.get_combined_minimum_size().y <= Phone.SIZE.y, what + ": the page does not scroll"
	)
	var pieces: Array[Control] = []
	for path: String in PIECES:
		var piece: Control = screen.get_node(path)
		if piece.is_visible_in_tree() and piece.size.x > 0.0 and piece.size.y > 0.0:
			pieces.append(piece)
	for first: int in pieces.size():
		for second: int in range(first + 1, pieces.size()):
			var a := pieces[first].get_global_rect().grow(-Phone.SLACK)
			var b := pieces[second].get_global_rect().grow(-Phone.SLACK)
			assert_true(
				not a.intersects(b),
				"%s: %s covers %s" % [what, pieces[first].name, pieces[second].name]
			)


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
