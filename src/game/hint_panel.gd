## The "What's happening?" page of the map screen: the sections of Happening.sections, each
## a heading over its lines. A line is a card with the line of its kind, its text and its
## why. A tap on a line about a region opens its answer, Happening.answer, in the same
## popup, with ‹ back to the list; a tap on any other line with a target sends
## line_chosen. At the bottom, a row opens "How it works", the questions of
## Happening.how_it_works: a tap on one opens its answer under it, and the question without
## an answer sends map_guide_chosen. It is a glass popup over the screen, and closes on
## Close or a tap beside it.
##
##   var panel: Control = HintPanel.new()
##   add_child(panel)
##   panel.show_game(game)
##   panel.line_chosen.connect(_go_to)
##   panel.region_shown.connect(_show_region)
##   panel.tree_opened.connect(_open_tree.bind(""))
##   panel.map_guide_chosen.connect(_open_map_guide)
##   panel.open()
extends Control

signal line_chosen(line: Dictionary)
## "Show on map" on the answer of region_id, after the panel closed.
signal region_shown(region_id: int)
## "Open tree" on an answer, after the panel closed.
signal tree_opened
signal map_guide_chosen

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const Happening := preload("res://src/game/happening.gd")
const GameState := preload("res://src/game/game_state.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

const TITLE := "What's happening?"
const SUBTITLE := "Tap a line to see why"
const NOTHING := "Nothing needs doing now."
const BACK := "‹"
const HELP_HEADING := "What would help"
const FIT_HEADING := "How well you fit %s"
const FIT_LINE := "Overall %d%%. Below %d%% a region shrinks."
const HOW_TITLE := "How it works"
const HOW_SUBTITLE := "Short answers, filled with your game's numbers"
const OPEN_MARK := "+"
const CLOSE_MARK := "−"

const HEADING_COLOR := Color("9be38a")
const HEADING_FONT_SIZE := 24
const CARD_RADIUS := 24
const CARD_PADDING := 16
## Line kind → the colour of its card's line; a kind not listed has the foam line.
const STRIPES := {
	"urgent": Color("ff6b5c"),
	"warning": Color("ffd34d"),
	"good": Color("9be38a"),
}
const WHY_COLOR := Color("a7b0bd")
const WHY_FONT_SIZE := 22
const ARROW := "›"
const BAR_HEIGHT := 16
const BAR_RADIUS := 8
const BAR_BACK := Color("1c222b")
const STAT_LABEL_WIDTH := 96

## How many times the pages were filled, for the test that guards the work.
var fills := 0

var _game: RefCounted
## The sections and the questions on the pages now.
var _filled: Array = []
var _subtitle: Label
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _answer_scroll: ScrollContainer
var _answer: VBoxContainer
var _answer_buttons: HBoxContainer
## The region whose answer shows, or -1 while the list shows.
var _region := -1
var _how_scroll: ScrollContainer
var _how: VBoxContainer
## The question whose answer is open, or "".
var _open_question := ""


func _init() -> void:
	name = "HintPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, TITLE, "CloseButton", close)
	_subtitle = Label.new()
	_subtitle.name = "Subtitle"
	_subtitle.text = SUBTITLE
	_subtitle.add_theme_color_override("font_color", WHY_COLOR)
	_subtitle.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
	column.add_child(_subtitle)
	_list_scroll = _scroll("HintScroll")
	column.add_child(_list_scroll)
	_list = _list_scroll.get_child(0) as VBoxContainer
	_list.name = "HintList"
	_answer_scroll = _scroll("AnswerScroll")
	column.add_child(_answer_scroll)
	_answer = _answer_scroll.get_child(0) as VBoxContainer
	_answer.name = "Answer"
	_answer_buttons = HBoxContainer.new()
	_answer_buttons.name = "AnswerButtons"
	_answer_buttons.add_theme_constant_override("separation", FullScreenSheet.SEPARATION)
	_answer_buttons.add_child(_button("ShowOnMapButton", "Show on map", _on_show_on_map))
	_answer_buttons.add_child(_button("OpenTreeButton", "Open tree", _on_open_tree))
	column.add_child(_answer_buttons)
	_how_scroll = _scroll("HowScroll")
	column.add_child(_how_scroll)
	var how_page := _how_scroll.get_child(0) as VBoxContainer
	how_page.add_child(_title_row(HOW_TITLE, "HowBackButton", "HowTitle"))
	how_page.add_child(_why_label(HOW_SUBTITLE))
	_how = VBoxContainer.new()
	_how.name = "HowItWorks"
	_how.add_theme_constant_override("separation", FullScreenSheet.SEPARATION)
	how_page.add_child(_how)
	show_sections([] as Array[Dictionary])
	show_list()


## The game whose lines, questions and open answer the page shows with their numbers now.
## A closed page is filled only when it opens.
func show_game(game: RefCounted) -> void:
	_game = game
	if visible:
		_fill()


func _fill() -> void:
	var now := [Happening.sections(_game), Happening.how_it_works(_game)]
	if now != _filled:
		fills += 1
		_filled = now
		show_sections(now[0])
		show_how_it_works(now[1])
	if _region >= 0:
		show_answer(_region)


## A heading and the line cards of each section, or NOTHING without lines, and the row that
## opens How it works.
func show_sections(sections: Array[Dictionary]) -> void:
	_clear(_list)
	if sections.is_empty():
		_list.add_child(_wrapped_label(NOTHING))
	for section: Dictionary in sections:
		_list.add_child(_heading(section["title"]))
		for line: Dictionary in section["lines"]:
			_list.add_child(_card(line))
	var row := _row("HowItWorksRow", "%s %s" % [HOW_TITLE, ARROW], "")
	_on_tap(row, show_how_it_works_page)
	_list.add_child(row)


## A row for each question of How it works; an open answer stays open if its question is
## still there.
func show_how_it_works(entries: Array[Dictionary]) -> void:
	_clear(_how)
	for question: Dictionary in entries:
		var link: bool = question["answer"].is_empty()
		var row := _row(
			"Question%d" % entries.find(question),
			question["question"],
			ARROW if link else OPEN_MARK
		)
		row.set_meta("question", question)
		if link:
			_on_tap(row, map_guide_chosen.emit)
		else:
			var answer := _why_label(question["answer"])
			answer.name = "Answer"
			row.get_child(0).add_child(answer)
			_on_tap(row, toggle_answer.bind(question["question"]))
		_how.add_child(row)
	_show_open_answer()


## How it works in place of the list, with every answer closed.
func show_how_it_works_page() -> void:
	_region = -1
	_open_question = ""
	_show_open_answer()
	_show_page(_how_scroll)
	_how_scroll.scroll_vertical = 0


## The questions of How it works in order.
func questions() -> Array[String]:
	var texts: Array[String] = []
	for row: Node in _how.get_children():
		texts.append(row.get_meta("question")["question"])
	return texts


## The answer open now, or "".
func open_answer() -> String:
	for row: Node in _how.get_children():
		if row.get_meta("question")["question"] == _open_question:
			return row.get_meta("question")["answer"]
	return ""


func toggle_answer(question: String) -> void:
	_open_question = "" if _open_question == question else question
	_show_open_answer()


## The answer page of the region in place of the list: why it fares as it does and what
## would help. Needs show_game() first.
func show_answer(region_id: int) -> void:
	_region = region_id
	var answer := Happening.answer(_game, region_id)
	_clear(_answer)
	_answer.add_child(_title_row(answer["title"], "BackButton", "AnswerTitle"))
	_answer.add_child(_why_label(answer["summary"]))
	_answer.add_child(_fit_card(answer))
	for cause: Dictionary in answer["causes"]:
		var words: String = Happening.CAUSE_WORDS[cause["cause"]]
		var named := words.left(1).to_upper() + words.substr(1)
		_answer.add_child(_wrapped_label("%s: %s" % [named, GameState.grouped(cause["count"])]))
	if not answer["helps"].is_empty():
		_answer.add_child(_heading(HELP_HEADING))
		for line: Dictionary in answer["helps"]:
			_answer.add_child(_card(line))
	_show_page(_answer_scroll)
	_answer_scroll.scroll_vertical = 0


## The list of lines in place of an answer or How it works.
func show_list() -> void:
	_region = -1
	_show_page(_list_scroll)


## The region whose answer shows, or -1 while the list shows.
func answer_region() -> int:
	return _region


## The text of every line shown now, in order, or NOTHING.
func lines() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in _list.get_children():
		if child.has_meta("line"):
			texts.append(child.get_meta("line")["text"])
		elif child is Label and (child as Label).text == NOTHING:
			texts.append(NOTHING)
	return texts


## Opens on the list, never on the last answer, however the panel was hidden.
func open() -> void:
	show_list()
	if _game != null:
		_fill()
	show()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()
	show_list()


## Shows the page in scroll, one of the list, the answer and How it works, and hides the others.
func _show_page(scroll: ScrollContainer) -> void:
	_subtitle.visible = scroll == _list_scroll
	_list_scroll.visible = scroll == _list_scroll
	_answer_scroll.visible = scroll == _answer_scroll
	_answer_buttons.visible = scroll == _answer_scroll
	_how_scroll.visible = scroll == _how_scroll


func _show_open_answer() -> void:
	for row: Node in _how.get_children():
		var answer := row.find_child("Answer", true, false) as Label
		if answer == null:
			continue
		var open_now: bool = row.get_meta("question")["question"] == _open_question
		answer.visible = open_now
		(row.find_child("Mark", true, false) as Label).text = CLOSE_MARK if open_now else OPEN_MARK


func _on_show_on_map() -> void:
	var region_id := _region
	close()
	region_shown.emit(region_id)


func _on_open_tree() -> void:
	close()
	tree_opened.emit()


## A line about a region opens its answer; any other goes out through line_chosen.
func _on_line_tapped(line: Dictionary) -> void:
	var target: Dictionary = line["target"]
	if target.has("region") and _game != null:
		show_answer(target["region"])
	else:
		line_chosen.emit(line)


func _scroll(scroll_name: String) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = scroll_name
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", FullScreenSheet.SEPARATION)
	scroll.add_child(content)
	DragScroll.attach(scroll)
	return scroll


func _button(button_name: String, text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size.y = FullScreenSheet.ROW_HEIGHT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(on_press)
	return button


## ‹ and the title, side by side.
func _title_row(title: String, back_name: String, title_name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var back := Button.new()
	back.name = back_name
	back.text = BACK
	back.tooltip_text = "Back to the list"
	back.custom_minimum_size = Vector2(FullScreenSheet.ROW_HEIGHT, FullScreenSheet.ROW_HEIGHT)
	back.pressed.connect(show_list)
	row.add_child(back)
	var label := _wrapped_label(title)
	label.name = title_name
	label.add_theme_font_size_override("font_size", HEADING_FONT_SIZE + 4)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(label)
	return row


## A bar per stat the land weighs most, the species' value against the most the tree
## gives, then the overall fit and the fit below which a region shrinks.
func _fit_card(answer: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "FitCard"
	card.add_theme_stylebox_override("panel", _card_style(""))
	var rows := VBoxContainer.new()
	card.add_child(rows)
	rows.add_child(_heading(FIT_HEADING % answer["land"]))
	for stat: Dictionary in answer["stats"]:
		rows.add_child(_stat_row(stat))
	rows.add_child(_why_label(FIT_LINE % [answer["fit"], answer["growth_fit"]]))
	return card


func _stat_row(stat: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Stat_%s" % stat["id"]
	var label := Label.new()
	label.text = "%s %d" % [stat["short"], stat["value"]]
	label.tooltip_text = stat["name"]
	label.custom_minimum_size.x = STAT_LABEL_WIDTH
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = stat["max"]
	bar.value = stat["value"]
	bar.show_percentage = false
	bar.custom_minimum_size.y = BAR_HEIGHT
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_theme_stylebox_override("background", _bar_style(BAR_BACK))
	bar.add_theme_stylebox_override("fill", _bar_style(Color(stat["color"])))
	row.add_child(bar)
	return row


## A plain fill, not glass: the bar is too thin for TideBox's ring and gap.
func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(BAR_RADIUS)
	return style


func _heading(title: String) -> Label:
	var heading := _wrapped_label(title.to_upper())
	heading.add_theme_color_override("font_color", HEADING_COLOR)
	heading.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	return heading


## A rounded card with the line's colour, text, why and, with a target, an arrow. A tap
## that barely moves taps the line; a longer one is a scroll.
func _card(line: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("line", line)
	card.add_theme_stylebox_override("panel", _card_style(line["kind"]))
	var row := HBoxContainer.new()
	card.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_wrapped_label(line["text"]))
	words.add_child(_why_label(line["why"]))
	row.add_child(words)
	if line["target"].is_empty():
		return card
	var arrow := Label.new()
	arrow.text = ARROW
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.size_flags_vertical = Control.SIZE_FILL
	row.add_child(arrow)
	_on_tap(card, _on_line_tapped.bind(line))
	return card


## A rounded card of no kind with the text, and the mark at its right unless it is "". Its
## first child is a column, so more can go under the text.
func _row(row_name: String, text: String, mark: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = row_name
	card.custom_minimum_size.y = FullScreenSheet.ROW_HEIGHT
	card.add_theme_stylebox_override("panel", _card_style(""))
	var column := VBoxContainer.new()
	card.add_child(column)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	var label := _wrapped_label(text)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)
	if not mark.is_empty():
		var mark_label := Label.new()
		mark_label.name = "Mark"
		mark_label.text = mark
		mark_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(mark_label)
	return card


## Calls action on a tap of card that barely moves; a longer one is a scroll.
func _on_tap(card: Control, action: Callable) -> void:
	var press_at: Array[Vector2] = [Vector2.INF]
	card.gui_input.connect(
		func(event: InputEvent) -> void:
			var button := event as InputEventMouseButton
			if button == null or button.button_index != MOUSE_BUTTON_LEFT:
				return
			if button.pressed:
				press_at[0] = button.global_position
			elif button.global_position.distance_to(press_at[0]) <= DragScroll.DRAG_THRESHOLD:
				press_at[0] = Vector2.INF
				action.call()
	)


## A Tide glass card. A line of a kind has its kind's colour as the line of the box.
func _card_style(kind: String) -> StyleBox:
	var palette := PlanetPalette.current()
	var line: Color = STRIPES.get(kind, palette["foam"])
	return PlanetPalette.box(palette["glass"], line, CARD_RADIUS, CARD_PADDING)


func _why_label(text: String) -> Label:
	var why := _wrapped_label(text)
	why.add_theme_color_override("font_color", WHY_COLOR)
	why.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
	return why


func _wrapped_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label


## Queued, not freed now: a tap on a help line clears the page it lies on.
static func _clear(box: Container) -> void:
	for old: Node in box.get_children():
		box.remove_child(old)
		old.queue_free()
