extends "res://tests/test_case.gd"

const MapGestures := preload("res://src/game/map_gestures.gd")
## The factor of a wheel event that zooms one whole step. The web build gives 3.0 for a
## notch of 100 px.
const FULL_NOTCH := 3.0
const FRAME := 1.0 / 60.0


func test_a_finger_that_lifts_without_a_drag_taps() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(seen["taps"], [Vector2(100, 100)])
	assert_eq(seen["pans"], [])


func test_a_finger_that_drags_pans_and_does_not_tap() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(140, 100), Vector2(40, 0))
	_touch(gestures, 0, Vector2(140, 100), false)
	assert_eq(seen["taps"], [])
	assert_eq(seen["pans"], [Vector2(40, 0)])


## The map moves from the first pixel, not only past DRAG_THRESHOLD (#555).
func test_a_finger_drag_of_three_px_pans_at_once() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(103, 100), Vector2(3, 0))
	assert_eq(seen["pans"], [Vector2(3, 0)])


## Past the threshold the map goes on with the finger, without a jump.
func test_finger_drags_of_five_px_pan_five_px_each_and_do_not_tap() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	for step: int in range(1, 4):
		_drag(gestures, 0, Vector2(100 + 5 * step, 100), Vector2(5, 0))
	_touch(gestures, 0, Vector2(115, 100), false)
	assert_eq(seen["pans"], [Vector2(5, 0), Vector2(5, 0), Vector2(5, 0)])
	assert_eq(seen["taps"], [])


func test_a_finger_that_moves_five_px_still_taps_where_it_lifts() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(105, 100), Vector2(5, 0))
	_touch(gestures, 0, Vector2(105, 100), false)
	assert_eq(seen["taps"], [Vector2(105, 100)])


func test_a_finger_that_goes_far_and_comes_back_does_not_tap() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(120, 100), Vector2(20, 0))
	_drag(gestures, 0, Vector2(100, 100), Vector2(-20, 0))
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(seen["taps"], [])


func test_a_mouse_drag_of_three_px_pans_at_once() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_click(gestures, Vector2(100, 100), true)
	_move_mouse(gestures, Vector2(103, 100), Vector2(3, 0))
	assert_eq(seen["pans"], [Vector2(3, 0)])


func test_mouse_drags_of_five_px_pan_five_px_each_and_do_not_tap() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_click(gestures, Vector2(100, 100), true)
	for step: int in range(1, 4):
		_move_mouse(gestures, Vector2(100 + 5 * step, 100), Vector2(5, 0))
	_click(gestures, Vector2(115, 100), false)
	assert_eq(seen["pans"], [Vector2(5, 0), Vector2(5, 0), Vector2(5, 0)])
	assert_eq(seen["taps"], [])


func test_two_fingers_moving_apart_zoom_in() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_drag(gestures, 1, Vector2(300, 100), Vector2(100, 0))
	_touch(gestures, 1, Vector2(300, 100), false)
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(seen["zooms"], [2.0])
	assert_eq(seen["taps"], [])


## A wheel notch does not jump: the first frame moves the zoom only part of the step, and
## after the glide it has gone the whole step.
func test_a_wheel_notch_glides_to_its_step() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_wheel(gestures, MOUSE_BUTTON_WHEEL_UP)
	assert_eq(seen["zooms"], [], "the notch itself moves nothing")
	gestures.advance(1.0 / 60.0)
	var first: float = seen["zooms"][0]
	assert_true(first > 1.0 and first < MapGestures.WHEEL_STEP, "part of the step: %f" % first)
	for frame: int in 20:
		gestures.advance(1.0 / 60.0)
	assert_true(is_equal_approx(_product(seen["zooms"]), MapGestures.WHEEL_STEP), "whole step")
	assert_eq(seen["released"], 1, "the glide ends once")


## A notch during the glide adds to the target.
func test_wheel_notches_add_up() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_wheel(gestures, MOUSE_BUTTON_WHEEL_DOWN)
	gestures.advance(0.05)
	_wheel(gestures, MOUSE_BUTTON_WHEEL_DOWN)
	for frame: int in 20:
		gestures.advance(1.0 / 60.0)
	var two_steps := 1.0 / pow(MapGestures.WHEEL_STEP, 2.0)
	assert_true(is_equal_approx(_product(seen["zooms"]), two_steps), "two steps out")


## A trackpad sends many small events: each zooms by the share of a notch it scrolled.
func test_a_small_wheel_event_zooms_by_its_share_of_a_step() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_wheel(gestures, MOUSE_BUTTON_WHEEL_UP, 0.2)
	for frame: int in 20:
		gestures.advance(FRAME)
	var zoomed := log(_product(seen["zooms"]))
	var tenth := log(MapGestures.WHEEL_STEP) / 10.0
	assert_true(is_equal_approx(zoomed, tenth), "a tenth of a step: %f, not %f" % [zoomed, tenth])


