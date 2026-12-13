extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MapPlane := preload("res://src/game/map_plane.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const Phone := preload("res://tests/ui/phone.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

## Longer than the cross-fade, so it has ended.
const FADE_WAIT := 0.5
## More wheel steps out than any zoom range needs.
const WHEEL_STEPS := 80


## The player wheels out past the farthest zoom: the globe shows the hex that was in the
## board's center. Dragged and pinched in, the board comes back north up at the farthest
## zoom, centered on the hex that faced the player.
func test_zooming_out_into_the_globe_and_back_keeps_the_hex_in_the_middle() -> void:
	var phone := Phone.open(
		MapScreenScene, func(s: Control) -> void: s.start_with(GameState.new_game(42, true))
	)
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var globe: Control = screen.get_node("MapGlobe")
	var middle := board.get_global_rect().get_center()
	var centered := RegionMap.columns * 2 + 3
	board.focus(centered)
	for step: int in WHEEL_STEPS:
		if globe.shown:
			break
		_wheel_down(phone, middle)
	assert_true(globe.shown, "the globe shows")
	await _wait(FADE_WAIT)
	assert_true(globe.visible, "the globe is visible")
	assert_eq(board.modulate.a, 0.0, "the board has faded out")
	assert_eq(globe.get_global_rect(), board.get_global_rect(), "the globe takes the board's place")
	assert_eq(
		MapPlane.hex_at(globe.facing_spot()), centered, "the hex in the middle faces the player"
	)

	# Far enough to turn past a few hexes of the small test map.
	_drag(phone, middle, middle + Vector2(200, 60))
	var facing := MapPlane.hex_at(globe.facing_spot())
	assert_true(facing >= 0 and facing != centered, "the drag spun the globe to hex %d" % facing)

	var magnify := InputEventMagnifyGesture.new()
	magnify.factor = 1.5
	magnify.position = middle
	phone.push_input(magnify)
	assert_true(not globe.shown, "pinching in brings the board back")
	await _wait(FADE_WAIT)
	assert_true(not globe.visible, "the globe is hidden")
	assert_eq(board.modulate.a, 1.0, "the board has faded in")
	assert_true(not board.is_flipped(), "north up")
	assert_eq(board.zoom_radius, board.min_radius(), "at the farthest zoom")
	assert_eq(
		board.region_at(board.size / 2.0), facing, "centered on the hex that faced the player"
	)
	phone.free()


## A region chosen in the history while the globe shows brings the board back, on it.
func test_a_region_chosen_over_the_globe_shows_on_the_board() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var globe: Control = screen.get_node("MapGlobe")
	var chosen := RegionMap.columns + 5
	globe.show_globe()
	screen.get_node("HistoryPanel").region_chosen.emit(chosen)
	assert_true(not globe.shown, "the board comes back")
	assert_eq(board.region_at(board.size / 2.0), chosen, "centered on the chosen region")
	await _wait(FADE_WAIT)
	assert_true(not globe.visible, "the globe is hidden")
	phone.free()


func test_pinching_out_past_the_farthest_zoom_asks_for_the_globe_once() -> void:
	var board := _sized_board()
	var middle := board.size / 2.0
	var asked: Array[int] = [0]
	board.pinched_past_far.connect(func() -> void: asked[0] += 1)
	board.zoom_by(0.01, middle)
	assert_eq(asked[0], 0, "zooming down to the farthest zoom stays on the map")
	board.zoom_by(0.85, middle)
	board.zoom_by(1.01, middle)
	board.zoom_by(0.5, middle)
	board.zoom_by(0.85, middle)
	assert_eq(asked[0], 0, "a pinch in between starts the count again")
	board.zoom_by(0.9, middle)
	assert_eq(asked[0], 1, "past PINCH_TO_GLOBE the globe is asked for")
	board.zoom_by(0.85, middle)
	assert_eq(asked[0], 1, "and the count starts again")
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


func _sized_board() -> Control:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(672, 700)
	return board


## One step of the wheel, as a mouse sends it: a press and a release. Without the release
## the viewport holds the mouse on the board.
static func _wheel_down(phone: SubViewport, at: Vector2) -> void:
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = at
	wheel.global_position = at
	phone.push_input(wheel)
	var release := wheel.duplicate() as InputEventMouseButton
	release.pressed = false
	phone.push_input(release)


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
