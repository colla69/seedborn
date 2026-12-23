## The app's colours, taken from the globe of the game's planet. Plain data, no nodes.
##
##   var palette := PlanetPalette.of(game.planet.to_dict(), game.world_seed)
##   PlanetPalette.apply(PlanetPalette.THEME, palette)
##   var glass: Color = PlanetPalette.current()["glass"]
extends RefCounted

const GlobeParams := preload("res://src/render/globe_params.gd")
const TideBox := preload("res://src/ui/tide_box.gd")

## The theme every screen uses. Its panels and buttons take the palette.
const THEME := preload("res://src/ui/theme.tres")

## Godot's default font colour, the text the tinted colours must carry.
const TEXT_COLOR := Color(0.875, 0.875, 0.875)
const TEXT_CONTRAST := 4.5
const ACCENT_CONTRAST := 3.0

const BACKGROUND_MAX_V := 0.14
const BUTTON_MAX_V := 0.35
const BAR_MAX_V := 0.25
const GLASS_ALPHA := 0.9
## Foam is the background's hue, almost white: the line of every box and the fill of a
## chosen option.
const FOAM_V := 0.93
const FOAM_S := 0.2
## The main action of a screen has this yellow on every planet.
const ACTION := Color("ffd34d")
const PANEL_RADIUS := 40
const BUTTON_RADIUS := 44
const BUTTON_MARGIN := 12
const MENU_MARGIN := 16
## The focus ring lies this far outside its button, past the button's own outer line.
const FOCUS_OUTSET := TideBox.GAP + TideBox.OUTER_LINE + 2
## Below this saturation the land high colour is the white of a cold world's highlands.
const ACCENT_MIN_SATURATION := 0.25
const STEP := 0.1
## A button under the finger is a little lighter, a pressed one a little darker.
const HOVER_LIGHTEN := 0.08
const DISABLED_ALPHA := 0.5
## The weight of Outfit light. The theme's own font is medium, 500.
const LIGHT_WEIGHT := 300
## The OpenType tag "wght" as a number, as theme.tres keeps it.
const WEIGHT_TAG := 2003265652

## The theme type the palette's colours are kept under, so code can read them back.
const THEME_TYPE := &"PlanetPalette"
## The theme's variation for the map's menus, with their border and rounded corners.
const MENU_TYPE := &"MenuPanel"
## The theme's variation for the one main action of a screen, such as Evolve.
const ACTION_TYPE := &"ActionButton"
const ACTION_TEXT_COLORS: Array[StringName] = [
	&"font_color",
	&"font_hover_color",
	&"font_pressed_color",
	&"font_hover_pressed_color",
	&"font_focus_color",
]
const KEYS: Array[String] = ["background", "glass", "button", "bar", "accent", "foam", "action"]

## The colours before any game has tinted the app. theme.tres holds the same look.
const DEFAULT := {
	"background": Color("1e2229"),
	"glass": Color("1e2229e6"),
	"button": Color("313845"),
	"bar": Color("252a33"),
	"accent": Color("ffd34d"),
	"foam": Color("becfed"),
	"action": ACTION,
}

static var _light: FontVariation


static func _static_init() -> void:
	keep_fallback(THEME)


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
		"foam": foam_of(background),
		"action": ACTION,
	}


## The foam of a background: its hue, light and pale.
static func foam_of(background: Color) -> Color:
	return Color.from_hsv(background.h, FOAM_S, FOAM_V)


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


## Writes the palette into theme as Tide glass boxes: the panels, the menus, the buttons,
## the main action, the focus ring and the colours code reads back with current(). The
## window's clear colour takes the background.
static func apply(theme: Theme, palette: Dictionary) -> void:
	for key: String in KEYS:
		theme.set_color(key, THEME_TYPE, palette[key])
	keep_fallback(theme)
	var background: Color = palette["background"]
	var glass: Color = palette["glass"]
	var foam: Color = palette["foam"]
	for type: StringName in [&"Panel", &"PanelContainer"]:
		theme.set_stylebox(&"panel", type, box(glass, foam, PANEL_RADIUS, 0))
	# The menus are opaque, so the map behind them does not show through.
	theme.set_stylebox(&"panel", MENU_TYPE, box(background, foam, PANEL_RADIUS, MENU_MARGIN))
	var disabled := glass
	disabled.a *= DISABLED_ALPHA
	var looks := {
		&"normal": glass,
		&"hover": glass.lightened(HOVER_LIGHTEN),
		&"pressed": foam,
		&"hover_pressed": foam,
		&"disabled": disabled,
	}
	for state: StringName in looks:
		theme.set_stylebox(state, &"Button", box(looks[state], foam, BUTTON_RADIUS, BUTTON_MARGIN))
	for color: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		theme.set_color(color, &"Button", background)
	var focus := box(Color.TRANSPARENT, foam, BUTTON_RADIUS, 0)
	focus.outset = FOCUS_OUTSET
	theme.set_stylebox(&"focus", &"Button", focus)
	_apply_action(theme, palette)
	RenderingServer.set_default_clear_color(background)


## A Tide glass box with the same content margin on every side.
static func box(fill: Color, line: Color, radius: int, margin: int) -> TideBox:
	var result := TideBox.new()
	result.setup(fill, line, radius)
	result.set_content_margin_all(margin)
	return result


## Gives the theme's font Godot's own font as its fallback, for the signs Outfit lacks.
## The fallback cannot be saved in theme.tres, so it is added when the theme is first used.
static func keep_fallback(theme: Theme) -> void:
	var font := theme.default_font as FontVariation
	if font != null and font.fallbacks.is_empty():
		font.fallbacks = [ThemeDB.fallback_font]


## Outfit light, for the book and for the texts that other fonts set in italics: Outfit
## has no italics.
static func light_font() -> FontVariation:
	if _light == null:
		var theme_font := THEME.default_font as FontVariation
		_light = FontVariation.new()
		_light.base_font = theme_font.base_font
		_light.variation_opentype = {WEIGHT_TAG: LIGHT_WEIGHT}
		_light.fallbacks = [ThemeDB.fallback_font]
	return _light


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


## The main action of a screen: the action yellow with text in the background colour.
static func _apply_action(theme: Theme, palette: Dictionary) -> void:
	theme.set_type_variation(ACTION_TYPE, &"Button")
	var action: Color = palette["action"]
	var looks := {
		&"normal": action,
		&"hover": action.lightened(HOVER_LIGHTEN),
		&"pressed": action.darkened(HOVER_LIGHTEN),
		&"hover_pressed": action.darkened(HOVER_LIGHTEN),
	}
	for state: StringName in looks:
		theme.set_stylebox(
			state, ACTION_TYPE, box(looks[state], palette["foam"], BUTTON_RADIUS, BUTTON_MARGIN)
		)
	for color: StringName in ACTION_TEXT_COLORS:
		theme.set_color(color, ACTION_TYPE, palette["background"])
