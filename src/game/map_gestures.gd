## Turns touches and the mouse on the map board into pans, zooms and taps.
##
## One finger drags the map, two pinch it, and a finger that lifts without a drag taps.
## A drag moves the map from its first event on, so the map answers the hand at once. A
## press that stays within DRAG_THRESHOLD of where it went down still taps when it lifts.
## After a pinch, the map stays still until every finger has lifted.
## On a computer the mouse does the same, and its wheel zooms: each wheel event adds its
## share of a step to a target zoom, by how far the player scrolled. The zoom eases there
## frame by frame in advance(): it goes most of the way at once and slows as it arrives.
## A drag that lets go while it moves rolls on in advance(), slower and slower, at the speed
## it had over its last ROLL_SAMPLE_SECONDS. A press, the wheel or a pinch stops the roll,
## and the press that caught it does not tap when it lifts.
## A release can get lost: the control the finger went down on was freed, the board left
## the tree, or the phone took the finger for a system gesture. So only a press adds a
## finger, the release of a finger it does not know does nothing, a finger silent for
## STALE_FINGER_SECONDS is forgotten when a new one goes down, and reset() forgets all.
##
## Usage:
##     var gestures := MapGestures.new()
##     gestures.panned.connect(board.pan)
##     if gestures.handle(event):
##         accept_event()
##     # In the owner's _process:
##     gestures.advance(delta)
extends RefCounted

## The map moves by shift px.
signal panned(shift: Vector2)
## The map grows by factor around at.
signal zoomed(factor: float, at: Vector2)
## A finger or the mouse lifted at, without a drag.
signal tapped(at: Vector2)
## One finger or the mouse dragged by shift px. It pans as well, but never rolls on.
signal dragged(shift: Vector2)
## The point between two fingers moved by shift px. It pans as well.
signal pinch_moved(shift: Vector2)
## Two fingers twisted by angle radians, clockwise on the screen. Only once they have
## twisted farther than TWIST_THRESHOLD since they went down: the first signal brings all
## of it, so fingers that only move or pinch never twist.
signal twisted(angle: float)

## How far, in px, a finger or the mouse may go from where it went down and still tap when
## it lifts. The map moves with every drag event either way.
const DRAG_THRESHOLD := 12.0
## How much one wheel step zooms.
const WHEEL_STEP := 1.10
## The factor of a wheel event that counts as one whole step. A trackpad sends many events
## with a small factor, and each zooms by its share. No event zooms by more than a step.
const WHEEL_NOTCH_FACTOR := 2.0
## Each frame, the zoom goes the share 1 - exp(-delta / WHEEL_EASE_SECONDS) of the way left.
const WHEEL_EASE_SECONDS := 0.04
## Seconds the glide lasts, counted from the last wheel event.
const WHEEL_GLIDE_SECONDS := 0.15
# The roll after a drag. These are starting values, for the owner to tune by feel.
## Seconds at the end of a drag whose movement gives the roll's speed.
const ROLL_SAMPLE_SECONDS := 0.1
## px/s: a slower release does not roll.
const ROLL_MIN_SPEED := 40.0
## px/s: the fastest roll.
const ROLL_MAX_SPEED := 4000.0
## Each frame, the roll's speed falls by exp(-delta / ROLL_EASE_SECONDS).
const ROLL_EASE_SECONDS := 0.5
## px/s: below it the roll ends.
const ROLL_STOP_SPEED := 15.0
## A finger with no event for this long is taken as lifted when a new finger goes down,
## since its release may have been lost.
const STALE_FINGER_SECONDS := 3.0
## Radians two fingers must twist before twisted() starts, a starting value to tune by feel.
const TWIST_THRESHOLD := 0.12

## Whether a drag that lets go while it moves rolls on. A view that must stay where the
## finger left it, such as the creature's full view, turns it off.
var rolls := true

## Finger index → position, for the fingers down.
var _fingers: Dictionary = {}
## Finger index → seconds since its last event, for the fingers down.
var _finger_silence: Dictionary = {}
var _press_at := Vector2.ZERO
var _dragged := false
## A second finger went down since the first one did.
var _pinched := false
var _mouse_down := false
var _pinch_distance: float = 0.0
var _pinch_middle := Vector2.ZERO
## The angle of the line from the first finger to the second.
var _pinch_angle := 0.0
## How far the fingers twisted since the pinch started, and whether that passed the threshold.
var _pinch_twist := 0.0
var _twisting := false
## The zoom the wheel's glide still has to go, as the log of a zoom factor.
var _wheel_left := 0.0
var _wheel_seconds_left := 0.0
var _wheel_at := Vector2.ZERO
## How far the drag moved the map since the last advance().
var _frame_shift := Vector2.ZERO
## The drag's last frames, oldest first, each [delta, shift], about ROLL_SAMPLE_SECONDS long.
var _samples: Array[Array] = []
## In px/s. Zero while the map does not roll.
var _roll_velocity := Vector2.ZERO
## The press down now stopped a roll, so it does not tap when it lifts.
var _caught := false


