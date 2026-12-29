## The zoom bar of the part-tree screen, src/game/part_tree_zoom.gd: a drag paints once when
## it ends and keeps the tab, and a tap on a part moves the bar.
extends "res://tests/test_case.gd"

const Scene := preload("res://src/game/part_tree_screen.tscn")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const Phone := preload("res://tests/ui/phone.gd")
const ScreenTests := preload("res://tests/game/test_part_tree_screen.gd")

var _screens := ScreenTests.new()


## A drag on the zoom bar only moves the picture it has, and paints one when it lets go; a
## sideways drag that starts on it does not change the tab.
func test_dragging_the_zoom_bar_paints_once_at_the_end_and_keeps_the_tab() -> void:
	var game: RefCounted = _screens._game()
	var counted := [0]
	var count := func(_host: Node, _creature: Dictionary, _side: int) -> Texture2D:
		counted[0] += 1
		return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
	var phone := Phone.open(
		Scene,
		func(s: Control) -> void:
			s.drawer = _screens._fake_drawer
			s.get_node("%Creature").drawer = count
			s.start_with(game)
	)
	await Phone.lay_out()
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var bar: Range = screen.get_node("%ZoomBar")
	var rect: Rect2 = bar.get_global_rect()
	var before: int = counted[0]
	var at := rect.get_center()
	phone.push_input(_screens._press(at, true), true)
	for step: int in 5:
		at.y -= rect.size.y / 12.0
		phone.push_input(_drag(at), true)
		await Phone.lay_out()
	assert_true(screen.zoom() > 1.0 + 0.01, "closer: %s" % screen.zoom())
	assert_eq(counted[0], before, "nothing painted while the finger is down")
	phone.push_input(_screens._press(at, false), true)
	await Phone.lay_out()
	await Phone.lay_out()
	assert_eq(counted[0], before + 1, "one picture at the end")
	var tab: String = screen.get("_tab")
	_screens._swipe(screen, rect.get_center())
	assert_eq(screen.get("_tab"), tab, "the tab stays")
	phone.free()


func test_a_tap_on_a_part_moves_the_zoom_bar() -> void:
	var game: RefCounted = _screens._game()
	var phone := Phone.open(Scene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var bar: Range = screen.get_node("%ZoomBar")
	bar.value = PartTreeRules.MOST_ZOOM
	await Phone.lay_out()
	assert_eq(screen.zoom(), PartTreeRules.MOST_ZOOM, "the bar zooms")
	screen.open(_screens._part_with_most_cards(game))
	await Phone.lay_out()
	assert_true(screen.zoom() <= PartTreeRules.MOST_CLOSE_ZOOM + 0.001, "the close-up")
	assert_eq(bar.value, screen.zoom(), "the bar shows it")
	phone.free()


func _drag(at: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = at
	motion.global_position = at
	return motion
