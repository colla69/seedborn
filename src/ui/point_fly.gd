## The evolution points of a step, flying as "+N" labels from where they were earned to the
## points on the top bar, one label for each region and one for the points of no region, so
## the player sees where the points come from. A label takes the colour of its largest
## source, and the bar counts its points in as it arrives. It lies over the whole screen and
## takes no taps.
##
##   var fly := PointFly.new(game, board, top_bar, covers)
##   screen.add_child(fly)
##   fly.fly_step()      # after each inner step
##   fly.fly_points(region_id, 5, PointFly.POINTS_SPARK)   # points earned outside a step
##   fly.show_points()   # in place of the bar's own count
extends Control

const SkipEnd := preload("res://src/game/skip_end.gd")
const NO_REGION := -1
const POINTS_SPARK := "spark"
## Each source's colour, bright and outlined in black so it reads on every biome.
const SOURCE_COLORS := {
	SkipEnd.POINTS_BASE: Color("f4f1de"),
	SkipEnd.POINTS_PRESSURE: Color("ff9b3d"),
	SkipEnd.POINTS_EVENT: Color("ffd84d"),
	SkipEnd.POINTS_TRAIT: Color("c39bff"),
	SkipEnd.POINTS_RECORD: Color("7ee8ff"),
	POINTS_SPARK: Color("9dff6a"),
}
const UNKNOWN_SOURCE_COLOR := Color.WHITE
const FLY_SECONDS := 0.8
const FADE_SECONDS := 0.25
const FONT_SIZE := 34
const OUTLINE_SIZE := 8
## How far below the top bar's points the label of no region starts.
const NO_REGION_DROP := 56.0

var _game: RefCounted
var _board: Control
var _bar: Control
## The panels that cover the map: while one shows, no label flies.
var _covers: Array[Control]
var _flights: Array[Dictionary] = []


func _init(game: RefCounted, board: Control, bar: Control, covers: Array[Control]) -> void:
	_game = game
	_board = board
	_bar = bar
	_covers = covers
	name = "PointFly"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)


## The game's last_step_points fly to the bar, unless a panel covers the map: then the bar
## just shows them.
func fly_step() -> void:
	if _is_covered():
		land_all()
		return
	var to := _bar_points_center()
	for group: Dictionary in groups(_game.last_step_points):
		var region_id: int = group["region"]
		var from := to + Vector2(0, NO_REGION_DROP)
		if region_id != NO_REGION:
			from = _region_center(region_id)
		_launch(group, from, to)
	show_points()


## Points the game already counted fly as one label from the region to the bar, in the
## colour of their source, unless a panel covers the map: then the bar just shows them.
func fly_points(region_id: int, amount: int, source: String) -> void:
	if _is_covered():
		land_all()
		return
	var group := {"region": region_id, "amount": amount, "color": color_of(source)}
	_launch(group, _region_center(region_id), _bar_points_center())
	show_points()


## One more panel that covers the map while it shows, such as the tree. Once freed, it no
## longer counts.
func add_cover(cover: Control) -> void:
	_covers.append(cover)


## The game's points on the bar, less those still flying to it.
func show_points() -> void:
	_bar.show_points(_game.evolution_points - in_flight())


## The points still on their way to the bar.
func in_flight() -> int:
	var total := 0
	for flight: Dictionary in _flights:
		total += flight["amount"]
	return total


## The labels on their way, in launch order.
func labels() -> Array[Label]:
	var found: Array[Label] = []
	for flight: Dictionary in _flights:
		found.append(flight["label"])
	return found


## Every label arrives at once, so the bar shows all points.
func land_all() -> void:
	for flight: Dictionary in _flights:
		flight["label"].queue_free()
	_flights.clear()
	show_points()


## The payments summed by region, in the order their regions first appear:
## {"region": int, "amount": int, "color": Color}, the colour of the largest source.
static func groups(payments: Array[Dictionary]) -> Array[Dictionary]:
	var by_region := {}
	for payment: Dictionary in payments:
		var sources: Dictionary = by_region.get_or_add(payment["region"], {})
		sources[payment["source"]] = sources.get(payment["source"], 0) + payment["amount"]
	var found: Array[Dictionary] = []
	for region_id: int in by_region:
		var sources: Dictionary = by_region[region_id]
		var amount := 0
		var largest := ""
		for source: String in sources:
			amount += sources[source]
			if largest == "" or sources[source] > sources[largest]:
				largest = source
		if amount > 0:
			found.append({"region": region_id, "amount": amount, "color": color_of(largest)})
	return found


static func color_of(source: String) -> Color:
	return SOURCE_COLORS.get(source, UNKNOWN_SOURCE_COLOR)


func _is_covered() -> bool:
	_covers = _covers.filter(is_instance_valid)
	return _covers.any(func(cover: Control) -> bool: return cover.is_visible_in_tree())


func _bar_points_center() -> Vector2:
	var target: Control = _bar.get_node("%Points")
	return target.get_global_rect().get_center()


func _region_center(region_id: int) -> Vector2:
	return _board.get_global_transform() * _board.center_of(region_id)


## Labels that fly close together, as at 10×, just stack.
func _launch(group: Dictionary, from: Vector2, to: Vector2) -> void:
	var label := Label.new()
	label.text = "+%d" % group["amount"]
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", group["color"])
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", OUTLINE_SIZE)
	add_child(label)
	label.reset_size()
	# The bar's points sit at the screen's top edge; the label stays on the screen.
	var half := label.size / 2.0
	var last := get_viewport_rect().size - label.size
	label.global_position = (from - half).clamp(Vector2.ZERO, last)
	var end := (to - half).clamp(Vector2.ZERO, last)
	var flight := {"label": label, "amount": group["amount"]}
	_flights.append(flight)
	var tween := label.create_tween()
	tween.tween_property(label, "global_position", end, FLY_SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_arrive.bind(flight))
	tween.tween_property(label, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(label.queue_free)


## The label reached the bar: its points count there, and it fades on its own.
func _arrive(flight: Dictionary) -> void:
	_flights.erase(flight)
	show_points()
