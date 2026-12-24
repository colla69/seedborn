## The tree reads one tier at a time: a page per column, swiped left and right or opened
## with the tier tabs ("The tree reads one tier at a time" in research/concept.md).
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const Phone := preload("res://tests/ui/phone.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")
const WideWindow := preload("res://tests/game/wide_window.gd")
const TreeFocus := preload("res://tests/game/tree_focus.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

const ROOT := "seed_of_life"
const SEEDS: Array[int] = [7, 27, 42]
const MIN_TAB_HEIGHT := 72.0


func test_on_every_page_its_cards_fit_the_width_and_a_neighbour_shows() -> void:
	for seed_value: int in SEEDS:
		# Old tree: goes with its code
		var phone := _open_phone(GameState.new_game(seed_value, true, false))
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var area := _area(screen)
		assert_eq(screen.page_count(), 6, "seed %d: five tiers and the Spark of Mind" % seed_value)
		for index: int in screen.page_count():
			screen.go_to_page(index)
			await Phone.settle()
			var label := "seed %d, page %d" % [seed_value, index]
			assert_eq(screen.page(), index, label)
			for id: String in screen.page_traits(index):
				var rect := _card(screen, id).get_global_rect()
				var inside := rect.position.x >= area.position.x and rect.end.x <= area.end.x
				assert_true(inside, "%s: %s inside the width" % [label, id])
			var neighbours: Array = []
			for other: int in [index - 1, index + 1]:
				if other >= 0 and other < screen.page_count():
					neighbours.append_array(screen.page_traits(other))
			var shows := neighbours.any(
				func(id: String) -> bool:
					return _card(screen, id).get_global_rect().intersects(area)
			)
			assert_true(shows, "%s: part of a neighbouring card shows" % label)
			_expect_a_card_shows(screen, index, label)
		phone.free()


func test_a_swipe_moves_one_page_and_a_short_slow_drag_slides_back() -> void:
	for seed_value: int in SEEDS:
		# Old tree: goes with its code
		var screen := _open_phone_sized(GameState.new_game(seed_value, true, false))
		await Phone.lay_out()
		screen.go_to_page(0)
		await Phone.settle()
		var label := "seed %d" % seed_value
		var start := _area(screen).get_center()
		await DragInput.drag(start, start + Vector2(-200, 0))
		await Phone.settle()
		assert_eq(screen.page(), 1, "%s: a swipe left" % label)
		_expect_centered(screen, 1, label)
		_expect_a_card_shows(screen, 1, label)
		assert_true(not screen.get_node("%Sheet").visible, "%s: no trait opened" % label)
		await DragInput.drag(start, start + Vector2(-50, 0))
		await Phone.settle()
		assert_eq(screen.page(), 1, "%s: a short slow drag slides back" % label)
		_expect_centered(screen, 1, label)
		await DragInput.drag(start, start + Vector2(-40, -300))
		await Phone.settle()
		assert_eq(screen.page(), 1, "%s: a drag up keeps the page" % label)
		_expect_centered(screen, 1, label)
		await DragInput.drag(start, start + Vector2(200, 0))
		await Phone.settle()
		assert_eq(screen.page(), 0, "%s: a swipe right" % label)
		_expect_centered(screen, 0, label)
		_expect_a_card_shows(screen, 0, label)
		screen.free()


func test_a_tab_opens_its_page_and_its_dot_follows_can_unlock() -> void:
	for seed_value: int in SEEDS:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, true, false)
		var phone := _open_phone(game)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var label := "seed %d" % seed_value
		var last: int = screen.page_count() - 1
		assert_eq(_tabs(screen).name_label(0).text, "Tier 1", label)
		assert_eq(_tabs(screen).name_label(last).text, "Mind", label)
		assert_eq(_tabs(screen).tab(0).tooltip_text, "Tier 1 of 5", label)
		assert_eq(_tabs(screen).tab(last).tooltip_text, "Spark of Mind", label)
		var bar := (screen.get_node("%TopBar") as Control).get_global_rect()
		for index: int in screen.page_count():
			var tab_rect: Rect2 = _tabs(screen).tab(index).get_global_rect()
			assert_true(tab_rect.size.y >= MIN_TAB_HEIGHT, "%s: tab %d high" % [label, index])
			assert_true(
				tab_rect.position.y >= bar.end.y, "%s: tab %d under the bar" % [label, index]
			)
			assert_true(tab_rect.end.y <= _area(screen).position.y, "%s: above the map" % label)
		for index: int in [3, 1, last, 0]:
			_tabs(screen).tab(index).pressed.emit()
			await Phone.settle()
			assert_eq(screen.page(), index, "%s: tab %d" % [label, index])
			_expect_centered(screen, index, label)
			_expect_a_card_shows(screen, index, label)
		_expect_only_open_named(screen, 0, label)
		screen.go_to_page(last)
		await Phone.settle()
		_expect_only_open_named(screen, last, label)
		_expect_dots(screen, game, label)
		assert_true(_tabs(screen).has_dot(0), "%s: a tier 1 trait to evolve" % label)
		assert_true(not _tabs(screen).has_dot(last), "%s: the Spark of Mind waits" % label)
		for id: String in screen.page_traits(0):
			if game.node_state(id) == GameState.NodeState.CAN_UNLOCK:
				assert_true(game.unlock(id), "%s: %s evolves" % [label, id])
				break
		screen.show_changes(0.0)
		_expect_dots(screen, game, "%s after an evolve" % label)
		phone.free()


