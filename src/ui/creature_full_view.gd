## The creature of a group over the whole screen, the top bar included, on very dark ground
## in the planet's tint, with only the X at the top right. At zoom 1 the creature is as wide
## as the screen and centred. All gestures come through MapGestures. One finger or a mouse
## drag turns the creature like a ball under the finger, with no limit; with Shift held, a
## mouse drag rolls it. Two fingers zoom around the point between them, move the picture
## and roll the creature by the angle they twist. The wheel or a trackpad zooms around the
## pointer. A double tap brings back the first view, unturned at zoom 1, and at the first
## view zooms to DOUBLE_TAP_ZOOM at its point. Zooming and moving only scale and move the
## picture: it does not draw again. While the creature turns, a small live picture follows
## the finger; SETTLE_SECONDS after the last turn the sharp picture paints once and takes
## its place. The X, Escape and the phone's back button close it.
##
##   var full := CreatureFullView.new()
##   add_child(full)
##   full.open_creature(GroupCreature.of(game, GroupCreature.shown_biome(game)))
extends Control

const CreatureView := preload("res://src/ui/creature_view.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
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
## A drag over the width of the screen turns the creature by half a turn.
const TURN_PER_WIDTH := PI
## The side of the live picture while the creature turns, and the side on a slow phone.
const LIVE_SIDE := 360
const SLOW_LIVE_SIDE := 240
## A phone whose frames take longer than this on average while the creature turns,
## over TIMED_FRAMES frames, draws the live picture at SLOW_LIVE_SIDE.
const SLOW_FRAME_SECONDS := 0.05
const TIMED_FRAMES := 10
## The sharp picture paints this long after the last turn.
const SETTLE_SECONDS := 0.2
## The camera of creature_volume.gdshader before any turn: towards the viewer, to the
## right of the screen and up it, in the creature's space.
const TOWARDS_VIEWER := Vector3(0.62, 0.2, 1.0)

var _ground: ColorRect
## Holds the sharp picture and the live one on top, and zooms and moves both.
var _stage: Control
var _view: Control
var _live: TextureRect
var _live_viewport: SubViewport
var _live_canvas: ColorRect
var _live_side := LIVE_SIDE
var _close_button: Button
var _gestures := MapGestures.new()
var _zoom := MIN_ZOOM
var _last_tap_msec := NO_TAP
var _last_tap_at := Vector2.ZERO
## The creature as open_creature() gave it, unturned.
var _creature: Dictionary = {}
## How the camera turned around the creature, as creature_volume.gdshader reads it.
var _turn := Basis.IDENTITY
## Counts the turns, so a sharp picture of an older one does not hide the live picture.
var _turns := 0
## Seconds until the sharp picture paints; 0 when none waits.
var _settle_left := 0.0
## The lengths of the last frames while the creature turned.
var _frame_seconds: Array[float] = []
## The next frame is not timed: it is the first of a new turning.
var _skip_frame := false
## Whether Shift was held at the last mouse event: a mouse drag then rolls.
var _shift_held := false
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
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	_view = CreatureView.new()
	_view.name = "FullCreature"
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.picture_side = PICTURE_SIDE
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.add_child(_view)
	_add_live_picture()
	_close_button = CloseButton.new()
	_close_button.name = "CreatureCloseButton"
	_close_button.pressed.connect(close)
	add_child(_close_button)
	_gestures.rolls = false
	_gestures.dragged.connect(_on_dragged)
	_gestures.pinch_moved.connect(_pan)
	_gestures.twisted.connect(_roll)
	_gestures.zoomed.connect(zoom_by)
	_gestures.tapped.connect(_on_tapped)
	resized.connect(_lay_out)


## Shows the new creature of a game, from GroupCreature.of(), unturned at zoom 1,
## and fades in. Its picture is PICTURE_SIDE wide, so it stays sharp when zoomed in.
func open_creature(new_creature: Dictionary) -> void:
	_creature = new_creature
	_live_canvas.material = CreatureVolume.material(new_creature, _live_viewport.size)
	_unturn()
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
	_settle_left = 0.0
	# A frame later: the tree reads quit_on_go_back after it sends the back press that closed
	# the view, and would quit the game on it.
	_let_back_go_once_closed.call_deferred()


func zoom() -> float:
	return _zoom


## How the camera turned around the creature; the identity at the first view.
func turn() -> Basis:
	return _turn


## The creature's picture, as large as it shows now.
func picture_rect() -> Rect2:
	return Rect2(_stage.position, _stage.size * _stage.scale)


## The creature's view, for a test that counts how often its layers draw.
func creature() -> Control:
	return _view


## The picture that follows the finger while the creature turns.
func live_picture() -> TextureRect:
	return _live


## Zooms by factor around at, a point on the screen, within MIN_ZOOM and MAX_ZOOM.
func zoom_by(factor: float, at: Vector2) -> void:
	_zoom_to(_zoom * factor, at)


func _process(delta: float) -> void:
	_gestures.advance(delta)
	if _settle_left <= 0.0:
		return
	if _skip_frame:
		_skip_frame = false
		return
	_time_frame(delta)
	_settle_left -= delta
	if _settle_left <= 0.0:
		_settle_left = 0.0
		_paint_sharp()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventWithModifiers:
		_shift_held = (event as InputEventWithModifiers).shift_pressed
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


func _add_live_picture() -> void:
	_live_viewport = SubViewport.new()
	_live_viewport.name = "LiveDrawing"
	_live_viewport.size = Vector2i(_live_side, _live_side)
	_live_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_live_canvas = ColorRect.new()
	_live_canvas.size = Vector2(_live_viewport.size)
	_live_viewport.add_child(_live_canvas)
	add_child(_live_viewport)
	_live = TextureRect.new()
	_live.name = "LivePicture"
	_live.texture = _live_viewport.get_texture()
	_live.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_live.stretch_mode = TextureRect.STRETCH_SCALE
	_live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_live.set_anchors_preset(Control.PRESET_FULL_RECT)
	_live.visible = false
	_stage.add_child(_live)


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
	_stage.size = Vector2.ONE * size.x
	_zoom = MIN_ZOOM
	_stage.scale = Vector2.ONE
	_stage.position = _centred()
	var top := MARGIN + _notch_height()
	_close_button.position = Vector2(size.x - MARGIN - CloseButton.SIDE, top)


func _zoom_to(target: float, at: Vector2) -> void:
	var zoom_was := _zoom
	_zoom = clampf(target, MIN_ZOOM, MAX_ZOOM)
	_stage.scale = Vector2.ONE * _zoom
	_stage.position = at - (at - _stage.position) * (_zoom / zoom_was)
	_keep_on_screen()


func _pan(shift: Vector2) -> void:
	_stage.position += shift
	_keep_on_screen()


## At zoom 1 the picture stays centred. Above it, along each axis, a picture larger than
## the screen keeps covering it, and a smaller one stays inside it.
func _keep_on_screen() -> void:
	if _zoom <= MIN_ZOOM:
		_stage.position = _centred()
		return
	var shown := _stage.size * _zoom
	var at := _stage.position
	for axis: int in 2:
		var low := minf(size[axis] - shown[axis], 0.0)
		var high := maxf(size[axis] - shown[axis], 0.0)
		at[axis] = clampf(at[axis], low, high)
	_stage.position = at


func _centred() -> Vector2:
	return (size - _stage.size * _zoom) / 2.0


## A drag turns the creature like a ball under the finger: sideways around the screen's
## upright axis, up and down around its level one. With Shift held it rolls instead.
func _on_dragged(shift: Vector2) -> void:
	var per_px := TURN_PER_WIDTH / maxf(size.x, 1.0)
	if _shift_held:
		_roll(shift.x * per_px)
		return
	var towards := TOWARDS_VIEWER.normalized()
	var across := Vector3.UP.cross(towards).normalized()
	var upright := towards.cross(across)
	# Turning the camera one way turns the creature the other way on the screen.
	_turn_by(Basis(upright, -shift.x * per_px) * Basis(across, -shift.y * per_px))


## Rolls the creature clockwise on the screen by angle radians.
func _roll(angle: float) -> void:
	_turn_by(Basis(TOWARDS_VIEWER.normalized(), angle))


## Turns the camera by step, given around the axes of the screen.
func _turn_by(step: Basis) -> void:
	if step.is_equal_approx(Basis.IDENTITY) or _creature.is_empty():
		return
	_turn = (_turn * step).orthonormalized()
	_turns += 1
	if _settle_left <= 0.0:
		# A new turning: the frame before it may have painted the sharp picture, and that
		# slow frame says nothing about the live one.
		_frame_seconds.clear()
		_skip_frame = true
	_settle_left = SETTLE_SECONDS
	_draw_live()


func _draw_live() -> void:
	(_live_canvas.material as ShaderMaterial).set_shader_parameter("turn", _turn)
	_live_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_live.visible = true


## A phone too slow for the live picture at LIVE_SIDE draws it at SLOW_LIVE_SIDE.
func _time_frame(delta: float) -> void:
	if _live_side == SLOW_LIVE_SIDE:
		return
	_frame_seconds.append(delta)
	if _frame_seconds.size() > TIMED_FRAMES:
		_frame_seconds.pop_front()
	if _frame_seconds.size() < TIMED_FRAMES:
		return
	var total := 0.0
	for seconds: float in _frame_seconds:
		total += seconds
	if total / TIMED_FRAMES > SLOW_FRAME_SECONDS:
		_live_side = SLOW_LIVE_SIDE
		_live_viewport.size = Vector2i(_live_side, _live_side)
		_live_canvas.size = Vector2(_live_viewport.size)
		var shader := _live_canvas.material as ShaderMaterial
		shader.set_shader_parameter("R", Vector2(_live_viewport.size))


## Paints the turned creature once at PICTURE_SIDE. Once it shows, the live picture
## hides in the same frame, unless the creature turned again meanwhile.
func _paint_sharp() -> void:
	var turns := _turns
	var turned := _creature.duplicate()
	turned["turn"] = _turn
	var shown: bool = await _view.show_once(turned)
	if shown and turns == _turns:
		_live.visible = false


## The first view: no turn, and the unturned picture, which the view still keeps.
func _unturn() -> void:
	_turn = Basis.IDENTITY
	_turns += 1
	_settle_left = 0.0
	_frame_seconds.clear()
	_live.visible = false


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
	if _zoom <= MIN_ZOOM and _turn == Basis.IDENTITY:
		_zoom_to(DOUBLE_TAP_ZOOM, at)
		return
	_zoom_to(MIN_ZOOM, at)
	if _turn != Basis.IDENTITY:
		_unturn()
		_view.show_creature(_creature)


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
