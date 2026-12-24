## The tree screen of the three trees, src/game/three_tree_screen.gd, on a 720 × 1280 phone.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const Games := preload("res://tests/game/three_tree_screen_games.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const EvolutionMoment := preload("res://src/game/evolution_moment.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const Screen := preload("res://src/game/three_tree_screen.tscn")
const MapScene := preload("res://src/game/map_screen.tscn")

const THREE_PATH := "res://src/game/three_tree_screen.tscn"


func test_the_map_opens_the_three_trees_when_the_game_plays_them() -> void:
	for three_trees: bool in [true, false]:
		var game: RefCounted = Games.GameState.new_game(Games.SEED, true, three_trees)
		var phone := Phone.open(MapScene, func(map: Control) -> void: map.start_with(game))
		await Phone.lay_out()
		var map := Phone.screen_of(phone)
		map.call("_open_tree", "")
		var opened: Control = map.get("_tree_screen")
		assert_eq(opened.scene_file_path == THREE_PATH, three_trees, "three trees %s" % three_trees)
		phone.free()


## A remedy on the map names a trait: the three-tree screen opens on that trait's tree,
## not on the tab it would open on by itself.
func test_the_map_opens_the_three_trees_on_the_tree_of_the_focused_trait() -> void:
	var game: RefCounted = Games.GameState.new_game(Games.SEED, true, true)
	var phone := Phone.open(MapScene, func(map: Control) -> void: map.start_with(game))
	await Phone.lay_out()
	var map := Phone.screen_of(phone)
	map.call("_open_tree", "")
	var unfocused: String = map.get("_tree_screen").tab()
	map.call("_on_tree_closed")
	var other := "senses" if unfocused != "senses" else "metabolism"
	var trait_id: String = ThreeTrees.trait_at(other, _first_path(other), 1)["id"]
	map.call("_open_tree", trait_id)
	assert_eq(map.get("_tree_screen").tab(), other, "opens on the tree of %s" % trait_id)
	phone.free()


func _first_path(tree_id: String) -> String:
	for tree: Dictionary in ThreeTrees.trees():
		if tree["id"] == tree_id:
			return tree["paths"][0]["id"]
	return ""


func test_every_pill_lies_inside_the_tree_and_none_overlaps_another() -> void:
	for game: RefCounted in [Games.fresh(), Games.grown(), Games.offered()]:
		for tab_id: String in ["body", "senses", "metabolism"]:
			var phone := await _open(game)
			var screen := Phone.screen_of(phone)
			screen.show_tab(tab_id)
			await Phone.lay_out()
			var area: Control = screen.get_node("%TreeArea")
			var pills: Array[Control] = []
			for child: Node in area.get_children():
				if child is Button or child is Label:
					pills.append(child)
			assert_true(not pills.is_empty(), "%s has pills" % tab_id)
			for index: int in pills.size():
				var rect := pills[index].get_rect()
				assert_true(
					Rect2(Vector2.ZERO, area.size).grow(1).encloses(rect),
					"%s %s inside the tree" % [tab_id, pills[index].name]
				)
				for other: int in range(index + 1, pills.size()):
					assert_true(
						not rect.grow(-1).intersects(pills[other].get_rect().grow(-1)),
						"%s overlaps %s" % [pills[index].name, pills[other].name]
					)
			phone.free()


func test_the_grown_tree_shows_every_step_with_its_twigs_and_side_branch() -> void:
	var game := Games.grown()
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	var rows: Array[Dictionary] = screen.tree_model()
	assert_eq(rows.size(), ThreeTrees.STEPS, "no choices above the top")
	for row: Dictionary in rows:
		assert_eq(row["twigs"].size(), 2, "two bare twigs on step %d" % row["step"])
		assert_true(not row["side"].is_empty(), "a side branch on step %d" % row["step"])
		var twig: Button = screen.pill(row["twigs"][0]["id"])
		assert_eq(twig.text, "", "a twig is an icon")
		assert_true(twig.tooltip_text != "", "a twig names itself")
	phone.free()


