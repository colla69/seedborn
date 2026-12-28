## The part-tree screen: tags that never cover each other, trying a trait on, growing it,
## the card's reasons, the texts of empty parts, the gold and the way line, and the card
## pictures, painted once each.
extends "res://tests/test_case.gd"

const Scene := preload("res://src/game/part_tree_screen.tscn")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const PartTreeCard := preload("res://src/game/part_tree_card.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const GameState := preload("res://src/game/game_state.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const Phone := preload("res://tests/ui/phone.gd")

const SEED := 42
const RICH := 100000
const BOX := Vector2(672, 420)
const COLD_LAND := "highlands"
const WARM := "warm"


## A growth that holds traits on the parts given and is full where asked.
class FakeGrowth:
	extends RefCounted
	var on: Dictionary = {}
	var full := false

	func held() -> Array[String]:
		var ids: Array[String] = []
		ids.assign(on.keys())
		return ids

	func part_of(trait_id: String) -> String:
		return on.get(trait_id, "")

	func is_full(_part: String) -> bool:
		return full


func test_no_tag_covers_another_on_any_plan() -> void:
	for plan: String in PartTreeRules.PLANS:
		for tree_id: String in PartTreeRules.TREE_IDS:
			var placed := PartTreeRules.layout(plan, tree_id, BOX)
			var rects: Array[Rect2] = []
			for part: String in placed:
				rects.append(placed[part]["rect"])
			assert_eq(rects.size(), PartTraits.parts_of(tree_id).size(), "a tag per part")
			for at: int in rects.size():
				var inside := Rect2(Vector2.ZERO, BOX).encloses(rects[at])
				assert_true(inside, "%s %s: tag %d inside the box" % [plan, tree_id, at])
				for other: int in range(at + 1, rects.size()):
					assert_true(
						not rects[at].intersects(rects[other]),
						"%s %s: tags %d and %d apart" % [plan, tree_id, at, other]
					)


func test_trying_a_trait_on_changes_nothing() -> void:
	var game := _game()
	var screen := _open(game)
	var choice := _first_body_choice(game)
	var points: int = game.evolution_points
	var held: Array[String] = game.three.growth.held()
	screen.open(choice["part"])
	screen.try_on(choice["id"])
	assert_eq(screen.trying(), choice["id"], "tried on")
	assert_true(screen.get_node("%CardPanel").visible, "its card opens")
	assert_eq(game.evolution_points, points, "nothing paid")
	assert_eq(game.three.growth.held(), held, "nothing grown")
	screen.try_on(choice["id"])
	assert_eq(screen.trying(), "", "a second tap takes it off")
	assert_true(not screen.get_node("%CardPanel").visible, "and closes the card")
	screen.free()


func test_growing_pays_and_shows_the_new_animal_on_the_same_part() -> void:
	var game := _game()
	var screen := _open(game)
	var choice := _first_body_choice(game)
	var cost: int = game.three.cost(choice["id"], choice["part"])
	var points: int = game.evolution_points
	screen.open(choice["part"])
	screen.try_on(choice["id"])
	screen.get_node("%UnlockButton").pressed.emit()
	assert_eq(game.evolution_points, points - cost, "paid")
	assert_true(game.three.growth.held().has(choice["id"]), "grown")
	screen.get_node("EvolutionMoment").finished.emit()
	assert_eq(screen.open_part(), choice["part"], "back on the same part")
	assert_eq(screen.shown_creature(), GroupCreature.of(game, screen.group()), "the new animal")
	screen.free()


func test_the_card_says_why_a_trait_is_open_for_each_kind() -> void:
	var game := _game()
	var growth: RefCounted = game.three.growth
	var some: Dictionary = PartTraits.all()[0]
	var some_name: String = some["name"]
	var why := func(kind: String) -> String:
		return PartTreeCard.why_text({"kind": kind, "id": some["id"]}, growth)
	assert_eq(why.call(PartGrowth.GROWS_FROM), "Grows from %s" % some_name, "grows from")
	assert_eq(
		why.call(PartGrowth.BRIDGE),
		"Because it has %s" % PartTreeCard.with_article(some_name),
		"bridge"
	)
	assert_eq(why.call(PartGrowth.EVERYONE), "Open to every animal", "everyone")
	assert_eq(why.call(PartGrowth.PLAN), "Because of its %s body" % growth.body_plan(), "plan")
	assert_eq(PartTreeCard.with_article("Gas Belly"), "a Gas Belly", "a")
	assert_eq(PartTreeCard.with_article("Ink Sac"), "an Ink Sac", "an")
	assert_eq(PartTreeCard.with_article("Fins"), "Fins", "a plural as it is")


func test_an_empty_part_says_why_for_each_case() -> void:
	var growth := FakeGrowth.new()
	assert_eq(PartTreeRules.empty_text(growth, PartGrowth.GUT), "First choose what it eats.")
	assert_eq(
		PartTreeRules.empty_text(growth, PartGrowth.ENERGY), "First it needs a food and a gut."
	)
	growth.on = {"a_food": PartGrowth.FOOD}
	assert_eq(
		PartTreeRules.empty_text(growth, PartGrowth.ENERGY),
		"First it needs a food and a gut.",
		"a food without a gut"
	)
	assert_eq(
		PartTreeRules.empty_text(growth, "skin"),
		"Nothing grows here now. Another part may open it."
	)
	growth.full = true
	assert_eq(PartTreeRules.empty_text(growth, "skin"), "This part is fully grown.")


func test_nothing_glows_and_a_way_shows_when_no_trait_gives_what_is_wanted_yet() -> void:
	var game := _game()
	var growth: RefCounted = game.three.growth
	var far := _far_ability(growth)
	var gold: Dictionary = PartTreeRules.gold_of(growth, [far] as Array[String], "")
	assert_true(gold["ids"].is_empty(), "nothing glows")
	assert_eq(gold["way"], growth.way_to([far] as Array[String]), "the way to it")
	var near: Dictionary = PartTreeRules.gold_of(growth, [WARM] as Array[String], "")
	assert_eq(near["way"], [] as Array[String], "no way while something glows")


func test_a_need_of_the_spark_shows_the_way_and_a_tap_opens_its_first_trait() -> void:
	var game := _game()
	var way: Array[String] = game.three.growth.way_to([PartGrowth.HOLD] as Array[String])
	assert_true(way.size() > 1, "holding takes more than one step from the start")
	var screen := _open(game)
	screen.show_tab("spark")
	var hold_line: Button = null
	for child: Node in screen.get_node("%SparkBox").get_children():
		if child is Button and (child as Button).text.contains(PartGrowth.HOLD_TEXT):
			hold_line = child
	hold_line.pressed.emit()
	var names: Array[String] = []
	for id: String in way:
		names.append(PartTraits.trait_by_id(id)["name"])
	assert_eq(screen.way_text(), "A way there: %s" % " → ".join(names), "the way")
	screen.get_node("%WayButton").pressed.emit()
	assert_eq(screen.trying(), way[0], "a tap opens the first trait of the way")
	screen.free()


func test_a_group_in_the_cold_sees_gold_on_what_warms_it() -> void:
	var game := _game()
	assert_true(_needs(COLD_LAND).has(WARM), "the ice asks for warmth")
	assert_true(_home(game) != COLD_LAND, "the species does not start on the ice")
	var way: Array[String] = game.three.growth.way_to(_needs(COLD_LAND))
	for id: String in way.slice(0, way.size() - 1):
		game.three.growth.take(id, 0)
	var last: Dictionary = PartTraits.trait_by_id(way.back())
	var screen := _open_in(game, COLD_LAND)
	assert_true(screen.tab_glows(last["tree"]), "its tab glows")
	screen.show_tab(last["tree"])
	assert_true(screen.card_glows(last["id"]), "its card glows")
	assert_eq(screen.way_text(), "", "no way line")
	screen.free()


func test_opening_a_part_paints_each_card_on_screen_once() -> void:
	var game := _game()
	var phone := Phone.open(
		Scene,
		func(s: Control) -> void:
			s.drawer = _fake_drawer
			s.start_with(game)
	)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	var part := _part_with_most_cards(game)
	screen.open(part)
	await Phone.lay_out()
	await Phone.lay_out()
	var cards: Array[Node] = screen.get_node("%Cards").get_children()
	var seen: Rect2 = screen.get_node("%Scroll").get_global_rect()
	var on_screen := 0
	for card: Node in cards:
		if seen.intersects((card as Control).get_global_rect()):
			on_screen += 1
	assert_true(on_screen > 0, "some cards show")
	assert_eq(screen.paintings, on_screen, "each card on screen painted once")
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	await Phone.lay_out()
	await Phone.lay_out()
	var after_down: int = screen.paintings
	assert_true(after_down <= cards.size(), "no card painted twice")
	scroll.scroll_vertical = 0
	await Phone.lay_out()
	await Phone.lay_out()
	assert_eq(screen.paintings, after_down, "scrolling back paints nothing again")
	phone.free()


## Another group's creature has other colours, though its cards cost the same: the cards on
## screen must be painted again with it, not keep the old pictures.
func test_a_new_creature_paints_the_same_cards_again() -> void:
	var game := _game()
	var phone := Phone.open(
		Scene,
		func(s: Control) -> void:
			s.drawer = _fake_drawer
			s.start_with(game)
	)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	screen.open(_part_with_most_cards(game))
	await _painted(screen)
	var first: int = screen.paintings
	assert_true(first > 0, "the cards on screen are painted")
	screen._base_creature = {}
	screen._show_all()
	await _painted(screen)
	assert_eq(screen.paintings, first * 2, "each card on screen painted again")
	phone.free()


## Waits until the screen paints no more, for at most a few dozen frames.
func _painted(screen: Control) -> void:
	await Phone.lay_out()
	for frame: int in 40:
		if not screen.is_processing():
			return
		await Phone.lay_out()


func _fake_drawer(_host: Node, _creature: Dictionary, _side: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


func _game() -> RefCounted:
	var game := GameState.new_game(SEED, true, true)
	game.evolution_points = RICH
	return game


func _open(game: RefCounted) -> Control:
	var screen: Control = Scene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


## Opens the screen on the group in the land, as if part of the species lived there.
func _open_in(game: RefCounted, biome: String) -> Control:
	var screen := _open(game)
	screen.set("_biome", biome)
	screen.call("_show_all")
	return screen


func _needs(land: String) -> Array[String]:
	var needs: Array[String] = []
	needs.assign(ThreeTrees.land(land).get("live", []))
	return needs


func _home(game: RefCounted) -> String:
	return game.region_map.regions[game.start_region]["biome"]


## An ability that no trait open at the start gives, but a longer way does.
func _far_ability(growth: RefCounted) -> String:
	for found: Dictionary in PartTraits.all():
		for ability: String in found.get("abilities", []):
			if growth.way_to([ability] as Array[String]).size() > 1:
				return ability
	assert_true(false, "some ability takes more than one step")
	return ""


func _first_body_choice(game: RefCounted) -> Dictionary:
	return game.three.growth.choices("body")[0]


func _part_with_most_cards(game: RefCounted) -> String:
	var counts := {}
	for choice: Dictionary in game.three.growth.choices("body"):
		counts[choice["part"]] = counts.get(choice["part"], 0) + 1
	var most := ""
	for part: String in counts:
		if most == "" or counts[part] > counts[most]:
			most = part
	return most
