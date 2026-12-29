## The map fills the screen, and the panels float on it as glass (#513): on a phone and on a
## wide screen, nothing overlaps, every button can be reached, a drag between the panels pans,
## and a found hex lands in the board's clear area. Beside test_phone_screens.gd, which has
## reached the file length lint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const DragInput := preload("res://tests/ui/drag_input.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapClock := preload("res://tests/game/map_clock.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const FindSpeciesButton := preload("res://src/game/find_species_button.gd")

const SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(2275, 1280)]
const SEEDS: Array[int] = [42, 7]
## The board glides for half a second.
const GLIDE_WAIT := 0.6


func test_nothing_overlaps_after_a_turn_with_a_tapped_region() -> void:
	for screen_size: Vector2i in SIZES:
		for seed_value: int in SEEDS:
			var phone := await _open(seed_value, screen_size)
			var screen := Phone.screen_of(phone)
			screen.get_node("StoryFade").set_process(false)
			MapClock.run_skip(screen)
			var game: RefCounted = screen.get("_game")
			screen.get_node("%Board").region_tapped.emit(
				FindSpeciesButton.home_of(game.populations)
			)
			await Phone.lay_out()
			var label := "seed %d at %s" % [seed_value, screen_size]
			assert_eq(Phone.overlaps(screen), [] as Array[String], label)
			# A new event's choice card takes the story's place.
			var story_place: String = "%ChoiceCard" if screen.get("_choice_waits") else "%Story"
			assert_true(screen.get_node(story_place).is_visible_in_tree(), "%s: the story" % label)
			phone.free()


## The fullest map: two event banners, the story and a tapped region at once.
func test_the_board_fills_the_screen_and_nothing_overlaps_with_two_banners() -> void:
	for screen_size: Vector2i in SIZES:
		var game := _game_with_two_events_on_the_held_region()
		var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
		phone.size = screen_size
		var screen := Phone.screen_of(phone)
		screen.get_node("StoryFade").set_process(false)
		MapClock.run_skip(screen)
		await Phone.lay_out()
		var label := "at %s" % screen_size
		assert_eq(screen.get_node("%EventBanners").get_child_count(), 2, "two banners %s" % label)
		var board: Control = screen.get_node("%Board")
		board.region_tapped.emit(0)
		await Phone.lay_out()
		assert_eq(Phone.overlaps(screen), [] as Array[String], label)
		assert_true(screen.get_node("%Story").is_visible_in_tree(), "the story %s" % label)
		var whole := Rect2(Vector2.ZERO, Vector2(screen_size))
		assert_eq(board.get_global_rect(), whole, "the board fills the screen %s" % label)
		phone.free()


func test_every_button_lies_on_the_screen_and_the_bottom_is_at_most_720_wide() -> void:
	for screen_size: Vector2i in SIZES:
		var phone := await _open(42, screen_size)
		var screen := Phone.screen_of(phone)
		var area := Rect2(Vector2.ZERO, Vector2(screen_size))
		var buttons: Array[Node] = screen.get_node("%Rail").get_children()
		buttons.append_array(screen.get_node("%SpeedBar").get_children())
		buttons.append(screen.get_node("%EvolveButton"))
		buttons.append(screen.get_node("%Board/FindSpeciesButton"))
		for node: Node in buttons:
			var button := node as Button
			var label := "%s at %s" % [button.name, screen_size]
			assert_true(button.is_visible_in_tree(), label)
			assert_true(area.encloses(button.get_global_rect()), label)
			assert_true(button.mouse_filter == Control.MOUSE_FILTER_STOP, "%s takes taps" % label)
		var bottom: Rect2 = screen.get_node("%Bottom").get_global_rect()
		assert_true(bottom.size.x <= 720.0 + Phone.SLACK, "bottom %s" % bottom)
		var middle := area.get_center().x
		assert_true(absf(bottom.get_center().x - middle) <= 1.0, "centered: %s" % bottom)
		assert_eq(Phone.overlaps(screen), [] as Array[String], "at %s" % screen_size)
		phone.free()