func test_a_tap_on_a_closed_choice_shows_why() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	var closed := _closed_choice(game)
	assert_true(not closed.is_empty(), "the trees have a closed choice")
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab(ThreeTrees.trait_by_id(closed["id"])["tree"])
	await Phone.lay_out()
	var pill: Button = screen.pill(closed["id"])
	assert_true(pill.modulate.a < 1.0, "a closed choice is faded")
	pill.pressed.emit()
	await Phone.lay_out()
	var card: Control = screen.get_node("%SheetColumn")
	assert_true(card.all_text().contains(closed["reason"]), "the card says why")
	assert_true((screen.get_node("%UnlockButton") as Button).disabled, "it cannot evolve")
	phone.free()


func test_a_swipe_sideways_changes_the_tree() -> void:
	var phone := await _open(Games.fresh())
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	var area: Control = screen.get_node("%TreeArea")
	var from := area.get_global_rect().get_center()
	_swipe(phone, from, from + Vector2(-300, 10))
	assert_eq(screen.tab(), "senses", "a swipe to the left shows the next tree")
	_swipe(phone, from, from + Vector2(300, 0))
	assert_eq(screen.tab(), "body", "a swipe to the right shows the one before")
	_swipe(phone, from, from + Vector2(20, 300))
	assert_eq(screen.tab(), "body", "a drag up or down changes nothing")
	assert_true(not (screen.get_node("%Sheet") as Control).visible, "a swipe opens no card")
	phone.free()


func test_the_arrows_change_the_group_and_other_groups_show_their_answers() -> void:
	var game := Games.offered()
	var other := Games.settle_elsewhere(game)
	Games.bring(game, other, "hunters", ["hunters"])
	var answer := ThreeTrees.answer("hunters", "body", 1)
	assert_true(game.three.unlock(game, answer["id"], other), "the other group answers")
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	var home := Games.home_biome(game)
	assert_eq(screen.group(), home, "opens on the home group")
	assert_true((screen.get_node("%NextGroupButton") as Button).visible, "two groups, arrows")
	var others: Label = screen.get_node("%TreeArea").find_child("Others*", false, false)
	assert_true(others != null and others.text.contains(game.biome_name(other)), "small, by land")
	(screen.get_node("%NextGroupButton") as Button).pressed.emit()
	await Phone.lay_out()
	assert_eq(screen.group(), other)
	assert_eq((screen.get_node("%LandLabel") as Label).text, game.biome_name(other))
	assert_eq(screen.tree_model()[0]["side"]["role"], "answer", "its own answer, no glow")
	phone.free()


func test_a_tab_with_an_offer_glows_gold_and_the_screen_opens_on_it() -> void:
	var game := Games.offered()
	game.set_meta(&"three_tree_tab", "metabolism")
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	assert_eq(screen.tab(), "body", "the tab with the gold branch")
	assert_true(screen.tab_glows("body"))
	assert_true(not screen.tab_glows("metabolism"), "no step for an answer there yet")
	var body_tab: Button = screen.get_node("%Tabs/BodyTab")
	assert_eq(body_tab.get_theme_stylebox("normal").get("line"), PlanetPalette.ACTION, "gold")
	var plain: Button = screen.get_node("%Tabs/MetabolismTab")
	assert_true(plain.get_theme_stylebox("normal").get("line") != PlanetPalette.ACTION)
	phone.free()
	var quiet := Games.fresh()
	quiet.set_meta(&"three_tree_tab", "metabolism")
	phone = await _open(quiet)
	assert_eq(Phone.screen_of(phone).tab(), "metabolism", "else the tab used last")
	phone.free()


func test_the_open_gold_tab_stays_readable_and_looks_selected() -> void:
	var phone := await _open(Games.offered())
	var screen := Phone.screen_of(phone)
	var body_tab: Button = screen.get_node("%Tabs/BodyTab")
	assert_true(body_tab.button_pressed, "the screen opens on the tab with the offer")
	var open_box := body_tab.get_theme_stylebox("pressed")
	var fill: Color = open_box.get("fill")
	assert_eq(fill, PlanetPalette.current()["foam"], "the fill of a selected tab")
	assert_eq(open_box.get("line"), PlanetPalette.ACTION, "still gold")
	var text := body_tab.get_theme_color("font_pressed_color")
	assert_true(absf(text.get_luminance() - fill.get_luminance()) > 0.4, "the name reads")
	phone.free()


