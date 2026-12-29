## The part-tree screen: the view close to each part and back, trying a trait on, growing it,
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
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreaturePlaces := preload("res://src/render/creature_places.gd")
const Build := preload("res://tests/render/test_creature_build.gd")

const SEED := 42
const RICH := 100000
const LEGS := "strong_legs"
## The phone, and the gap under its tabs as the screen lays it out.
const VIEW := Vector2(720, 1280)
const GAP := Rect2(24, 280, 672, 380)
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


func test_the_close_up_of_every_part_shows_it_in_the_gap_on_every_plan() -> void:
	for plan: String in CreatureForm.PLANS:
		var creature := Build._build(plan, [])
		var places: Dictionary = creature["places"]
		var whole := PartTreeRules.whole_window(places[CreaturePlaces.ANIMAL], VIEW, GAP)
		for tree_id: String in PartTreeRules.TREE_IDS:
			for part: String in PartTraits.parts_of(tree_id):
				var place: Rect2 = places.get(part, places[CreaturePlaces.ANIMAL])
				var window := PartTreeRules.close_window(place, whole, VIEW, GAP)
				var middle := place.get_center()
				assert_true(window.has_point(middle), "%s %s: the window holds it" % [plan, part])
				var seen := PartTreeRules.on_view(middle, window, VIEW.x)
				assert_true(GAP.has_point(seen), "%s %s: it shows in the gap" % [plan, part])


func test_the_whole_animal_stands_with_its_feet_under_the_gap() -> void:
	for plan: String in CreatureForm.PLANS:
		var animal: Rect2 = Build._build(plan, [])["places"][CreaturePlaces.ANIMAL]
		var whole := PartTreeRules.whole_window(animal, VIEW, GAP)
		var feet := PartTreeRules.on_view(animal.end, whole, VIEW.x)
		assert_eq(roundi(feet.y), roundi(GAP.end.y + PartTreeRules.FEET_UNDER_GAP), plan)
		var left := PartTreeRules.on_view(animal.position, whole, VIEW.x)
		assert_true(left.x >= 0.0 and feet.x <= VIEW.x, "%s: as wide as the view at most" % plan)


## Listening Feet grows on the ears but lies at the feet: the close-up must look at the feet.
func test_the_close_up_of_listening_feet_looks_at_the_feet() -> void:
	var without := Build._build("walker", [LEGS])
	var wearing := Build._build("walker", [LEGS, "listening_feet"])
	var place := CreaturePlaces.of_trait(without, wearing, "ears")
	var head: Rect2 = without["places"][CreaturePlaces.HEAD]
	var whole := PartTreeRules.whole_window(without["places"][CreaturePlaces.ANIMAL], VIEW, GAP)
	var window := PartTreeRules.close_window(place, whole, VIEW, GAP)
	var head_window := PartTreeRules.close_window(head, whole, VIEW, GAP)
	assert_true(window.has_point(place.get_center()), "the window holds the feet")
	assert_true(place.get_center().y > head.get_center().y, "the feet lie under the head")
	assert_true(window.get_center().y > head_window.get_center().y, "it looks lower than the head")


func test_a_second_tap_on_a_part_keeps_it_open_and_close() -> void:
	var screen := _open(_game())
	var part := _part_with_most_cards(screen.get("_game"))
	screen.open(part)
	screen.open(part)
	assert_eq(screen.open_part(), part, "still open")
	assert_true(screen.is_close_up(), "still close")
	screen.free()


func test_a_part_is_chosen_when_the_screen_opens_and_a_new_tab_shows_the_whole_animal() -> void:
	var screen := _open(_game())
	assert_true(screen.open_part() != "", "a part is chosen")
	assert_true(not screen.is_close_up(), "the whole animal")
	screen.open(screen.open_part())
	screen.show_tab("senses")
	assert_true(PartTraits.parts_of("senses").has(screen.open_part()), "a part of the tab")
	assert_true(not screen.is_close_up(), "a new tab shows the whole animal")
	screen.free()


