## The evolution moment on the tree: the old form turns into the new one, full screen,
## until the player taps through it.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const EvolutionMoment := preload("res://src/game/evolution_moment.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const OfferMutation := preload("res://tests/game/offer_mutation.gd")
const ChoiceGame := preload("res://tests/game/choice_game.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")

var _slow_draws := 0


func test_a_tap_during_the_moment_shows_the_new_form_and_a_second_tap_closes_it() -> void:
	var moment := await _playing_moment()
	assert_true(not moment.is_at_rest(), "it plays")
	_click(moment)
	assert_true(moment.is_at_rest(), "at rest at once")
	assert_eq((moment.get_node("Stage/NewForm") as Control).modulate.a, 1.0, "the new form")
	assert_eq((moment.get_node("Stage/OldForm") as Control).modulate.a, 0.0, "the old one gone")
	assert_eq((moment.get_node("Hint") as Control).modulate.a, 1.0, "Tap to continue")
	assert_true(not moment.is_queued_for_deletion(), "still open")
	_click(moment)
	assert_true(moment.is_queued_for_deletion(), "closed")
	moment.free()


func test_escape_taps_the_moment() -> void:
	var moment := await _playing_moment()
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	moment._input(escape)
	assert_true(moment.is_at_rest(), "at rest")
	moment._input(escape)
	assert_true(moment.is_queued_for_deletion(), "closed")
	moment.free()


func test_the_moment_ends_on_its_own_at_rest_and_waits_for_a_tap() -> void:
	var moment := await _playing_moment()
	var wait := EvolutionMoment.TOTAL_SECONDS + EvolutionMoment.HINT_FADE_SECONDS + 0.1
	await moment.get_tree().create_timer(wait).timeout
	assert_true(moment.is_at_rest(), "at rest")
	assert_true(not moment.is_queued_for_deletion(), "it waits for the tap")
	moment.free()


func test_keeping_a_mutation_plays_the_moment_over_the_map() -> void:
	var game := _offered()
	var id: String = game.mutation.pending
	var trait_name: String = game.tree_index.entry(game.tree, id)["name"]
	var before := _part_ids(CreatureForm.of_game(game))
	var screen := _open_map(game)
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(game.unlocked.has(id), "kept")
	var moment := _moment(screen)
	assert_true(moment != null, "the moment plays")
	assert_eq(_part_ids(moment.before_form), before, "the form without the trait")
	assert_eq(_part_ids(moment.after_form), before + ([id] as Array[String]), "and with it")
	assert_eq((moment.get_node("TraitName") as Label).text, trait_name)
	assert_eq(moment.get_index(), screen.get_child_count() - 1, "above everything")
	assert_true(not screen.get_node("Margin").visible, "the map hides under it")
	_close(moment)
	assert_true(screen.get_node("Margin").visible, "the map shows again")
	assert_true(not screen.get_node("%ChoiceCard").visible, "the answer is given")
	screen.free()


func test_letting_a_mutation_go_and_an_event_answer_play_no_moment() -> void:
	var game := _offered()
	var screen := _open_map(game)
	screen.get_node("%StayButton").pressed.emit()
	assert_true(not game.mutation.waits(game), "let go")
	assert_eq(_moment(screen), null, "letting go")
	screen.free()
	game = OpenMap.all_open(ChoiceGame.new_game())
	screen = _open_map(game)
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(not game.choices.is_empty(), "fled")
	assert_eq(_moment(screen), null, "an event")
	screen.free()


## Only a waiting mutation reads the creature's form. Some test games hold made-up traits
## with no look, which CreatureForm cannot read: there, reading it fails the run.
func test_an_answer_with_no_mutation_reads_no_creature_form() -> void:
	# Old tree: goes with its code
	var game := ChoiceGame.new_game(false)
	game.tree = [{"id": "plain", "name": "Plain", "tier": 1, "after": []}]
	game.unlocked = ["plain"] as Array[String]
	var screen := _open_map(game)
	screen.get_node("%StayButton").pressed.emit()
	assert_true(not game.choices.is_empty(), "stayed")
	screen.free()


func test_the_clock_holds_until_the_moment_over_the_map_closes() -> void:
	var game := _offered()
	var turn: int = game.turn
	var screen := _open_map(game)
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(not screen.clock_runs(), "the clock holds during the moment")
	screen.pass_time(60.0)
	assert_eq(game.turn, turn, "no years pass")
	_close(_moment(screen))
	assert_true(screen.clock_runs(), "the clock runs again")
	screen.free()


