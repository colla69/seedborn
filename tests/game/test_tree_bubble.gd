## The bubble over a trait with opposites: a mouse shows it while it rests on the card, a
## finger after a hold until it lifts, and a tap still opens the sheet.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const GameState := preload("res://src/game/game_state.gd")
const TieBubble := preload("res://src/game/tie_bubble.gd")
const TraitTies := preload("res://src/game/trait_ties.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")
const TideBox := preload("res://src/ui/tide_box.gd")

const LONG_NAME := "Brimstone Smokescreen"
## Open with two opposites, closed by a held one, and one with no opposite.
const BUBBLE_IDS: Array[String] = ["either", "shut"]


func test_the_bubble_texts_name_the_opposites_and_how_to_open_again() -> void:
	var game := _tied_game()
	assert_eq(
		TraitTies.bubble_text(game, "either"),
		"You can't hold this together with %s and %s." % [LONG_NAME, "Second Choice"]
	)
	assert_eq(
		TraitTies.bubble_text(game, "shut"),
		"You can't hold this together with Held Rival. Shed Held Rival to open this again."
	)


func test_a_mouse_shows_the_bubble_on_hover_and_hides_it_on_leave() -> void:
	for id: String in BUBBLE_IDS:
		var screen := _open_screen(_tied_game())
		await DragInput.lay_out()
		_hover(_center(screen, id))
		assert_eq(screen.bubble_trait(), id, "%s: shows" % id)
		var bubble: Control = screen.bubble()
		assert_true(bubble.visible, id)
		assert_eq(bubble.mouse_filter, Control.MOUSE_FILTER_IGNORE, "takes no input")
		var named: Button = screen.get_node("%Canvas/rival_b")
		if id == "either":
			var style := named.get_theme_stylebox("normal") as TideBox
			assert_eq(style.line, TreeScreen.EXCLUSIVE_COLOR, "the opposite stands out")
		_hover(Vector2(2, Phone.SIZE.y - 2))
		await DragInput.lay_out()
		assert_eq(screen.bubble_trait(), "", "%s: hides" % id)
		assert_true(not bubble.visible, id)
		screen.free()


## The cards move away from under a mouse's bubble when the map scrolls, so it hides.
func test_a_scroll_hides_the_bubble_of_the_mouse() -> void:
	var screen := _open_screen(_tied_game())
	await DragInput.lay_out()
	_hover(_center(screen, "either"))
	assert_eq(screen.bubble_trait(), "either", "shows")
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	# The small test tree has no room to scroll, so the bar reports a move itself.
	scroll.get_v_scroll_bar().value_changed.emit(40.0)
	assert_eq(screen.bubble_trait(), "", "hides")
	assert_true(not (screen.bubble() as Control).visible, "hidden")
	screen.free()


func test_a_hold_shows_the_bubble_and_its_release_opens_no_sheet() -> void:
	for id: String in BUBBLE_IDS:
		var screen := _open_screen(_tied_game())
		await DragInput.lay_out()
		var at := _center(screen, id)
		await _hold(at)
		assert_eq(screen.bubble_trait(), id, "%s: shows after the hold" % id)
		DragInput._touch(at, false)
		assert_eq(screen.bubble_trait(), "", "%s: hides on release" % id)
		assert_true(not screen.get_node("%Sheet").visible, "%s: no sheet" % id)
		DragInput.tap(at)
		assert_true(screen.get_node("%Sheet").visible, "%s: a tap after it opens it" % id)
		screen.free()


func test_a_short_tap_opens_the_sheet_and_no_bubble() -> void:
	for id: String in BUBBLE_IDS + ["plain"]:
		var screen := _open_screen(_tied_game())
		await DragInput.lay_out()
		DragInput.tap(_center(screen, id))
		assert_true(screen.get_node("%Sheet").visible, "%s: the sheet opens" % id)
		assert_eq(screen.bubble_trait(), "", id)
		screen.free()


func test_a_trait_without_an_opposite_shows_no_bubble_and_a_hold_stays_a_tap() -> void:
	var screen := _open_screen(_tied_game())
	await DragInput.lay_out()
	var at := _center(screen, "plain")
	_hover(at)
	assert_eq(screen.bubble_trait(), "", "no bubble on hover")
	await _hold(at)
	assert_eq(screen.bubble_trait(), "", "no bubble on a hold")
	DragInput._touch(at, false)
	assert_true(screen.get_node("%Sheet").visible, "the release opens the sheet")
	screen.free()