func test_focus_on_opens_the_page_of_its_trait() -> void:
	for seed_value: int in SEEDS:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, true, false)
		var focus := ""
		for entry: Dictionary in game.tree:
			if int(entry["tier"]) == 3:
				focus = entry["id"]
		var phone := Phone.open(
			TreeScreenScene,
			func(screen: Control) -> void:
				screen.start_with(game)
				screen.focus_on(focus)
		)
		await Phone.settle()
		var screen := Phone.screen_of(phone)
		var label := "seed %d: %s" % [seed_value, focus]
		assert_eq(screen.page(), 2, label)
		assert_eq(_tabs(screen).name_label(2).text, "Tier 3", label)
		assert_true(_tabs(screen).name_label(2).visible, label)
		var rect := _card(screen, focus).get_global_rect()
		var area := _area(screen)
		var across := rect.position.x >= area.position.x and rect.end.x <= area.end.x
		assert_true(across, "%s across the page" % label)
		assert_true(screen.get_node("%Sheet").visible, label)
		phone.free()


## A jump from a hint opens the tree with focus_on. The scroll to the card must wait for
## the layout, or the card of a trait far down the map lies above the screen.
func test_focus_on_shows_the_card_above_the_sheet() -> void:
	for seed_value: int in SEEDS:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, true, false)
		var pages := _open_phone(game)
		await Phone.lay_out()
		var page_count: int = Phone.screen_of(pages).page_count()
		var lasts: Array[String] = []
		for index: int in page_count:
			lasts.append(Phone.screen_of(pages).page_traits(index)[-1])
		pages.free()
		for index: int in page_count:
			var focus := lasts[index]
			var phone := Phone.open(
				TreeScreenScene,
				func(screen: Control) -> void:
					screen.start_with(game)
					screen.focus_on(focus)
			)
			await phone.get_tree().process_frame
			await Phone.settle()
			var screen := Phone.screen_of(phone)
			var label := "seed %d, page %d: %s" % [seed_value, index, focus]
			var problems := TreeFocus.card_problems(screen, focus)
			assert_true(problems.is_empty(), "%s: %s" % [label, "; ".join(problems)])
			assert_eq(screen.page(), index, label)
			assert_eq((screen.get_node("%Title") as Label).text, _name_of(game, focus), label)
			phone.free()


func test_the_tree_opens_on_the_lowest_tier_with_a_trait_to_evolve() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) == 1:
			game.unlocked.append(entry["id"])
	game.evolution_points = 100000
	var expected := -1
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	for index: int in screen.page_count():
		for id: String in screen.page_traits(index):
			if expected == -1 and game.node_state(id) == GameState.NodeState.CAN_UNLOCK:
				expected = index
	assert_true(expected > 0, "the tier 1 traits are held, so a later page")
	assert_eq(screen.page(), expected)
	phone.free()