func test_a_taken_step_is_tinted_unlike_an_open_choice() -> void:
	var game := Games.fresh()
	Games.grow(game, "body", 1)
	game.set_meta(&"three_tree_tab", "body")
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	var held_id := ""
	var choice_id := ""
	for row: Dictionary in screen.tree_model():
		if not row["held"].is_empty():
			held_id = row["held"]["id"]
		if not row["choices"].is_empty():
			choice_id = row["choices"][0]["id"]
	var held: Color = screen.pill(held_id).get_theme_stylebox("normal").get("fill")
	var choice: Color = screen.pill(choice_id).get_theme_stylebox("normal").get("fill")
	assert_true(held != choice, "a taken step does not look like an open choice")
	phone.free()


func test_evolve_plays_the_moment_and_the_new_branch_is_there_after_it() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	var choice := _open_choice(game, "body")
	screen.pill(choice).pressed.emit()
	await Phone.lay_out()
	var card: Control = screen.get_node("%SheetColumn")
	assert_eq(card.shown_cost(), game.three.cost(choice), "the cost in the gem")
	(screen.get_node("%UnlockButton") as Button).pressed.emit()
	assert_eq(game.three.growth.height("body"), 1, "evolved")
	var moments := screen.find_children("*", "", false, false).filter(_is_moment)
	var moment: EvolutionMoment = moments[0]
	moment.tap()
	moment.tap()
	await Phone.lay_out()
	assert_eq(screen.tree_model()[0]["held"]["id"], choice, "the new step is on the trunk")
	assert_true(screen.pill(choice) != null)
	phone.free()


func test_the_screen_shows_the_new_creature_of_the_group_shown() -> void:
	var game := Games.fresh()
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	var shown: Dictionary = screen.shown_creature()
	assert_true(not shown.is_empty(), "a creature is shown")
	assert_eq(shown, GroupCreature.of(game, screen.group()), "the group creature")
	phone.free()


func test_evolve_plays_the_moment_from_the_old_to_the_new_group_creature() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	var before := GroupCreature.of(game, screen.group())
	var choice := _open_choice(game, "body")
	screen.pill(choice).pressed.emit()
	await Phone.lay_out()
	(screen.get_node("%UnlockButton") as Button).pressed.emit()
	var moments := screen.find_children("*", "", false, false).filter(_is_moment)
	var moment: EvolutionMoment = moments[0]
	assert_eq(moment.before_creature, before, "the creature without the step")
	assert_eq(moment.after_creature, GroupCreature.of(game, screen.group()), "and with it")
	assert_true(moment.before_creature != moment.after_creature)
	assert_eq((moment.get_node("TraitName") as Label).text, game.three.name_of(choice))
	var after: Dictionary = moment.after_creature
	moment.tap()
	moment.tap()
	await Phone.lay_out()
	assert_eq(screen.shown_creature(), after, "the screen shows the new one")
	phone.free()


func test_the_cost_gem_is_red_when_the_points_fall_short() -> void:
	var game := Games.fresh()
	game.evolution_points = 0
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	screen.pill(_open_choice(game, "body")).pressed.emit()
	await Phone.lay_out()
	var card: Control = screen.get_node("%SheetColumn")
	assert_eq(card.shown_cost_color(), card.FALL_COLOR)
	phone.free()


func test_shed_takes_the_top_step_back_and_gives_half_its_cost() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	Games.grow(game, "body", 1)
	var top: String = game.three.growth.held_at("body", 1)
	var points: int = game.evolution_points
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	screen.pill(top).pressed.emit()
	await Phone.lay_out()
	var shed: Button = screen.get_node("%ShedButton")
	assert_true(shed.visible and not shed.disabled, "the top step can be shed")
	assert_true(not (screen.get_node("%UnlockButton") as Button).visible, "held: no Evolve")
	shed.pressed.emit()
	assert_eq(game.three.growth.height("body"), 0)
	assert_eq(game.evolution_points, points + floori(game.three.growth.cost(top) / 2.0))
	phone.free()


func test_an_answer_left_unused_fades_soon() -> void:
	var game := Games.grown()
	var home := Games.home_biome(game)
	for stretch: int in 2:
		game.three.groups.end_stretch({}, {}, game.three.places(), {})
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	var side: Dictionary = screen.tree_model()[0]["side"]
	assert_true(side["fades"], "%s fades soon in %s" % [side["id"], home])
	assert_true(screen.pill(side["id"]).text.contains("Fades soon"))
	phone.free()


