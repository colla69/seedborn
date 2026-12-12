## The map screen while an announced event's choice waits: flee or stay.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const ChoiceAnswers := preload("res://src/game/choice_answers.gd")
const Phone := preload("res://tests/ui/phone.gd")


## Seed 42 announces a volcano over its start region before the first turn.
func test_a_waiting_choice_holds_the_clock_until_an_answer() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var buttons: Control = screen.get_node("%ChoicePopup")
	assert_true(screen.get_node("%StoryStrip").visible, "the choice before the first turn")
	assert_true(buttons.visible, "the answers")
	assert_true(not screen.clock_runs(), "the clock waits")
	screen.pass_time(60.0)
	assert_eq(game.turn, 1, "no years pass while the choice waits")
	var flee: Button = screen.get_node("%FleeButton")
	assert_eq(flee.disabled, not game.can_flee())
	screen.get_node("%StayButton").pressed.emit()
	assert_eq(game.choices, {0: GameState.STAYED})
	assert_true(not buttons.visible, "the answers are gone")
	assert_true(screen.clock_runs(), "the clock runs again")
	screen.free()


## The choice opens as a popup with the passage that asks it, above an open panel and the
## top bar, below only the intro. A tap on its dim reaches nothing beneath and does not
## close it; an answer does, and the clock runs again.
func test_a_choice_opens_as_a_popup_until_it_is_answered() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var popup: Control = screen.get_node("%ChoicePopup")
	assert_true(popup.visible, "the choice opens as a popup")
	assert_eq((screen.get_node("%ChoiceText") as Label).text, screen.get_node("%Story").text)
	assert_true(not screen.clock_runs(), "the clock holds")
	for panel: String in ["HistoryPanel", "SpeciesSheet", "VoicePanel", "LegendPanel"]:
		assert_true(popup.get_index() > screen.get_node(panel).get_index(), "above " + panel)
	assert_eq(screen.get_node("IntroPanel").get_index(), popup.get_index() + 1, "below the intro")
	assert_eq(screen.get_node("IntroPanel").get_index(), screen.get_child_count() - 1)
	screen.get_node("%LegendButton").pressed.emit()
	var legend: Control = screen.get_node("LegendPanel")
	assert_true(legend.visible, "the Map guide opens")
	await Phone.lay_out()
	var board: Control = screen.get_node("%Board")
	var home: int = game.populations.keys()[0]
	for target: Vector2 in [
		(screen.get_node("%LegendButton") as Control).get_global_rect().get_center(),
		board.global_position + board.center_of(home),
	]:
		_tap(phone, target)
	assert_true(legend.visible, "the bar's Map guide button is beneath the dim")
	assert_true(not (screen.get_node("%ActionMenu") as Control).visible, "so is the board")
	assert_true(popup.visible, "a tap on the dim does not close it")
	screen.get_node("%StayButton").pressed.emit()
	assert_true(not popup.visible, "the answer closes it")
	assert_true(legend.visible, "the Map guide beneath stays open")
	screen.get_node("%LegendButton").pressed.emit()
	assert_true(screen.clock_runs(), "the clock runs again")
	phone.free()


func test_flee_on_the_screen_moves_the_population_off_the_hit_regions() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	var screen := _open_screen(game)
	assert_true(game.can_flee(), "seed 42 can flee its first volcano")
	screen.get_node("%FleeButton").pressed.emit()
	var hit: Array = game.events[0]["regions"]
	assert_true(game.populations.keys().all(func(id: int) -> bool: return not hit.has(id)))
	assert_eq(screen.get_node("%TopBar/%Survival").text, "Life: 1,000 in 1 region")
	screen.free()


## The event grows over the whole planet behind the screen's back; the spread that
## follows must show that Flee no longer has anywhere to go.
func test_a_spread_while_the_choice_waits_updates_the_flee_button() -> void:
	var game := OpenMap.all_open(GameState.new_game(42, true))
	var screen := _open_screen(game)
	var flee: Button = screen.get_node("%FleeButton")
	assert_true(not flee.disabled, "seed 42 can flee its first volcano")
	var open_text := flee.text
	game.events[game.pending_choice]["regions"] = range(game.region_map.regions.size())
	var from: int = game.populations.keys()[0]
	var neighbors: Array = game.region_map.regions[from]["neighbors"]
	var to: int = neighbors.filter(func(id: int) -> bool: return game.can_spread(from, id))[0]
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(from)
	board.region_tapped.emit(to)
	screen.get_node("%SpreadChoice").pressed.emit()
	assert_true(game.populations.has(to), "the spread happened")
	assert_true(flee.disabled, "nowhere to flee now")
	var choice: Dictionary = ChoiceAnswers.choice_beat(game)
	assert_eq(flee.text, choice["no_flee"])
	assert_true(flee.text != open_text, "the label says there is nowhere to go")
	screen.free()


static func _tap(phone: SubViewport, at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		phone.push_input(click, true)


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