## After a tap, a move to a page that holds a lit parent or child of the trait lands on it.
func test_with_a_trait_tapped_a_new_page_shows_its_lit_kin() -> void:
	for seed_value: int in SEEDS:
		# Old tree: goes with its code
		var game := GameState.new_game(seed_value, true, false)
		var phone := _open_phone(game)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var tapped: String = screen.page_traits(4)[-1]
		_card(screen, tapped).pressed.emit()
		await Phone.settle()
		for index: int in [3, 2, 0]:
			screen.go_to_page(index)
			await Phone.settle()
			var label := "seed %d, page %d" % [seed_value, index]
			var lit: Array = screen.page_traits(index).filter(
				func(id: String) -> bool: return screen.is_lit(id)
			)
			assert_true(not lit.is_empty(), "%s: the path runs through it" % label)
			var sheet_top: float = (
				(screen.get_node("%Sheet") as Control).get_global_rect().position.y
			)
			var area := _area(screen)
			area.end.y = minf(area.end.y, sheet_top)
			var shows := lit.any(
				func(id: String) -> bool: return area.encloses(_card(screen, id).get_global_rect())
			)
			assert_true(shows, "%s: a lit card above the sheet" % label)
		phone.free()


func test_the_arrow_keys_change_the_page() -> void:
	# Old tree: goes with its code
	var screen := _open_phone_sized(GameState.new_game(42, true, false))
	await Phone.lay_out()
	screen.go_to_page(0)
	await Phone.settle()
	_press_key(KEY_RIGHT)
	await Phone.settle()
	assert_eq(screen.page(), 1)
	_press_key(KEY_LEFT)
	await Phone.settle()
	assert_eq(screen.page(), 0)
	_press_key(KEY_LEFT)
	await Phone.settle()
	assert_eq(screen.page(), 0, "no page before the first")
	screen.free()


func test_after_a_resize_the_page_still_centers_its_column() -> void:
	# Old tree: goes with its code
	var phone := _open_phone(GameState.new_game(42, true, false))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	screen.go_to_page(2)
	await Phone.settle()
	phone.size = WideWindow.SIZE
	await Phone.settle()
	assert_eq(screen.page(), 2, "wide")
	_expect_centered(screen, 2, "wide")
	phone.size = Phone.SIZE
	await Phone.settle()
	assert_eq(screen.page(), 2, "narrow again")
	_expect_centered(screen, 2, "narrow again")
	phone.free()


## Five tiers are wider than a phone, so the canvas is too, though it moves a page at a time.
func test_the_canvas_is_wider_than_a_phone_and_marked_as_a_map_that_pans() -> void:
	# Old tree: goes with its code
	var phone := _open_phone(GameState.new_game(42, true, false))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	assert_true((screen.get_node("%Canvas") as Control).size.x > scroll.size.x, "wider")
	assert_true(scroll.get_meta(Phone.PAN_META), "marked")
	phone.free()


func test_on_a_phone_the_seed_stands_in_a_row_above_the_tier_1_traits() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var canvas: Control = screen.get_node("%Canvas")
	var root := (canvas.get_node(ROOT) as Button).get_rect()
	assert_true(screen.page_traits(0).has(ROOT), "the seed is on the tier 1 page")
	for entry: Dictionary in game.tree:
		if entry["id"] == ROOT:
			continue
		var rect := (canvas.get_node(NodePath(entry["id"])) as Button).get_rect()
		assert_true(rect.position.y >= root.end.y, "%s below the seed" % entry["id"])
		if int(entry["tier"]) == 1:
			assert_eq(rect.position.x, root.position.x, "%s under the seed" % entry["id"])
			var line: PackedVector2Array = screen.parent_line(ROOT, entry["id"])
			assert_eq(line[0], Vector2(root.position.x, root.get_center().y), "from the seed")
			assert_eq(line[-1], Vector2(rect.position.x, rect.get_center().y), "to the trait")
			assert_true(line[1].x >= 0.0, "the trunk is on the map")
	phone.free()


