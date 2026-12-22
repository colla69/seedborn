## DragScroll under a finger, with and without pages.
extends "res://tests/test_case.gd"

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const Phone := preload("res://tests/ui/phone.gd")

const AREA := Vector2(400, 600)
const PAGES: Array[float] = [0.0, 300.0, 600.0]


func test_without_pages_a_drag_scrolls_both_ways_at_once() -> void:
	var scroll := _open_scroll()
	await DragInput.lay_out()
	var start := AREA / 2
	await DragInput.drag(start, start + Vector2(-40, -200))
	assert_eq(scroll.scroll_horizontal, 40)
	assert_eq(scroll.scroll_vertical, 200)
	await Phone.settle()
	assert_true(scroll.scroll_horizontal > 40, "it glides on sideways too")
	assert_true(scroll.scroll_vertical > 200, "and down")
	scroll.free()


func test_a_swipe_moves_one_page() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	await DragInput.lay_out()
	var start := AREA / 2
	await DragInput.drag(start, start + Vector2(-250, 0))
	await Phone.settle()
	assert_eq(drag.page(), 1)
	assert_eq(scroll.scroll_horizontal, 300)
	await DragInput.drag(start, start + Vector2(150, 0))
	await Phone.settle()
	assert_eq(drag.page(), 0, "and back")
	assert_eq(scroll.scroll_horizontal, 0)
	scroll.free()


func test_a_long_swipe_still_moves_one_page() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	await DragInput.lay_out()
	await DragInput.drag(Vector2(380, 300), Vector2(10, 300))
	await Phone.settle()
	assert_eq(drag.page(), 1)
	assert_eq(scroll.scroll_horizontal, 300)
	scroll.free()


func test_a_short_slow_drag_slides_back() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	await DragInput.lay_out()
	var start := AREA / 2
	# 50 px in 10 frames: 300 px a second, under both limits.
	await DragInput.drag(start, start + Vector2(-50, 0))
	assert_eq(scroll.scroll_horizontal, 50, "it follows the finger")
	await Phone.settle()
	assert_eq(drag.page(), 0)
	assert_eq(scroll.scroll_horizontal, 0)
	scroll.free()


func test_a_short_fast_flick_moves_a_page() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	await DragInput.lay_out()
	var start := AREA / 2
	# 70 px in 10 frames: 420 px a second, under both limits.
	await DragInput.drag(start, start + Vector2(-70, 0))
	await Phone.settle()
	assert_eq(drag.page(), 0, "70 px at 420 px a second stays")
	# 60 px in 2 frames: 1800 px a second.
	await DragInput.flick(start, start + Vector2(-60, 0))
	await Phone.settle()
	assert_eq(drag.page(), 1, "a flick faster than PAGE_SWIPE_SPEED turns the page")
	scroll.free()


func test_a_vertical_drag_with_some_sideways_movement_keeps_the_page() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	await DragInput.lay_out()
	var start := AREA / 2
	await DragInput.drag(start, start + Vector2(-60, -200))
	assert_eq(scroll.scroll_horizontal, 0, "it never moves sideways")
	assert_eq(scroll.scroll_vertical, 200)
	await Phone.settle()
	assert_eq(drag.page(), 0)
	assert_eq(scroll.scroll_horizontal, 0)
	scroll.free()


func test_the_content_never_rests_between_two_pages() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	await DragInput.lay_out()
	scroll.scroll_horizontal = 120
	assert_eq(scroll.scroll_horizontal, 0, "a scroll from elsewhere snaps back")
	drag.show_page(2, 0, false)
	assert_eq(scroll.scroll_horizontal, 600)
	drag.set_pages(PackedFloat32Array([0.0, 200.0, 400.0]))
	assert_eq(scroll.scroll_horizontal, 400, "new places for the pages, as after a resize")
	scroll.free()


func test_a_swipe_lands_where_land_on_says() -> void:
	var scroll := _open_scroll()
	var drag := _paged(scroll)
	drag.land_on = func(index: int) -> int: return 100 * index
	await DragInput.lay_out()
	var start := AREA / 2
	await DragInput.drag(start, start + Vector2(-150, 0))
	await Phone.settle()
	assert_eq(drag.page(), 1)
	assert_eq(scroll.scroll_vertical, 100)
	scroll.free()


func _paged(scroll: ScrollContainer) -> Node:
	var drag: Node = scroll.get_node("DragScroll")
	drag.set_pages(PackedFloat32Array(PAGES))
	return drag


## A scroll area of AREA in the root, where DragInput reaches it, with content far larger.
func _open_scroll() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size = AREA
	var content := Control.new()
	content.custom_minimum_size = Vector2(PAGES[-1] + AREA.x, 3000)
	scroll.add_child(content)
	(Engine.get_main_loop() as SceneTree).root.add_child(scroll)
	DragScroll.attach(scroll)
	return scroll