func test_a_drag_between_the_panels_pans_the_board() -> void:
	for screen_size: Vector2i in SIZES:
		var phone := await _open(42, screen_size)
		var board: Control = Phone.screen_of(phone).get_node("%Board")
		var home: int = board.region_at(board.clear_middle())
		var before: Vector2 = board.center_of(home)
		var from: Vector2 = board.global_position + board.clear_middle()
		_drag(phone, from, from + Vector2(120, 80))
		await Phone.lay_out()
		assert_true(
			board.center_of(home).distance_to(before) > 50.0, "the board panned at %s" % screen_size
		)
		phone.free()


func test_a_found_or_focused_hex_lies_in_the_clear_area() -> void:
	for screen_size: Vector2i in SIZES:
		var phone := await _open(42, screen_size)
		var screen := Phone.screen_of(phone)
		var board: Control = screen.get_node("%Board")
		var game: RefCounted = screen.get("_game")
		var home := FindSpeciesButton.home_of(game.populations)
		var clear: Rect2 = board.clear_area
		assert_true(clear.has_area(), "a clear area at %s" % screen_size)
		# The first view centered on the board's middle before the panels were placed.
		var start: int = game.start_region
		assert_eq(board.region_at(clear.get_center()), start, "opens on home at %s" % screen_size)
		var values: Rect2 = screen.get_node("%ValuesPanel").get_global_rect()
		assert_true(clear.position.y + board.global_position.y >= values.end.y, "below the values")
		board.pan(Vector2(400, 900))
		board.find_species()
		await _wait(GLIDE_WAIT)
		assert_true(clear.has_point(board.center_of(home)), "found at %s" % screen_size)
		var other: int = board.region_at(clear.position + Vector2(10, 10))
		board.pan(Vector2(-300, 500))
		board.focus(other)
		await _wait(GLIDE_WAIT)
		assert_true(clear.has_point(board.center_of(other)), "focused at %s" % screen_size)
		phone.free()


## The info box is only as tall as its text, up to INFO_HEIGHT, and a longer text scrolls.
func test_the_info_box_is_as_tall_as_its_text() -> void:
	var phone := await _open(42, Phone.SIZE)
	var screen := Phone.screen_of(phone)
	var info: RichTextLabel = screen.get_node("%Info")
	var scroll: ScrollContainer = screen.get_node("%InfoScroll")
	info.text = "A short line."
	await Phone.lay_out()
	var low := scroll.size.y
	assert_true(low > 0.0 and low < 100.0, "one line is low: %s" % low)
	info.text = "A long line of the info box.\n".repeat(20)
	await Phone.lay_out()
	assert_eq(scroll.size.y, screen.INFO_HEIGHT, "a long text stops at INFO_HEIGHT")
	info.text = ""
	await Phone.lay_out()
	assert_eq(scroll.size.y, 0.0, "with nothing to say the box takes no room")
	phone.free()


## The map screen on seed_value at screen_size, with the opening choice answered.
func _open(seed_value: int, screen_size: Vector2i) -> SubViewport:
	var game := GameState.new_game(seed_value, true)
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	phone.size = screen_size
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	if screen.get_node("%ChoiceCard").visible:
		screen.get_node("%StayButton").pressed.emit()
		await Phone.lay_out()
	return phone


## The same game as in test_phone_screens.gd: held region 0 has two events announced after
## the first turn, and the species has one made-up trait that fits every land, so it
## lives on region 0 and Info there lists both events.
func _game_with_two_events_on_the_held_region() -> RefCounted:
	var game := GameState.new_game(3, true)
	var fits := FitTraits.full()
	fits.merge({"id": "trait_0", "name": "Trait", "tier": 1})
	game.trait_entries = [fits]
	game.unlocked = ["trait_0"] as Array[String]
	game.starting_count = 1
	FitTraits.level_lands(game)
	game.populations = {0: 10}
	game.events = [
		{"event_id": "quake", "start_turn": 3, "end_turn": 4, "regions": [0]},
		{"event_id": "quake", "start_turn": 4, "end_turn": 5, "regions": [0]},
	]
	return game


static func _drag(phone: SubViewport, from: Vector2, to: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = from
	phone.push_input(press)
	var motion := InputEventMouseMotion.new()
	motion.position = to
	motion.relative = to - from
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	phone.push_input(motion)
	var release := press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.position = to
	phone.push_input(release)


static func _wait(seconds: float) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.create_timer(seconds).timeout
