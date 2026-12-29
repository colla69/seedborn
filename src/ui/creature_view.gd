## The new creature of a group, fitted into the control and centred. The creature breathes
## slightly and its light pulses. The motion only scales and fades the finished picture: the
## picture draws once for each creature, never once for each frame.
##
##   var view := CreatureView.new()
##   view.show_creature(GroupCreature.of(game, GroupCreature.shown_biome(game)))
extends Control

const CreatureVolume := preload("res://src/render/creature_volume.gd")

## How many pictures of show_creature() the view keeps.
const CACHED := 8

const BREATH_SECONDS := 3.2
const BREATH := 0.015
const PULSE_SECONDS := 1.4
## How much the light of a finished picture dims at the low of its pulse.
const PICTURE_PULSE := 0.04

## How bright the creature shines: a modulate on each colour channel, 1 for its own colours.
var core_light := 1.0
## Draws a creature of show_creature() into a picture; a test can count the draws.
var drawer: Callable = CreatureVolume.draw
## The side of a picture of show_creature() in pixels, such as more for a view that zooms.
var picture_side := CreatureVolume.SIZE.x
## Whether the breath only grows the picture, from 1 to 1 + 2 · BREATH, and never shrinks
## it below its size: for a picture that fills the screen, where a shrink shows an edge.
var breath_only_grows := false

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


## Shows the new creature of a game, from CreatureBuild.build(). The shader draws each
## creature once: the view keeps the last CACHED pictures, and the breathing and the pulse
## only scale and fade the finished picture.
func show_creature(creature: Dictionary) -> void:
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


## Draws creature and shows it, without keeping the picture: for a view that changes often,
## such as a creature the full view turned. Gives whether it shows, and not a newer one.
func show_once(creature: Dictionary) -> bool:
	_shown += 1
	var shown := _shown
	var picture: Texture2D = await drawer.call(_draw_host(), creature, picture_side)
	if picture == null or shown != _shown:
		return false
	_show_picture(picture)
	return true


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


func _process(delta: float) -> void:
	_time += delta
	if _showing_picture():
		_move_picture()


func _showing_picture() -> bool:
	return _picture != null and _picture.visible


## The picture breathes from its foot and its light pulses softly.
func _move_picture() -> void:
	_picture.pivot_offset = Vector2(size.x / 2, size.y)
	_picture.scale = Vector2(1.0, 1.0 + breath_at(_time))
	var pulse := sin(TAU * _time / PULSE_SECONDS)
	var light := (1.0 - PICTURE_PULSE * (1.0 - pulse) / 2.0) * core_light
	_picture.modulate = Color(light, light, light)


## How much the breath stretches the picture at time seconds, on top of 1.
func breath_at(time: float) -> float:
	var wave := sin(TAU * time / BREATH_SECONDS)
	return BREATH * (1.0 + wave) if breath_only_grows else BREATH * wave


## A hidden view, such as one on a closed sheet, runs no animation.
func _follow_visibility() -> void:
	set_process(is_visible_in_tree())


func _fit() -> void:
	if _showing_picture():
		_move_picture()
