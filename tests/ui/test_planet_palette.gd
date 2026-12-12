## The app's colours from the planet's globe: the same seed gives the same colours, and
## text stays readable on every planet.
extends "res://tests/test_case.gd"

const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const GlobeParams := preload("res://src/render/globe_params.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")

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
			is_equal_approx(palette["glass"].a, 0.92),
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
	var panel := PlanetPalette.THEME.get_stylebox("panel", "PanelContainer") as StyleBoxFlat
	assert_eq(panel.bg_color, palette["glass"])
	assert_eq(PlanetPalette.current(), palette, "code reads the same colours")
	screen.free()


func _with_liquid(liquid: String) -> Dictionary:
	var planet := PlanetGenerator.generate(7, false).to_dict()
	planet["liquid"] = liquid
	return planet


func _opaque(color: Color) -> Color:
	var result := color
	result.a = 1.0
	return result
