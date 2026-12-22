## The trait cards of the tree: each names its opposite or a fusion's parents, its sheet
## links them, and nothing on a card covers another part of it, another card or a banner.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const TreeCard := preload("res://src/game/tree_card.gd")
const TraitTies := preload("res://src/game/trait_ties.gd")

const SEEDS: Array[int] = [7, 27, 42]
## The widest name the trait words can make.
const LONGEST_NAME := "Brimstone Smokescreen"


func test_every_card_names_its_opposites_or_its_parents_for_3_seeds() -> void:
	var counts := {"pair": 0, "several": 0, "fusion": 0}
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, true)
		var screen := _open_screen(game)
		for entry: Dictionary in game.tree:
			var id: String = entry["id"]
			var label := "seed %d: %s" % [seed_value, id]
			var shown: Array[String] = _card(screen, id).tie_texts()
			var opposites := TraitTies.opposites(game, id)
			var parents := TraitTies.fusion_parents(game, id)
			if game.node_state(id) == GameState.NodeState.CLOSED:
				assert_true(shown[0].begins_with("Closed by "), label)
			elif parents.size() >= 2:
				assert_eq(
					shown,
					(
						[
							TraitTies.FIRST_PARENT_TEXT % _name(game, parents[0]),
							TraitTies.SECOND_PARENT_TEXT % _name(game, parents[1]),
						]
						as Array[String]
					),
					label
				)
				counts["fusion"] += 1
			elif opposites.size() == 1:
				assert_eq(
					shown, [TraitTies.PAIR_TEXT % _name(game, opposites[0])] as Array[String], label
				)
				counts["pair"] += 1
			elif opposites.size() > 1:
				assert_eq(shown, [TraitTies.PAIRS_TEXT % opposites.size()] as Array[String], label)
				counts["several"] += 1
				_expect_links(screen, id, opposites, label)
			else:
				assert_eq(shown, [] as Array[String], "%s has no tie line" % label)
		screen.free()
	assert_true(counts["pair"] > 0 and counts["fusion"] > 0, "seen: %s" % [counts])


func test_a_closed_card_names_what_closed_it_until_that_is_shed() -> void:
	var game := GameState.new_game(42, true)
	var id := _first_with_one_opposite(game)
	var other: String = TraitTies.opposites(game, id)[0]
	game.unlocked.append(other)
	var screen := _open_screen(game)
	assert_eq(game.node_state(id), GameState.NodeState.CLOSED)
	var closed_line := TraitTies.CLOSED_TEXT % _name(game, other)
	assert_eq(_card(screen, id).tie_texts(), [closed_line] as Array[String])
	game.unlocked.erase(other)
	screen._show_tree()
	var pair_line := TraitTies.PAIR_TEXT % _name(game, other)
	assert_eq(_card(screen, id).tie_texts(), [pair_line] as Array[String], "a choice again")
	screen.free()


func test_a_link_in_the_sheet_opens_that_trait_and_its_page() -> void:
	var game := GameState.new_game(42, true)
	var id := _first_with_one_opposite(game)
	var other: String = TraitTies.opposites(game, id)[0]
	var screen := _open_screen(game)
	_card(screen, id).pressed.emit()
	var link: Button = screen.get_node("%SheetColumn").find_child("Link_%s" % other, true, false)
	assert_true(link != null, "a link to %s" % other)
	assert_eq(link.text, TraitTies.link_text(game, other))
	assert_true(link.size.y >= 72.0, "%d px high" % link.size.y)
	link.pressed.emit()
	assert_eq(screen._selected, other)
	assert_eq(screen.get_node("%Title").text, _name(game, other))
	assert_eq(screen._drag.page(), screen.page_of(other))
	screen.free()


func test_a_fusion_sheet_links_both_parents() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, true)
		var screen := _open_screen(game)
		for entry: Dictionary in game.tree:
			var parents := TraitTies.fusion_parents(game, entry["id"])
			if parents.size() >= 2:
				_expect_links(
					screen, entry["id"], parents, "seed %d: %s" % [seed_value, entry["id"]]
				)
				break
		screen.free()


func test_nothing_on_a_card_overlaps_or_leaves_it_with_the_longest_names() -> void:
	for seed_value: int in SEEDS:
		for longest: bool in [false, true]:
			var game := GameState.new_game(seed_value, true)
			if longest:
				for entry: Dictionary in game.tree:
					entry["name"] = LONGEST_NAME
			var screen := _open_screen(game)
			_expect_cards_clear(screen, "seed %d%s" % [seed_value, " long" if longest else ""])
			screen.free()


func _expect_cards_clear(screen: Control, label: String) -> void:
	var canvas: Control = screen.get_node("%Canvas")
	var cards: Array[Button] = []
	for child: Node in canvas.get_children():
		if child is Button:
			cards.append(child)
	var banners: Array[Rect2] = []
	for kind: String in screen._headings:
		banners.append((screen._headings[kind] as Control).get_rect())
	var inside := Rect2(Vector2.ZERO, TreeCard.SIZE)
	for card: Button in cards:
		var name_rect: Rect2 = card.name_rect()
		name_rect.size.x = card.name_width()
		var parts: Array[Rect2] = [name_rect, (card.get_node("Stats") as Control).get_rect()]
		if (card.get_node("Stats") as RichTextLabel).text == "":
			parts.pop_back()
		for tie_name: String in ["Tie", "Tie2"]:
			var tie: Control = card.get_node(tie_name)
			if tie.visible:
				parts.append(tie.get_rect())
		var at := "%s: %s" % [label, card.name]
		for part: Rect2 in parts:
			assert_true(inside.encloses(part), "%s: %s leaves the card" % [at, part])
		var tops: Array[Rect2] = card.top_rects()
		var all: Array[Rect2] = parts + tops
		for a: int in all.size():
			for b: int in range(a + 1, all.size()):
				assert_true(not all[a].intersects(all[b]), "%s: %s over %s" % [at, all[a], all[b]])
		for top: Rect2 in tops:
			var on_canvas := Rect2(top.position + card.position, top.size)
			assert_true(on_canvas.position.y >= 0.0, "%s: off the canvas top" % at)
			for other: Button in cards:
				if other != card:
					var hit := on_canvas.intersects(other.get_rect())
					assert_true(not hit, "%s: covers %s" % [at, other.name])
			for banner: Rect2 in banners:
				assert_true(not on_canvas.intersects(banner), "%s: covers a banner" % at)


func _expect_links(screen: Control, trait_id: String, ids: Array[String], label: String) -> void:
	_card(screen, trait_id).pressed.emit()
	var column: Node = screen.get_node("%SheetColumn")
	for other: String in ids:
		var link := column.find_child("Link_%s" % other, true, false) as Button
		assert_true(link != null, "%s links %s" % [label, other])
	screen._close_sheet()


func _first_with_one_opposite(game: RefCounted) -> String:
	for entry: Dictionary in game.tree:
		var id: String = entry["id"]
		var free: bool = game.node_state(id) != GameState.NodeState.CLOSED
		if free and TraitTies.opposites(game, id).size() == 1 and not game.unlocked.has(id):
			if TraitTies.fusion_parents(game, id).size() < 2:
				return id
	return ""


func _name(game: RefCounted, trait_id: String) -> String:
	for entry: Dictionary in game.tree:
		if entry["id"] == trait_id:
			return entry["name"]
	return ""


func _card(screen: Control, trait_id: String) -> TreeCard:
	return screen.get_node("%Canvas").get_node(NodePath(trait_id))


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