func test_the_arrows_of_the_card_go_through_the_traits_of_the_part() -> void:
	var game := _game()
	var screen := _open(game)
	var part := _part_with_most_cards(game)
	var ids: Array[String] = []
	for choice: Dictionary in game.three.growth.choices("body"):
		if choice["part"] == part:
			ids.append(choice["id"])
	assert_true(ids.size() > 1, "the part has more than one trait")
	screen.open(part)
	screen.try_on(ids[0])
	screen.get_node("%NextTraitButton").pressed.emit()
	assert_eq(screen.trying(), ids[1], "next")
	screen.get_node("%PrevTraitButton").pressed.emit()
	assert_eq(screen.trying(), ids[0], "back")
	screen.get_node("%PrevTraitButton").pressed.emit()
	assert_eq(screen.trying(), ids.back(), "round to the last")
	assert_true(screen.get_node("%CardPanel").visible, "the card stays open")
	screen.free()


func test_back_from_a_card_shows_the_tiles_where_they_were_scrolled() -> void:
	var game := _game()
	var phone := Phone.open(Scene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	var part := _part_with_most_cards(game)
	screen.open(part)
	# More tiles than one page holds: the start offers no part as many, so the test lends
	# the part the tiles of the tab's other parts.
	var entries: Dictionary = screen.get("_entries")
	var many: Array = []
	for other: String in entries:
		many.append_array(entries[other])
	entries[part] = many
	screen.set("_tiles_key", "")
	screen.call("_show_tiles")
	await Phone.lay_out()
	var scroll: ScrollContainer = screen.get_node("%TileScroll")
	assert_true(scroll.get_h_scroll_bar().max_value > scroll.size.x, "the tiles scroll sideways")
	scroll.scroll_horizontal = 150
	await Phone.lay_out()
	var at := scroll.scroll_horizontal
	var first: Node = screen.get_node("%Tiles").get_child(0)
	screen.try_on(String(first.name))
	await Phone.lay_out()
	assert_true(not scroll.is_visible_in_tree(), "the card takes the place of the tiles")
	screen.get_node("%CardBackButton").pressed.emit()
	await Phone.lay_out()
	assert_eq(screen.trying(), "", "taken off")
	assert_true(scroll.is_visible_in_tree(), "the tiles are back")
	assert_eq(scroll.scroll_horizontal, at, "at the same place")
	phone.free()


func test_a_part_moves_the_view_close_and_a_tap_in_the_gap_back_to_the_whole() -> void:
	var game := _game()
	var phone := Phone.open(Scene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var whole: Rect2 = screen.view_window()
	screen.open(_part_with_most_cards(game))
	await Phone.lay_out()
	var close: Rect2 = screen.view_window()
	assert_true(close.size.x < whole.size.x, "closer")
	var gap: Control = screen.get_node("%Gap")
	var backdrop: Control = screen.get_node("%Creature")
	var part: String = screen.get("_part")
	var place: Rect2 = screen.shown_creature()["places"].get(part, Rect2())
	var seen := PartTreeRules.on_view(place.get_center(), close, backdrop.size.x)
	var real_gap := Rect2(
		gap.get_global_rect().position - backdrop.get_global_rect().position, gap.size
	)
	assert_true(real_gap.has_point(seen), "the part shows in the gap: %s in %s" % [seen, real_gap])
	var middle := gap.get_global_rect().get_center()
	gap.gui_input.emit(_press(middle, true))
	gap.gui_input.emit(_press(middle, false))
	await Phone.lay_out()
	assert_true(not screen.is_close_up(), "back to the whole")
	assert_eq(screen.view_window(), whole, "the whole window")
	phone.free()


## A move of the view only scales and shifts the picture it has, and paints one sharp
## picture when it ends.
func test_moving_the_view_paints_one_picture_at_the_end() -> void:
	var game := _game()
	var counted := [0]
	var count := func(_host: Node, _creature: Dictionary, _side: int) -> Texture2D:
		counted[0] += 1
		return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var phone := Phone.open(
		Scene,
		func(s: Control) -> void:
			s.drawer = _fake_drawer
			s.get_node("%Creature").drawer = count
			s.start_with(game)
	)
	await Phone.lay_out()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var backdrop: Control = screen.get_node("%Creature")
	var before: int = counted[0]
	assert_true(before > 0, "the whole animal is painted")
	screen.open(_part_with_most_cards(game))
	await Phone.lay_out()
	assert_true(backdrop.is_gliding(), "the view glides")
	var frames := 0
	var while_moving := 0
	while backdrop.is_gliding() and frames < 600:
		while_moving = counted[0] - before
		await Phone.lay_out()
		frames += 1
	assert_true(frames > 1, "over several frames")
	assert_eq(while_moving, 0, "nothing painted while it moves")
	await Phone.lay_out()
	await Phone.lay_out()
	assert_eq(counted[0], before + 1, "one picture at the end")
	phone.free()


## A trait tried on in the open part swaps the picture in place: the view does not move.
func test_a_trait_tried_on_swaps_without_a_glide() -> void:
	var game := _game()
	var phone := Phone.open(
		Scene,
		func(s: Control) -> void:
			s.drawer = _fake_drawer
			s.get_node("%Creature").drawer = _fake_drawer
			s.start_with(game)
	)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var backdrop: Control = screen.get_node("%Creature")
	var part := _part_with_most_cards(game)
	screen.open(part)
	var frames := 0
	while backdrop.is_gliding() and frames < 600:
		await Phone.lay_out()
		frames += 1
	var entries: Array = screen.call("_entries_of", part)
	screen.try_on(entries[0]["id"])
	await Phone.lay_out()
	assert_eq(screen.trying(), entries[0]["id"], "tried on")
	assert_true(not backdrop.is_gliding(), "no glide for a try-on")
	phone.free()


func test_a_swipe_in_the_gap_changes_the_tab_and_one_on_the_tiles_does_not() -> void:
	var game := _game()
	var phone := Phone.open(Scene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	var tiles: Rect2 = screen.get_node("%TileScroll").get_global_rect()
	_swipe(screen, tiles.get_center())
	assert_eq(screen.tab(), "body", "the tiles keep the tab")
	_swipe(screen, screen.get_node("%Gap").get_global_rect().get_center())
	assert_eq(screen.tab(), "senses", "the gap changes it")
	phone.free()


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
	var cards: Array[Node] = screen.get_node("%Tiles").get_children()
	var seen: Rect2 = screen.get_node("%TileScroll").get_global_rect()
	var on_screen := 0
	for card: Node in cards:
		if seen.intersects((card as Control).get_global_rect()):
			on_screen += 1
	assert_true(on_screen > 0, "some cards show")
	assert_eq(screen.paintings, on_screen, "each card on screen painted once")
	var scroll: ScrollContainer = screen.get_node("%TileScroll")
	scroll.scroll_horizontal = int(scroll.get_h_scroll_bar().max_value)
	await Phone.lay_out()
	await Phone.lay_out()
	var after_down: int = screen.paintings
	assert_true(after_down <= cards.size(), "no card painted twice")
	scroll.scroll_horizontal = 0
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


func _press(at: Vector2, down: bool) -> InputEventMouseButton:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = down
	press.position = at
	press.global_position = at
	return press


## A swipe from start to the left, as the screen's _input() sees it.
func _swipe(screen: Control, start: Vector2) -> void:
	screen.call("_input", _press(start, true))
	screen.call("_input", _press(start - Vector2(200, 0), false))


func _fake_drawer(_host: Node, _creature: Dictionary, _side: int) -> Texture2D:
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


func _game() -> RefCounted:
	var game := GameState.new_game(SEED, true)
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
