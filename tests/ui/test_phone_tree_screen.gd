## The skill tree as a phone shows it, beyond the fit checks in test_phone_screens.gd,
## which is at its limit of lines.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const TraitCard := preload("res://src/game/trait_card.gd")
const TraitWorth := preload("res://src/game/trait_worth.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const TraitTies := preload("res://src/game/trait_ties.gd")

const SEEDS := 6
const LINK_SEEDS: Array[int] = [7, 27, 42]
const EXTRA_OPPOSITES := 5


func test_the_tree_screen_shows_the_seed_of_life_as_its_root_on_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		var label := "seed %d" % seed_value
		var canvas: Control = screen.get_node("%Canvas")
		var root: Button = canvas.get_node("seed_of_life")
		var scroll: Control = screen.get_node("%Scroll")
		assert_true(
			scroll.get_global_rect().encloses(root.get_global_rect()), "%s: root in view" % label
		)
		for entry: Dictionary in game.tree:
			var other: Button = canvas.get_node(NodePath(entry["id"]))
			assert_true(
				other.position.x >= root.position.x,
				"%s: %s left of the root" % [label, entry["id"]]
			)
			assert_true(
				other.position.y >= root.position.y, "%s: %s above the root" % [label, entry["id"]]
			)
		phone.free()


## The Shed button of a held trait says why it stays: the held child with the longest name
## builds on it.
func test_the_tree_sheet_of_a_held_trait_with_its_shed_reason_fits_a_phone() -> void:
	for seed_value: int in SEEDS:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var child := _longest_named_child(game)
		var parent: String = child["after"][0]
		game.unlocked.append_array([parent, child["id"]] as Array[String])
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		(screen.get_node("%Canvas").get_node(NodePath(parent)) as Button).pressed.emit()
		await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
		await Phone.lay_out()
		var found := Phone.problems(phone)
		# The first few are enough to see what is wrong.
		assert_true(found.is_empty(), "seed %d: %s" % [seed_value, "; ".join(found.slice(0, 3))])
		phone.free()


static func _longest_named_child(game: RefCounted) -> Dictionary:
	var longest := {}
	for entry: Dictionary in game.tree:
		if int(entry["tier"]) < 2:
			continue
		if longest.is_empty() or entry["name"].length() > longest["name"].length():
			longest = entry
	return longest


## The card at its tallest: a rare reshape step with upkeep that changes every stat, with
## the longest description, conditions, its step, the land it opens, the trait it closes,
## and a red loss for every stat and every predator guard. Its body scrolls inside the
## sheet.
func test_the_tree_screen_with_the_tallest_card_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	var id := _make_tallest_card(game)
	var lines := TraitCard.does(game, id).map(func(line: Dictionary) -> String: return line["text"])
	assert_true(String(lines[0]).begins_with("Reshapes: "), lines[0])
	var stat_losses := lines.filter(
		func(line: String) -> bool: return line.begins_with(TraitStats.MINUS)
	)
	var guard_losses := lines.filter(func(line: String) -> bool: return line.ends_with("fleeing"))
	assert_eq(stat_losses.size(), TraitStats.ids().size(), "a loss per stat: %s" % [lines])
	assert_eq(guard_losses.size(), game.predator_kinds.size(), "a loss per predator")
	# The step line, the opens and closes lines, and the losses. No thrives line: the
	# reshape loses some of every stat, so it fits no land better.
	assert_true(String(lines[1]).begins_with("Opens "), lines[1])
	assert_true(String(lines[2]).begins_with("Closes while you hold it: "), lines[2])
	var expected := 1 + 2 + stat_losses.size() + guard_losses.size()
	assert_eq(lines.size(), expected, "%s" % [lines])
	var phone := Phone.open(TreeScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	(screen.get_node("%Canvas").get_node(NodePath(id)) as Button).pressed.emit()
	await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
	await Phone.lay_out()
	assert_true(screen.get_node("%Body/Chips").has_node("Upkeep"), "the upkeep chip")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	var sheet: Control = screen.get_node("%Sheet")
	assert_true(sheet.size.y <= TreeScreen.MAX_SHEET_HEIGHT + Phone.SLACK, "%d px" % sheet.size.y)
	var details_scroll: ScrollContainer = screen.get_node("%DetailsScroll")
	var body: Control = screen.get_node("%Body")
	assert_true(body.size.y > details_scroll.size.y, "the body scrolls inside the card")
	phone.free()


## The sheet with the most links: the trait with the most opposites and parents, given
## five more opposites, so its links to tap scroll inside the sheet.
func test_the_tree_sheet_with_the_most_links_fits_a_phone() -> void:
	for seed_value: int in LINK_SEEDS:
		var game := GameState.new_game(seed_value, true)
		var chosen := _most_linked(game)
		var extra := 0
		for other: Dictionary in game.tree:
			var free: bool = (
				other != chosen
				and int(other["tier"]) == int(chosen["tier"])
				and not (chosen.get("excludes", []) as Array).has(other["id"])
			)
			if free and extra < EXTRA_OPPOSITES:
				chosen["excludes"] = (chosen.get("excludes", []) as Array) + [other["id"]]
				other["excludes"] = (other.get("excludes", []) as Array) + [chosen["id"]]
				extra += 1
		var phone := Phone.open(
			TreeScreenScene, func(screen: Control) -> void: screen.start_with(game)
		)
		await Phone.lay_out()
		var screen := Phone.screen_of(phone)
		(screen.get_node("%Canvas").get_node(NodePath(chosen["id"])) as Button).pressed.emit()
		await screen.get_tree().create_timer(TreeScreen.SLIDE_SECONDS + 0.1).timeout
		await Phone.lay_out()
		var links := screen.get_node("%Sheet").find_children("Link_*", "Button", true, false)
		var label := "seed %d" % seed_value
		assert_true(links.size() >= EXTRA_OPPOSITES, "%s: %d links" % [label, links.size()])
		var found := Phone.problems(phone)
		assert_true(found.is_empty(), "%s: %s" % [label, "; ".join(found.slice(0, 3))])
		phone.free()


static func _most_linked(game: RefCounted) -> Dictionary:
	var most := {}
	var most_links := -1
	for entry: Dictionary in game.tree:
		var links := TraitTies.opposites(game, entry["id"]).size()
		links += TraitTies.fusion_parents(game, entry["id"]).size()
		if int(entry["tier"]) > TraitCatalog.ROOT_TIER and links > most_links:
			most = entry
			most_links = links
	return most


## Turns a tier 1 trait of game into the tallest card, a reshape of the root, which gets
## every stat and guards against every predator, and returns its id.
static func _make_tallest_card(game: RefCounted) -> String:
	var longest := ""
	var chosen: Dictionary = {}
	for entry: Dictionary in game.tree:
		if String(entry["description"]).length() > longest.length():
			longest = entry["description"]
		var opens_both: bool = (
			not game.opens_ground(entry["id"]).is_empty()
			and not TraitWorth.opens(game, entry["id"]).is_empty()
		)
		if chosen.is_empty() and int(entry["tier"]) == 1 and opens_both:
			chosen = entry
	var others: Array = game.tree.filter(
		func(other: Dictionary) -> bool: return other != chosen and int(other["tier"]) == 1
	)
	var rival: Dictionary = others[0]
	chosen[SkillTree.RARE] = true
	chosen["description"] = longest
	chosen["requires"] = {"light": {"min": 0}, "temperature": {"min": 0}}
	chosen["excludes"] = [rival["id"]]
	rival["excludes"] = [chosen["id"]]
	var stats := {}
	for stat_id: String in TraitStats.ids():
		stats[stat_id] = 3
	chosen[TraitStats.FIELD] = stats
	var root: Dictionary = game.tree_index.entry(game.tree, chosen["after"][0])
	var root_stats := {}
	for stat_id: String in TraitStats.ids():
		root_stats[stat_id] = 4
	# Above the chosen trait's 3, so the reshape loses some of every stat.
	root[TraitStats.FIELD] = root_stats
	root["protects"] = game.predator_kinds.keys()
	chosen[TraitCatalog.STEP] = TraitCatalog.RESHAPE
	chosen[TraitCatalog.RESHAPES] = root["id"]
	chosen[TraitCatalog.UPKEEP] = 3
	# A tree does not change during a game: only another array tells the stat sheets.
	game.tree = game.tree.duplicate()
	return chosen["id"]
