## The creature of a form on its hex of ground, fitted into the control and centred. The
## drop wobbles, its core pulses and the creature breathes slightly. The motion only moves,
## scales and fades the layers: each layer draws its shapes once for each form, never once
## for each frame.
##
##   var view := CreatureView.new()
##   view.show_form(CreatureForm.of(game.world_seed, game.planet, game.species_traits()))
##   # In a game on the three trees:
##   view.show_creature(GroupCreature.of(game, GroupCreature.shown_biome(game)))
extends Control

const CreaturePainter := preload("res://src/render/creature_painter.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")

## How many pictures of show_creature() the view keeps.
const CACHED := 8

## The share of the control the picture fills, which leaves room for the motion.
const FILL := 0.9
const BREATH_SECONDS := 3.2
const BREATH := 0.015
const WOBBLE_SECONDS := 1.8
const WOBBLE := 0.04
const PULSE_SECONDS := 1.4
const PULSE := 0.12
const PULSE_FADE := 0.25
## How much the light of a finished picture dims at the low of its pulse.
const PICTURE_PULSE := 0.04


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
## A picture of show_creature() shines with it as a whole.
var core_light := 1.0
## Draws a creature of show_creature() into a picture; a test can count the draws.
var drawer: Callable = CreatureVolume.draw
## The side of a picture of show_creature() in pixels, such as more for a view that zooms.
var picture_side := CreatureVolume.SIZE.x

var _layers: Array[Layer] = []
var _body: Layer
var _core: Layer
var _front: Layer
var _is_drop := false
var _bounds := Rect2()
var _fit_scale := 1.0
var _time := 0.0
var _picture: TextureRect
var _cache: Dictionary = {}
var _cache_order: Array[int] = []
## Counts the creatures asked for, so a slow draw cannot replace a newer one.
var _shown := 0


func _ready() -> void:
	resized.connect(_fit)
	visibility_changed.connect(_follow_visibility)
	_follow_visibility()


## Shows the new creature of a game with three trees, from CreatureBuild.build(). The
## shader draws each creature once: the view keeps the last CACHED pictures, and the
## breathing and the pulse only scale and fade the finished picture.
func show_creature(creature: Dictionary) -> void:
	_clear_layers()
	_shown += 1
	var shown := _shown
	var key := creature.hash()
	var picture: Texture2D = _cache.get(key)
	if picture == null:
		picture = await drawer.call(_draw_host(), creature, picture_side)
		if picture == null or shown != _shown:
			return
		_cache[key] = picture
	# The picture shown longest ago leaves the cache first.
	_cache_order.erase(key)
	_cache_order.append(key)
	if _cache_order.size() > CACHED:
		_cache.erase(_cache_order.pop_front())
	_show_picture(picture)


## Whether show_creature() keeps a picture of creature, so it shows without a draw.
func has_picture_of(creature: Dictionary) -> bool:
	return _cache.has(creature.hash())


## The drawing's viewport lives in the root of the tree, not in the view: a view freed while
## a picture is drawn leaves the viewport alone, and the draw ends in a node that still exists.
func _draw_host() -> Node:
	return get_tree().root if is_inside_tree() else self


func _show_picture(picture: Texture2D) -> void:
	if _picture == null:
		_picture = TextureRect.new()
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(_picture)
	_picture.texture = picture
	_picture.visible = true
	_time = 0.0
	_fit()


## The picture that show_creature() shows, or null.
func shown_picture() -> TextureRect:
	return _picture


func show_form(form: RefCounted) -> void:
	_clear_layers()
	_shown += 1
	if _picture != null:
		_picture.visible = false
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
	_time += delta
	if not _layers.is_empty():
		_move()
	elif _showing_picture():
		_move_picture()


func _clear_layers() -> void:
	for layer: Layer in _layers:
		layer.free()
	_layers.clear()


func _showing_picture() -> bool:
	return _picture != null and _picture.visible


## The picture breathes from its foot and its light pulses softly.
func _move_picture() -> void:
	_picture.pivot_offset = Vector2(size.x / 2, size.y)
	_picture.scale = Vector2(1.0, 1.0 + BREATH * sin(TAU * _time / BREATH_SECONDS))
	var pulse := sin(TAU * _time / PULSE_SECONDS)
	var light := (1.0 - PICTURE_PULSE * (1.0 - pulse) / 2.0) * core_light
	_picture.modulate = Color(light, light, light)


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
	if _showing_picture():
		_move_picture()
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