func test_the_spark_tab_lists_its_needs_and_evolving_it_plays_the_glow() -> void:
	var game := Games.grown()
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("spark")
	await Phone.lay_out()
	var box: Control = screen.get_node("%TreeArea/SparkBox")
	var texts: Array[String] = []
	for child: Node in box.get_children():
		if child is Label:
			texts.append((child as Label).text)
	var listed := "\n".join(texts)
	for need: Dictionary in game.three.growth.spark_needs(game.evolution_points):
		assert_true(listed.contains(need["text"]), need["text"])
	assert_true(listed.contains("√"), "met needs are ticked")
	var evolve: Button = box.get_node("SparkEvolveButton")
	assert_true(not evolve.disabled)
	evolve.pressed.emit()
	assert_true(game.unlocked.has(TraitCatalog.SPARK_ID))
	var card: Control = screen.get_node("%SheetColumn")
	assert_true(card.is_bursting(), "the soft round glow")
	var moments := screen.find_children("*", "", false, false).filter(_is_moment)
	assert_true(moments.is_empty(), "no creature moment for the Spark")
	phone.free()


func test_the_tree_draws_nothing_while_nothing_changes() -> void:
	var game := Games.grown()
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	await Phone.lay_out()
	var draws: int = screen.branch_draws
	assert_true(draws > 0, "painted")
	for frame: int in 10:
		await (Engine.get_main_loop() as SceneTree).process_frame
	screen.show_changes(0.0)
	await Phone.lay_out()
	assert_eq(screen.branch_draws, draws, "no draw without a change")
	screen.show_tab("senses")
	await Phone.lay_out()
	assert_eq(screen.branch_draws, draws + 1, "one draw for a new tree")
	phone.free()


func test_the_spark_tab_builds_nothing_while_nothing_changes() -> void:
	var game := Games.grown()
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("spark")
	await Phone.lay_out()
	var evolve: Button = screen.get_node("%TreeArea/SparkBox/SparkEvolveButton")
	screen.show_changes(0.0)
	assert_true(
		screen.get_node("%TreeArea/SparkBox/SparkEvolveButton") == evolve, "the same button"
	)
	phone.free()


func test_an_open_card_follows_its_trait_when_the_tree_changes() -> void:
	var game := Games.fresh()
	game.evolution_points = Games.RICH
	Games.grow(game, "body", 1)
	var top: String = game.three.growth.held_at("body", 1)
	var phone := await _open(game)
	var screen := Phone.screen_of(phone)
	screen.show_tab("body")
	await Phone.lay_out()
	screen.pill(top).pressed.emit()
	var taken: bool = game.three.shed(game, top, "")
	assert_true(taken, "shed")
	screen.show_changes(0.0)
	assert_true((screen.get_node("%UnlockButton") as Button).visible, "a choice again: Evolve")
	assert_true(not (screen.get_node("%ShedButton") as Button).visible, "nothing to shed")
	phone.free()


func _open(game: RefCounted) -> SubViewport:
	var phone := Phone.open(Screen, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	return phone


func _is_moment(child: Node) -> bool:
	return child is EvolutionMoment


func _swipe(phone: SubViewport, from: Vector2, to: Vector2) -> void:
	for at: Vector2 in [from, to]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = at == from
		press.position = at
		press.global_position = at
		phone.push_input(press)


## The first closed choice of a tree, as {"id", "reason"}, growing the trees a step at a
## time until one shows.
func _closed_choice(game: RefCounted) -> Dictionary:
	for step: int in ThreeTrees.STEPS:
		for tree: Dictionary in ThreeTrees.trees():
			for choice: Dictionary in game.three.growth.choices(tree["id"]):
				if not choice["open"]:
					return {"id": choice["id"], "reason": choice["reason"]}
		for tree: Dictionary in ThreeTrees.trees():
			Games.grow(game, tree["id"], step + 1)
	return {}


func _open_choice(game: RefCounted, tree_id: String) -> String:
	for choice: Dictionary in game.three.growth.choices(tree_id):
		if choice["open"]:
			return choice["id"]
	return ""