## The zoom answers at once: the first frame goes a good part of the way, and each frame
## after it goes less far.
func test_a_wheel_notch_starts_fast_and_eases_out() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_wheel(gestures, MOUSE_BUTTON_WHEEL_UP)
	for frame: int in 20:
		gestures.advance(FRAME)
	var steps: Array[float] = []
	for factor: float in seen["zooms"]:
		steps.append(log(factor))
	var notch := log(MapGestures.WHEEL_STEP)
	assert_true(steps[0] > notch / 4.0, "first frame: %f of %f" % [steps[0], notch])
	for i: int in range(1, steps.size() - 1):
		assert_true(steps[i] < steps[i - 1], "frame %d goes less far: %s" % [i, steps])


## However far one event scrolls, it zooms by one step at most.
func test_a_long_wheel_event_zooms_by_one_step() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_wheel(gestures, MOUSE_BUTTON_WHEEL_UP, 6.0)
	for frame: int in 20:
		gestures.advance(FRAME)
	assert_true(is_equal_approx(_product(seen["zooms"]), 1.10), "one step of 1.10")


## The globe settles on released, so one scroll must release once, after its last event.
func test_a_scroll_of_many_events_releases_once_after_the_last() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	for event: int in 10:
		_wheel(gestures, MOUSE_BUTTON_WHEEL_UP, 0.15)
		gestures.advance(FRAME)
	assert_eq(seen["released"], 0, "still scrolling")
	for frame: int in 20:
		gestures.advance(FRAME)
	assert_eq(seen["released"], 1)


func test_the_last_finger_lifting_releases() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_touch(gestures, 1, Vector2(200, 100), false)
	assert_eq(seen["released"], 0, "one finger still down")
	_touch(gestures, 0, Vector2(100, 100), false)
	assert_eq(seen["released"], 1)


## The two fingers of a pinch never lift at the same moment: the one left down must not pan
## the map while it lifts.
func test_a_staggered_release_after_a_pinch_does_not_pan() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_release_a_pinch_staggered(gestures)
	assert_eq(seen["pans"].size(), 1, "only the pinch drag pans: %s" % [seen["pans"]])
	assert_eq(seen["taps"], [])
	assert_eq(seen["released"], 1)


func test_a_new_drag_after_a_pinch_pans_again() -> void:
	var gestures := MapGestures.new()
	_release_a_pinch_staggered(gestures)
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_drag(gestures, 0, Vector2(140, 100), Vector2(40, 0))
	_touch(gestures, 0, Vector2(140, 100), false)
	assert_eq(seen["pans"], [Vector2(40, 0)])
	assert_eq(seen["taps"], [])


func test_a_second_finger_down_again_starts_a_new_pinch() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_touch(gestures, 1, Vector2(200, 100), false)
	_drag(gestures, 0, Vector2(120, 100), Vector2(20, 0))
	_touch(gestures, 1, Vector2(220, 100), true)
	_drag(gestures, 1, Vector2(320, 100), Vector2(100, 0))
	assert_eq(seen["zooms"], [2.0])


func _release_a_pinch_staggered(gestures: RefCounted) -> void:
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	_drag(gestures, 1, Vector2(300, 100), Vector2(100, 0))
	_touch(gestures, 1, Vector2(300, 100), false)
	_drag(gestures, 0, Vector2(180, 100), Vector2(80, 0))
	_touch(gestures, 0, Vector2(180, 100), false)


func test_a_mouse_event_made_from_a_touch_is_left_alone() -> void:
	var gestures := MapGestures.new()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.device = InputEvent.DEVICE_ID_EMULATION
	assert_true(not gestures.handle(click), "the touch handled it already")


func _watch(gestures: RefCounted) -> Dictionary:
	# The gestures hold the lambdas and the lambdas hold `seen`, so `seen` must not hold the
	# gestures: that cycle leaks them at exit, and test.sh fails the run on the leak.
	var seen := {"taps": [], "pans": [], "zooms": [], "released": 0}
	gestures.released.connect(func() -> void: seen["released"] += 1)
	gestures.tapped.connect(func(at: Vector2) -> void: seen["taps"].append(at))
	gestures.panned.connect(func(shift: Vector2) -> void: seen["pans"].append(shift))
	gestures.zoomed.connect(func(factor: float, _at: Vector2) -> void: seen["zooms"].append(factor))
	return seen


func _wheel(gestures: RefCounted, button: MouseButton, factor: float = FULL_NOTCH) -> void:
	var wheel := InputEventMouseButton.new()
	wheel.button_index = button
	wheel.pressed = true
	wheel.factor = factor
	wheel.position = Vector2(100, 100)
	gestures.handle(wheel)


func _click(gestures: RefCounted, at: Vector2, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	click.position = at
	gestures.handle(click)


func _move_mouse(gestures: RefCounted, at: Vector2, relative: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.relative = relative
	gestures.handle(motion)


static func _product(factors: Array) -> float:
	var product := 1.0
	for factor: float in factors:
		product *= factor
	return product


func _touch(gestures: RefCounted, finger: int, at: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = down
	gestures.handle(touch)


func _drag(gestures: RefCounted, finger: int, at: Vector2, relative: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = at
	drag.relative = relative
	gestures.handle(drag)
