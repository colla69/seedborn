## Feeds a finger to the viewport, the way a phone sends it: a touch, drag steps, a lift.
extends RefCounted

const STEPS := 10
## iPhone Safari gives every touch a large index, never 0, so the tests touch like it.
const FINGER := 1874
## Seconds per drag step, as a phone at 60 frames per second would send them.
const STEP_SECONDS := 1.0 / 60.0


## Waits until the containers have placed their children, which they do at the end of a
## frame. Two frames, because a wrapping label knows its height only after one.
static func lay_out() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	for frame: int in 2:
		await tree.process_frame


static func tap(at: Vector2) -> void:
	_touch(at, true)
	_touch(at, false)


## Drags from one point to another in STEPS steps, one per frame, then lifts the finger.
## One per frame, as on a phone: the content moves under the finger only at a frame's end.
## into is the viewport that gets the finger, such as a Phone; unset, the root window.
static func drag(from: Vector2, to: Vector2, finger: int = FINGER, into: Viewport = null) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_touch(from, true, finger, into)
	var velocity := (to - from) / (STEPS * STEP_SECONDS)
	for step: int in range(1, STEPS + 1):
		var event := InputEventScreenDrag.new()
		event.index = finger
		event.position = from.lerp(to, step / float(STEPS))
		event.relative = (to - from) / STEPS
		event.velocity = velocity
		_push(event, into)
		var motion := InputEventMouseMotion.new()
		motion.device = InputEvent.DEVICE_ID_EMULATION
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = event.position
		motion.global_position = event.position
		motion.relative = event.relative
		motion.velocity = velocity
		_push(motion, into)
		await tree.process_frame
	_touch(to, false, finger, into)


## A short fast drag: two steps in two frames, then the finger lifts.
static func flick(from: Vector2, to: Vector2) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	_touch(from, true)
	for step: int in [1, 2]:
		var event := InputEventScreenDrag.new()
		event.index = FINGER
		event.position = from.lerp(to, step / 2.0)
		event.relative = (to - from) / 2.0
		event.velocity = (to - from) / (2.0 * STEP_SECONDS)
		_push(event)
		await tree.process_frame
	_touch(to, false)


## A finger that goes down and whose release never arrives, as when the phone takes the
## gesture over.
static func press_and_lose(at: Vector2, finger: int) -> void:
	_touch(at, true, finger)
	await (Engine.get_main_loop() as SceneTree).process_frame


static func _touch(at: Vector2, pressed: bool, finger: int = FINGER, into: Viewport = null) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	_push(event, into)
	# Godot sends a touch to the buttons as an emulated mouse click too.
	var click := InputEventMouseButton.new()
	click.device = InputEvent.DEVICE_ID_EMULATION
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = at
	click.global_position = at
	click.pressed = pressed
	_push(click, into)


static func _push(event: InputEvent, into: Viewport = null) -> void:
	var viewport: Viewport = into if into != null else (Engine.get_main_loop() as SceneTree).root
	# In local coordinates: the headless window is smaller than the viewport it stretches.
	viewport.push_input(event, true)
