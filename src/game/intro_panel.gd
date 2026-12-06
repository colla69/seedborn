## The intro: a few short pages on how the game works, over the map screen. Skip ends it
## at once, Next turns the page, and Next on the last page ends it. Once the player has
## ended it either way, it is marked as seen in the settings file, and the map screen no
## longer opens it on its own.
##
##   var intro: Control = IntroPanel.new()
##   intro.settings_path = IntroPanel.SETTINGS_PATH
##   add_child(intro)
##   if not IntroPanel.was_seen(intro.settings_path):
##       intro.open()
extends Control

const GameState := preload("res://src/game/game_state.gd")
const HexBoard := preload("res://src/game/hex_board.gd")
const LegendPanel := preload("res://src/game/legend_panel.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")

## The file the voice settings use too; each keeps its own section.
const SETTINGS_PATH := "user://settings.cfg"
const SECTION := "intro"
const SEEN_KEY := "seen"
const NEXT_TEXT := "Next"
const LAST_NEXT_TEXT := "Play"

## One idea a page. In the text, {years} is the length of a turn and {skip} the text of
## the button that ends it. hexes are drawn as the board draws them: each has a caption and the
## LegendPanel.Swatch fields that differ from a plain hex of the plains.
const PAGES: Array[Dictionary] = [
	{
		"title": "A turn",
		"text":
		(
			"Each turn is {years}. At first your species cannot leave home: every land "
			+ "around it is closed. So your first act is to evolve a trait that opens one. "
			+ "After that you spread, move or evolve, "
			+ 'then tap the "{skip}" button to end the turn.\n\n'
			+ "While the years pass, your species is born, eats and dies. "
			+ "Then you earn evolution points, EP."
		),
		"hexes": [],
	},
	{
		"title": "Spreading",
		"text":
		(
			"Tap a hex where your species lives, then a lit hex next to it. "
			+ "Spread sends half of them there. Move sends them all. Both cost EP.\n\n"
			+ "A dark hex is closed: your species cannot live there yet. "
			+ "Tap it to see which trait opens it."
		),
		"hexes":
		[
			{"caption": "Your species", "mark": {"circle": HexBoard.POPULATION_COLOR}},
			{"caption": "Can reach", "mark": {"outline": HexBoard.LIT_COLOR}},
			{"caption": "Closed", "mark": {"tint": HexBoard.CLOSED_COLOR}},
		],
	},
	{
		"title": "Evolving",
		"text":
		(
			"Every hex you hold earns EP each turn. A hard place earns more: "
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

const DIM_COLOR := Color(0, 0, 0, 0.7)
## Room for a phone's status bar at the top, as on the map screen.
const MARGIN_TOP := 64
const MARGIN_SIDE := 24
const MARGIN_BOTTOM := 32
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


func _init() -> void:
	name = "IntroPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_theme_constant_override("margin_left", MARGIN_SIDE)
	outer.add_theme_constant_override("margin_right", MARGIN_SIDE)
	outer.add_theme_constant_override("margin_top", MARGIN_TOP)
	outer.add_theme_constant_override("margin_bottom", MARGIN_BOTTOM)
	add_child(outer)
	var sheet := PanelContainer.new()
	sheet.name = "Sheet"
	outer.add_child(sheet)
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
	_text.text = shown["text"].format(
		{"years": GameState.years_text(1), "skip": GameState.skip_text()}
	)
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
	swatch.ground = HexBoard.BIOME_COLORS[MARK_GROUND]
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


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM_COLOR)
