## Drag to scroll for a ScrollContainer, also when the drag starts on a button inside it.
## A press that moves less than DRAG_THRESHOLD stays a tap for the control under it. A
## longer move scrolls the content, the button under the finger is not pressed, and on
## release the content glides on and slows down.
##
## With pages set, the content moves sideways one page at a time: a drag locks to the axis
## it moved more on. A vertical drag scrolls and glides as without pages. A sideways drag
## follows the finger, and on release the content slides to the next page if the finger
## went far or fast enough that way, or back to its page. Nothing else moves it sideways.
##
## Usage: DragScroll.attach(%Scroll)
##        var drag := DragScroll.attach(%Scroll)
##        drag.set_pages(PackedFloat32Array([0.0, 400.0, 800.0]))
##        drag.page_changed.connect(_on_page_changed)
extends Node

## The page changed, by a swipe or through show_page.
signal page_changed(index: int)
## A press moved past DRAG_THRESHOLD and now scrolls: it is no tap and no hold.
signal drag_started

## Scrolling starts once the finger has moved this far, in viewport pixels.
const DRAG_THRESHOLD := 12.0
## Share of the glide speed lost per second: 0.95 keeps 5 % after one second.
const FRICTION := 0.95
const STOP_SPEED := 20.0
## A finger that rests this long before it lifts does not glide.
const REST_MSEC := 100

const NO_FINGER := -1
## A sideways drag of this many viewport pixels, or this speed in pixels per second, turns
## the page on release.
const PAGE_SWIPE_DISTANCE := 80.0
const PAGE_SWIPE_SPEED := 500.0
## How long a slide to a page takes.
const SLIDE_SECONDS := 0.2
## The axis of a drag before it has passed DRAG_THRESHOLD, and of every drag without pages.
const NO_AXIS := -1

## Controls that lie over the scroll area, such as a sheet. A press on one that is visible
## does not scroll.
var covers: Array[Control] = []
## Gives the vertical scroll a swipe slides to along with the page: func(page: int) -> int.
## Unset, the vertical scroll stays.
var land_on: Callable
var _scroll: ScrollContainer
## The index of the finger that drives the drag, or NO_FINGER.
var _finger := NO_FINGER
var _pressed := false
var _dragging := false
var _press_position := Vector2.ZERO
var _press_scroll := Vector2.ZERO
var _last_velocity := Vector2.ZERO
var _last_motion_msec := 0
## Content speed in pixels per second while it glides.
var _glide_velocity := Vector2.ZERO
## The scroll position as a float, so a slow glide does not round down to standing still.
var _glide_scroll := Vector2.ZERO
## The horizontal scroll of each page, left to right. Empty without paging.
var _pages := PackedFloat32Array()
var _page := 0
## With pages, the axis a drag locked to, Vector2.AXIS_X or Vector2.AXIS_Y, until it ends.
var _axis := NO_AXIS
var _moved := Vector2.ZERO
var _slide: Tween


## Adds drag to scroll to a ScrollContainer and hides its scroll bars, since a drag
## scrolls now.
static func attach(scroll: ScrollContainer) -> Node:
	var helper: Node = (load("res://src/ui/drag_scroll.gd") as GDScript).new()
	helper.name = "DragScroll"
	helper._scroll = scroll
	scroll.add_child(helper, false, Node.INTERNAL_MODE_BACK)
	if scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	if scroll.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	return helper


func _ready() -> void:
	set_process(false)
	# Whatever else moves the content sideways, such as a wheel or a resize, it snaps back.
	_scroll.get_h_scroll_bar().value_changed.connect(_hold_page.unbind(1))
	_scroll.get_h_scroll_bar().changed.connect(_hold_page)


## Turns paging on, with the horizontal scroll of each page. The current page stays, or the
## last one when there are fewer now, and the content jumps to it.
func set_pages(scrolls: PackedFloat32Array) -> void:
	_pages = scrolls
	_page = clampi(_page, 0, maxi(_pages.size() - 1, 0))
	if _slide != null:
		_slide.kill()
	_hold_page()


func page() -> int:
	return _page


func page_count() -> int:
	return _pages.size()


func is_sliding() -> bool:
	return _slide != null and _slide.is_running()


## Moves to the page and to the vertical scroll, in a slide of SLIDE_SECONDS or at once.
func show_page(index: int, scroll_y: int, slide: bool) -> void:
	var changed := index != _page
	_page = clampi(index, 0, _pages.size() - 1)
	if _slide != null:
		_slide.kill()
	_glide_velocity = Vector2.ZERO
	set_process(false)
	var target := Vector2(_pages[_page], scroll_y)
	if slide:
		_slide = create_tween()
		_slide.tween_method(_set_scroll, _scroll_position(), target, SLIDE_SECONDS)
		_slide.finished.connect(_hold_page)
	else:
		_set_scroll(target)
	if changed:
		page_changed.emit(_page)


