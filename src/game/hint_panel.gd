## The "What's happening?" page of the map screen: the sections of Happening.sections, each
## a heading over its lines. A line is a card with a stripe of its kind, its text and its
## why; a tap on a line with a target sends line_chosen. At the bottom, a row opens "How it
## works", the questions of Happening.how_it_works: a tap on one opens its answer under it,
## and the question without an answer sends map_guide_chosen. It is a glass popup over the
## screen, and closes on Close or a tap beside it.
##
##   var panel: Control = HintPanel.new()
##   add_child(panel)
##   panel.show_sections(Happening.sections(game))
##   panel.show_how_it_works(Happening.how_it_works(game))
##   panel.line_chosen.connect(_go_to)
##   panel.map_guide_chosen.connect(_open_map_guide)
##   panel.open()
extends Control

signal line_chosen(line: Dictionary)
signal map_guide_chosen

const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")

const TITLE := "What's happening?"
const SUBTITLE := "Tap a line to go there"
const NOTHING := "Nothing needs doing now."
const HOW_TITLE := "How it works"
const HOW_SUBTITLE := "Short answers, filled with your game's numbers"
const BACK := "‹"
const OPEN_MARK := "+"
const CLOSE_MARK := "−"

const HEADING_COLOR := Color("9be38a")
const HEADING_FONT_SIZE := 24
const CARD_COLOR := Color("2f3846")
const CARD_RADIUS := 12
const CARD_PADDING := 16
const STRIPE_WIDTH := 8
## Line kind → the colour of its stripe; a kind not listed has none.
const STRIPES := {
	"urgent": Color("ff6b5c"),
	"warning": Color("ffd34d"),
	"good": Color("9be38a"),
}
const WHY_COLOR := Color("a7b0bd")
const WHY_FONT_SIZE := 22
const ARROW := "›"

var _title: Label
var _subtitle: Label
var _back: Button
var _scroll: ScrollContainer
var _list: VBoxContainer
var _how: VBoxContainer
## The question whose answer is open, or "".
var _open_question := ""


func _init() -> void:
	name = "HintPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, TITLE, "CloseButton", close)
	var header := column.get_child(0)
	_title = header.get_node("Title")
	_back = Button.new()
	_back.name = "BackButton"
	_back.text = BACK
	_back.custom_minimum_size = Vector2(FullScreenSheet.ROW_HEIGHT, FullScreenSheet.ROW_HEIGHT)
	_back.pressed.connect(show_list)
	header.add_child(_back)
	header.move_child(_back, 0)
	_subtitle = Label.new()
	_subtitle.name = "Subtitle"
	_subtitle.add_theme_color_override("font_color", WHY_COLOR)
	_subtitle.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
	column.add_child(_subtitle)
	_scroll = ScrollContainer.new()
	_scroll.name = "HintScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pages)
	_list = _page("HintList")
	pages.add_child(_list)
	_how = _page("HowItWorks")
	pages.add_child(_how)
	DragScroll.attach(_scroll)
	show_sections([] as Array[Dictionary])
	show_list()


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
			"Question%d" % _how.get_child_count(),
			question["question"],
			ARROW if link else OPEN_MARK
		)
		row.set_meta("question", question)
		if link:
			_on_tap(row, map_guide_chosen.emit)
		else:
			var answer := _wrapped_label(question["answer"])
			answer.name = "Answer"
			answer.add_theme_color_override("font_color", WHY_COLOR)
			answer.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
			row.get_child(0).add_child(answer)
			_on_tap(row, toggle_answer.bind(question["question"]))
		_how.add_child(row)
	_show_open_answer()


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


## The text of every line shown now, in order, or NOTHING.
func lines() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in _list.get_children():
		if child.has_meta("line"):
			texts.append(child.get_meta("line")["text"])
		elif child is Label and (child as Label).text == NOTHING:
			texts.append(NOTHING)
	return texts


## The list of lines, as the page opens.
func show_list() -> void:
	_show_page(false)


func show_how_it_works_page() -> void:
	_open_question = ""
	_show_open_answer()
	_show_page(true)


func open() -> void:
	show_list()
	show()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()


func _show_page(how: bool) -> void:
	_list.visible = not how
	_how.visible = how
	_back.visible = how
	_title.text = HOW_TITLE if how else TITLE
	_subtitle.text = HOW_SUBTITLE if how else SUBTITLE
	_scroll.scroll_vertical = 0


func toggle_answer(question: String) -> void:
	_open_question = "" if _open_question == question else question
	_show_open_answer()


func _show_open_answer() -> void:
	for row: Node in _how.get_children():
		var answer := row.find_child("Answer", true, false) as Label
		if answer == null:
			continue
		var open_now: bool = row.get_meta("question")["question"] == _open_question
		answer.visible = open_now
		(row.find_child("Mark", true, false) as Label).text = CLOSE_MARK if open_now else OPEN_MARK


func _page(page_name: String) -> VBoxContainer:
	var page := VBoxContainer.new()
	page.name = page_name
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", FullScreenSheet.SEPARATION)
	return page


func _clear(page: VBoxContainer) -> void:
	for old: Node in page.get_children():
		page.remove_child(old)
		old.free()


func _heading(title: String) -> Label:
	var heading := Label.new()
	heading.text = title.to_upper()
	heading.add_theme_color_override("font_color", HEADING_COLOR)
	heading.add_theme_font_size_override("font_size", HEADING_FONT_SIZE)
	return heading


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


## A rounded card with the line's stripe, text, why and, with a target, an arrow that sends
## line_chosen on a tap.
func _card(line: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	card.set_meta("line", line)
	card.add_theme_stylebox_override("panel", _card_style(line["kind"]))
	var row := HBoxContainer.new()
	card.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_wrapped_label(line["text"]))
	var why := _wrapped_label(line["why"])
	why.add_theme_color_override("font_color", WHY_COLOR)
	why.add_theme_font_size_override("font_size", WHY_FONT_SIZE)
	words.add_child(why)
	row.add_child(words)
	if line["target"].is_empty():
		return card
	var arrow := Label.new()
	arrow.text = ARROW
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arrow.size_flags_vertical = Control.SIZE_FILL
	row.add_child(arrow)
	_on_tap(card, line_chosen.emit.bind(line))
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


func _card_style(kind: String) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_COLOR
	style.set_corner_radius_all(CARD_RADIUS)
	style.set_content_margin_all(CARD_PADDING)
	if STRIPES.has(kind):
		style.border_color = STRIPES[kind]
		style.border_width_left = STRIPE_WIDTH
	return style


func _wrapped_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label
