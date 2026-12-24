## The trait card on the tree's sheet: its stat chips, what it leaves out, and evolving.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const GameState := preload("res://src/game/game_state.gd")
const TraitCard := preload("res://src/game/trait_card.gd")
const Story := preload("res://src/evolution/story.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const PREDATOR := "test_stalker"
const LOST_GUARD := "No longer sends the Test Stalker fleeing"


func test_chips_show_the_species_value_now_and_after_a_trait_with_a_downside() -> void:
	var game := _game_with_tusks()
	var screen := _open_screen(game)
	_tap(screen, "tusks")
	var chips: Control = screen.get_node("%Body/Chips")
	assert_eq(chips.get_child_count(), 2, "one chip per changed stat")
	# The root gives Strength +1 over the base of 5; tusks give Strength +2 and Speed −2.
	_expect_chip(chips.get_node("strength"), "Strength 6", "8", TraitCard.RISE_COLOR)
	_expect_chip(chips.get_node("speed"), "Speed 5", "3", TraitCard.FALL_COLOR)
	screen.free()


func test_chips_of_a_held_trait_show_the_change_it_made() -> void:
	var game := _game_with_tusks()
	game.unlocked.append("tusks")
	var chips := TraitCard.chips(game, game.tree[1])
	assert_eq(chips[0], {"id": "strength", "name": "Strength", "now": 6, "after": 8})
	assert_eq(chips[1], {"id": "speed", "name": "Speed", "now": 5, "after": 3})


func test_the_card_has_no_tier_no_percent_and_no_cause_line() -> void:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	game.populations[1] = 10
	var screen := _open_screen(game)
	var card: Control = screen.get_node("%SheetColumn")
	for entry: Dictionary in game.tree:
		_tap(screen, entry["id"])
		var text: String = card.all_text()
		# The Spark's need names the tier of the traits it counts, as issue #480 words it.
		if entry["id"] == TraitCatalog.SPARK_ID:
			for requirement: Dictionary in game.requirements(entry["id"]):
				if (requirement["text"] as String).begins_with("Hold "):
					text = text.replace(requirement["text"], "")
		# The links to opposites and parents name their tier, as issue #494 words them.
		for link: Node in card.find_children("Link_*", "Button", true, false):
			text = text.replace((link as Button).text, "")
		var cause := Story.trait_cause(entry, game.planet, game.chemistry["id"])
		assert_true(not text.to_lower().contains("tier"), text)
		assert_true(not text.contains("%"), text)
		assert_true(not text.to_lower().contains(cause.to_lower()), "%s in %s" % [cause, text])
	screen.free()


func test_evolving_ends_with_the_trait_held() -> void:
	var game := _game_with_tusks()
	game.evolution_points = 50
	var screen := _open_screen(game)
	_tap(screen, "tusks")
	var card: Control = screen.get_node("%SheetColumn")
	var evolve: Button = screen.get_node("%UnlockButton")
	assert_eq(evolve.text, TraitCard.EVOLVE_TEXT)
	evolve.pressed.emit()
	assert_true(game.unlocked.has("tusks"), "evolved at once")
	var moment: Control = screen.get_node("EvolutionMoment")
	moment.tap()
	moment.tap()
	assert_true(not evolve.visible, "no Evolve on a held trait")
	assert_true(screen.get_node("%ShedButton").visible, "the card shows it held")
	assert_true(card.all_text().contains(game.can_unlock("tusks")), card.all_text())
	screen.free()


func test_the_burst_glows_behind_the_icon_and_fades_again() -> void:
	var screen := _open_screen(_game_with_tusks())
	_tap(screen, "tusks")
	var card: Control = screen.get_node("%SheetColumn")
	var glow: Control = screen.get_node("%KindIcon/Glow")
	assert_eq(glow.modulate.a, 0.0, "no glow before")
	var burst: Tween = card.burst()
	burst.custom_step(TraitCard.BURST_SECONDS / 2)
	assert_true(is_equal_approx(glow.modulate.a, 1.0), "bright halfway")
	assert_true(glow.show_behind_parent, "behind the icon")
	burst.custom_step(TraitCard.BURST_SECONDS)
	assert_eq(glow.modulate.a, 0.0, "gone after")
	assert_true(not card.is_bursting(), "the burst ends")
	screen.free()


func test_a_rare_trait_shimmers_and_a_plain_one_does_not() -> void:
	var game := _game_with_tusks()
	game.tree[1]["rare"] = true
	var screen := _open_screen(game)
	var card: Control = screen.get_node("%SheetColumn")
	_tap(screen, "tusks")
	assert_true(card.is_shimmering(), "rare")
	_tap(screen, "root")
	assert_true(not card.is_shimmering(), "plain")
	screen.free()


func test_the_card_shows_the_lifespan_only_when_the_trait_changes_it() -> void:
	var game := _game_with_tusks()
	var shell := _entry("shell", 2, ["root"])
	shell["stats"] = {"toughness": 3}
	game.tree.append(shell)
	var screen := _open_screen(game)
	_tap(screen, "tusks")
	assert_true(not screen.get_node("%Body").has_node("Lifespan"), "tusks leave it alone")
	_tap(screen, "shell")
	# Every stat starts at 5: 95 years, and 3 more toughness double it.
	var lifespan: Control = screen.get_node("%Body/Lifespan")
	assert_eq((lifespan.get_node("Now") as Label).text, "Lifespan 95")
	assert_eq((lifespan.get_node("After") as Label).text, "190 years")
	screen.free()


func test_the_lifespan_of_a_held_trait_shows_the_change_it_made() -> void:
	var game := _game_with_tusks()
	var shell := _entry("shell", 2, ["root"])
	shell["stats"] = {"toughness": 3}
	game.tree.append(shell)
	game.unlocked.append("shell")
	assert_eq(TraitCard.lifespans(game, shell), {"now": 95, "after": 190})
	assert_eq(TraitCard.lifespans(game, game.tree[1]), {"now": 190, "after": 190})


func test_the_first_line_of_what_a_trait_does_names_its_kind_of_step() -> void:
	var game := _game_with_forms()
	var expected := {
		"shell": "Grows: adds Shell to the body",
		"plates": "Reshapes: Shell becomes Plates",
		"armored_eye": "Fuses: Shell and Eye",
	}
	for id: String in expected:
		var first: Dictionary = TraitCard.does(game, id)[0]
		assert_eq(first["text"], expected[id], id)
		assert_eq(first["glyph"], TraitCard.Glyph.LEADS, id)
		assert_true(not first["warning"], id)


func test_a_trait_with_upkeep_shows_an_upkeep_chip_in_the_warning_colour() -> void:
	var game := _game_with_forms()
	var screen := _open_screen(game)
	_tap(screen, "plates")
	var label: Label = screen.get_node("%Body/Chips/Upkeep").find_child("*", true, false)
	assert_eq(label.text, "Upkeep +2")
	assert_eq(label.get_theme_color("font_color"), TraitCard.WARNING_COLOR)
	_tap(screen, "shell")
	assert_true(not screen.get_node("%Body/Chips").has_node("Upkeep"), "no upkeep, no chip")
	screen.free()


func test_a_reshape_lists_the_stats_and_guards_it_loses_in_red() -> void:
	var game := _game_with_forms()
	game.unlocked.append("shell")
	var losses := TraitCard.does(game, "plates").filter(
		func(line: Dictionary) -> bool: return line["warning"]
	)
	var texts: Array = losses.map(func(line: Dictionary) -> String: return line["text"])
	# The shell's toughness 3 against the plates' 1, and all of the shell's speed.
	assert_eq(texts, ["−2 toughness", "−2 speed", LOST_GUARD])
	assert_true(TraitCard.losses(game, game.tree[1]).is_empty(), "a grow step loses nothing")
	# The chip agrees: its after leaves the shell out, 5 + 1, not 5 + 3 + 1.
	var toughness: Dictionary = TraitCard.chips(game, game.tree[2])[0]
	assert_eq(toughness, {"id": "toughness", "name": "Toughness", "now": 8, "after": 6})


func test_a_reshape_of_a_trait_the_species_does_not_hold_loses_nothing() -> void:
	var game := _game_with_forms()
	assert_true(TraitCard.losses(game, game.tree[2]).is_empty(), "shell not held")
	var red := TraitCard.does(game, "plates").filter(
		func(line: Dictionary) -> bool: return line["warning"]
	)
	assert_true(red.is_empty(), str(red))
	# The chip and the lines agree: a gain, and no loss of the same stat.
	var toughness: Dictionary = TraitCard.chips(game, game.tree[2])[0]
	assert_eq(toughness["after"] - toughness["now"], 1)


func test_a_reshape_loses_no_stat_the_new_trait_gives_as_much_of() -> void:
	var game := _game_with_forms()
	game.tree[2]["stats"] = {"toughness": 4, "speed": 2}
	game.unlocked.append("shell")
	assert_eq(TraitCard.losses(game, game.tree[2]), [LOST_GUARD] as Array[String])


func test_a_reshape_keeps_a_guard_that_an_active_trait_still_gives() -> void:
	var game := _game_with_forms()
	game.unlocked.append("shell")
	game.tree[2]["protects"] = [PREDATOR]
	assert_true(not TraitCard.losses(game, game.tree[2]).has(LOST_GUARD), "the new trait")
	game.tree[2]["protects"] = []
	game.tree[3]["protects"] = [PREDATOR]
	game.unlocked.append("eye")
	assert_true(not TraitCard.losses(game, game.tree[2]).has(LOST_GUARD), "the eye")


func test_a_reshaped_away_trait_says_what_it_became_and_cannot_be_evolved() -> void:
	var game := _game_with_forms()
	game.unlocked.append_array(["shell", "plates"])
	var screen := _open_screen(game)
	_tap(screen, "shell")
	var text: String = screen.get_node("%SheetColumn").all_text()
	assert_true(text.contains("Reshaped into Plates"), text)
	assert_true(not text.contains(game.can_unlock("shell")), text)
	assert_true(not screen.get_node("%UnlockButton").visible, "no Evolve")
	screen.free()


func test_a_fusion_needs_both_parents() -> void:
	var game := _game_with_forms()
	var screen := _open_screen(game)
	_tap(screen, "armored_eye")
	var text: String = screen.get_node("%SheetColumn").all_text()
	assert_true(text.contains("After both: Shell and Eye"), text)
	screen.free()


func _expect_chip(chip: Control, now: String, after: String, color: Color) -> void:
	var now_label: Label = chip.find_child("Now", true, false)
	var after_label: Label = chip.find_child("After", true, false)
	assert_eq(now_label.text, now)
	assert_eq(after_label.text, after)
	assert_eq(after_label.get_theme_color("font_color"), color, now)


func _game_with_tusks() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var root := _entry("root", 1, [])
	root["stats"] = {"strength": 1}
	var tusks := _entry("tusks", 2, ["root"])
	tusks["stats"] = {"strength": 2, "speed": -2}
	game.tree = [root, tusks]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	return game


## Root; shell grows from it and guards against PREDATOR; plates reshape the shell with
## upkeep 2; eye grows from root; the armored eye fuses shell and eye.
func _game_with_forms() -> RefCounted:
	# Old tree: goes with its code
	var game := GameState.new_game(42, true, false)
	var root := _entry("root", 1, [])
	var shell := _entry("shell", 2, ["root"])
	shell["stats"] = {"toughness": 3, "speed": 2}
	shell["protects"] = [PREDATOR]
	var plates := _entry("plates", 3, ["shell"])
	plates["stats"] = {"toughness": 1}
	plates["step"] = "reshape"
	plates["reshapes"] = "shell"
	plates["upkeep"] = 2
	var eye := _entry("eye", 2, ["root"])
	eye["kind"] = "sense"
	var armored_eye := _entry("armored_eye", 3, ["shell", "eye"])
	armored_eye["fusion"] = true
	game.tree = [root, shell, plates, eye, armored_eye]
	game.unlocked = ["root"] as Array[String]
	game.starting_count = 1
	game.predator_kinds = {
		PREDATOR: {"id": PREDATOR, "name": "Test Stalker", "protected_by": []},
	}
	return game


func _entry(id: String, tier: int, after: Array) -> Dictionary:
	return {
		"id": id,
		"name": id.capitalize(),
		"description": "A made-up trait.",
		"kind": "body",
		"tier": tier,
		"after": after,
		"excludes": [],
		"requires": {},
	}


func _tap(screen: Control, trait_id: String) -> void:
	(screen.get_node("%Canvas").get_node(NodePath(trait_id)) as Button).pressed.emit()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
