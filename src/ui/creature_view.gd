## The creature of a form on its hex of ground, fitted into the control and centred. The
## drop wobbles, its core pulses and the creature breathes slightly. The motion only moves,
## scales and fades the layers: each layer draws its shapes once for each form, never once
## for each frame.
##
##   var view := CreatureView.new()
##   view.show_form(CreatureForm.of(game.world_seed, game.planet, game.species_traits()))
extends Control

const CreaturePainter := preload("res://src/render/creature_painter.gd")

## The share of the control the picture fills, which leaves room for the motion.
const FILL := 0.9
const BREATH_SECONDS := 3.2
const BREATH := 0.015
const WOBBLE_SECONDS := 1.8
const WOBBLE := 0.04
const PULSE_SECONDS := 1.4
const PULSE := 0.12
const PULSE_FADE := 0.25


## One layer of the picture, drawn around its pivot, so it scales from there.
class Layer:
	extends Node2D
	var shapes: RefCounted
	var pivot := Vector2.ZERO
	## How often the layer drew its shapes.
	var draws := 0

	func _draw() -> void:
		draws += 1
		shapes.draw_on(self)


## How bright the core shines: a modulate on each colour channel, 1 for its own colours.
var core_light := 1.0

var _layers: Array[Layer] = []
var _body: Layer
var _core: Layer
var _front: Layer
var _is_drop := false
var _bounds := Rect2()
var _fit_scale := 1.0
var _time := 0.0


func _ready() -> void:
	resized.connect(_fit)
	visibility_changed.connect(_follow_visibility)
	_follow_visibility()


func show_form(form: RefCounted) -> void:
	for layer: Layer in _layers:
		layer.free()
	var picture := CreaturePainter.paint(form)
	_is_drop = form.is_drop
	_layers = [_layer(picture.ground, Vector2.ZERO)]
	_body = _layer(picture.body, picture.body_pivot)
	_core = _layer(picture.core, picture.core_pivot)
	_front = _layer(picture.front, picture.body_pivot)
	_layers.append_array([_body, _core, _front])
	var points := picture.all_points()
	_bounds = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		_bounds = _bounds.expand(point)
	_time = 0.0
	_fit()


## The layers in drawing order, from the ground up.
func layers() -> Array[Layer]:
	return _layers


## Every point the layers draw, where the control shows it now.
func drawn_points() -> PackedVector2Array:
	var found := PackedVector2Array()
	for layer: Layer in _layers:
		found.append_array(layer.transform * layer.shapes.points)
	return found


func _process(delta: float) -> void:
	if _layers.is_empty():
		return
	_time += delta
	_move()


## A hidden view, such as one on a closed sheet, runs no animation.
func _follow_visibility() -> void:
	set_process(is_visible_in_tree())


func _layer(shapes: RefCounted, pivot: Vector2) -> Layer:
	var layer := Layer.new()
	layer.shapes = shapes.moved(-pivot)
	layer.pivot = pivot
	add_child(layer)
	return layer


func _fit() -> void:
	if _layers.is_empty() or _bounds.size.x <= 0.0 or _bounds.size.y <= 0.0:
		return
	_fit_scale = minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * FILL
	var offset := size / 2 - _bounds.get_center() * _fit_scale
	for layer: Layer in _layers:
		layer.position = offset + layer.pivot * _fit_scale
	_move()


func _move() -> void:
	var body_scale := Vector2(1.0, 1.0 + BREATH * sin(TAU * _time / BREATH_SECONDS))
	if _is_drop:
		var wobble := WOBBLE * sin(TAU * _time / WOBBLE_SECONDS)
		body_scale = Vector2(1.0 + wobble, 1.0 - wobble)
	var pulse := sin(TAU * _time / PULSE_SECONDS)
	_layers[0].scale = Vector2.ONE * _fit_scale
	_body.scale = body_scale * _fit_scale
	_front.scale = body_scale * _fit_scale
	_core.scale = Vector2.ONE * (1.0 + PULSE * pulse) * _fit_scale
	var alpha := 1.0 - PULSE_FADE * (1.0 - pulse) / 2.0
	_core.modulate = Color(core_light, core_light, core_light, alpha)
