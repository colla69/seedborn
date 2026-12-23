## The globe the map board turns into when the player pinches out past its farthest zoom.
## It lies over the board, in the board's place. It grows out of the map: it first shows
## facing the spot in the board's center, at the size where its face covers the board's
## width as the far map does. From there its size follows the pinch, and the board fades
## out as the globe shrinks, by the pinch, not by a timer. Pinching in goes back the same
## way: once the globe has grown back to its first size, the board shows at its farthest
## zoom, north up, centered on the spot facing the player. Let go halfway, the globe
## glides to the nearer side. One finger, or the mouse, spins it. A tap does nothing. The
## globe holds still between drags.
##
##   var globe := MapGlobe.new(board, game)
##   board.add_sibling(globe)
##   globe.opened.connect(_close_menu)
extends Control

## The globe started to show over the board.
signal opened

const MapGestures := preload("res://src/game/map_gestures.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const GlobeFacing := preload("res://src/render/globe_facing.gd")
const PlanetGlobeScene := preload("res://src/render/planet_globe.tscn")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")

## Radians the globe turns per px of drag, as on the globe page.
const TURN_PER_PIXEL := 0.01
## The globe's size, as a share of its first size, where the board has faded out fully.
const MAP_GONE := 0.8
## The smallest the globe gets, as a share of its first size.
const SMALLEST := 0.5
## Seconds the globe takes to glide to the nearer side when the player lets go halfway.
const SETTLE_SECONDS := 0.2

## True while the globe shows, even in part, over the board.
var shown := false
## The globe's turn: Vector2(yaw, pitch), as GlobeFacing reads it.
var turn := Vector2.ZERO
## The globe's size, as a share of start_radius(): from SMALLEST to 1.
var size_share := 1.0
var _board: Control
var _game: RefCounted
var _settle: Tween
var _gestures := MapGestures.new()
var _globe: Node3D = PlanetGlobeScene.instantiate()
var _camera: Camera3D
## The board's find-species button, which the globe covers: this one stands in its place.
var _find_species: Button = FindSpeciesButton.new()
## The turn find_species() starts. A drag stops it where it is.
var _turning: Tween


func _init(board: Control, game: RefCounted) -> void:
	_board = board
	_game = game
	name = "MapGlobe"
	visible = false
	var view := SubViewportContainer.new()
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	viewport.handle_input_locally = false
	# Hidden, as it is while the board shows, the globe costs nothing to draw.
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	_globe.spins = false
	_camera = _globe.get_node("Camera")
	viewport.add_child(_globe)
	view.add_child(viewport)
	add_child(view)
	var board_find: Button = board.get_node("FindSpeciesButton")
	_find_species.visible = board_find.visible
	board_find.visibility_changed.connect(
		func() -> void: _find_species.visible = board_find.visible
	)
	# The globe lies in the board's place, so its button takes the place of the board's.
	board_find.item_rect_changed.connect(
		func() -> void: _find_species.position = board_find.position
	)
	_find_species.pressed.connect(find_species)
	add_child(_find_species)
	_gestures.panned.connect(_spin)
	_gestures.zoomed.connect(_on_zoomed)
	_gestures.released.connect(_settle_to_nearer_side)
	board.pinched_past_far.connect(_on_zoomed.bind(Vector2.ZERO))
	board.released.connect(_settle_to_nearer_side)
	board.item_rect_changed.connect(_cover_board)


func _ready() -> void:
	_cover_board()


func _process(delta: float) -> void:
	_gestures.advance(delta)


## Shows the globe whole, with the board faded out.
func show_globe() -> void:
	_set_size_share(MAP_GONE)


## Hides the globe at once and shows the board at its farthest zoom, centered on the spot
## facing the player.
func show_board() -> void:
	if not shown:
		return
	_stop_settling()
	_stop_turning()
	shown = false
	_board.globe_shown = false
	size_share = 1.0
	_board.show_far(facing_spot())
	_board.modulate.a = 1.0
	hide()


## The point of the map, in hex radii, that faces the player.
func facing_spot() -> Vector2:
	return GlobeFacing.spot_facing(turn)


## The radius in px of the globe's face when it first shows: the scale the flat map has at
## the board's farthest zoom, where the map's width wraps once around the globe.
func start_radius() -> float:
	return _board.min_radius() * MapPlane.map_width() / TAU


## From 0 to 1, how strongly the board shows through at the globe's size: 1 at the first
## size, 0 from MAP_GONE down.
func map_alpha() -> float:
	return clampf((size_share - MAP_GONE) / (1.0 - MAP_GONE), 0.0, 1.0)


## Turns the globe, in FindSpeciesButton.GLIDE_SECONDS, so the region where most of the
## species lives faces the player.
func find_species() -> void:
	var home := FindSpeciesButton.home_of(_game.populations)
	if home < 0:
		return
	var end := GlobeFacing.turn_toward(MapPlane.hex_center(home))
	_stop_turning()
	if not is_inside_tree():
		_face(end)
		return
	_turning = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_turning.tween_method(_turn_step.bind(turn, end), 0.0, 1.0, FindSpeciesButton.GLIDE_SECONDS)


func _gui_input(event: InputEvent) -> void:
	if _gestures.handle(event):
		accept_event()


## One step of find_species(): done, from 0 to 1, of the way from the turn start to end, the
## short way around.
func _turn_step(done: float, start: Vector2, end: Vector2) -> void:
	_face(Vector2(wrapf(lerp_angle(start.x, end.x, done), -PI, PI), lerpf(start.y, end.y, done)))


func _stop_turning() -> void:
	if _turning != null:
		_turning.kill()
		_turning = null


func _spin(shift: Vector2) -> void:
	_stop_turning()
	_face(GlobeFacing.dragged(turn, shift.x * TURN_PER_PIXEL, shift.y * TURN_PER_PIXEL))


func _on_zoomed(factor: float, _at: Vector2) -> void:
	_stop_settling()
	_set_size_share(size_share * factor)


## Shows the globe at share of its first size, opening it first if the board showed. At
## its first size or bigger, the board comes back.
func _set_size_share(share: float) -> void:
	if share >= 1.0:
		show_board()
		return
	if not shown:
		_open()
	size_share = maxf(share, SMALLEST)
	_place_camera(start_radius() * size_share)
	var alpha := map_alpha()
	_board.modulate.a = alpha
	modulate.a = 1.0 - alpha


func _open() -> void:
	shown = true
	_stop_turning()
	_board.globe_shown = true
	_globe.show_planet(_game.planet, _game.world_seed, _game.region_map, _game.populations.keys())
	_face(GlobeFacing.turn_toward(MapPlane.map_spot(_board.view_center())))
	show()
	opened.emit()


## Moves the camera so the globe's face, a sphere of radius 1, is radius px on the view.
## The camera's field of view spans the view's shorter side, as PlanetGlobe sets it.
func _place_camera(radius: float) -> void:
	var span := minf(size.x, size.y)
	if radius <= 0.0 or span <= 0.0:
		return
	var reach := span / (2.0 * radius * tan(deg_to_rad(_camera.fov) / 2.0))
	_camera.position.z = sqrt(1.0 + reach * reach)


## Let go between the two sides, the globe glides to the nearer one.
func _settle_to_nearer_side() -> void:
	var alpha := map_alpha()
	if not shown or alpha <= 0.0:
		return
	var target := 1.0 if alpha >= 0.5 else MAP_GONE
	_stop_settling()
	_settle = create_tween()
	_settle.tween_method(_set_size_share, size_share, target, SETTLE_SECONDS)


func _stop_settling() -> void:
	if _settle != null:
		_settle.kill()
		_settle = null


func _face(turn_to: Vector2) -> void:
	turn = turn_to
	_globe.face(turn)


func _cover_board() -> void:
	if not is_inside_tree():
		return
	global_position = _board.global_position
	size = _board.size
	if shown:
		_set_size_share(size_share)
