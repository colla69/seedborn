## The map screen while an announced event's choice waits: flee or stay.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const ChoiceAnswers := preload("res://src/game/choice_answers.gd")
const Phone := preload("res://tests/ui/phone.gd")
const GameClock := preload("res://src/game/game_clock.gd")


## ChoiceGame's seed announces an event over its start region before the first turn.
func test_a_waiting_choice_holds_the_clock_until_an_answer() -> void:
	var game := ChoiceGame.new_game()
	var asked: int = game.pending_choice
	var screen := _open_screen(game)
	var buttons: Control = screen.get_node("%ChoiceCard")
	assert_true(buttons.visible, "the choice before the first turn")
	assert_true(not screen.get_node("%StoryStrip").visible, "the strip makes room for the card")
	assert_true(not screen.clock_runs(), "the clock waits")
	screen.pass_time(60.0)
	assert_eq(game.turn, 1, "no years pass while the choice waits")
	var flee: Button = screen.get_node("%FleeButton")
	assert_eq(flee.disabled, not game.can_flee())
	screen.get_node("%StayButton").pressed.emit()
	assert_eq(game.choices, {asked: GameState.STAYED})
	assert_true(not buttons.visible, "the answers are gone")
	assert_true(screen.clock_runs(), "the clock runs again")
	screen.free()


## The choice docks as a card above the bottom bar with the passage that asks it. Nothing
## dims the map: a tap on a hex selects it and tells about it, the bar's buttons open their
## panels over the card, and the clock still waits until an answer.
func test_a_docked_choice_leaves_the_map_usable_until_it_is_answered() -> void:
	var game := ChoiceGame.new_game()
	var phone := Phone.open(MapScreenScene, func(s: Control) -> void: s.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var card: Control = screen.get_node("%ChoiceCard")
	assert_true(card.visible, "the choice shows as a card")
	assert_eq(card.get_parent(), screen.get_node("%Column"), "docked in the column")
	var bar: Control = screen.get_node("%Column/BottomBar")
	assert_eq(card.get_index() + 1, bar.get_index(), "right above the bottom bar")
	var card_text := ChoiceAnswers.card(game)
	assert_eq((screen.get_node("%ChoiceTitle") as Label).text, card_text["title"])
	assert_eq((screen.get_node("%ChoiceText") as Label).text, card_text["line"])
	assert_true(screen.get_node("%ChoiceText").text != screen.get_node("%Story").text)
	assert_true(not screen.clock_runs(), "the clock holds")
	var board: Control = screen.get_node("%Board")
	var home: int = game.populations.keys()[0]
	var info: RichTextLabel = screen.get_node("%Info")
	info.text = ""
	_tap(phone, board.global_position + board.center_of(home))
	assert_eq(screen.get("_selected"), home, "a tap selects the hex")
	assert_true(not info.text.is_empty(), "and tells about it")
	assert_true(not screen.clock_runs(), "the clock still holds")
	screen.pass_time(60.0)
	assert_eq(game.turn, 1, "no years pass")
	_tap(phone, (screen.get_node("%LegendButton") as Control).get_global_rect().get_center())
	var legend: Control = screen.get_node("LegendPanel")
	assert_true(legend.visible, "the bar's Map guide opens")
	assert_true(legend.get_index() > screen.get_node("Margin").get_index(), "over the card")
	screen.get_node("%LegendButton").pressed.emit()
	screen.get_node("%StayButton").pressed.emit()
	assert_true(not card.visible, "the answer closes it")
	assert_true(screen.clock_runs(), "the clock runs again")
	phone.free()


## The speed buttons choose the speed for after the answer; the choice still holds time.
func test_the_speed_buttons_work_while_a_choice_waits() -> void:
	var game := ChoiceGame.new_game()
	var screen := _open_screen(game)
	var buttons: Dictionary = screen.get("_speed_buttons")
	var fast: Button = buttons[GameClock.SPEED_10X]
	fast.button_pressed = true
	fast.pressed.emit()
	assert_eq(screen.get("_clock").speed, GameClock.SPEED_10X, "the speed is set")
	assert_true(not screen.clock_runs(), "the choice still holds the clock")
	screen.get_node("%StayButton").pressed.emit()
	assert_true(screen.clock_runs(), "the answer lets it run at the new speed")
	screen.free()


## A move made while the choice waits refreshes the answers: once the whole species sits
## where the event will strike, Flee has nowhere to go.
func test_a_move_while_the_choice_waits_refreshes_the_answers() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var screen := _open_screen(game)
	var flee: Button = screen.get_node("%FleeButton")
	assert_true(not flee.disabled, "the species can flee its first event")
	var from: int = game.populations.keys()[0]
	var neighbors: Array = game.region_map.regions[from]["neighbors"]
	var to: int = neighbors.filter(func(id: int) -> bool: return game.can_move(from, id))[0]
	game.events[game.pending_choice]["regions"] = range(game.region_map.regions.size())
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(from)
	board.region_tapped.emit(to)
	screen.get_node("%MoveChoice").pressed.emit()
	assert_true(game.populations.has(to), "the move happened")
	assert_true(flee.disabled, "nowhere to flee now")
	assert_eq(flee.text, ChoiceAnswers.choice_beat(game)["no_flee"])
	assert_true(screen.get_node("%ChoiceCard").visible, "the choice still waits")
	screen.free()


func test_flee_on_the_screen_moves_the_population_off_the_hit_regions() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var screen := _open_screen(game)
	assert_true(game.can_flee(), "the species can flee its first event")
	screen.get_node("%FleeButton").pressed.emit()
	var hit: Array = game.events[0]["regions"]
	assert_true(game.populations.keys().all(func(id: int) -> bool: return not hit.has(id)))
	assert_eq(screen.get_node("%TopBar/%Survival").text, "Life: 1,000 in 1 region")
	screen.free()


## The event grows over the whole planet behind the screen's back; the spread that
## follows must show that Flee no longer has anywhere to go.
func test_a_spread_while_the_choice_waits_updates_the_flee_button() -> void:
	var game := OpenMap.all_open(ChoiceGame.new_game())
	var screen := _open_screen(game)
	var flee: Button = screen.get_node("%FleeButton")
	assert_true(not flee.disabled, "the species can flee its first event")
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
