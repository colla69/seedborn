## The creature over the whole screen: its turn by drag and twist, its zoom by pinch, wheel
## and double tap, its limits, its drawing, and each way to close it.
extends "res://tests/test_case.gd"

const CreatureFullView := preload("res://src/ui/creature_full_view.gd")
const GameState := preload("res://src/game/game_state.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const Phone := preload("res://tests/ui/phone.gd")

const SCREEN := Vector2(Phone.SIZE)
const FINGER := 1874
## Off the middle sideways, so a zoom around it shows whether it holds that point. At the
## middle's height, since a picture lower than the screen must stay inside it, and a zoom
## around a point higher or lower would push it against the edge.
const POINT := Vector2(420, 640)

## How often the fake drawer drew a picture, how large, and with which turn.
var _drawn := 0
var _sides: Array[int] = []
var _drawn_turns: Array[Basis] = []


func test_it_opens_at_zoom_1_with_the_creature_as_wide_as_the_screen_and_centred() -> void:
	var phone := await _open()
	var view := _view(phone)
	assert_eq(view.get_global_rect(), Rect2(Vector2.ZERO, SCREEN), "fills the screen")
	assert_eq(view.zoom(), 1.0)
	assert_eq(
		view.picture_rect(), Rect2(Vector2(0, (SCREEN.y - SCREEN.x) / 2), Vector2.ONE * SCREEN.x)
	)
	var ground: ColorRect = view.get_node("Ground")
	assert_eq(ground.color, PlanetPalette.current()["background"], "the planet's dark ground")
	var close: Control = view.get_node("CreatureCloseButton")
	var x := close.get_global_rect()
	assert_true(x.end.x <= SCREEN.x and x.position.y >= 0.0, "the X on the screen")
	assert_true(x.position.x > SCREEN.x / 2 and x.end.y < SCREEN.y / 4, "the X at the top right")
	phone.free()


func test_the_wheel_zooms_around_the_pointer() -> void:
	var phone := await _open()
	var view := _view(phone)
	var held := _under(view, POINT)
	for step: int in 3:
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		wheel.factor = 1.0
		wheel.position = POINT
		wheel.global_position = POINT
		phone.push_input(wheel, true)
	await _wait(0.3)
	assert_true(view.zoom() > 1.0, "zoomed in: %f" % view.zoom())
	_assert_near(_under(view, POINT), held, "the point under the pointer stays")
	phone.free()


func test_two_fingers_zoom_around_the_point_between_them() -> void:
	var phone := await _open()
	var view := _view(phone)
	var held := _under(view, POINT)
	var gap := Vector2(60, 0)
	_touch(phone, FINGER, POINT - gap, true)
	_touch(phone, FINGER + 1, POINT + gap, true)
	for step: int in range(1, 6):
		_finger_to(phone, FINGER, POINT - gap * (1 + step * 0.2))
		_finger_to(phone, FINGER + 1, POINT + gap * (1 + step * 0.2))
		await phone.get_tree().process_frame
	_touch(phone, FINGER, POINT - gap * 2, false)
	_touch(phone, FINGER + 1, POINT + gap * 2, false)
	assert_true(view.zoom() > 1.5, "zoomed in: %f" % view.zoom())
	_assert_near(_under(view, POINT), held, "the point between the fingers stays")
	phone.free()


func test_a_double_tap_zooms_to_its_point_and_back_and_a_single_tap_does_nothing() -> void:
	var phone := await _open()
	var view := _view(phone)
	var held := _under(view, POINT)
	_tap(phone, POINT)
	await _wait(CreatureFullView.DOUBLE_TAP_MSEC / 1000.0 + 0.1)
	assert_eq(view.zoom(), 1.0, "a single tap does nothing")
	_tap(phone, POINT)
	_tap(phone, POINT)
	assert_eq(view.zoom(), CreatureFullView.DOUBLE_TAP_ZOOM, "a double tap zooms in")
	_assert_near(_under(view, POINT), held, "around the tapped point")
	await _wait(CreatureFullView.DOUBLE_TAP_MSEC / 1000.0 + 0.1)
	_tap(phone, POINT)
	_tap(phone, POINT)
	assert_eq(view.zoom(), 1.0, "a double tap when zoomed in goes back to 1")
	assert_eq(view.picture_rect().get_center(), SCREEN / 2, "centred again")
	phone.free()


func test_the_zoom_stays_between_1_and_5_and_is_centred_at_1() -> void:
	var phone := await _open()
	var view := _view(phone)
	view.zoom_by(100.0, POINT)
	assert_eq(view.zoom(), CreatureFullView.MAX_ZOOM)
	assert_eq(CreatureFullView.MAX_ZOOM, 5.0)
	view.zoom_by(0.001, POINT)
	assert_eq(view.zoom(), CreatureFullView.MIN_ZOOM)
	assert_eq(view.picture_rect().get_center(), SCREEN / 2, "centred at 1")
	await _drag(phone, POINT, POINT + Vector2(200, 200))
	assert_eq(view.picture_rect().get_center(), SCREEN / 2, "a drag at 1 does not move it")
	phone.free()


func test_two_fingers_cannot_move_the_creature_off_the_screen() -> void:
	var phone := await _open()
	var view := _view(phone)
	view.zoom_by(2.0, SCREEN / 2)
	var start: Vector2 = view.picture_rect().position
	await _two_finger_move(phone, SCREEN / 2, Vector2(40, 0))
	_assert_near(view.picture_rect().position, start + Vector2(40, 0), "two fingers move it")
	for shift: Vector2 in [Vector2(-3000, -3000), Vector2(3000, 3000)]:
		await _two_finger_move(phone, SCREEN / 2, shift / 10.0)
		var shown: Rect2 = view.picture_rect()
		assert_true(shown.encloses(Rect2(Vector2.ZERO, SCREEN)), "%s: covers the screen" % shown)
	assert_eq(view.turn(), Basis.IDENTITY, "moving does not turn it")
	phone.free()


func test_the_picture_does_not_draw_again_while_the_zoom_changes() -> void:
	var phone := await _open()
	var view := _view(phone)
	assert_eq(_drawn, 1, "the picture drew once")
	assert_true(view.creature().shown_picture().visible, "the picture shows")
	for factor: float in [1.5, 2.0, 0.7, 1.3]:
		view.zoom_by(factor, POINT)
		await phone.get_tree().process_frame
	await _two_finger_move(phone, POINT, Vector2(80, 40))
	await _wait(CreatureFullView.SETTLE_SECONDS + 0.2)
	assert_eq(_drawn, 1, "the picture did not draw again")
	assert_true(not view.live_picture().visible, "no live picture")
	phone.free()


func test_a_drag_turns_the_creature_and_it_stays_after_the_finger_lifts() -> void:
	var phone := await _open()
	var view := _view(phone)
	var shown: Rect2 = view.picture_rect()
	await _drag(phone, POINT, POINT + Vector2(90, 0))
	var upright := _upright()
	var sideways: Basis = view.turn()
	_assert_turn(sideways, Basis(upright, -PI * 90.0 / SCREEN.x), "around the upright axis")
	assert_eq(view.picture_rect(), shown, "the picture does not move")
	assert_true(view.live_picture().visible, "the live picture follows the finger")
	await _wait(0.5)
	_assert_turn(view.turn(), sideways, "no spin of its own")
	phone.free()


func test_a_full_turn_sideways_or_over_the_head_comes_back_to_the_start() -> void:
	var phone := await _open()
	var view := _view(phone)
	# Drags of a quarter of the screen's width, so every finger stays on the screen.
	var quarter := SCREEN.x / 4
	for drag: int in 4:
		await _drag(phone, Vector2(200, 640), Vector2(200 + quarter, 640))
	_assert_turn(view.turn(), Basis(_upright(), PI), "half a turn over the screen's width")
	for drag: int in 4:
		await _drag(phone, Vector2(200, 640), Vector2(200 + quarter, 640))
	_assert_turn(view.turn(), Basis.IDENTITY, "a full turn sideways")
	for drag: int in 8:
		await _drag(phone, Vector2(360, 500), Vector2(360, 500 + quarter))
	_assert_turn(view.turn(), Basis.IDENTITY, "a full turn over the head")
	phone.free()


func test_two_fingers_that_twist_roll_the_creature() -> void:
	var phone := await _open()
	var view := _view(phone)
	var gap := Vector2(100, 0)
	_touch(phone, FINGER, POINT - gap, true)
	_touch(phone, FINGER + 1, POINT + gap, true)
	for step: int in range(1, 7):
		var twisted := gap.rotated(PI / 2 * step / 6.0)
		_finger_to(phone, FINGER, POINT - twisted)
		_finger_to(phone, FINGER + 1, POINT + twisted)
		await phone.get_tree().process_frame
	_touch(phone, FINGER, POINT, false)
	_touch(phone, FINGER + 1, POINT, false)
	var towards := CreatureFullView.TOWARDS_VIEWER.normalized()
	_assert_turn(view.turn(), Basis(towards, PI / 2), "a quarter roll")
	phone.free()


func test_a_drag_with_shift_rolls_the_creature() -> void:
	var phone := await _open()
	var view := _view(phone)
	var from := Vector2(100, 640)
	_click(phone, from, true)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.shift_pressed = true
	motion.position = from + Vector2(SCREEN.x / 2, 0)
	motion.global_position = motion.position
	motion.relative = Vector2(SCREEN.x / 2, 0)
	phone.push_input(motion, true)
	_click(phone, motion.position, false)
	var towards := CreatureFullView.TOWARDS_VIEWER.normalized()
	_assert_turn(view.turn(), Basis(towards, PI / 2), "a quarter roll")
	phone.free()


func test_a_double_tap_brings_back_the_first_view() -> void:
	var phone := await _open()
	var view := _view(phone)
	view.zoom_by(2.0, POINT)
	await _drag(phone, POINT, POINT + Vector2(120, 60))
	_tap(phone, POINT)
	_tap(phone, POINT)
	assert_eq(view.turn(), Basis.IDENTITY, "no turn")
	assert_eq(view.zoom(), 1.0, "no zoom")
	assert_true(not view.live_picture().visible, "the first picture shows")
	await _wait(CreatureFullView.DOUBLE_TAP_MSEC / 1000.0 + 0.1)
	assert_eq(_drawn, 1, "the first picture shows again without a draw")
	_tap(phone, POINT)
	_tap(phone, POINT)
	assert_eq(view.zoom(), CreatureFullView.DOUBLE_TAP_ZOOM, "at the first view it zooms in")
	phone.free()


## A real finger moves a few pixels while it taps: that turns nothing.
func test_a_double_tap_with_a_shaky_finger_zooms_in_without_a_turn() -> void:
	var phone := await _open()
	var view := _view(phone)
	for _i: int in 2:
		_touch(phone, FINGER, POINT, true)
		_finger_to(phone, FINGER, POINT + Vector2(3, 2), Vector2(3, 2))
		_touch(phone, FINGER, POINT + Vector2(3, 2), false)
	assert_eq(view.turn(), Basis.IDENTITY, "no turn")
	assert_eq(view.zoom(), CreatureFullView.DOUBLE_TAP_ZOOM, "it zooms in")
	await _wait(CreatureFullView.SETTLE_SECONDS + 0.1)
	assert_eq(_drawn, 1, "no sharp painting")
	phone.free()


## The frame that painted the sharp picture is slow. When the next frame starts a new turn,
## its long delta must not make the live picture coarse.
func test_the_slow_frame_of_a_sharp_painting_keeps_the_live_picture_sharp() -> void:
	var phone := await _open()
	var view := _view(phone)
	await _drag(phone, POINT, POINT + Vector2(60, 0), CreatureFullView.TIMED_FRAMES)
	await _wait(CreatureFullView.SETTLE_SECONDS + 0.1)
	assert_eq(_drawn, 2, "the sharp picture painted")
	_touch(phone, FINGER, POINT, true)
	_finger_to(phone, FINGER, POINT + Vector2(30, 0), Vector2(30, 0))
	view._process(0.5)
	_touch(phone, FINGER, POINT + Vector2(30, 0), false)
	assert_eq(_drawn, 2, "the slow frame does not end the new turning")
	var side: Vector2 = view.live_picture().texture.get_size()
	assert_eq(side, Vector2(CreatureFullView.LIVE_SIDE, CreatureFullView.LIVE_SIDE))
	phone.free()


func test_after_a_turn_the_sharp_picture_paints_once_and_takes_the_live_ones_place() -> void:
	var phone := await _open()
	var view := _view(phone)
	await _drag(phone, POINT, POINT + Vector2(60, 30), 8)
	assert_eq(_drawn, 1, "no sharp painting while the finger turns it")
	await _wait(CreatureFullView.SETTLE_SECONDS + 0.2)
	assert_eq(_drawn, 2, "one sharp painting")
	assert_eq(_sides[-1], CreatureFullView.PICTURE_SIDE, "as large as the first picture")
	assert_eq(_drawn_turns[-1], view.turn(), "of the turned creature")
	assert_true(not view.live_picture().visible, "the sharp picture replaced the live one")
	await _wait(CreatureFullView.SETTLE_SECONDS + 0.1)
	assert_eq(_drawn, 2, "and only once")
	phone.free()


func test_the_x_escape_and_back_close_it_and_it_opens_again_at_zoom_1() -> void:
	var phone := await _open()
	var view := _view(phone)
	assert_true(not phone.get_tree().quit_on_go_back, "back does not quit the game while open")
	(view.get_node("CreatureCloseButton") as Button).pressed.emit()
	assert_true(not view.visible, "the X closes it")
	await phone.get_tree().process_frame
	assert_eq(phone.get_tree().quit_on_go_back, true, "back works as before once closed")
	_reopen(view)
	assert_eq(view.zoom(), 1.0, "opens again at zoom 1")
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	phone.push_input(escape)
	assert_true(not view.visible, "Escape closes it")
	_reopen(view)
	view.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_true(not view.visible, "the back button closes it")
	# The tree reads the flag after the nodes had the back press, and must not quit on it.
	assert_true(not phone.get_tree().quit_on_go_back, "the back press that closed it quits not")
	await phone.get_tree().process_frame
	assert_eq(phone.get_tree().quit_on_go_back, true, "the next back press works as before")
	phone.free()


func test_a_close_and_an_open_in_one_frame_keep_back_from_quitting() -> void:
	var phone := await _open()
	var view := _view(phone)
	view.close()
	_reopen(view)
	await phone.get_tree().process_frame
	assert_true(not phone.get_tree().quit_on_go_back, "back still closes the view")
	view.close()
	await phone.get_tree().process_frame
	phone.free()


func _open() -> SubViewport:
	_drawn = 0
	_sides.clear()
	_drawn_turns.clear()
	var phone := SubViewport.new()
	phone.size = Phone.SIZE
	var view := CreatureFullView.new()
	phone.add_child(view)
	(Engine.get_main_loop() as SceneTree).root.add_child(phone)
	_reopen(view)
	await Phone.lay_out()
	return phone


func _reopen(view: Control) -> void:
	view.zoom_by(3.0, POINT)
	view.creature().drawer = _fake_draw
	var game := GameState.new_game(42, true)
	view.open_creature(GroupCreature.of(game, GroupCreature.shown_biome(game)))


func _fake_draw(_parent: Node, creature: Dictionary, side: int) -> Texture2D:
	_drawn += 1
	_sides.append(side)
	_drawn_turns.append(creature.get("turn", Basis.IDENTITY))
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


## The screen's upright axis in the creature's space, before any turn.
func _upright() -> Vector3:
	var towards := CreatureFullView.TOWARDS_VIEWER.normalized()
	return towards.cross(Vector3.UP.cross(towards).normalized())


func _assert_turn(actual: Basis, expected: Basis, message: String) -> void:
	var off := 0.0
	for axis: int in 3:
		off = maxf(off, (actual[axis] - expected[axis]).length())
	assert_true(off < 0.01, "%s: %s, not %s" % [message, actual, expected])


## Two fingers, apart sideways around at, move together by shift, one after the other in
## small steps as real fingers do.
func _two_finger_move(phone: SubViewport, at: Vector2, shift: Vector2) -> void:
	var gap := Vector2(100, 0)
	var steps := 20
	_touch(phone, FINGER, at - gap, true)
	_touch(phone, FINGER + 1, at + gap, true)
	for step: int in range(1, steps + 1):
		_finger_to(phone, FINGER, at - gap + shift * step / float(steps))
		_finger_to(phone, FINGER + 1, at + gap + shift * step / float(steps))
		await phone.get_tree().process_frame
	_touch(phone, FINGER, at - gap + shift, false)
	_touch(phone, FINGER + 1, at + gap + shift, false)


func _click(phone: SubViewport, at: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.position = at
	click.global_position = at
	phone.push_input(click, true)


func _view(phone: SubViewport) -> Control:
	return phone.get_child(0) as Control


## The point of the picture, at zoom 1 scale, that shows at screen_point now.
func _under(view: Control, screen_point: Vector2) -> Vector2:
	var shown: Rect2 = view.picture_rect()
	return (screen_point - shown.position) / (shown.size.x / SCREEN.x)


func _assert_near(actual: Vector2, expected: Vector2, message: String) -> void:
	assert_true(actual.distance_to(expected) < 1.0, "%s: %s, not %s" % [message, actual, expected])


func _wait(seconds: float) -> void:
	await (Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout


func _tap(phone: SubViewport, at: Vector2) -> void:
	_touch(phone, FINGER, at, true)
	_touch(phone, FINGER, at, false)


func _drag(phone: SubViewport, from: Vector2, to: Vector2, steps: int = 5) -> void:
	_touch(phone, FINGER, from, true)
	for step: int in range(1, steps + 1):
		_finger_to(phone, FINGER, from.lerp(to, step / float(steps)), (to - from) / steps)
		await phone.get_tree().process_frame
	_touch(phone, FINGER, to, false)


func _touch(phone: SubViewport, finger: int, at: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.position = at
	touch.pressed = pressed
	phone.push_input(touch, true)


func _finger_to(
	phone: SubViewport, finger: int, at: Vector2, relative: Vector2 = Vector2.ZERO
) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = at
	drag.relative = relative
	phone.push_input(drag, true)
