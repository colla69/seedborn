## The globe the map board turns into when the player pinches out past its farthest zoom.
## It lies over the board, in the board's place, and the two cross-fade. The globe faces
## the player with the spot that was in the board's center. One finger, or the mouse, spins
## it. Pinching in brings the board back at its farthest zoom, north up, centered on the
## spot facing the player. A tap does nothing. The globe holds still between drags.
##
##   var globe := MapGlobe.new(board, game)
##   board.add_sibling(globe)
##   globe.opened.connect(_close_menu)
extends Control

## The globe started to fade in over the board.
signal opened

const MapGestures := preload("res://src/game/map_gestures.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const GlobeFacing := preload("res://src/render/globe_facing.gd")
const PlanetGlobeScene := preload("res://src/render/planet_globe.tscn")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

## Seconds the board and the globe take to cross-fade into each other.
const FADE_SECONDS := 0.3
## Radians the globe turns per px of drag, as on the globe page.
const TURN_PER_PIXEL := 0.01
## How much the player pinches in on the globe, as a zoom factor, before the map comes back.
const PINCH_TO_MAP := 1.25

## True from the moment the globe starts to fade in until the board starts to come back.
var shown := false
## The globe's turn: Vector2(yaw, pitch), as GlobeFacing reads it.
var turn := Vector2.ZERO
var _board: Control
var _game: RefCounted
## How far the player has pinched in since the globe showed. Pinching out does nothing.
var _pinch := 1.0
var _fade: Tween
var _gestures := MapGestures.new()
var _globe: Node3D = PlanetGlobeScene.instantiate()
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
	viewport.add_child(_globe)
	view.add_child(viewport)
	add_child(view)
	var board_find: Button = board.get_node("FindSpeciesButton")
	_find_species.place_under_compass(HexBoard.COMPASS_GAP)
	_find_species.visible = board_find.visible
	board_find.visibility_changed.connect(
		func() -> void: _find_species.visible = board_find.visible
	)
	_find_species.pressed.connect(find_species)
	add_child(_find_species)
	_gestures.panned.connect(_spin)
	_gestures.zoomed.connect(_on_zoomed)
	board.pinched_past_far.connect(show_globe)
	board.item_rect_changed.connect(_cover_board)


func _ready() -> void:
	_cover_board()


## Cross-fades the board into the globe, coloured from the game's map as it is now.
func show_globe() -> void:
	if shown:
		return
	shown = true
	_pinch = 1.0
	_stop_turning()
	_globe.show_planet(_game.planet, _game.world_seed, _game.region_map, _game.populations.keys())
	_face(GlobeFacing.turn_toward(MapPlane.map_spot(_board.view_center())))
	modulate.a = 0.0
	show()
	_cross_fade(_board, self)
	opened.emit()


## Cross-fades the globe back into the board.
func show_board() -> void:
	if not shown:
		return
	shown = false
	_stop_turning()
	_board.show_far(facing_spot())
	_cross_fade(self, _board).chain().tween_callback(hide)


## The point of the map, in hex radii, that faces the player.
func facing_spot() -> Vector2:
	return GlobeFacing.spot_facing(turn)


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
	_pinch = maxf(_pinch * factor, 1.0)
	if _pinch >= PINCH_TO_MAP:
		show_board()


func _face(turn_to: Vector2) -> void:
	turn = turn_to
	_globe.face(turn)


func _cross_fade(from: CanvasItem, to: CanvasItem) -> Tween:
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel()
	_fade.tween_property(from, "modulate:a", 0.0, FADE_SECONDS)
	_fade.tween_property(to, "modulate:a", 1.0, FADE_SECONDS)
	return _fade


func _cover_board() -> void:
	if not is_inside_tree():
		return
	global_position = _board.global_position
	size = _board.size