## Whether the event was one of the map's gestures.
func handle(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_finger_drag(event as InputEventScreenDrag)
	elif event is InputEventMagnifyGesture:
		stop_roll()
		var magnify := event as InputEventMagnifyGesture
		zoomed.emit(magnify.factor, magnify.position)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		# A mouse event the engine made from a touch, which the touch handled already.
		return false
	elif event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _mouse_down:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_drag_to(motion.position, motion.relative)
		else:
			# The button's release got lost: the drag ends here, without a tap or a roll.
			_end_mouse_drag()
	else:
		return false
	return true


## Moves the roll and the wheel's glide on by delta seconds.
func advance(delta: float) -> void:
	for finger: int in _finger_silence:
		_finger_silence[finger] = float(_finger_silence[finger]) + delta
	if _dragging():
		_sample(delta)
	_roll(delta)
	_glide_wheel(delta)


## Ends the roll where the map is now.
func stop_roll() -> void:
	_roll_velocity = Vector2.ZERO


func holds_finger(index: int) -> bool:
	return _fingers.has(index)


## Forgets every finger, the pinch, the drag and the mouse button, and stops the roll and
## the wheel's glide, without a tap. For when releases can no longer arrive, such as when
## the board leaves the tree.
func reset() -> void:
	_fingers.clear()
	_finger_silence.clear()
	_pinched = false
	_pinch_distance = 0.0
	_dragged = false
	_caught = false
	_mouse_down = false
	_samples.clear()
	_frame_shift = Vector2.ZERO
	stop_roll()
	_wheel_left = 0.0
	_wheel_seconds_left = 0.0


func _dragging() -> bool:
	return _mouse_down or (_fingers.size() == 1 and not _pinched)


func _sample(delta: float) -> void:
	_samples.append([delta, _frame_shift])
	_frame_shift = Vector2.ZERO
	var seconds := 0.0
	for sample: Array in _samples:
		seconds += float(sample[0])
	while seconds - float(_samples[0][0]) >= ROLL_SAMPLE_SECONDS:
		seconds -= float(_samples[0][0])
		_samples.pop_front()


## Each step goes the way the speed covers in delta while it falls, so the whole roll is
## as long at every frame rate.
func _roll(delta: float) -> void:
	if _roll_velocity == Vector2.ZERO:
		return
	var fall := exp(-delta / ROLL_EASE_SECONDS)
	panned.emit(_roll_velocity * ROLL_EASE_SECONDS * (1.0 - fall))
	_roll_velocity *= fall
	if _roll_velocity.length() < ROLL_STOP_SPEED:
		_roll_velocity = Vector2.ZERO


func _glide_wheel(delta: float) -> void:
	if _wheel_seconds_left <= 0.0:
		return
	var share := 1.0
	if delta < _wheel_seconds_left:
		share = 1.0 - exp(-delta / WHEEL_EASE_SECONDS)
	var step := _wheel_left * share
	_wheel_left -= step
	_wheel_seconds_left -= delta
	zoomed.emit(exp(step), _wheel_at)
	if _wheel_seconds_left <= 0.0:
		_wheel_left = 0.0


## The first finger or the mouse button goes down at at.
func _press(at: Vector2) -> void:
	_caught = _roll_velocity != Vector2.ZERO
	stop_roll()
	_press_at = at
	_dragged = false
	_samples.clear()
	_frame_shift = Vector2.ZERO


## The drag lets go: the map rolls on at the speed of its last frames, if that is enough.
## Without a frame measured, it does not roll.
func _release_drag() -> void:
	var seconds := 0.0
	var shift := _frame_shift
	for sample: Array in _samples:
		seconds += float(sample[0])
		shift += sample[1] as Vector2
	_samples.clear()
	_frame_shift = Vector2.ZERO
	if seconds <= 0.0 or not rolls:
		return
	var velocity := shift / seconds
	if velocity.length() >= ROLL_MIN_SPEED:
		_roll_velocity = velocity.limit_length(ROLL_MAX_SPEED)


func _on_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		_forget_stale_fingers()
		_fingers[touch.index] = touch.position
		_finger_silence[touch.index] = 0.0
		if _fingers.size() == 1:
			_press(touch.position)
		else:
			# A pinch never ends in a tap or a roll.
			stop_roll()
			_dragged = true
			_pinched = true
			_start_pinch()
		return
	if not _fingers.has(touch.index):
		# A finger pressed elsewhere, or one that reset() forgot, or a release that
		# hex_board's _input() passed on already.
		return
	var lone := _fingers.size() == 1 and not _pinched
	var was_tap := lone and not _dragged and not _caught
	var was_drag := lone and _dragged and not touch.canceled
	_fingers.erase(touch.index)
	_finger_silence.erase(touch.index)
	if _fingers.size() >= 2:
		_start_pinch()
	if was_tap:
		tapped.emit(touch.position)
	if was_drag:
		_release_drag()
	if _fingers.is_empty():
		_pinched = false


## The engine sends the board the drags of a finger that went down on a control above it
## once that control is freed, but never its release, so only a press adds a finger.
func _on_finger_drag(drag: InputEventScreenDrag) -> void:
	if not _fingers.has(drag.index):
		return
	_fingers[drag.index] = drag.position
	_finger_silence[drag.index] = 0.0
	if _fingers.size() < 2:
		if not _pinched:
			_drag_to(drag.position, drag.relative)
		return
	var points: Array = _fingers.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	var middle := (a + b) / 2.0
	var distance := a.distance_to(b)
	var angle := (b - a).angle()
	if _pinch_distance > 0.0:
		zoomed.emit(distance / _pinch_distance, middle)
		panned.emit(middle - _pinch_middle)
		pinch_moved.emit(middle - _pinch_middle)
		_twist(angle_difference(_pinch_angle, angle))
	_pinch_distance = distance
	_pinch_middle = middle
	_pinch_angle = angle


func _forget_stale_fingers() -> void:
	for finger: int in _finger_silence.keys():
		if float(_finger_silence[finger]) >= STALE_FINGER_SECONDS:
			_fingers.erase(finger)
			_finger_silence.erase(finger)
	if _fingers.is_empty():
		_pinched = false


func _start_pinch() -> void:
	var points: Array = _fingers.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	_pinch_middle = (a + b) / 2.0
	_pinch_distance = a.distance_to(b)
	_pinch_angle = (b - a).angle()
	_pinch_twist = 0.0
	_twisting = false


func _twist(angle: float) -> void:
	if _twisting:
		twisted.emit(angle)
		return
	_pinch_twist += angle
	if absf(_pinch_twist) > TWIST_THRESHOLD:
		_twisting = true
		twisted.emit(_pinch_twist)


func _on_mouse_button(button: InputEventMouseButton) -> void:
	if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
		_wheel(_wheel_notch(button), button.position)
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
		_wheel(-_wheel_notch(button), button.position)
	elif button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		_mouse_down = true
		_press(button.position)
	elif button.button_index == MOUSE_BUTTON_LEFT and _mouse_down:
		_mouse_down = false
		if _dragged:
			_release_drag()
		elif not _caught:
			tapped.emit(button.position)
	elif button.pressed:
		stop_roll()


func _end_mouse_drag() -> void:
	_mouse_down = false
	_samples.clear()
	_frame_shift = Vector2.ZERO


## The log of the zoom one wheel event adds: its share of a step, by how far it scrolled.
func _wheel_notch(button: InputEventMouseButton) -> float:
	return log(WHEEL_STEP) * minf(button.factor / WHEEL_NOTCH_FACTOR, 1.0)


func _wheel(notch: float, at: Vector2) -> void:
	stop_roll()
	_wheel_left += notch
	_wheel_seconds_left = WHEEL_GLIDE_SECONDS
	_wheel_at = at


## One finger or the mouse moved to at, by relative since the last move: the map moves by
## relative at once. Once the press has gone farther than DRAG_THRESHOLD from where it went
## down, it lifts without a tap, even if it comes back.
func _drag_to(at: Vector2, relative: Vector2) -> void:
	_frame_shift += relative
	panned.emit(relative)
	# A finger that shakes a little while it taps is no drag: dragged starts only past
	# DRAG_THRESHOLD, with the whole shift since the press.
	if _dragged:
		dragged.emit(relative)
	elif at.distance_to(_press_at) > DRAG_THRESHOLD:
		_dragged = true
		dragged.emit(at - _press_at)