func test_the_kept_line_follows_the_moment() -> void:
	var game := _offered()
	var screen := _open_map(game)
	var voice: Node = screen.get_tree().root.get_node(screen.VOICE_AUTOLOAD)
	screen.get_node("%FleeButton").pressed.emit()
	var kept_line: String = game.mutation.passage
	var said := func() -> bool:
		return voice._said.any(
			func(beats: Array) -> bool: return is_same(beats, game.mutation.told)
		)
	assert_true(not screen.get_node("%Story").text.contains(kept_line), "not behind the moment")
	assert_true(not said.call(), "the voice waits for the moment")
	_close(_moment(screen))
	assert_true(screen.get_node("%Story").text.contains(kept_line), "the kept line")
	assert_true(said.call(), "the voice says it")
	screen.free()


## Seed 42 with its volcano answered and a mutation waiting.
func _offered() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.stay()
	OfferMutation.offer(game)
	return game


func _open_map(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func _close(moment: Control) -> void:
	_click(moment)
	_click(moment)


## The moment of a first step on the trunk of seed 3, playing once its pictures are drawn.
func _playing_moment() -> Control:
	var game := GameState.new_game(3, true)
	var before: Dictionary = EvolutionMoment.before_of(game)
	game.evolution_points = 1000
	var step := ""
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] == "":
			step = offer["id"]
			break
	assert_true(game.unlock(step), step)
	var moment: Control = EvolutionMoment.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(moment)
	var after := GroupCreature.of(game, GroupCreature.shown_biome(game))
	moment.play_creatures(before, after, game.three.name_of(step))
	for _frame: int in 30:
		if moment.has_started():
			break
		await (Engine.get_main_loop() as SceneTree).process_frame
	assert_true(moment.has_started(), "the moment plays")
	return moment


func _part_ids(form: RefCounted) -> Array[String]:
	var ids: Array[String] = []
	for part: Dictionary in form.parts:
		ids.append(part["id"])
	return ids


func _moment(screen: Control) -> Control:
	return screen.get_node_or_null("EvolutionMoment")


func _click(moment: Control) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	moment._gui_input(press)


func test_on_the_three_trees_the_moment_draws_both_creatures_before_it_starts() -> void:
	var game := GameState.new_game(3, true)
	var before: Dictionary = EvolutionMoment.before_of(game)
	game.evolution_points = 1000
	var step := ""
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] == "":
			step = offer["id"]
			break
	assert_true(game.unlock(step), step)
	var moment: Control = EvolutionMoment.new()
	_slow_draws = 0
	for view_name: String in ["Stage/OldForm", "Stage/NewForm"]:
		moment.get_node(view_name).drawer = _slow_draw
	(Engine.get_main_loop() as SceneTree).root.add_child(moment)
	var after := GroupCreature.of(game, GroupCreature.shown_biome(game))
	moment.play_creatures(before, after, game.three.name_of(step))
	assert_true(not moment.has_started(), "nothing moves while the pictures are drawn")
	for _frame: int in 6:
		if moment.has_started():
			break
		await (Engine.get_main_loop() as SceneTree).process_frame
	assert_true(moment.has_started())
	assert_eq(_slow_draws, 2, "the old and the new creature")
	assert_true(moment.before_creature != moment.after_creature, "the step changed the creature")
	for view_name: String in ["Stage/OldForm", "Stage/NewForm"]:
		assert_true(moment.get_node(view_name).shown_picture().texture != null, view_name)
	moment.free()


## On the three trees a kept mutation is an answer of the group, which never goes into
## game.unlocked: the moment plays all the same, from the creature without it to the one with.
func test_on_the_three_trees_keeping_a_mutation_plays_the_moment_over_the_map() -> void:
	var game := OfferMutation.on_three_trees(GameState.new_game(3, true))
	assert_true(game.mutation.waits(game), "a mutation waits")
	var id: String = game.mutation.pending
	var biome: String = game.mutation.pending_biome
	var before := GroupCreature.of(game, biome)
	var screen := _open_map(game)
	screen.get_node("%FleeButton").pressed.emit()
	assert_true(GroupCreature.holds(game, biome, id), "kept")
	var moment := _moment(screen)
	assert_true(moment != null, "the moment plays for an answer")
	assert_eq(moment.before_creature, before, "the creature without the answer")
	assert_eq(moment.after_creature, GroupCreature.of(game, biome), "and with it")
	assert_true(moment.before_creature != moment.after_creature)
	assert_eq((moment.get_node("TraitName") as Label).text, game.three.name_of(id))
	_close(moment)
	assert_true(not screen.get_node("%ChoiceCard").visible, "the answer is given")
	screen.free()


## Like a real draw, it takes a frame.
func _slow_draw(_parent: Node, _creature: Dictionary, _side: int) -> Texture2D:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_slow_draws += 1
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