func test_on_a_wide_screen_the_seed_stands_above_the_tier_1_traits_too() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var screen := WideWindow.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
	var canvas: Control = screen.get_node("%Canvas")
	var root := (canvas.get_node(ROOT) as Button).get_rect()
	for id: String in screen.page_traits(0):
		if id != ROOT:
			var rect := (canvas.get_node(NodePath(id)) as Button).get_rect()
			assert_eq(rect.position.x, root.position.x, "%s under the seed" % id)
	screen.free()


func test_on_a_phone_each_band_has_a_heading_that_hides_no_trait_or_line() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	for index: int in [0, 2, 5]:
		screen.go_to_page(index)
		await Phone.settle()
		_expect_clear_headings(screen, game)
		_expect_heading_in_sight(screen, "page %d" % index)
	phone.free()


func test_on_a_wide_screen_each_band_has_a_heading_that_hides_no_trait_or_line() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var screen := WideWindow.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
	_expect_clear_headings(screen, game)
	screen.free()


## Each band's banner starts inside the scroll area, so its name reads on the page.
func _expect_heading_in_sight(screen: Control, label: String) -> void:
	var area := _area(screen)
	for kind: String in TreeLayout.KINDS:
		var heading := (screen.band_heading(kind) as Label).get_global_rect()
		var inside := heading.position.x >= area.position.x - 1 and heading.end.x <= area.end.x + 1
		assert_true(inside and heading.size.x > 0, "%s: %s banner in sight" % [label, kind])


## Each band's heading stands above its traits, and no trait crosses it. No line crosses it
## either, but for a line between traits of two bands, which has to and runs above it.
func _expect_clear_headings(screen: Control, game: RefCounted) -> void:
	var canvas: Control = screen.get_node("%Canvas")
	var cells := TreeLayout.arrange(game.tree)
	var bands := TreeLayout.bands(game.tree, cells)
	assert_eq(bands.keys(), ["body", "sense", "metabolism"], "seed 42 has all three kinds")
	var headings: Array[Rect2] = []
	var kinds := {}
	for entry: Dictionary in game.tree:
		kinds[entry["id"]] = entry.get("kind", "")
	for kind: String in bands:
		var heading: Label = screen.band_heading(kind)
		assert_true(heading.visible and heading.text != "", kind)
		headings.append(heading.get_rect())
		for entry: Dictionary in game.tree:
			if entry["kind"] == kind:
				var rect := (canvas.get_node(NodePath(entry["id"])) as Button).get_rect()
				assert_true(rect.position.y >= heading.get_rect().end.y, "%s under" % entry["id"])
	for entry: Dictionary in game.tree:
		var rect := (canvas.get_node(NodePath(entry["id"])) as Button).get_rect()
		for heading_rect: Rect2 in headings:
			assert_true(not rect.intersects(heading_rect), "%s off the heading" % entry["id"])
		for parent_id: String in entry["after"]:
			if not canvas.has_node(NodePath(parent_id)):
				continue
			var parent_kind: String = kinds.get(parent_id, "")
			if TreeLayout.KINDS.has(parent_kind) and parent_kind != entry["kind"]:
				continue
			var line: PackedVector2Array = screen.parent_line(parent_id, entry["id"])
			for index: int in line.size() - 1:
				var segment := Rect2(line[index], Vector2.ZERO).expand(line[index + 1])
				for heading_rect: Rect2 in headings:
					var label := "%s to %s" % [parent_id, entry["id"]]
					assert_true(not segment.grow(1).intersects(heading_rect), label)


func test_on_a_phone_each_tier_dot_is_a_wide_tap_and_only_the_open_one_is_named() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var tabs := _tabs(screen)
	var row := (screen.get_node("%TierTabs") as Control).get_global_rect()
	for page_index: int in screen.page_count():
		screen.go_to_page(page_index)
		await Phone.settle()
		var label := "page %d" % page_index
		_expect_only_open_named(screen, page_index, label)
		assert_true(row.end.x <= Phone.SIZE.x, "%s: the row fits the phone" % label)
		for index: int in screen.page_count():
			var tap: Rect2 = tabs.tab(index).get_global_rect()
			assert_true(tap.size.x >= 80.0, "%s: tab %d is %s wide" % [label, index, tap.size.x])
			assert_true(tap.size.y >= 88.0, "%s: tab %d high" % [label, index])
			assert_true(row.encloses(tap), "%s: tab %d inside the row" % [label, index])
	phone.free()


