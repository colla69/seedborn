## Turns touches and the mouse on the map board into pans, zooms and taps.
##
## One finger drags the map, two pinch it, and a finger that lifts without a drag taps.
## A drag moves the map from its first event on, so the map answers the hand at once. A
## press that stays within DRAG_THRESHOLD of where it went down still taps when it lifts.
## After a pinch, the map stays still until every finger has lifted.
## On a computer the mouse does the same, and its wheel zooms: each notch adds to a target
## zoom, and the zoom glides there over WHEEL_GLIDE_SECONDS, frame by frame in advance().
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
## The last finger lifted, or the wheel's glide ended: nothing moves the map any more.
signal released

## How far, in px, a finger or the mouse may go from where it went down and still tap when
## it lifts. The map moves with every drag event either way.
const DRAG_THRESHOLD := 12.0
## How much one wheel step zooms.
const WHEEL_STEP := 1.15
## Seconds the zoom takes to glide to the wheel's target, counted from the last notch.
const WHEEL_GLIDE_SECONDS := 0.15

## Finger index → position, for the fingers down.
var _fingers: Dictionary = {}
var _press_at := Vector2.ZERO
var _dragged := false
## A second finger went down since the first one did.
var _pinched := false
var _mouse_down := false
var _pinch_distance: float = 0.0
var _pinch_middle := Vector2.ZERO
## The zoom the wheel's glide still has to go, as the log of a zoom factor.
var _wheel_left := 0.0
var _wheel_seconds_left := 0.0
var _wheel_at := Vector2.ZERO


## Whether the event was one of the map's gestures.
func handle(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		_on_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_on_finger_drag(event as InputEventScreenDrag)
	elif event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		zoomed.emit(magnify.factor, magnify.position)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		# A mouse event the engine made from a touch, which the touch handled already.
		return false
	elif event is InputEventMouseButton:
		_on_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion and _mouse_down:
		var motion := event as InputEventMouseMotion
		_drag_to(motion.position, motion.relative)
	else:
		return false
	return true


## Moves the wheel's glide on by delta seconds.
func advance(delta: float) -> void:
	if _wheel_seconds_left <= 0.0:
		return
	var share := minf(delta / _wheel_seconds_left, 1.0)
	var step := _wheel_left * share
	_wheel_left -= step
	_wheel_seconds_left -= delta
	zoomed.emit(exp(step), _wheel_at)
	if _wheel_seconds_left <= 0.0:
		_wheel_left = 0.0
		released.emit()


func _on_touch(touch: InputEventScreenTouch) -> void:
	if touch.pressed:
		_fingers[touch.index] = touch.position
		if _fingers.size() == 1:
			_press_at = touch.position
			_dragged = false
		else:
			# A pinch never ends in a tap.
			_dragged = true
			_pinched = true
			_start_pinch()
		return
	var was_tap := _fingers.size() == 1 and not _dragged
	_fingers.erase(touch.index)
	if _fingers.size() >= 2:
		_start_pinch()
	if was_tap:
		tapped.emit(touch.position)
	if _fingers.is_empty():
		_pinched = false
		released.emit()


func _on_finger_drag(drag: InputEventScreenDrag) -> void:
	_fingers[drag.index] = drag.position
	if _fingers.size() < 2:
		if not _pinched:
			_drag_to(drag.position, drag.relative)
		return
	var points: Array = _fingers.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	var middle := (a + b) / 2.0
	var distance := a.distance_to(b)
	if _pinch_distance > 0.0:
		zoomed.emit(distance / _pinch_distance, middle)
		panned.emit(middle - _pinch_middle)
	_pinch_distance = distance
	_pinch_middle = middle


func _start_pinch() -> void:
	var points: Array = _fingers.values()
	var a: Vector2 = points[0]
	var b: Vector2 = points[1]
	_pinch_middle = (a + b) / 2.0
	_pinch_distance = a.distance_to(b)


func _on_mouse_button(button: InputEventMouseButton) -> void:
	if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
		_wheel(log(WHEEL_STEP), button.position)
	elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
		_wheel(-log(WHEEL_STEP), button.position)
	elif button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		_mouse_down = true
		_press_at = button.position
		_dragged = false
	elif button.button_index == MOUSE_BUTTON_LEFT and _mouse_down:
		_mouse_down = false
		if not _dragged:
			tapped.emit(button.position)


func _wheel(notch: float, at: Vector2) -> void:
	_wheel_left += notch
	_wheel_seconds_left = WHEEL_GLIDE_SECONDS
	_wheel_at = at


## One finger or the mouse moved to at, by relative since the last move: the map moves by
## relative at once. Once the press has gone farther than DRAG_THRESHOLD from where it went
## down, it lifts without a tap, even if it comes back.
func _drag_to(at: Vector2, relative: Vector2) -> void:
	if at.distance_to(_press_at) > DRAG_THRESHOLD:
		_dragged = true
	panned.emit(relative)
