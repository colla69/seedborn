extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const Phone := preload("res://tests/ui/phone.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const MapGlobe := preload("res://src/game/map_globe.gd")

## Longer than the glide to the nearer side, so it has ended.
const SETTLE_WAIT := 0.4
## More pinch steps out than any zoom range needs.
const PINCH_STEPS := 80


## The player pinches out past the farthest zoom: the globe shows the hex that was in the
## board's center, at the scale the far map has. Halfway through
## the pinch the board shows through; further on it has faded out.
func test_the_globe_grows_out_of_the_far_map() -> void:
	var phone := _open_phone()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var globe: Control = screen.get_node("MapGlobe")
	var middle := board.get_global_rect().get_center()
	var centered := RegionMap.columns * 2 + 3
	board.focus(centered)
	board.zoom_to(0.0, board.size / 2.0)
	_pinch(phone, middle, 0.99)
	assert_true(globe.shown, "the globe shows")
	assert_eq(globe.get_global_rect(), board.get_global_rect(), "the globe takes the board's place")
	assert_eq(
		MapPlane.hex_at(globe.facing_spot()), centered, "the hex in the middle faces the player"
	)
	await Phone.lay_out()
	# The flat map's scale: its width wraps once around the face.
	var flat: float = board.min_radius() * MapPlane.map_width() / TAU
	var share := _face_radius(globe) / flat
	assert_true(absf(share - 1.0) < 0.05, "the face is %.3f of the flat map's scale" % share)

	_pinch(phone, middle, 0.9)
	assert_true(
		board.modulate.a > 0.0 and board.modulate.a < 1.0,
		"halfway the board shows through: %f" % board.modulate.a
	)
	assert_true(globe.modulate.a > 0.0 and globe.modulate.a < 1.0, "and the globe too")
	var halfway := _face_radius(globe)
	_pinch(phone, middle, 0.8)
	assert_eq(board.modulate.a, 0.0, "further on the board has faded out")
	assert_eq(globe.modulate.a, 1.0, "and the globe shows whole")
	assert_true(_face_radius(globe) < halfway, "the globe shrinks with the pinch")
	phone.free()


## Dragged and pinched in, the board comes back north up at the farthest zoom, centered
## on the hex that faced the player.
func test_pinching_in_on_the_globe_brings_the_board_back_on_the_facing_hex() -> void:
	var phone := _open_phone()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var globe: Control = screen.get_node("MapGlobe")
	var middle := board.get_global_rect().get_center()
	board.focus(RegionMap.columns * 2 + 3)
	for step: int in PINCH_STEPS:
		if globe.shown and globe.map_alpha() == 0.0:
			break
		_pinch(phone, middle, 0.9)
	assert_eq(board.modulate.a, 0.0, "the board has faded out")

	# Far enough to turn past a few hexes of the small test map.
	_drag(phone, middle, middle + Vector2(200, 60))
	var facing := MapPlane.hex_at(globe.facing_spot())

	_pinch(phone, middle, 1.1)
	assert_true(globe.shown, "a small pinch in keeps the globe")
	_pinch(phone, middle, 1.5)
	assert_true(not globe.shown, "pinched back to its first size, the board comes back")
	assert_true(not globe.visible, "the globe is hidden")
	assert_eq(board.modulate.a, 1.0, "the board shows whole")
	assert_true(not board.is_flipped(), "north up")
	assert_eq(board.zoom_radius, board.min_radius(), "at the farthest zoom")
	assert_eq(
		board.region_at(board.size / 2.0), facing, "centered on the hex that faced the player"
	)
	phone.free()


## Let go halfway, the globe glides to the nearer side.
func test_letting_go_halfway_glides_to_the_nearer_side() -> void:
	var phone := _open_phone()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var globe: Control = screen.get_node("MapGlobe")
	board.zoom_to(0.0, board.size / 2.0)
	board.zoom_by(0.95, board.size / 2.0)
	board.released.emit()
	await _wait(SETTLE_WAIT)
	assert_true(not globe.shown, "near the map, the map comes back")
	assert_eq(board.modulate.a, 1.0)

	board.zoom_by(0.85, board.size / 2.0)
	board.released.emit()
	await _wait(SETTLE_WAIT)
	assert_true(globe.shown, "near the globe, the globe stays")
	assert_eq(board.modulate.a, 0.0, "and the board fades out")
	phone.free()


## A region chosen in the history while the globe shows brings the board back, on it.
func test_a_region_chosen_over_the_globe_shows_on_the_board() -> void:
	var phone := _open_phone()
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var globe: Control = screen.get_node("MapGlobe")
	var chosen := RegionMap.columns + 5
	globe.show_globe()
	screen.get_node("HistoryPanel").region_chosen.emit(chosen)
	assert_true(not globe.shown, "the board comes back")
	assert_true(not globe.visible, "the globe is hidden")
	assert_eq(board.region_at(board.size / 2.0), chosen, "centered on the chosen region")
	phone.free()


func test_pinching_out_past_the_farthest_zoom_passes_the_rest_on() -> void:
	var board := _sized_board()
	var middle := board.size / 2.0
	var passed: Array[float] = []
	board.pinched_past_far.connect(func(factor: float) -> void: passed.append(factor))
	board.zoom_by(board.min_radius() / board.zoom_radius, middle)
	assert_eq(passed, [] as Array[float], "zooming down to the farthest zoom stays on the map")
	board.zoom_by(0.25, middle)
	assert_eq(board.zoom_radius, board.min_radius())
	assert_eq(passed.size(), 1)
	assert_true(is_equal_approx(passed[0], 0.25), "the whole pinch goes on: %f" % passed[0])
	board.globe_shown = true
	var radius: float = board.zoom_radius
	board.zoom_by(1.5, middle)
	assert_eq(board.zoom_radius, radius, "over the globe the board holds still")
	assert_true(is_equal_approx(passed[1], 1.5), "and passes a pinch in on too")
	board.free()


## Zoomed out from a view flipped past a pole, the globe faces the hex shown there.
func test_the_map_spot_of_a_flipped_view_is_the_hex_shown_there() -> void:
	var board := _sized_board()
	board.focus(3)
	board.pan(Vector2(0, 3.0 * board.zoom_radius))
	assert_true(board.is_flipped(), "flipped past the pole")
	var spot := MapPlane.map_spot(board.view_center())
	assert_eq(MapPlane.hex_at(spot), board.region_at(board.size / 2.0))
	board.free()


func test_show_far_centers_the_spot_north_up_at_the_farthest_zoom() -> void:
	var board := _sized_board()
	board.focus(3)
	board.pan(Vector2(0, 3.0 * board.zoom_radius))
	board.show_far(MapPlane.hex_center(RegionMap.columns + 2))
	assert_true(not board.is_flipped(), "north up")
	assert_eq(board.zoom_radius, board.min_radius())
	assert_eq(board.region_at(board.size / 2.0), RegionMap.columns + 2)
	board.free()


static func _open_phone() -> SubViewport:
	return Phone.open(
		MapScreenScene, func(s: Control) -> void: s.start_with(GameState.new_game(42, true))
	)


## The radius in px of the globe's face on the board: from the camera, the distance
## between the globe's center and a point where its edge touches the line of sight.
static func _face_radius(globe: Control) -> float:
	var camera: Camera3D = globe.find_children("Camera", "Camera3D", true, false)[0]
	var distance := camera.position.z
	var edge := Vector3(sqrt(distance * distance - 1.0) / distance, 0.0, 1.0 / distance)
	return camera.unproject_position(edge).x - camera.unproject_position(Vector3.ZERO).x


func _sized_board() -> Control:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(672, 700)
	return board


## Two fingers on a trackpad, which zoom by factor at once.
static func _pinch(phone: SubViewport, at: Vector2, factor: float) -> void:
	var magnify := InputEventMagnifyGesture.new()
	magnify.factor = factor
	magnify.position = at
	phone.push_input(magnify)


static func _drag(phone: SubViewport, from: Vector2, to: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	press.global_position = from
	phone.push_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.global_position = to
	motion.relative = to - from
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	phone.push_input(motion)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.position = to
	release.global_position = to
	phone.push_input(release)


static func _wait(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(seconds).timeout