func test_a_tier_with_a_trait_to_evolve_is_gold_open_or_not() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var tabs := _tabs(screen)
	assert_true(tabs.has_dot(0), "tier 1 has a trait to evolve")
	assert_true(not tabs.has_dot(5), "the Spark of Mind waits")
	var gold := Color("ffd34d")
	screen.go_to_page(0)
	await Phone.settle()
	assert_eq(tabs.ring(0), gold, "open: tier 1's pill has a gold ring")
	assert_true(tabs.fill(5) != gold, "the Spark of Mind is not gold")
	screen.go_to_page(1)
	await Phone.settle()
	assert_eq(tabs.fill(0), gold, "closed: tier 1 is a gold dot")
	assert_eq(tabs.ring(1) == gold, tabs.has_dot(1), "open tier 2: gold ring by its dot")
	phone.free()


func test_the_open_tier_is_a_foam_pill() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var tabs := _tabs(screen)
	screen.go_to_page(2)
	await Phone.settle()
	var palette := PlanetPalette.current()
	assert_eq(tabs.fill(2), palette["foam"], "the open pill is foam")
	assert_eq(tabs.name_label(2).get_theme_color("font_color"), palette["background"], "its text")
	assert_eq(tabs.fill(3), palette["background"], "a closed tier is a dark dot")
	assert_eq(tabs.ring(3), palette["foam"], "with a foam ring")
	phone.free()


## Only the open tier's pill shows its name.
func _expect_only_open_named(screen: Control, open: int, label: String) -> void:
	for index: int in screen.page_count():
		var name_label: Label = _tabs(screen).name_label(index)
		assert_eq(name_label.is_visible_in_tree(), index == open, "%s: name %d" % [label, index])


## A tab has its gold dot exactly when its tier has a trait the player can evolve now.
func _expect_dots(screen: Control, game: RefCounted, label: String) -> void:
	for index: int in screen.page_count():
		var can: bool = screen.page_traits(index).any(
			func(id: String) -> bool: return game.node_state(id) == GameState.NodeState.CAN_UNLOCK
		)
		assert_eq(_tabs(screen).has_dot(index), can, "%s: dot on tab %d" % [label, index])


## At least one card of the page lies whole in the scroll area.
func _expect_a_card_shows(screen: Control, index: int, label: String) -> void:
	var area := _area(screen)
	var shows: bool = screen.page_traits(index).any(
		func(id: String) -> bool: return area.encloses(_card(screen, id).get_global_rect())
	)
	assert_true(shows, "%s: a card of page %d shows whole" % [label, index])


## The column of the page stands in the middle of the scroll area.
func _expect_centered(screen: Control, index: int, label: String) -> void:
	var id: String = screen.page_traits(index)[-1]
	var center := _card(screen, id).get_global_rect().get_center().x
	var middle := _area(screen).get_center().x
	assert_true(
		absf(center - middle) <= 1.0, "%s: page %d at %d, not %d" % [label, index, center, middle]
	)


func _name_of(game: RefCounted, id: String) -> String:
	for entry: Dictionary in game.tree:
		if entry["id"] == id:
			return entry["name"]
	return ""


func _tabs(screen: Control) -> Control:
	return screen.get_node("%Pages")


func _area(screen: Control) -> Rect2:
	return (screen.get_node("%Scroll") as Control).get_global_rect()


func _card(screen: Control, id: String) -> Button:
	return screen.get_node("%Canvas").get_node(NodePath(id))


func _press_key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.pressed = true
	(Engine.get_main_loop() as SceneTree).root.push_input(key)


func _open_phone(game: RefCounted) -> SubViewport:
	return Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))


## In the root, where DragInput reaches it, but as large as a phone.
func _open_phone_sized(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(Phone.SIZE)
	return screen
