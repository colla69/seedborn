## The roll after a drag (#563). Each test runs for a finger and for the mouse.
extends "res://tests/test_case.gd"

const MapGestures := preload("res://src/game/map_gestures.gd")
const FRAME := 1.0 / 60.0
const HANDS: Array[String] = ["finger", "mouse"]
## px a flick moves the map in each frame: 1200 px/s at 60 frames per second.
const FLICK_STEP := Vector2(20, 0)


func test_a_quick_drag_rolls_on_slower_and_slower_and_ends() -> void:
	for hand: String in HANDS:
		var gestures := MapGestures.new()
		var seen := _watch(gestures)
		_flick(gestures, hand)
		seen["pans"].clear()
		_advance_until_still(gestures, seen, FRAME)
		var pans: Array = seen["pans"]
		assert_true(pans.size() > 2, "%s: it rolls on: %s" % [hand, pans])
		for i: int in pans.size():
			var pan: Vector2 = pans[i]
			assert_true(pan.x > 0.0 and pan.y == 0.0, "%s: the way of the drag: %s" % [hand, pan])
			if i > 0:
				var before: Vector2 = pans[i - 1]
				assert_true(pan.x < before.x, "%s: step %d is smaller: %s" % [hand, i, pans])
		gestures.advance(FRAME)
		assert_eq(seen["pans"].size(), pans.size(), "%s: the roll has ended" % hand)


func test_a_roll_goes_as_far_at_30_as_at_120_frames_per_second() -> void:
	for hand: String in HANDS:
		var ways: Array[float] = []
		for fps: float in [30.0, 120.0]:
			var gestures := MapGestures.new()
			var seen := _watch(gestures)
			_flick(gestures, hand)
			seen["pans"].clear()
			_advance_until_still(gestures, seen, 1.0 / fps)
			ways.append(_sum(seen["pans"]).x)
		var allowed := 1.0 + MapGestures.ROLL_STOP_SPEED * MapGestures.ROLL_EASE_SECONDS
		assert_true(absf(ways[0] - ways[1]) <= allowed, "%s: %s" % [hand, ways])


func test_a_drag_that_rests_before_it_lifts_does_not_roll() -> void:
	for hand: String in HANDS:
		var gestures := MapGestures.new()
		var seen := _watch(gestures)
		_down(gestures, hand, Vector2(100, 100))
		var at := _move_frames(gestures, hand, Vector2(100, 100), 6)
		var frames := ceili(MapGestures.ROLL_SAMPLE_SECONDS / FRAME) + 1
		for frame: int in frames:
			gestures.advance(FRAME)
		_up(gestures, hand, at)
		seen["pans"].clear()
		gestures.advance(FRAME)
		assert_eq(seen["pans"], [], "%s: no roll" % hand)


func test_a_tap_does_not_roll() -> void:
	for hand: String in HANDS:
		var gestures := MapGestures.new()
		var seen := _watch(gestures)
		_down(gestures, hand, Vector2(100, 100))
		_move(gestures, hand, Vector2(105, 100), Vector2(5, 0))
		gestures.advance(FRAME)
		_up(gestures, hand, Vector2(105, 100))
		assert_eq(seen["taps"], [Vector2(105, 100)], hand)
		seen["pans"].clear()
		gestures.advance(FRAME)
		assert_eq(seen["pans"], [], "%s: no roll" % hand)


func test_a_pinch_does_not_roll_even_when_its_last_finger_lifts_later() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	_touch(gestures, 1, Vector2(200, 100), true)
	for frame: int in 6:
		_drag(gestures, 1, Vector2(200 + 20 * (frame + 1), 100), FLICK_STEP)
		gestures.advance(FRAME)
	_touch(gestures, 1, Vector2(320, 100), false)
	for frame: int in 6:
		_drag(gestures, 0, Vector2(100 + 20 * (frame + 1), 100), FLICK_STEP)
		gestures.advance(FRAME)
	_touch(gestures, 0, Vector2(220, 100), false)
	seen["pans"].clear()
	gestures.advance(FRAME)
	assert_eq(seen["pans"], [])


