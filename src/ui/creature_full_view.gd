## The creature of a form over the whole screen, the top bar included, on very dark ground
## in the planet's tint, with only the X at the top right. At zoom 1 the creature is as wide
## as the screen and centred. Two fingers zoom around the point between them, one finger
## moves the picture, and the wheel or a trackpad zooms around the pointer, all through
## MapGestures. A double tap zooms to DOUBLE_TAP_ZOOM at its point, or back to 1. Zooming
## only scales the view: no layer of the creature draws again. The X, Escape and the phone's
## back button close it.
##
##   var full := CreatureFullView.new()
##   add_child(full)
##   full.open(form)
extends Control

const CreatureView := preload("res://src/ui/creature_view.gd")
const CloseButton := preload("res://src/ui/close_button.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const MapGestures := preload("res://src/game/map_gestures.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

const MIN_ZOOM := 1.0
const MAX_ZOOM := 5.0
const DOUBLE_TAP_ZOOM := 2.5
## A second tap this soon after the first, and this near it, is a double tap.
const DOUBLE_TAP_MSEC := 350
const DOUBLE_TAP_DISTANCE := 60.0
## The room between the X and the screen's edges, below the notch.
const MARGIN := 16
const NO_TAP := -1
## The side of the new creature's picture, twice a phone's width, for the zoom.
const PICTURE_SIDE := 1440

var _ground: ColorRect
var _view: Control
var _close_button: Button
var _gestures := MapGestures.new()
var _zoom := MIN_ZOOM
var _last_tap_msec := NO_TAP
var _last_tap_at := Vector2.ZERO
## The scene tree's quit_on_go_back before the view opened.
var _quit_on_back := true
## While open, the back button closes the view and does not quit the game.
var _holds_back := false


func _init() -> void:
	name = "CreatureFullView"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_ground = ColorRect.new()
	_ground.name = "Ground"
	_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ground)
	_view = CreatureView.new()
	_view.name = "FullCreature"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.picture_side = PICTURE_SIDE
	add_child(_view)
	_close_button = CloseButton.new()
	_close_button.name = "CreatureCloseButton"
	_close_button.pressed.connect(close)
	add_child(_close_button)
	_gestures.panned.connect(_pan)
	_gestures.zoomed.connect(zoom_by)
	_gestures.tapped.connect(_on_tapped)
	resized.connect(_lay_out)


## Shows form at zoom 1 and fades in.
func open(form: RefCounted) -> void:
	_view.show_form(form)
	_open()


## Shows the new creature of a game on the three trees, from GroupCreature.of(), at zoom 1,
## and fades in. Its picture is PICTURE_SIDE wide, so it stays sharp when zoomed in.
func open_creature(new_creature: Dictionary) -> void:
	_view.show_creature(new_creature)
	_open()


func _open() -> void:
	_ground.color = PlanetPalette.current()["background"]
	_gestures.reset()
	_last_tap_msec = NO_TAP
	show()
	if is_inside_tree() and not _holds_back:
		_holds_back = true
		_quit_on_back = get_tree().quit_on_go_back
		get_tree().quit_on_go_back = false
	_lay_out()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()
	_gestures.reset()
	# A frame later: the tree reads quit_on_go_back after it sends the back press that closed
	# the view, and would quit the game on it.
	_let_back_go_once_closed.call_deferred()


func zoom() -> float:
	return _zoom


## The creature's picture, as large as it shows now.
func picture_rect() -> Rect2:
	return Rect2(_view.position, _view.size * _view.scale)


## The creature's view, for a test that counts how often its layers draw.
func creature() -> Control:
	return _view


## Zooms by factor around at, a point on the screen, within MIN_ZOOM and MAX_ZOOM.
func zoom_by(factor: float, at: Vector2) -> void:
	_zoom_to(_zoom * factor, at)


func _process(delta: float) -> void:
	_gestures.advance(delta)


func _gui_input(event: InputEvent) -> void:
	if _gestures.handle(event):
		accept_event()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and is_visible_in_tree():
		get_viewport().set_input_as_handled()
		close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree():
		close()
	elif what == NOTIFICATION_EXIT_TREE:
		_let_back_go()


## Unless the view opened again in the meantime.
func _let_back_go_once_closed() -> void:
	if not visible:
		_let_back_go()


func _let_back_go() -> void:
	if _holds_back and is_inside_tree():
		get_tree().quit_on_go_back = _quit_on_back
	_holds_back = false


## The picture is square, as wide as the screen at zoom 1; the X sits below the notch.
func _lay_out() -> void:
	_view.size = Vector2.ONE * size.x
	_zoom = MIN_ZOOM
	_view.scale = Vector2.ONE
	_view.position = _centred()
	var top := MARGIN + _notch_height()
	_close_button.position = Vector2(size.x - MARGIN - CloseButton.SIDE, top)


func _zoom_to(target: float, at: Vector2) -> void:
	var zoom_was := _zoom
	_zoom = clampf(target, MIN_ZOOM, MAX_ZOOM)
	_view.scale = Vector2.ONE * _zoom
	_view.position = at - (at - _view.position) * (_zoom / zoom_was)
	_keep_on_screen()


func _pan(shift: Vector2) -> void:
	_view.position += shift
	_keep_on_screen()


## At zoom 1 the picture stays centred. Above it, along each axis, a picture larger than
## the screen keeps covering it, and a smaller one stays inside it.
func _keep_on_screen() -> void:
	if _zoom <= MIN_ZOOM:
		_view.position = _centred()
		return
	var shown := _view.size * _zoom
	var at := _view.position
	for axis: int in 2:
		var low := minf(size[axis] - shown[axis], 0.0)
		var high := maxf(size[axis] - shown[axis], 0.0)
		at[axis] = clampf(at[axis], low, high)
	_view.position = at


func _centred() -> Vector2:
	return (size - _view.size * _zoom) / 2.0


func _on_tapped(at: Vector2) -> void:
	var now := Time.get_ticks_msec()
	var double := (
		_last_tap_msec != NO_TAP
		and now - _last_tap_msec <= DOUBLE_TAP_MSEC
		and at.distance_to(_last_tap_at) <= DOUBLE_TAP_DISTANCE
	)
	if not double:
		_last_tap_msec = now
		_last_tap_at = at
		return
	_last_tap_msec = NO_TAP
	if _zoom > MIN_ZOOM:
		_zoom_to(MIN_ZOOM, at)
	else:
		_zoom_to(DOUBLE_TAP_ZOOM, at)


## The height of the phone's notch or status bar over the top of the view, in viewport px.
## Only a phone reports one.
func _notch_height() -> float:
	if not OS.has_feature("mobile") or not is_inside_tree():
		return 0.0
	var window := DisplayServer.window_get_size()
	if window.y <= 0:
		return 0.0
	var safe_top := float(DisplayServer.get_display_safe_area().position.y)
	return maxf(safe_top, 0.0) * get_viewport_rect().size.y / float(window.y)
