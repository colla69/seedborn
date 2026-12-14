## The intro: a few short pages on how the game works, in a glass popup over the map
## screen. Skip or a tap beside the popup ends it at once, Next turns the page, and Next
## on the last page ends it. Once the player has
## ended it either way, it is marked as seen in the settings file, and the map screen no
## longer opens it on its own.
##
##   var intro: Control = IntroPanel.new(game.planet)
##   intro.settings_path = IntroPanel.SETTINGS_PATH
##   add_child(intro)
##   if not IntroPanel.was_seen(intro.settings_path):
##       intro.open()
extends Control

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const LegendPanel := preload("res://src/game/legend_panel.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")

## The file the voice settings use too; each keeps its own section.
const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "intro"
const SEEN_KEY := "seen"
const NEXT_TEXT := "Next"
const LAST_NEXT_TEXT := "Play"

## One idea a page. In the text, {years} is the length of a turn. The hexes are drawn as
## the board draws them: each has a caption and the
## LegendPanel.Swatch fields that differ from a plain hex of the plains.
const PAGES: Array[Dictionary] = [
	{
		"title": "A turn",
		"text":
		(
			"Each turn is {years}. At first your species cannot leave home: every land "
			+ "around it is closed. So your first act is to evolve a trait that opens one. "
			+ "After that, time runs on its own: your species spreads by itself, "
			+ "and you steer it and evolve. "
			+ "The buttons at the bottom pause it or run it 5× or 10× as fast.\n\n"
			+ "While the years pass, your species is born, eats and dies. "
			+ "Then you earn evolution points, EP."
		),
		"hexes": [],
	},
	{
		"title": "Spreading",
		"text":
		(
			"Your species spreads by itself. Pick its mood under the map: Expand "
			+ "claims land fast, Settle spreads slowly, Hold stays put, even on bad land.\n\n"
			+ "Tap a free hex, then press Head here: it leans that way.\n\n"
			+ "A dark hex is closed: your species cannot live there yet. "
			+ "Tap it to see which trait opens it."
		),
		"hexes":
		[
			{"caption": "Your species", "mark": {"circle": HexBoard.POPULATION_COLOR}},
			{"caption": "Heading", "mark": {"outline": HexBoard.HEADING_COLOR}},
			{"caption": "Closed", "mark": {"tint": HexBoard.CLOSED_COLOR}},
		],
	},
	{
		"title": "Evolving",
		"text":
		(
			"You earn EP each turn, a little more as your land grows. A hard place earns more: "
			+ "life that struggles learns.\n\n"
			+ "Tap Evolve to spend EP in the skill tree. Each trait helps your species "
			+ "live in some places, and some traits open closed hexes."
		),
		"hexes": [],
	},
	{
		"title": "Danger",
		"text":
		(
			"Events strike the land. A banner warns of each one a few turns ahead.\n\n"
			+ "Predators eat part of your population in their hex. "
			+ "Rivals, other life of this world, fight you for land. "
			+ "Your numbers rise and fall with food and seasons.\n\n"
			+ "When the last of your species dies, the story ends."
		),
		"hexes":
		[
			{"caption": "Event soon", "mark": {"inset": HexBoard.WARNING_COLOR}},
			{"caption": "Event", "mark": {"tint": HexBoard.STRUCK_COLOR}},
			{"caption": "Predators", "mark": {"badge": HexBoard.PREDATOR_COLOR}},
		],
	},
]

const PADDING := 24
const BUTTON_HEIGHT := 88
const HEX_SIZE := Vector2(96, 96)
const MARK_GROUND := "plains"

## The file where the panel marks the intro as seen. Set it before the panel opens.
var settings_path := SETTINGS_PATH
var page := 0

var _title: Label
var _text: Label
var _hexes: HBoxContainer
var _page_number: Label
var _next: Button
var _scroll: ScrollContainer
## The colour of a plain hex of MARK_GROUND on the planet, under every mark.
var _ground: Color


## Whether the player has ended the intro once, by Skip or by its last page.
static func was_seen(path: String) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return false
	return bool(file.get_value(SECTION, SEEN_KEY, false))


## Marks the intro as seen. Other sections of the file stay.
static func mark_seen(path: String) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(SECTION, SEEN_KEY, true)
	file.save(path)


## The hexes lie on the planet's own ground; without a planet, on the water planet's.
func _init(planet: RefCounted = null) -> void:
	_ground = HexBoard.BIOME_COLORS[MARK_GROUND]
	if planet != null:
		_ground = PlanetPalettes.base_colors(planet)[MARK_GROUND]
	name = "IntroPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sheet := FullScreenSheet.popup(self, finish)
	var inner := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, PADDING)
	sheet.add_child(inner)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	inner.add_child(column)
	_title = Label.new()
	_title.name = "IntroTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	column.add_child(_page_body())
	_page_number = Label.new()
	_page_number.name = "PageNumber"
	_page_number.theme_type_variation = &"SmallLabel"
	_page_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_page_number)
	column.add_child(_buttons())


## Opens the intro on its first page.
func open() -> void:
	_show_page(0)
	show()
	FullScreenSheet.fade_in(self)


## Ends the intro and marks it as seen.
func finish() -> void:
	hide()
	mark_seen(settings_path)


func _on_next_pressed() -> void:
	if page + 1 >= PAGES.size():
		finish()
		return
	_show_page(page + 1)


func _show_page(index: int) -> void:
	page = index
	var shown: Dictionary = PAGES[index]
	_title.text = shown["title"]
	_text.text = shown["text"].format({"years": GameState.years_text(1)})
	for old: Node in _hexes.get_children():
		_hexes.remove_child(old)
		old.free()
	for hex: Dictionary in shown["hexes"]:
		_hexes.add_child(_hex(hex["caption"], hex["mark"]))
	_hexes.visible = _hexes.get_child_count() > 0
	_page_number.text = "%d / %d" % [index + 1, PAGES.size()]
	_next.text = LAST_NEXT_TEXT if index + 1 == PAGES.size() else NEXT_TEXT
	_scroll.scroll_vertical = 0


func _page_body() -> ScrollContainer:
	_scroll = ScrollContainer.new()
	_scroll.name = "IntroScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	DragScroll.attach(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 24)
	_scroll.add_child(body)
	_text = Label.new()
	_text.name = "IntroText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_text)
	_hexes = HBoxContainer.new()
	_hexes.name = "IntroHexes"
	_hexes.alignment = BoxContainer.ALIGNMENT_CENTER
	_hexes.add_theme_constant_override("separation", 24)
	body.add_child(_hexes)
	return _scroll


func _buttons() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var skip := Button.new()
	skip.name = "IntroSkipButton"
	skip.text = "Skip"
	skip.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.pressed.connect(finish)
	row.add_child(skip)
	_next = Button.new()
	_next.name = "IntroNextButton"
	_next.custom_minimum_size = Vector2(0, BUTTON_HEIGHT)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_on_next_pressed)
	row.add_child(_next)
	return row


## A hex drawn as on the board, with its caption under it.
func _hex(caption: String, mark: Dictionary) -> VBoxContainer:
	var cell := VBoxContainer.new()
	var swatch := LegendPanel.Swatch.new()
	swatch.ground = _ground
	for field: String in mark:
		swatch.set(field, mark[field])
	swatch.custom_minimum_size = HEX_SIZE
	swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cell.add_child(swatch)
	var label := Label.new()
	label.text = caption
	label.theme_type_variation = &"SmallLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.add_child(label)
	return cell
