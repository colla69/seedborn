## The look of the tree screen: clear states, a colour per band and stats that read.
extends "res://tests/test_case.gd"

const TreeScreenScene := preload("res://src/game/tree_screen.tscn")
const TreeScreen := preload("res://src/game/tree_screen.gd")
const TreeCard := preload("res://src/game/tree_card.gd")
const GameState := preload("res://src/game/game_state.gd")
const TraitGenerator := preload("res://src/evolution/trait_generator.gd")

const MIN_BRIGHTNESS_GAP := 0.08
const MIN_CONTRAST := 4.5


func test_owned_affordable_and_locked_traits_have_fills_apart_in_brightness() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = 1000
	var screen := _open_screen(game)
	var fills := {}
	for entry: Dictionary in game.tree:
		var state: GameState.NodeState = game.node_state(entry["id"])
		if not fills.has(state):
			fills[state] = _fill(screen, entry["id"])
	var owned: Color = fills[GameState.NodeState.UNLOCKED]
	var affordable: Color = fills[GameState.NodeState.CAN_UNLOCK]
	var locked: Color = fills[GameState.NodeState.LOCKED]
	_expect_apart(owned, affordable, "owned and affordable")
	_expect_apart(affordable, locked, "affordable and locked")
	_expect_apart(owned, locked, "owned and locked")
	screen.free()


func test_every_life_chemistry_keeps_owned_traits_apart_from_affordable_ones() -> void:
	var affordable: Color = TreeScreen.LOOKS[GameState.NodeState.CAN_UNLOCK]["fill"]
	var locked: Color = TreeScreen.LOOKS[GameState.NodeState.LOCKED]["fill"]
	for chemistry: String in TreeScreen.CHEMISTRY_COLORS:
		var owned: Color = TreeScreen.CHEMISTRY_COLORS[chemistry]
		_expect_apart(owned, affordable, "%s and affordable" % chemistry)
		_expect_apart(owned, locked, "%s and locked" % chemistry)


func test_a_medallion_shows_its_band_colour_while_open_and_grey_otherwise() -> void:
	var game := GameState.new_game(42, true)
	var screen := _open_screen(game)
	var canvas: Control = screen.get_node("%Canvas")
	var banded := {}
	for entry: Dictionary in game.tree:
		var card: Button = canvas.get_node(NodePath(entry["id"]))
		assert_true(not card.has_node("Stripe"), "%s has no stripe" % entry["id"])
		var shown: Color = card.medallion_color()
		if entry["id"] == TraitGenerator.ROOT_ID:
			assert_eq(shown, screen._chemistry_color(), "the root in the chemistry colour")
			continue
		var state: GameState.NodeState = game.node_state(entry["id"])
		var open := state in [GameState.NodeState.UNLOCKED, GameState.NodeState.CAN_UNLOCK]
		var kind: String = entry.get("kind", "")
		var expected: Color = TreeScreen.BAND_COLORS[kind] if open else TreeCard.MUTED_MEDALLION
		assert_eq(shown, expected, entry["id"])
		if open:
			banded[kind] = true
	assert_true(not banded.is_empty(), "some medallion in a band colour")
	screen.free()


func test_each_band_banner_has_its_colour_and_readable_text() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	for kind: String in TreeScreen.BAND_COLORS:
		var banner: Label = screen.band_heading(kind)
		var fill := (banner.get_theme_stylebox("normal") as StyleBoxFlat).bg_color
		assert_eq(fill, TreeScreen.BAND_COLORS[kind], kind)
		var contrast := _contrast(fill, banner.get_theme_color("font_color"))
		assert_true(contrast >= MIN_CONTRAST, "%s at %.1f:1" % [kind, contrast])
	screen.free()


## The tree sits on the planet's tinted background, like every screen, with no box of
## its own colour behind it.
func test_the_tree_draws_no_background_of_its_own() -> void:
	var screen := _open_screen(GameState.new_game(42, true))
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var flat := scroll.get_theme_stylebox("panel") as StyleBoxFlat
	var fills := flat != null and flat.draw_center and flat.bg_color.a > 0.0
	assert_true(not fills, "the tree's scroll area fills a panel of its own")
	screen.free()


func test_every_traits_stats_fit_one_line_in_its_card_for_10_seeds() -> void:
	assert_eq(TreeCard.STATS_FONT_SIZE, 18)
	for seed_value: int in 10:
		var game := GameState.new_game(seed_value, seed_value % 2 == 0)
		var screen := _open_screen(game)
		var canvas: Control = screen.get_node("%Canvas")
		for entry: Dictionary in game.tree:
			var stats: RichTextLabel = canvas.get_node(NodePath(entry["id"])).get_node("Stats")
			var label := "seed %d: %s" % [seed_value, entry["id"]]
			assert_true(stats.get_line_count() <= 1, label)
			assert_true(stats.get_content_width() <= stats.size.x, label)
			assert_true(stats.get_content_height() <= stats.size.y, label)
			assert_true(stats.get_rect().end.y <= TreeScreen.NODE_SIZE.y, label)
		screen.free()


## The stat icons carry their own tint, so only a fade of the whole row reaches them.
func test_a_locked_traits_stats_row_fades_icons_included_and_an_owned_one_does_not() -> void:
	var game := GameState.new_game(42, true)
	game.evolution_points = 1000
	for entry: Dictionary in game.tree:
		if game.node_state(entry["id"]) == GameState.NodeState.CAN_UNLOCK:
			game.unlock(entry["id"])
			break
	var screen := _open_screen(game)
	var canvas: Control = screen.get_node("%Canvas")
	var seen := {}
	for entry: Dictionary in game.tree:
		var state: GameState.NodeState = game.node_state(entry["id"])
		var stats: RichTextLabel = canvas.get_node(NodePath(entry["id"])).get_node("Stats")
		if stats.text == "":
			continue
		if state == GameState.NodeState.LOCKED:
			var faded := is_equal_approx(stats.self_modulate.a, 0.4)
			assert_true(faded, "%s fades its stats row" % entry["id"])
			assert_eq(stats.get_theme_color("default_color").a, 1.0, entry["id"])
			seen[state] = true
		elif state == GameState.NodeState.UNLOCKED:
			assert_eq(stats.self_modulate.a, 1.0, "%s shows its stats row" % entry["id"])
			seen[state] = true
	assert_eq(seen.size(), 2, "seed 42 has owned and locked traits with stats: %s" % [seen])
	screen.free()


func _fill(screen: Control, id: String) -> Color:
	var button: Button = screen.get_node("%Canvas").get_node(NodePath(id))
	return (button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color


func _expect_apart(first: Color, second: Color, label: String) -> void:
	var gap := absf(first.get_luminance() - second.get_luminance())
	assert_true(gap >= MIN_BRIGHTNESS_GAP, "%s are %.3f apart" % [label, gap])


## The contrast ratio of two colours, as WCAG measures it.
func _contrast(first: Color, second: Color) -> float:
	var lighter := maxf(_relative_luminance(first), _relative_luminance(second))
	var darker := minf(_relative_luminance(first), _relative_luminance(second))
	return (lighter + 0.05) / (darker + 0.05)


func _relative_luminance(color: Color) -> float:
	return color.srgb_to_linear().get_luminance()


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = TreeScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
