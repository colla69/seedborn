extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const GameState := preload("res://src/game/game_state.gd")
const Phone := preload("res://tests/ui/phone.gd")
const WideWindow := preload("res://tests/game/wide_window.gd")

const KINDS: Array[String] = ["body", "sense", "metabolism"]


func test_on_a_wide_screen_each_band_heading_is_a_banner_across_the_band() -> void:
	var game := GameState.new_game(42, true)
	var screen := WideWindow.open(TreeScreenScene, func(s: Control) -> void: s.start_with(game))
	assert_true(not screen.is_narrow(), "wide")
	_expect_banners(screen, game)
	screen.free()


func test_on_a_phone_each_band_heading_is_a_banner_across_the_band() -> void:
	var game := GameState.new_game(42, true)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	assert_true(screen.is_narrow(), "narrow")
	_expect_banners(screen, game)
	phone.free()


func test_the_sticky_heading_shows_the_band_scrolled_past() -> void:
	var phone := _open_phone(GameState.new_game(42, true))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var sticky := _sticky_of(screen)
	assert_eq(screen.sticky_band(), "", "hidden at the top")
	assert_true(not sticky.is_visible_in_tree(), "hidden at the top")
	scroll.scroll_vertical = int(screen.band_heading("sense").position.y) + 1
	assert_eq(screen.sticky_band(), "sense", "past the Senses banner")
	assert_true(sticky.is_visible_in_tree() and sticky.text == "Senses", "shows Senses")
	assert_true(sticky.mouse_filter == Control.MOUSE_FILTER_IGNORE, "taps go through")
	var clip: Control = screen.get_node(TreeScreen.STICKY_CLIP_NAME)
	assert_true(clip.mouse_filter == Control.MOUSE_FILTER_IGNORE, "taps go through the frame")
	var top := scroll.get_global_rect().position.y
	assert_eq(sticky.get_global_rect().position.y, top, "at the top of the map")
	scroll.scroll_vertical = 0
	assert_eq(screen.sticky_band(), "", "hidden again")
	assert_true(not sticky.is_visible_in_tree(), "hidden again")
	phone.free()


## The docked banner keeps the left edge, width and height of the part of the banner it
## copies that is in the scroll area. On a phone the map is wider than the screen.
func test_the_docked_banner_lines_up_with_the_banner_in_the_list() -> void:
	var phone := _open_phone(GameState.new_game(42, true))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var heading: Label = screen.band_heading("sense")
	scroll.scroll_vertical = int(heading.position.y) + 1
	await Phone.lay_out()
	var sticky := _sticky_of(screen)
	assert_true(sticky.is_visible_in_tree(), "docked")
	var docked := sticky.get_global_rect()
	var listed := heading.get_global_rect()
	var area := scroll.get_global_rect()
	listed.position.x = maxf(listed.position.x, area.position.x)
	listed.end.x = minf(listed.end.x, area.end.x)
	assert_true(absf(docked.position.x - listed.position.x) <= 1.0, "same left edge")
	assert_true(absf(docked.size.x - listed.size.x) <= 1.0, "same width")
	assert_true(absf(docked.size.y - listed.size.y) <= 1.0, "same height")
	phone.free()


## Halfway through the hand-over, the next banner has pushed the docked one up, not under it.
func test_the_next_banner_pushes_the_docked_one_out() -> void:
	var phone := _open_phone(GameState.new_game(42, true))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var next := _second_banner(screen)
	scroll.scroll_vertical = int(next.position.y - TreeScreen.HEADING_HEIGHT / 2)
	await Phone.lay_out()
	var sticky := _sticky_of(screen)
	assert_true(sticky.is_visible_in_tree(), "the first band is docked")
	var docked := sticky.get_global_rect()
	assert_true(docked.position.y < scroll.get_global_rect().position.y, "pushed up")
	assert_true(not docked.intersects(next.get_global_rect()), "no overlap")
	phone.free()


## A trait cut off at the top of the map scrolls clear of the sticky banner when tapped.
func test_a_tapped_trait_under_the_sticky_heading_scrolls_below_it() -> void:
	var game := GameState.new_game(42, true)
	var phone := _open_phone(game)
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var canvas: Control = screen.get_node("%Canvas")
	var heading: Label = screen.band_heading("sense")
	var below := heading.get_rect().end.y
	var button: Button = null
	for entry: Dictionary in game.tree:
		var candidate: Button = canvas.get_node(NodePath(entry["id"]))
		var top := candidate.position.y
		if top > below and (button == null or top < button.position.y):
			button = candidate
	scroll.scroll_vertical = int(button.position.y) + 10
	await Phone.lay_out()
	button.pressed.emit()
	await Phone.lay_out()
	var sticky := _sticky_of(screen)
	assert_true(sticky.is_visible_in_tree(), "the sticky banner shows")
	var sticky_bottom := sticky.get_global_rect().end.y
	assert_true(button.get_global_rect().position.y >= sticky_bottom, "the trait clears the banner")
	phone.free()


## A line from one band to another crosses a banner, so the lines draw over the banners.
func test_the_lines_draw_above_the_banners_and_below_the_traits() -> void:
	var game := GameState.new_game(42, true)
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var canvas: Control = screen.get_node("%Canvas")
	var order := canvas.get_children(true)
	var lines := order.find(canvas.get_node("Lines"))
	for kind: String in KINDS:
		assert_true(order.find(screen.band_heading(kind)) < lines, "%s under the lines" % kind)
	for entry: Dictionary in game.tree:
		var button := canvas.get_node(NodePath(entry["id"]))
		assert_true(order.find(button) > lines, "%s over the lines" % entry["id"])
	screen.free()


## Each banner is tall, spans more than two columns and covers no trait.
func _expect_banners(screen: Control, game: RefCounted) -> void:
	var canvas: Control = screen.get_node("%Canvas")
	for kind: String in KINDS:
		var heading: Label = screen.band_heading(kind)
		var rect := heading.get_rect()
		assert_true(rect.size.y >= TreeScreen.HEADING_HEIGHT - 12, "%s tall" % kind)
		assert_true(rect.size.x > TreeScreen.NODE_SIZE.x * 2, "%s wide" % kind)
		assert_true(heading.mouse_filter == Control.MOUSE_FILTER_IGNORE, kind)
		for entry: Dictionary in game.tree:
			var button: Button = canvas.get_node(NodePath(entry["id"]))
			var label := "%s off the %s banner" % [entry["id"], kind]
			assert_true(not button.get_rect().intersects(rect), label)


func _sticky_of(screen: Control) -> Label:
	return screen.find_child(TreeScreen.STICKY_NAME, true, false)


## The banner of the band that comes second from the top.
func _second_banner(screen: Control) -> Label:
	var by_top: Array[Label] = []
	for kind: String in KINDS:
		by_top.append(screen.band_heading(kind))
	by_top.sort_custom(func(a: Label, b: Label) -> bool: return a.position.y < b.position.y)
	return by_top[1]


func _open_phone(game: RefCounted) -> SubViewport:
	return Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