func _hold_page() -> void:
	if _pages.is_empty() or is_sliding() or (_dragging and _axis == Vector2.AXIS_X):
		return
	var x := roundi(_pages[_page])
	if _scroll.scroll_horizontal != x:
		_scroll.scroll_horizontal = x


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		# A finger that goes down drives the drag, unless another one is dragging. Its index
		# is any number: the web build passes the browser's touch identifier, and iPhone
		# Safari never uses 0. A new finger also replaces one whose release was lost, so a
		# lost release never blocks later drags.
		if touch.pressed and not _dragging:
			_finger = touch.index
			_on_press(true, touch.position)
		elif not touch.pressed and touch.index == _finger:
			_finger = NO_FINGER
			_on_press(false, touch.position)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _finger:
			_on_motion(drag.position, drag.velocity)
	elif event.device == InputEvent.DEVICE_ID_EMULATION:
		# A touch also arrives as an emulated mouse event, already handled above. Its
		# motion during a drag is held back, so the ScrollContainer's own touch
		# scrolling does not move the content too.
		if _dragging and event is InputEventMouseMotion:
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			_on_press(button.pressed, button.position)
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT == 0:
			# The release happened outside the window and never came.
			_on_press(false, motion.position)
		else:
			_on_motion(motion.position, motion.velocity)


## Moves a glide on by one frame of delta seconds. Called every frame while it glides.
func glide(delta: float) -> void:
	_glide_scroll += _glide_velocity * delta
	_set_scroll(_glide_scroll)
	_glide_velocity *= pow(1.0 - FRICTION, delta)
	# At an edge the ScrollContainer holds the position, and that axis stops.
	var reached := _scroll_position()
	for axis: int in 2:
		if absf(reached[axis] - _glide_scroll[axis]) > 1.0:
			_glide_scroll[axis] = reached[axis]
			_glide_velocity[axis] = 0.0
	if _glide_velocity.length() < STOP_SPEED:
		_glide_velocity = Vector2.ZERO
		set_process(false)


func _process(delta: float) -> void:
	glide(delta)


func _on_press(pressed: bool, at: Vector2) -> void:
	if pressed:
		_start_press(at)
	elif _pressed:
		_end_press()


func _start_press(at: Vector2) -> void:
	_glide_velocity = Vector2.ZERO
	set_process(false)
	_pressed = (
		_scroll.is_visible_in_tree()
		and _scroll.get_global_rect().has_point(at)
		and not _covered(at)
	)
	_dragging = false
	_axis = NO_AXIS
	_moved = Vector2.ZERO
	_press_position = at
	_press_scroll = _scroll_position()
	_last_velocity = Vector2.ZERO


func _covered(at: Vector2) -> bool:
	for cover: Control in covers:
		if cover.is_visible_in_tree() and cover.get_global_rect().has_point(at):
			return true
	return false


func _end_press() -> void:
	_pressed = false
	if not _dragging:
		return
	_dragging = false
	var resting := Time.get_ticks_msec() - _last_motion_msec > REST_MSEC
	if _axis == Vector2.AXIS_X:
		_end_swipe(0.0 if resting else _last_velocity.x)
		return
	if resting or _last_velocity.length() < STOP_SPEED:
		return
	# The content moves against the finger.
	_glide_velocity = -_last_velocity
	if not _pages.is_empty():
		_glide_velocity.x = 0.0
	_glide_scroll = _scroll_position()
	set_process(true)


func _on_motion(at: Vector2, velocity: Vector2) -> void:
	if not _pressed:
		return
	var moved := at - _press_position
	if not _dragging:
		if moved.length() <= DRAG_THRESHOLD:
			return
		_dragging = true
		drag_started.emit()
		_cancel_button_presses()
		if not _pages.is_empty():
			_lock_axis(moved)
	_moved = moved
	_last_velocity = velocity
	_last_motion_msec = Time.get_ticks_msec()
	if _axis == Vector2.AXIS_X:
		var x := clampf(_press_scroll.x - moved.x, _page_scroll(_page - 1), _page_scroll(_page + 1))
		_set_scroll(Vector2(x, _press_scroll.y))
	elif _axis == Vector2.AXIS_Y:
		_set_scroll(Vector2(_pages[_page], _press_scroll.y - moved.y))
	else:
		_set_scroll(_press_scroll - moved)
	# The drag is ours: the ScrollContainer's own touch scrolling would move it twice.
	get_viewport().set_input_as_handled()


## A drag that starts during a slide takes over from where the slide got to.
func _lock_axis(moved: Vector2) -> void:
	_axis = Vector2.AXIS_X if absf(moved.x) > absf(moved.y) else Vector2.AXIS_Y
	if is_sliding():
		_slide.kill()
		_press_scroll = _scroll_position() + moved


## Slides to the next page in the direction of the swipe, or back to its page.
func _end_swipe(speed_x: float) -> void:
	var step := 0
	if absf(speed_x) > PAGE_SWIPE_SPEED:
		step = -1 if speed_x > 0.0 else 1
	elif absf(_moved.x) > PAGE_SWIPE_DISTANCE:
		step = -1 if _moved.x > 0.0 else 1
	var index := clampi(_page + step, 0, _pages.size() - 1)
	var scroll_y := _scroll.scroll_vertical
	if index != _page and land_on.is_valid():
		scroll_y = land_on.call(index)
	show_page(index, scroll_y, true)


## The horizontal scroll of the page, or of the nearest page for one past either end.
func _page_scroll(index: int) -> float:
	return _pages[clampi(index, 0, _pages.size() - 1)]


## Makes every button inside forget a press in progress, so the release that ends the drag
## does not press the button under the finger. Turning a button off and on again resets
## its press and keeps its toggle state.
func _cancel_button_presses() -> void:
	for node: Node in _scroll.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if not button.disabled:
			button.disabled = true
			button.disabled = false


func _set_scroll(to: Vector2) -> void:
	_scroll.scroll_horizontal = roundi(to.x)
	_scroll.scroll_vertical = roundi(to.y)


func _scroll_position() -> Vector2:
	return Vector2(_scroll.scroll_horizontal, _scroll.scroll_vertical)
