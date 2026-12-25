## The Species sheet of the map screen: the eight stats, where each weighs most, and
## the clock held while it is open.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const SpeciesDescription := preload("res://src/game/species_description.gd")
const Phone := preload("res://tests/ui/phone.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const SpeciesSheetScript := preload("res://src/game/species_sheet.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const CreatureFullView := preload("res://src/ui/creature_full_view.gd")
const Bond := preload("res://src/game/bond.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
## The most steps a test takes to find one that changes what it looks for.
const STEPS := 10
## The words a stat's line must hold, one of them, for each situation where it weighs most.
const SITUATION_WORDS := {
	"growth": ["grow"],
	"attack": ["attack"],
	"defence": ["attacker", "fight"],
	"predator": ["predator"],
	"event": ["event"],
	"spread": ["spread"],
	"move": ["moving", "moves", "way"],
}

var _drawn: Array[Dictionary] = []
var _sides: Array[int] = []


func test_the_sheet_lists_the_eight_stats_in_order() -> void:
	var screen := _open(GameState.new_game(42, true))
	screen.get_node("%TopBar").stats_pressed.emit()
	var sheet: Control = screen.get_node("SpeciesSheet")
	assert_true(sheet.visible, "the sheet opens")
	assert_eq(sheet.shown_values().keys(), TraitStats.ids() as Array)
	screen.free()


func test_each_stat_row_shows_its_icon_before_its_name() -> void:
	var screen := _open(GameState.new_game(42, true))
	screen.get_node("%TopBar").stats_pressed.emit()
	var sheet: Control = screen.get_node("SpeciesSheet")
	for stat: Dictionary in TraitStats.all():
		var row: Node = sheet.find_child(stat["id"], true, false)
		var icon: TextureRect = row.find_child("Icon", true, false)
		assert_eq(icon.texture, StatIcons.texture(stat["id"]), stat["id"])
		assert_eq(icon.modulate, Color(stat["color"]), stat["id"])
		assert_eq(icon.get_index(), 0, stat["id"])
	screen.free()


func test_the_title_is_the_species_name() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open(game)
	screen.get_node("%TopBar").stats_pressed.emit()
	assert_true(not game.species_name.is_empty(), "the species has a name")
	assert_eq(screen.get_node("SpeciesSheet").title().text, game.species_name)
	screen.free()


func test_the_values_match_the_group_stats_after_a_step() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open(game)
	var before: Dictionary = Bond.group_stats(game, game.start_region)
	var stepped := ""
	for i: int in STEPS:
		stepped = _take_a_step(game)
		if Bond.group_stats(game, game.start_region) != before:
			break
	assert_true(not stepped.is_empty(), "a step of a tree can be taken")
	var after: Dictionary = Bond.group_stats(game, game.start_region)
	assert_true(after != before, "the step changed a stat")
	screen.get_node("%TopBar").stats_pressed.emit()
	assert_eq(screen.get_node("SpeciesSheet").shown_values(), after)
	screen.free()


func test_the_sheet_opens_with_the_description_and_its_lifespan_after_a_step() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open(game)
	var sheet: Control = screen.get_node("SpeciesSheet")
	screen.get_node("%TopBar").stats_pressed.emit()
	var before := Lifespan.of_species(game)
	assert_eq(sheet.description_text(), SpeciesDescription.of(game))
	assert_true(
		sheet.description_text().begins_with(
			(
				"The %s live about %s years."
				% [game.species_name, GameState.grouped(Lifespan.rounded(before))]
			)
		),
		sheet.description_text()
	)
	var row: Node = sheet.find_child("About", true, false)
	var picture: Node = sheet.find_child("Creature", true, false)
	assert_eq(
		row.get_index(), picture.get_index() + 1, "the description comes right under the picture"
	)
	assert_eq((row.find_child("Line", true, false) as Label).text, sheet.LIFESPAN_LINE)
	for i: int in STEPS:
		if Lifespan.of_species(game) > before:
			break
		_take_a_step(game)
	sheet.close()
	screen.get_node("%TopBar").stats_pressed.emit()
	var after := Lifespan.of_species(game)
	assert_true(after > before, "a step raised the lifespan: %d after %d" % [after, before])
	var lifespan := "live about %s years." % GameState.grouped(Lifespan.rounded(after))
	assert_true(sheet.description_text().contains(lifespan), sheet.description_text())
	screen.free()


func test_the_picture_of_the_creature_comes_right_under_the_tabs() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open(game)
	var sheet: Control = screen.get_node("SpeciesSheet")
	_open_with_fake_drawer(screen)
	var list: Node = sheet.find_child("StatList", true, false)
	assert_eq(list.get_child(0).name, &"GroupTabs", "the tabs of the groups come first")
	var picture: Control = list.get_child(1)
	assert_eq(picture.name, &"Creature")
	assert_eq(picture.get_script(), CreatureView)
	assert_eq(picture.mouse_filter, Control.MOUSE_FILTER_PASS, "a tap opens it, a drag scrolls")
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_eq(picture.get_child_count(), 1, "nothing but the creature")
	assert_eq(picture.get_child(0), (picture as CreatureView).shown_picture(), "its picture")
	var biome := GroupCreature.shown_biome(game)
	assert_eq(_drawn, [GroupCreature.of(game, biome)] as Array[Dictionary], "the group's creature")
	screen.free()


func test_after_a_step_the_sheet_shows_the_new_creature() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open(game)
	var sheet: Control = screen.get_node("SpeciesSheet")
	_open_with_fake_drawer(screen)
	await (Engine.get_main_loop() as SceneTree).process_frame
	var biome := GroupCreature.shown_biome(game)
	var before := GroupCreature.of(game, biome)
	var stepped := _take_a_step(game)
	assert_true(not stepped.is_empty(), "a step of a tree can be taken")
	sheet.close()
	screen.get_node("%TopBar").stats_pressed.emit()
	await (Engine.get_main_loop() as SceneTree).process_frame
	var after := GroupCreature.of(game, biome)
	assert_true(after != before, "the step changed the creature")
	assert_eq(_drawn[-1], after, "the sheet draws the new creature")
	screen.free()


func test_a_closed_sheet_does_not_animate() -> void:
	var screen := _open(GameState.new_game(42, true))
	var sheet: Control = screen.get_node("SpeciesSheet")
	screen.get_node("%TopBar").stats_pressed.emit()
	var picture: Control = sheet.find_child("Creature", true, false)
	assert_true(picture.is_processing(), "the open sheet's creature moves")
	sheet.close()
	assert_true(not picture.is_processing(), "the closed sheet's creature stands still")
	var still: Array[Vector2] = _scales(picture)
	for frame: int in 5:
		await (Engine.get_main_loop() as SceneTree).process_frame
	assert_eq(_scales(picture), still)
	screen.free()


func test_the_clock_runs_while_the_sheet_is_open() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open(game)
	screen.get_node("%StayButton").pressed.emit()
	(screen.get_node("%SpeedBar").get_node("Speed10Button") as Button).pressed.emit()
	screen.get_node("%TopBar").stats_pressed.emit()
	assert_true(screen.get_node("SpeciesSheet").visible, "the sheet is open")
	assert_true(screen.clock_runs(), "the clock runs while the sheet is open")
	screen.free()


## The Life line alone is one small line of text, so the whole stats column beside the
## top bar's buttons is the tap target. A tap just below its top edge still opens the sheet.
func test_a_tap_on_the_life_line_opens_the_sheet() -> void:
	var game := GameState.new_game(42, true)
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	var screen := Phone.screen_of(phone)
	# Seed 42 opens on a choice, whose popup takes every tap until it is answered.
	screen.get_node("%StayButton").pressed.emit()
	await Phone.lay_out()
	var target := (screen.get_node("%TopBar/%Values") as Control).get_global_rect()
	assert_true(
		target.size.y >= Phone.ICON_TAP_HEIGHT - Phone.SLACK,
		"the tap target is %d px high" % target.size.y
	)
	var at := Vector2(target.get_center().x, target.position.y + 4.0)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = at
		click.global_position = at
		click.pressed = pressed
		phone.push_input(click, true)
	assert_true(screen.get_node("SpeciesSheet").visible, "the sheet opens")
	phone.free()


func test_each_line_names_the_situations_where_the_stat_weighs_most() -> void:
	for situation: String in TraitStats.SITUATIONS:
		assert_true(SITUATION_WORDS.has(situation), situation)
	for stat: Dictionary in TraitStats.all():
		var line: String = String(stat.get("line", "")).to_lower()
		assert_true(not line.is_empty(), "%s has a line" % stat["id"])
		for situation: String in TraitStats.weighs_most(stat):
			var named := false
			for word: String in SITUATION_WORDS[situation]:
				named = named or line.contains(word)
			assert_true(named, "%s: %s names %s" % [stat["id"], line, situation])


func test_each_row_shows_the_line_of_its_stat() -> void:
	var screen := _open(GameState.new_game(42, true))
	screen.get_node("%TopBar").stats_pressed.emit()
	var sheet: Control = screen.get_node("SpeciesSheet")
	for stat: Dictionary in TraitStats.all():
		var row: Node = sheet.find_child(stat["id"], true, false)
		assert_eq((row.find_child("Line", true, false) as Label).text, stat["line"])
	screen.free()


## The points of each layer of a CreatureView, as it drew them, before any fit or motion.
func _shapes(view: Control) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for layer: Node2D in view.layers():
		found.append(layer.shapes.points)
	return found


func _shapes_of(game: RefCounted) -> Array[PackedVector2Array]:
	var view := CreatureView.new()
	view.show_form(CreatureForm.of(game.world_seed, game.planet, game.species_traits()))
	var found := _shapes(view)
	view.free()
	return found


func _scales(view: Control) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for layer: Node2D in view.layers():
		found.append(layer.scale)
	return found


func _open(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func test_on_the_three_trees_the_sheet_shows_the_new_creature_and_keeps_its_pictures() -> void:
	var game := GameState.new_game(42, true)
	var sheet: Control = SpeciesSheetScript.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(sheet)
	sheet.open(game)
	var picture: CreatureView = sheet.find_child("Creature", true, false)
	_drawn.clear()
	picture.drawer = _fake_draw
	sheet.close()
	sheet.open(game)
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_true(picture.layers().is_empty(), "no layers of the old drawing")
	var biome := GroupCreature.shown_biome(game)
	assert_eq(_drawn, [GroupCreature.of(game, biome)] as Array[Dictionary])
	assert_true(picture.shown_picture().visible)
	sheet.close()
	sheet.open(game)
	assert_eq(sheet.find_child("Creature", true, false), picture, "the same view")
	assert_eq(_drawn.size(), 1, "opening the sheet again draws nothing")
	var full: Control = sheet.full_view()
	full.creature().drawer = _fake_draw
	_tap(picture)
	await (Engine.get_main_loop() as SceneTree).process_frame
	assert_true(sheet.shows_full_view(), "a tap opens the full view")
	assert_eq(_drawn.size(), 2, "the full view draws its own picture")
	assert_eq(_sides[-1], CreatureFullView.PICTURE_SIDE, "large enough to zoom in")
	sheet.free()


func test_on_the_three_trees_the_sheet_has_a_page_for_each_group() -> void:
	var game := GameState.new_game(42, true)
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var other := -1
	for region: Dictionary in game.region_map.regions:
		if region["biome"] != home:
			other = region["id"]
			break
	game.populations[other] = 1234
	game.three.sync_groups(game)
	var answer := _give_an_answer(game, home)
	var sheet: Control = SpeciesSheetScript.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(sheet)
	sheet.open(game)
	assert_eq(sheet.shown_group(), home, "the group at home first")
	var tabs: Array[Button] = sheet.group_tabs()
	assert_eq(tabs.size(), 2, "a tab per group")
	var answer_name: String = game.three.name_of(answer)
	var answers: Label = sheet.find_child("Answers", true, false)
	assert_true(answers.text.contains(answer_name), answers.text)
	var traits: Label = sheet.find_child("Traits", true, false)
	for trait_id: String in game.three.growth.held():
		assert_true(traits.text.contains(game.three.name_of(trait_id)), traits.text)
	var other_biome: String = game.region_map.regions[other]["biome"]
	for tab: Button in tabs:
		if tab.text == game.biome_name(other_biome):
			tab.pressed.emit()
	assert_eq(sheet.shown_group(), other_biome, "the tab opens the other group's page")
	answers = sheet.find_child("Answers", true, false)
	assert_eq(answers.text, SpeciesSheetScript.NO_ANSWERS, "its answers are its own")
	var people: Label = sheet.find_child("People", true, false)
	assert_true(people.text.contains("1,234"), people.text)
	assert_eq(sheet.find_children("Traits", "Label", true, false).size(), 1, "listed once")
	assert_eq(sheet.group_tabs().size(), 2, "the tabs stay")
	sheet.free()


## Takes steps until the group in biome can be given a free answer, gives it, and returns
## its id.
func _give_an_answer(game: RefCounted, biome: String) -> String:
	game.evolution_points = 10000
	for i: int in 10:
		var free: Array[String] = game.three.groups.free_answers(biome)
		if not free.is_empty():
			game.three.give(biome, free[0])
			return free[0]
		for offer: Dictionary in game.three.open_now(game):
			if offer["biome"] == "":
				game.unlock(offer["id"], offer["biome"])
				break
	assert_true(false, "no free answer in %s" % biome)
	return ""


## Takes the first step of a tree that the species can take now, with the points it
## needs, and returns its id, or "" when there is none.
func _take_a_step(game: RefCounted) -> String:
	game.evolution_points = 10000
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] == "" and offer["id"] != TraitCatalog.SPARK_ID:
			if game.unlock(offer["id"], offer["biome"]):
				return offer["id"]
	return ""


## Opens the Species sheet of screen with _fake_draw as the drawer of its creature: the
## view exists only once the sheet has opened, so it opens, closes and opens again.
func _open_with_fake_drawer(screen: Control) -> void:
	var sheet: Control = screen.get_node("SpeciesSheet")
	screen.get_node("%TopBar").stats_pressed.emit()
	(sheet.find_child("Creature", true, false) as CreatureView).drawer = _fake_draw
	sheet.close()
	_drawn.clear()
	screen.get_node("%TopBar").stats_pressed.emit()


func _fake_draw(_parent: Node, creature: Dictionary, side: int) -> Texture2D:
	_drawn.append(creature)
	_sides.append(side)
	return ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))


func _tap(picture: Control) -> void:
	for pressed: bool in [true, false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = pressed
		press.global_position = picture.get_global_rect().get_center()
		picture.gui_input.emit(press)
