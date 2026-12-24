## The way-out hint: at the start every land next to home is closed, and the map says
## which trait to evolve first, instead of leaving the player with greyed-out actions.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const ThreeTreeScreen := preload("res://src/game/three_tree_screen.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const TurnHint := preload("res://src/game/turn_hint.gd")
const Phone := preload("res://tests/ui/phone.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")
const TreeFocus := preload("res://tests/game/tree_focus.gd")
const DangerGame := preload("res://tests/game/danger_game.gd")
const HexBoard := preload("res://src/game/hex_board.gd")

## Seeds whose home touches only other biomes: the hint shows only while every neighbour
## is closed.
const SEED_COUNT := 4


func test_selecting_home_in_a_new_game_names_a_trait_to_evolve_now() -> void:
	for seed_value: int in BoxedIn.seeds(SEED_COUNT):
		var game := GameState.new_game(seed_value, true)
		var screen := _open_screen(game)
		var label := "seed %d" % seed_value
		_tap(screen, game.start_region)
		var hint: Button = screen.get_node("%WayOutHint")
		assert_true(hint.visible, label)
		var named: Dictionary = TurnHint.way_out(game, game.start_region)
		assert_true(not named.is_empty(), "%s: %s" % [label, hint.text])
		if not named.is_empty():
			assert_true(hint.text.contains(named["name"]), "%s: %s" % [label, hint.text])
			assert_eq(game.three.can_unlock(game, named["id"], named["biome"]), "", label)
		screen.free()


func test_the_hint_is_gone_once_a_neighbour_is_open() -> void:
	var game := GameState.new_game(BoxedIn.seeds(1)[0], true)
	var screen := _open_screen(game)
	var named: Dictionary = TurnHint.way_out(game, game.start_region)
	assert_true(game.unlock(named["id"], named["biome"]), "the named trait unlocks")
	_tap(screen, game.start_region)
	assert_true(not screen.get_node("%WayOutHint").visible, "a neighbour is open")
	screen.free()


func test_the_hint_shows_only_while_home_is_selected() -> void:
	var game := GameState.new_game(BoxedIn.seeds(1)[0], true)
	var screen := _open_screen(game)
	var hint: Button = screen.get_node("%WayOutHint")
	assert_true(not hint.visible, "nothing selected")
	_tap(screen, game.start_region)
	_tap(screen, game.start_region)
	assert_true(not hint.visible, "the second tap unselects home")
	screen.free()


func test_tapping_the_hint_opens_the_tree_on_the_named_trait() -> void:
	var game := GameState.new_game(BoxedIn.seeds(1)[0], true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var map := Phone.screen_of(phone)
	_tap(map, game.start_region)
	var named: Dictionary = TurnHint.way_out(game, game.start_region)
	map.get_node("%WayOutHint").pressed.emit()
	await phone.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	var tree: Control = map.shown_screen()
	assert_true(tree is ThreeTreeScreen, "the tree screen opened")
	var found := ThreeTrees.trait_by_id(named["id"])
	assert_eq(tree.tab(), found["tree"], "on the tree of the named trait")
	assert_true(tree.pill(named["id"]) != null, "its step shows")
	phone.free()


# Old tree: goes with its code
func test_tapping_the_remedy_of_a_region_in_trouble_opens_the_tree_on_it() -> void:
	var game := DangerGame.make()
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var map := Phone.screen_of(phone)
	var dot: Control = map.get_node("%HintDot")
	assert_true(dot.visible, "the hint dot shows the danger")
	assert_eq(dot.get_theme_stylebox("panel").bg_color, HexBoard.SHRINK_COLOR)
	_tap(map, 0)
	var hint: Button = map.get_node("%WayOutHint")
	assert_true(hint.visible, "the region info names the remedy")
	assert_true(hint.text.begins_with("Evolve Shield: about "), hint.text)
	hint.pressed.emit()
	await phone.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	var tree: Control = map.shown_screen()
	assert_true(tree is TreeScreen, "the tree screen opened")
	assert_eq((tree.get_node("%Title") as Label).text, "Shield")
	phone.free()


# Old tree: goes with its code
func test_the_way_out_wins_over_the_remedy_on_the_map() -> void:
	var game := DangerGame.make()
	var opener := {"id": "opener", "name": "Opener", "tier": 1, "requires": {}}
	game.tree.append(opener)
	for neighbor: int in game.region_map.regions[0]["neighbors"]:
		game.opened_by[game.region_map.regions[neighbor]["biome"]] = ["opener"]
	var screen := _open_screen(game)
	_tap(screen, 0)
	var hint: Button = screen.get_node("%WayOutHint")
	assert_true(hint.text.contains("Evolve Opener to open a land"), hint.text)
	screen.free()


## The tree entry whose name the text holds, that opens a neighbour of home. Empty if none.
func _named_opener(game: RefCounted, text: String) -> Dictionary:
	var openers := {}
	for neighbor: int in game.region_map.regions[game.start_region]["neighbors"]:
		for trait_name: String in game.openers_of(neighbor):
			openers[trait_name] = true
	for entry: Dictionary in game.tree:
		if openers.has(entry["name"]) and text.contains(entry["name"]):
			return entry
	return {}


func _tap(screen: Control, region_id: int) -> void:
	screen.get_node("%Board").region_tapped.emit(region_id)


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