func test_a_canceled_touch_does_not_roll() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_touch(gestures, 0, Vector2(100, 100), true)
	var at := _move_frames(gestures, "finger", Vector2(100, 100), 6)
	var cancel := InputEventScreenTouch.new()
	cancel.position = at
	cancel.canceled = true
	gestures.handle(cancel)
	seen["pans"].clear()
	gestures.advance(FRAME)
	assert_eq(seen["pans"], [])


func test_a_press_stops_the_roll_and_does_not_tap_and_the_next_press_taps() -> void:
	for hand: String in HANDS:
		var gestures := MapGestures.new()
		var seen := _watch(gestures)
		_flick(gestures, hand)
		gestures.advance(FRAME)
		_down(gestures, hand, Vector2(300, 300))
		seen["pans"].clear()
		gestures.advance(FRAME)
		assert_eq(seen["pans"], [], "%s: the roll stops" % hand)
		_up(gestures, hand, Vector2(300, 300))
		assert_eq(seen["taps"], [], "%s: catching the map does not tap" % hand)
		_down(gestures, hand, Vector2(300, 300))
		_up(gestures, hand, Vector2(300, 300))
		assert_eq(seen["taps"], [Vector2(300, 300)], "%s: the next press taps" % hand)


func test_a_drag_from_the_press_that_caught_the_roll_works_as_usual() -> void:
	var gestures := MapGestures.new()
	var seen := _watch(gestures)
	_flick(gestures, "finger")
	_touch(gestures, 0, Vector2(300, 300), true)
	seen["pans"].clear()
	_drag(gestures, 0, Vector2(340, 300), Vector2(40, 0))
	assert_eq(seen["pans"], [Vector2(40, 0)])


func test_a_wheel_event_stops_the_roll() -> void:
	for hand: String in HANDS:
		var gestures := MapGestures.new()
		var seen := _watch(gestures)
		_flick(gestures, hand)
		gestures.advance(FRAME)
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		wheel.factor = 1.0
		gestures.handle(wheel)
		seen["pans"].clear()
		gestures.advance(FRAME)
		assert_eq(seen["pans"], [], "%s: the roll stops" % hand)


## A drag of FLICK_STEP in each of six frames, and a release while it moves.
func _flick(gestures: RefCounted, hand: String) -> void:
	_down(gestures, hand, Vector2(100, 100))
	var at := _move_frames(gestures, hand, Vector2(100, 100), 6)
	_up(gestures, hand, at)


## Moves by FLICK_STEP in each of frames frames, from at. Gives where it ends.
func _move_frames(gestures: RefCounted, hand: String, at: Vector2, frames: int) -> Vector2:
	for frame: int in frames:
		at += FLICK_STEP
		_move(gestures, hand, at, FLICK_STEP)
		gestures.advance(FRAME)
	return at


func _advance_until_still(gestures: RefCounted, seen: Dictionary, delta: float) -> void:
	for frame: int in 2000:
		var before: int = seen["pans"].size()
		gestures.advance(delta)
		if seen["pans"].size() == before:
			return


static func _sum(shifts: Array) -> Vector2:
	var sum := Vector2.ZERO
	for shift: Vector2 in shifts:
		sum += shift
	return sum


func _watch(gestures: RefCounted) -> Dictionary:
	# `seen` must not hold the gestures: the cycle would leak them at exit.
	var seen := {"taps": [], "pans": []}
	gestures.tapped.connect(func(at: Vector2) -> void: seen["taps"].append(at))
	gestures.panned.connect(func(shift: Vector2) -> void: seen["pans"].append(shift))
	return seen


func _down(gestures: RefCounted, hand: String, at: Vector2) -> void:
	if hand == "mouse":
		_click(gestures, at, true)
	else:
		_touch(gestures, 0, at, true)


func _move(gestures: RefCounted, hand: String, at: Vector2, relative: Vector2) -> void:
	if hand == "mouse":
		var motion := InputEventMouseMotion.new()
		motion.position = at
		motion.relative = relative
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		gestures.handle(motion)
	else:
		_drag(gestures, 0, at, relative)


func _up(gestures: RefCounted, hand: String, at: Vector2) -> void:
	if hand == "mouse":
		_click(gestures, at, false)
	else:
		_touch(gestures, 0, at, false)


func _click(gestures: RefCounted, at: Vector2, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = down
	click.position = at
	gestures.handle(click)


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
