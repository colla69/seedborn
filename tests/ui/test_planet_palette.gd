## The app's colours from the planet's globe: the same seed gives the same colours, and
## text stays readable on every planet.
extends "res://tests/test_case.gd"

const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const GlobeParams := preload("res://src/render/globe_params.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")
const TideBox := preload("res://src/ui/tide_box.gd")

const TINTED: Array[String] = ["background", "glass", "button", "bar"]


func test_the_same_seed_gives_the_same_palette() -> void:
	var planet := PlanetGenerator.generate(42, false).to_dict()
	assert_eq(PlanetPalette.of(planet, 42), PlanetPalette.of(planet, 42))


func test_a_water_world_and_a_molten_world_get_different_backgrounds() -> void:
	var water := _with_liquid("water")
	var molten := _with_liquid("molten_rock")
	assert_true(
		PlanetPalette.of(water, 7)["background"] != PlanetPalette.of(molten, 7)["background"],
		"the sea colours the background"
	)


func test_every_tinted_colour_reads_well_for_50_seeds() -> void:
	for world_seed: int in 50:
		var palette := PlanetPalette.of(
			PlanetGenerator.generate(world_seed, false).to_dict(), world_seed
		)
		for key: String in TINTED:
			var ratio := PlanetPalette.contrast(_opaque(palette[key]), PlanetPalette.TEXT_COLOR)
			assert_true(ratio >= 4.5, "seed %d: %s gives text %.2f" % [world_seed, key, ratio])
		var accent := PlanetPalette.contrast(palette["accent"], palette["background"])
		assert_true(accent >= 3.0, "seed %d: accent %.2f" % [world_seed, accent])


func test_the_background_stays_very_dark() -> void:
	for world_seed: int in 50:
		var palette := PlanetPalette.of(
			PlanetGenerator.generate(world_seed, false).to_dict(), world_seed
		)
		assert_true(palette["background"].v <= 0.14 + 0.001, "seed %d" % world_seed)
		assert_true(palette["button"].v <= 0.35 + 0.001, "seed %d" % world_seed)
		assert_true(
			is_equal_approx(palette["glass"].a, 0.9),
			"seed %d: glass shows a little through" % world_seed
		)


func test_a_world_with_no_sea_takes_its_lowland_colour() -> void:
	var planet := _with_liquid("none")
	var palette := PlanetPalette.of(planet, 7)
	var lowland: Color = GlobeParams.params(planet, 7)["land_low_color"]
	var background: Color = palette["background"]
	assert_true(background != Color.BLACK, "not the black of no sea")
	assert_true(is_equal_approx(background.h, lowland.h), "the lowland's hue")


func test_readable_darkens_a_light_background() -> void:
	var light := Color(0.8, 0.8, 0.9)
	var result := PlanetPalette.readable(light, PlanetPalette.TEXT_COLOR)
	assert_true(PlanetPalette.contrast(result, PlanetPalette.TEXT_COLOR) >= 4.5)
	assert_true(result.v < light.v, "darker than before")


func test_starting_a_game_tints_the_theme_panels() -> void:
	var game := GameState.new_game(42, true)
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var palette := PlanetPalette.of(game.planet.to_dict(), game.world_seed)
	var panel := PlanetPalette.THEME.get_stylebox("panel", "PanelContainer") as TideBox
	assert_eq(panel.fill, palette["glass"])
	assert_eq(panel.line, palette["foam"])
	assert_eq(PlanetPalette.current(), palette, "code reads the same colours")
	screen.free()


func test_the_theme_font_is_outfit_at_weight_500_with_a_fallback() -> void:
	var font := PlanetPalette.THEME.default_font as FontVariation
	assert_true(font != null, "a FontVariation")
	assert_eq(font.base_font.resource_path, "res://assets/fonts/outfit.ttf")
	var weight := TextServerManager.get_primary_interface().name_to_tag("wght")
	assert_eq(font.variation_opentype.get(weight), 500)
	assert_true(font.fallbacks.has(ThemeDB.fallback_font), "signs Outfit lacks still show")


