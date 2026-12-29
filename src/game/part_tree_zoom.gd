## The zoom bar of the part-tree screen, src/game/part_tree_screen.gd: a slider standing at
## the left edge of the gap, up is closer. Its value is the zoom as a multiple of the whole
## animal, from PartTreeRules.LEAST_ZOOM to PartTreeRules.MOST_ZOOM. While a finger holds
## it, it sends moved; when the finger lets go, or the value changes without a finger, such
## as by a wheel, it sends chosen.
##
##   bar.moved.connect(_on_zoom_moved)
##   bar.chosen.connect(_on_zoom_chosen)
##   bar.lay_out(gap.size.y)
##   bar.aim(view, gap, places["animal"], places["eyes"], area)
##   bar.show_zoom(bar.close_zoom())
##   var window := bar.window_at(bar.value)
extends VSlider

signal moved(zoom: float)
signal chosen(zoom: float)

const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const SliderStyle := preload("res://src/ui/slider_style.gd")

## Wide enough to touch; the track in it is thin.
const WIDTH := 72.0
const MOST_HEIGHT := 360.0
const STEP := 0.01

var _held := false
var _view := Vector2.ZERO
var _gap := Rect2()
var _place := Rect2()
var _area := Rect2()
var _whole := Rect2()
var _widest := Rect2()


func _init() -> void:
	min_value = PartTreeRules.LEAST_ZOOM
	max_value = PartTreeRules.MOST_ZOOM
	step = STEP
	value = 1.0
	focus_mode = Control.FOCUS_NONE
	SliderStyle.apply(self)
	value_changed.connect(_on_value_changed)


## Shows zoom on the bar without sending a signal.
func show_zoom(zoom: float) -> void:
	set_value_no_signal(zoom)


## Places the bar at the left edge of the top room pixels of the gap: as high as the room up
## to MOST_HEIGHT, centred up and down.
func lay_out(room: float) -> void:
	var high := minf(room, MOST_HEIGHT)
	size = Vector2(WIDTH, high)
	position = Vector2(0.0, (room - high) / 2.0)


## Aims the zoom at place, with the area round it, of a creature whose whole animal lies at
## animal, in a view of view pixels with the gap in it, as PartTreeRules.zoom_window() takes
## them.
func aim(view: Vector2, gap: Rect2, animal: Rect2, place: Rect2, area: Rect2) -> void:
	_view = view
	_gap = gap
	_place = place
	_area = area
	_whole = PartTreeRules.whole_window(animal, view, gap)
	_widest = window_at(PartTreeRules.LEAST_ZOOM)


## The window of the creature's picture at zoom, aimed as aim() last said.
func window_at(zoom: float) -> Rect2:
	return PartTreeRules.zoom_window(zoom, _place, _area, _whole, _view, _gap)


## The zoom of the automatic close-up, as PartTreeRules.close_zoom() picks it.
func close_zoom() -> float:
	return PartTreeRules.close_zoom(_area, _whole, _view, _gap)


## The window of the automatic close-up. Its zoom can be 1, where window_at() shows the whole
## animal, so the close-up has its own window.
func close_window() -> Rect2:
	return PartTreeRules.close_window(_place, _area, _whole, _view, _gap)


## The window at the least zoom, whose picture lies under a move so no empty edge shows.
func widest() -> Rect2:
	return _widest


## Whether a finger holds the bar.
func is_held() -> bool:
	return _held


func _gui_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_held = true
	elif _held:
		_held = false
		chosen.emit(value)


func _on_value_changed(zoom: float) -> void:
	if _held:
		moved.emit(zoom)
	else:
		chosen.emit(zoom)
