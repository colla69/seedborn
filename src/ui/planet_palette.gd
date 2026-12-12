## The app's colours, taken from the globe of the game's planet. Plain data, no nodes.
##
##   var palette := PlanetPalette.of(game.planet.to_dict(), game.world_seed)
##   PlanetPalette.apply(PlanetPalette.THEME, palette)
##   var glass: Color = PlanetPalette.current()["glass"]
extends RefCounted

const GlobeParams := preload("res://src/render/globe_params.gd")

## The theme every screen uses. Its panels and buttons take the palette.
const THEME := preload("res://src/ui/theme.tres")

## Godot's default font colour, the text the tinted colours must carry.
const TEXT_COLOR := Color(0.875, 0.875, 0.875)
const TEXT_CONTRAST := 4.5
const ACCENT_CONTRAST := 3.0

const BACKGROUND_MAX_V := 0.14
const BUTTON_MAX_V := 0.35
const BAR_MAX_V := 0.25
const GLASS_ALPHA := 0.92
## Below this saturation the land high colour is the white of a cold world's highlands.
const ACCENT_MIN_SATURATION := 0.25
const STEP := 0.1
## A button under the finger is a little lighter, a pressed one a little darker.
const HOVER_LIGHTEN := 0.08
const DISABLED_ALPHA := 0.5

## The theme type the palette's colours are kept under, so code can read them back.
const THEME_TYPE := &"PlanetPalette"
## The theme's variation for the map's menus, with their border and rounded corners.
const MENU_TYPE := &"MenuPanel"
const KEYS: Array[String] = ["background", "glass", "button", "bar", "accent"]

## The colours before any game has tinted the app.
const DEFAULT := {
	"background": Color("1e2229"),
	"glass": Color(0.06, 0.06, 0.08, 0.92),
	"button": Color("313845"),
	"bar": Color("252a33"),
	"accent": Color("ffd34d"),
}


static func of(planet_dict: Dictionary, world_seed: int) -> Dictionary:
	var globe := GlobeParams.params(planet_dict, world_seed)
	var land_low: Color = globe["land_low_color"]
	var land_high: Color = globe["land_high_color"]
	var base: Color = land_low if planet_dict["liquid"] == "none" else globe["sea_color"]
	var background := readable(_capped(base, BACKGROUND_MAX_V), TEXT_COLOR)
	var glass := background
	glass.a = GLASS_ALPHA
	var accent: Color = land_high
	if land_high.s < ACCENT_MIN_SATURATION:
		accent = globe["aurora_color"]
	return {
		"background": background,
		"glass": glass,
		"button": readable(_capped(land_low, BUTTON_MAX_V), TEXT_COLOR),
		"bar": readable(_capped(land_low, BAR_MAX_V), TEXT_COLOR),
		"accent": _standing_out(accent, background),
	}


## bg, darkened step by step until text on it has a contrast ratio of at least 4.5.
static func readable(bg: Color, text: Color) -> Color:
	var result := bg
	while contrast(result, text) < TEXT_CONTRAST:
		result = result.darkened(STEP)
	return result


## The WCAG contrast ratio of two opaque colours, from 1 to 21.
static func contrast(first: Color, second: Color) -> float:
	var a := _luminance(first)
	var b := _luminance(second)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


## Writes the palette into theme: the panels, the buttons, the focus outline and the
## colours code reads back with current(). The window's clear colour takes the background.
static func apply(theme: Theme, palette: Dictionary) -> void:
	for key: String in KEYS:
		theme.set_color(key, THEME_TYPE, palette[key])
	var glass: Color = palette["glass"]
	for type: StringName in [&"Panel", &"PanelContainer"]:
		theme.set_stylebox(&"panel", type, _flat(&"panel", type, glass))
	# The menus are opaque, so the map behind them does not show through.
	var menu := theme.get_stylebox(&"panel", MENU_TYPE).duplicate() as StyleBoxFlat
	menu.bg_color = palette["background"]
	theme.set_stylebox(&"panel", MENU_TYPE, menu)
	var button: Color = palette["button"]
	# The darker bar colour, so the grey text of a choice that cannot be taken still reads.
	var disabled: Color = palette["bar"]
	disabled.a = DISABLED_ALPHA
	var looks := {
		&"normal": button,
		&"hover": button.lightened(HOVER_LIGHTEN),
		&"pressed": palette["bar"],
		&"hover_pressed": palette["bar"],
		&"disabled": disabled,
	}
	for state: StringName in looks:
		theme.set_stylebox(state, &"Button", _flat(state, &"Button", looks[state]))
	var focus := _flat(&"focus", &"Button", Color.TRANSPARENT)
	focus.border_color = palette["accent"]
	theme.set_stylebox(&"focus", &"Button", focus)
	RenderingServer.set_default_clear_color(palette["background"])


## Tints the shared THEME with the colours of game's planet.
static func apply_game(game: RefCounted) -> void:
	apply(THEME, of(game.planet.to_dict(), game.world_seed))


## The palette the app shows now: the last one applied to THEME, or DEFAULT.
static func current() -> Dictionary:
	var result := {}
	for key: String in KEYS:
		result[key] = (
			THEME.get_color(key, THEME_TYPE) if THEME.has_color(key, THEME_TYPE) else DEFAULT[key]
		)
	return result


static func _capped(color: Color, max_v: float) -> Color:
	var result := color
	result.v = minf(result.v, max_v)
	return result


## accent, lightened step by step until it reaches a contrast of 3.0 on background.
static func _standing_out(accent: Color, background: Color) -> Color:
	var result := accent
	while contrast(result, background) < ACCENT_CONTRAST:
		result = result.lightened(STEP)
	return result


static func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## Godot's own stylebox for this state, with only its fill changed, so sizes stay as today.
static func _flat(state: StringName, type: StringName, fill: Color) -> StyleBoxFlat:
	var base := ThemeDB.get_default_theme().get_stylebox(state, type) as StyleBoxFlat
	var style := StyleBoxFlat.new() if base == null else base.duplicate() as StyleBoxFlat
	style.bg_color = fill
	return style
