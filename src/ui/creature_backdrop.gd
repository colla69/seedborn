## A CreatureView that fills a screen with one window of the creature's picture, and glides
## from one window to the next. During a glide it only scales and shifts the pictures it
## already has; when the glide ends, it paints one sharp picture of the new window. The
## picture of the whole view lies under the moving one, so no empty edge shows.
##
##   var backdrop := CreatureBackdrop.new()
##   backdrop.show_at(creature, whole, whole, false)
##   backdrop.show_at(creature, close_up, whole, true)
extends "res://src/ui/creature_view.gd"

const GLIDE_SECONDS := 0.42

## The window of the picture shown, in shares of the usual square picture.
var _window := Rect2()
## The window the view shows now, which differs from _window during a glide.
var _at := Rect2()
## The window of the next picture asked for.
var _asked := Rect2()
var _whole := Rect2()
var _under := TextureRect.new()
var _under_window := Rect2()
## The creature with its window last asked to paint, and the hash of the whole one under.
var _seen: Dictionary = {}
var _under_key := 0
var _under_asked := 0
var _glide: Tween
var _glides := 0


func _ready() -> void:
	breath_only_grows = true
	_under.name = "Under"
	_under.stretch_mode = TextureRect.STRETCH_SCALE
	_under.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_under.visible = false
	add_child(_under)
	super()
	resized.connect(_follow_size)
	_follow_size()


## Shows creature through window, a Rect2 in shares of the usual square picture as wide and
## high as the view. whole is the widest window the view can show, whose picture lies under
## a glide. With glide, the view moves to window first when it shows another window now.
func show_at(creature: Dictionary, window: Rect2, whole: Rect2, glide: bool) -> void:
	_whole = whole
	var seen := creature.duplicate()
	seen["window"] = window
	if glide and _showing_picture() and window != _at:
		_glide_to(window, seen)
		return
	_stop_glide()
	_at = window
	_place()
	_paint(seen)


## Moves the view to window at once and paints nothing: it only scales and shifts the
## pictures it has, as a glide does, such as while a finger drags the zoom bar. under is the
## window of the picture under them. show_at() then paints the sharp picture.
func move_to(window: Rect2, under: Rect2) -> void:
	_stop_glide()
	_whole = under
	_at = window
	_place()


## Whether the view is moving between two windows.
func is_gliding() -> bool:
	return _glide != null and _glide.is_running()


## The window the view shows now.
func shown_window() -> Rect2:
	return _at


func _glide_to(window: Rect2, seen: Dictionary) -> void:
	_stop_glide()
	_glides += 1
	var from := _at
	_glide = create_tween()
	_glide.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_glide.tween_method(_glide_step.bind(from, window), 0.0, 1.0, GLIDE_SECONDS)
	_glide.finished.connect(_end_glide.bind(_glides, seen))


func _glide_step(share: float, from: Rect2, to: Rect2) -> void:
	_at = Rect2(from.position.lerp(to.position, share), from.size.lerp(to.size, share))
	_place()


func _end_glide(glide: int, seen: Dictionary) -> void:
	if glide != _glides:
		return
	_paint(seen)


func _stop_glide() -> void:
	if _glide != null:
		_glide.kill()
		_glide = null


func _paint(seen: Dictionary) -> void:
	_asked = seen["window"]
	_seen = seen
	show_creature(seen)


func _show_picture(picture: Texture2D) -> void:
	var first := _picture == null
	super(picture)
	if first:
		_picture.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_window = _asked
	if _asked == _whole:
		_show_under(picture, _seen.hash())
	else:
		_paint_under()
	_place()


## Paints the whole animal of the creature shown for under the next glide, when the picture
## under is of another creature, or missing. It draws apart from show_creature(), so the
## picture shown stays.
func _paint_under() -> void:
	var whole := _seen.duplicate()
	whole["window"] = _whole
	var key := whole.hash()
	if key == _under_key or key == _under_asked:
		return
	_under_asked = key
	var picture: Texture2D = await drawer.call(_draw_host(), whole, picture_side)
	if picture != null and key == _under_asked:
		_show_under(picture, key)
		_place()


func _show_under(picture: Texture2D, key: int) -> void:
	_under.texture = picture
	_under_window = _whole
	_under.visible = true
	_under_key = key


## Puts the picture and the one under it where their windows lie in the window shown now.
func _place() -> void:
	if _at.size.x <= 0.0:
		return
	var k := size.x / _at.size.x
	if _picture != null:
		_picture.position = (_window.position - _at.position) * k
		_picture.size = _window.size * k
	_under.position = (_under_window.position - _at.position) * k
	_under.size = _under_window.size * k


func _follow_size() -> void:
	picture_side = maxi(roundi(size.x), 1)
	_place()