func test_a_pressed_button_is_filled_with_foam_and_its_text_is_dark() -> void:
	for world_seed: int in [3, 42, 77]:
		var palette := _applied(world_seed)
		for state: String in ["pressed", "hover_pressed"]:
			var box := PlanetPalette.THEME.get_stylebox(state, "Button") as TideBox
			assert_eq(box.fill, palette["foam"], "seed %d %s" % [world_seed, state])
		var text := PlanetPalette.THEME.get_color("font_pressed_color", "Button")
		assert_eq(text, palette["background"], "seed %d" % world_seed)
	_reset()


func test_the_action_button_is_yellow_on_every_planet() -> void:
	for world_seed: int in [3, 42, 77]:
		var palette := _applied(world_seed)
		var box := PlanetPalette.THEME.get_stylebox("normal", "ActionButton") as TideBox
		assert_eq(box.fill, Color("ffd34d"), "seed %d" % world_seed)
		var text := PlanetPalette.THEME.get_color("font_color", "ActionButton")
		assert_eq(text, palette["background"], "seed %d: dark text" % world_seed)
	_reset()


func test_the_default_theme_has_the_tide_glass_look() -> void:
	var theme: Theme = load("res://src/ui/theme.tres").duplicate(true)
	var panel := theme.get_stylebox("panel", "PanelContainer") as TideBox
	assert_eq(panel.fill, PlanetPalette.DEFAULT["glass"])
	assert_eq(panel.line, PlanetPalette.DEFAULT["foam"])
	var action := theme.get_stylebox("normal", "ActionButton") as TideBox
	assert_eq(action.fill, PlanetPalette.DEFAULT["action"])
	var foam := PlanetPalette.foam_of(PlanetPalette.DEFAULT["background"])
	assert_eq(foam.to_html(), PlanetPalette.DEFAULT["foam"].to_html(), "the default foam")


func test_text_on_every_fill_reads_well_for_50_seeds() -> void:
	for world_seed: int in 50:
		var palette := PlanetPalette.of(
			PlanetGenerator.generate(world_seed, false).to_dict(), world_seed
		)
		var background: Color = palette["background"]
		var fills := {
			"glass": [_opaque(palette["glass"]), PlanetPalette.TEXT_COLOR],
			"menu": [background, PlanetPalette.TEXT_COLOR],
			"foam": [palette["foam"], background],
			"action": [palette["action"], background],
		}
		for fill: String in fills:
			var pair: Array = fills[fill]
			var ratio := PlanetPalette.contrast(pair[0], pair[1])
			assert_true(ratio >= 4.5, "seed %d: text on %s %.2f" % [world_seed, fill, ratio])


func test_a_tide_box_draws_beyond_its_rect_and_keeps_its_fill() -> void:
	var box := TideBox.new()
	box.setup(Color(0.1, 0.2, 0.3, 0.9), Color.WHITE, 20)
	assert_eq(box.fill, Color(0.1, 0.2, 0.3, 0.9))
	var rect := Rect2(0, 0, 100, 50)
	assert_eq(box._get_draw_rect(rect), rect.grow(TideBox.GAP), "the outer line lies outside")
	box.outset = 6
	assert_eq(box._get_draw_rect(rect), rect.grow(6 + TideBox.GAP), "a focus ring lies further")


func _applied(world_seed: int) -> Dictionary:
	var palette := PlanetPalette.of(
		PlanetGenerator.generate(world_seed, false).to_dict(), world_seed
	)
	PlanetPalette.apply(PlanetPalette.THEME, palette)
	return palette


func _reset() -> void:
	PlanetPalette.apply(PlanetPalette.THEME, PlanetPalette.DEFAULT)


func _with_liquid(liquid: String) -> Dictionary:
	var planet := PlanetGenerator.generate(7, false).to_dict()
	planet["liquid"] = liquid
	return planet


func _opaque(color: Color) -> Color:
	var result := color
	result.a = 1.0
	return result
