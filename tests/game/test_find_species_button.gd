extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const MapPlane := preload("res://src/game/map_plane.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const Phone := preload("res://tests/ui/phone.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")

## Longer than the glide, so it has ended.
const GLIDE_WAIT := 0.6


func test_home_is_the_region_with_the_most_and_the_lowest_id_on_a_tie() -> void:
	assert_eq(FindSpeciesButton.home_of({7: 40, 3: 90, 9: 90, 1: 10}), 3)
	assert_eq(FindSpeciesButton.home_of({5: 0}), -1, "nobody lives there")
	assert_eq(FindSpeciesButton.home_of({}), -1, "died out")


## Panned far away and zoomed out, a press glides the board back north up onto the home
## region, close enough for the numbers, and leaves the selection alone.
func test_a_press_glides_the_board_to_the_species() -> void:
	var game := GameState.new_game(42, true)
	var phone: SubViewport = await _open(game)
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	var home := FindSpeciesButton.home_of(game.populations)
	board.zoom_to(board.min_radius(), board.size / 2.0)
	var far: float = board.zoom_radius
	board.pan(Vector2(board.size.x * 0.4, -3.0 * board.size.y))
	assert_true(board.region_at(board.size / 2.0) != home, "the home region is out of the middle")
	var selected: int = board.selected
	var button: Button = board.get_node("FindSpeciesButton")
	assert_true(button.visible, "the button shows while the species lives")
	button.pressed.emit()
	await _wait(GLIDE_WAIT)
	assert_eq(board.region_at(board.clear_middle()), home, "centered in the clear area")
	assert_true(board.clear_area.has_point(board.center_of(home)), "the hex lies in it")
	assert_true(not board.is_flipped(), "north up")
	assert_eq(
		board.zoom_radius,
		minf(maxf(far, HexBoard.DETAIL_RADIUS * 1.5), HexBoard.ZOOM_MAX_RADIUS),
		"close enough for the numbers"
	)
	assert_true(board.detailed(), "the numbers show")
	assert_eq(board.selected, selected, "the selection stays")
	phone.free()


## Far out, the find zooms in to DETAIL_RADIUS * 1.5. Out of the tree it jumps at once.
func test_from_far_out_the_find_zooms_in_until_the_numbers_show() -> void:
	# On the game's map: the small test map fills a tall board only close in.
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(300, 700)
	var home := RegionMap.columns + 4
	board.show_populations({2: 5, home: 9}, false)
	board.focus(RegionMap.columns * 3)
	board.zoom_to(0.0, board.size / 2.0)
	assert_true(board.zoom_radius < HexBoard.DETAIL_RADIUS, "far out")
	board.find_species()
	assert_eq(board.zoom_radius, HexBoard.DETAIL_RADIUS * 1.5)
	assert_eq(board.region_at(board.size / 2.0), home)
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	board.free()


## The roll after a flick pans, and a pan stops the glide: find_species() stops the roll.
func test_a_find_during_a_roll_ends_with_the_home_region_in_the_middle() -> void:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(300, 700)
	var home := RegionMap.columns + 4
	board.show_populations({2: 5, home: 9}, false)
	_flick(board)
	board.find_species()
	for frame: int in 60:
		board._process(1.0 / 60.0)
	assert_eq(board.region_at(board.size / 2.0), home)
	board.free()


## A finger drags 50 px a frame for six frames and lifts while it moves.
func _flick(board: Control) -> void:
	var at := Vector2(150, 350)
	var press := InputEventScreenTouch.new()
	press.position = at
	press.pressed = true
	board._gui_input(press)
	for frame: int in 6:
		var drag := InputEventScreenDrag.new()
		at += Vector2(50, 0)
		drag.position = at
		drag.relative = Vector2(50, 0)
		board._gui_input(drag)
		board._process(1.0 / 60.0)
	var lift := InputEventScreenTouch.new()
	lift.position = at
	board._gui_input(lift)


func test_a_drag_during_the_glide_stops_it_where_it_is() -> void:
	var phone: SubViewport = await _open(GameState.new_game(42, true))
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	board.pan(Vector2(0, -3.0 * board.size.y))
	board.get_node("FindSpeciesButton").pressed.emit()
	await _wait(0.1)
	board.pan(Vector2(5, 0))
	var stopped: Vector2 = board.view_center()
	await _wait(GLIDE_WAIT)
	assert_eq(board.view_center(), stopped, "the view stays where the drag left it")
	phone.free()


## From the ball rolled up upside down, past a pole, a press brings the home region to the
## middle, north up.
func test_on_the_upside_down_ball_a_press_brings_the_home_region_north_up() -> void:
	# On the game's map: the small test map is too small to roll up.
	RegionMap.use_size(RegionMap.COLUMNS, RegionMap.ROWS)
	var game := GameState.new_game(42, true)
	var phone: SubViewport = await _open(game)
	var board: Control = Phone.screen_of(phone).get_node("%Board")
	var home := FindSpeciesButton.home_of(game.populations)
	board.zoom_to(board.min_radius() * 2.0, board.size / 2.0)
	var past_pole: float = board.view_center().y - MapPlane.POLE_Y + 3.0
	board.pan(Vector2(board.size.x * 0.4, past_pole * board.zoom_radius))
	board.zoom_to(board.min_radius(), board.size / 2.0)
	assert_true(board.is_flipped(), "upside down")
	assert_eq(board.bend(), 1.0, "rolled up")
	assert_true(board.region_at(board.size / 2.0) != home, "the home region is out of the middle")
	board.get_node("FindSpeciesButton").pressed.emit()
	await _wait(GLIDE_WAIT)
	assert_eq(board.region_at(board.clear_middle()), home, "centered in the clear area")
	assert_true(not board.is_flipped(), "north up")
	RegionMap.use_size(RegionMap.TEST_COLUMNS, RegionMap.TEST_ROWS)
	phone.free()


func test_the_button_hides_once_the_species_has_died_out() -> void:
	var phone: SubViewport = await _open(GameState.new_game(42, true))
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	board.show_populations({}, false)
	assert_true(not board.get_node("FindSpeciesButton").visible, "hidden on the board")
	phone.free()


## Panned past the pole, the map is upside down, and a press turns it north up again: the
## compass that did that is gone (#513).
func test_the_find_button_turns_an_upside_down_map_north_up() -> void:
	var map := RegionMap.new()
	for id: int in RegionMap.columns * RegionMap.rows:
		map.regions.append({"id": id, "biome": "ocean"})
	var board: Control = HexBoard.new()
	board.setup(map, 42)
	board.size = Vector2(672, 700)
	board.show_populations({2: 500}, false)
	board.focus(2)
	board.pan(Vector2(0, 3.0 * board.zoom_radius))
	assert_true(board.is_flipped(), "flipped past the pole")
	board.get_node("FindSpeciesButton").pressed.emit()
	assert_true(not board.is_flipped(), "north up again")
	assert_eq(board.region_at(board.clear_middle()), 2, "on the species")
	board.free()


## The map screen on game, with its first choice answered: the button hides while a choice
## waits.
func _open(game: RefCounted) -> SubViewport:
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	var screen := Phone.screen_of(phone)
	if screen.get_node("%ChoiceCard").visible:
		screen.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	return phone


func test_the_button_hides_while_a_choice_waits() -> void:
	var game := ChoiceGame.new_game()
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var button: Button = screen.get_node("%Board/FindSpeciesButton")
	assert_true(screen.get_node("%ChoiceCard").visible, "the game opens on a choice")
	assert_true(not button.visible, "hidden under the card's turn")
	screen.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	assert_true(button.visible, "back once it is answered")
	var spot: Rect2 = screen.get_node("%FindSpot").get_global_rect()
	assert_eq(button.get_global_rect(), spot, "in the corner above the speed row")
	var speeds: Rect2 = screen.get_node("%BottomBar").get_global_rect()
	assert_true(button.get_global_rect().end.y <= speeds.position.y, "directly above the speed row")
	phone.free()


static func _wait(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(seconds).timeout