func test_a_hold_that_turns_into_a_swipe_hides_the_bubble_and_turns_the_page() -> void:
	var screen := _open_screen(_tied_game())
	await DragInput.lay_out()
	var at := _center(screen, "either")
	await _hold(at)
	assert_eq(screen.bubble_trait(), "either")
	var page: int = screen.page()
	var tree := Engine.get_main_loop() as SceneTree
	var to := at + Vector2(-240, 0)
	for step: int in range(1, DragInput.STEPS + 1):
		var drag := InputEventScreenDrag.new()
		drag.index = DragInput.FINGER
		drag.position = at.lerp(to, step / float(DragInput.STEPS))
		drag.relative = (to - at) / DragInput.STEPS
		drag.velocity = drag.relative / DragInput.STEP_SECONDS
		DragInput._push(drag)
		await tree.process_frame
	assert_eq(screen.bubble_trait(), "", "the swipe hides it")
	DragInput._touch(to, false)
	await Phone.settle()
	assert_eq(screen.page(), page + 1, "the page turns")
	assert_true(not screen.get_node("%Sheet").visible, "no sheet")
	screen.free()


func test_the_bubble_stays_on_the_screen_over_the_top_and_bottom_card() -> void:
	var screen_rect := Rect2(Vector2.ZERO, Vector2(Phone.SIZE))
	var bubble := TieBubble.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(bubble)
	var words := (
		"You can't hold this together with %s, %s and %s." % [LONG_NAME, LONG_NAME, LONG_NAME]
	)
	var cards: Array[Rect2] = [
		Rect2(Vector2(0, 0), TreeScreen.NODE_SIZE),
		Rect2(Vector2(360, screen_rect.size.y - TreeScreen.NODE_SIZE.y), TreeScreen.NODE_SIZE),
	]
	for card: Rect2 in cards:
		bubble.show_over(words, card, screen_rect)
		await DragInput.lay_out()
		var shown := bubble.get_rect()
		assert_true(screen_rect.encloses(shown), "%s inside for a card at %s" % [shown, card])
		assert_true(shown.size.x <= TieBubble.MAX_WIDTH, "%d px wide" % shown.size.x)
		assert_true(not shown.intersects(card), "%s covers its card" % shown)
	assert_true(TieBubble.FONT_SIZE >= 20, "readable")
	bubble.free()


func test_the_bubble_over_a_real_card_stays_inside_the_phone() -> void:
	var screen := _open_screen(_tied_game())
	await DragInput.lay_out()
	for id: String in BUBBLE_IDS:
		_hover(_center(screen, id))
		await DragInput.lay_out()
		var shown: Rect2 = (screen.bubble() as Control).get_global_rect()
		assert_true(
			Rect2(Vector2.ZERO, Vector2(Phone.SIZE)).encloses(shown), "%s: %s" % [id, shown]
		)
	screen.free()


## Rests a finger on the point past HOLD_SECONDS, and keeps it down.
func _hold(at: Vector2) -> void:
	DragInput._touch(at, true)
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(TreeScreen.HOLD_SECONDS + 0.1).timeout


func _hover(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	DragInput._push(motion)


func _center(screen: Control, trait_id: String) -> Vector2:
	var card: Control = screen.get_node("%Canvas").get_node(NodePath(trait_id))
	return card.get_global_rect().get_center()


## A seed, then on tier 1: either, which the two traits of tier 2 rule out, one of them
## with a long name; shut, closed by the held rival; and plain, with no opposite. Tier 2
## gives the map a page to turn to.
func _tied_game() -> RefCounted:
	var game := GameState.new_game(42, true)
	game.tree = [
		_entry("seed", "Seed", 0, [], []),
		_entry("either", "Either Way", 1, ["seed"], ["rival_a", "rival_b"]),
		_entry("shut", "Shut Door", 1, ["seed"], ["held"]),
		_entry("held", "Held Rival", 1, ["seed"], ["shut"]),
		_entry("plain", "Plain Fin", 1, ["seed"], []),
		_entry("rival_a", LONG_NAME, 2, ["plain"], ["either"]),
		_entry("rival_b", "Second Choice", 2, ["plain"], ["either"]),
	]
	game.unlocked = ["seed", "held"] as Array[String]
	game.starting_count = 1
	return game


func _entry(id: String, title: String, tier: int, after: Array, excludes: Array) -> Dictionary:
	return {
		"id": id,
		"name": title,
		"description": "A made-up trait.",
		"kind": "body",
		"tier": tier,
		"after": after,
		"excludes": excludes,
		"requires": {},
	}


## In the root, where DragInput reaches it, as large as a phone.
func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(Phone.SIZE)
	return screen
