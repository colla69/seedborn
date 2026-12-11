## The History panel of the map screen: the whole story the narrator has told so far,
## oldest first like a book, one paragraph for each turn, with a line for each trait the
## species evolved in the turn it was chosen. It is an opaque sheet over the
## whole screen that slides in from the right, opens scrolled to the newest text at the
## bottom, and closes on Close. A region's name in the text is a link: a tap on it closes
## the panel and sends region_chosen.
##
##   var panel: Control = HistoryPanel.new()
##   add_child(panel)
##   panel.region_chosen.connect(_highlight)
##   panel.open(game)
extends Control

signal region_chosen(region_id: int)

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const Narration := preload("res://src/story/narration.gd")
const MomentPassage := preload("res://src/story/moment_passage.gd")
const HomeLands := preload("res://src/story/home_lands.gd")
const Book := preload("res://src/story/book.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
## The first unlock line is drawn below this; a multiple of every list's length keeps
## each line as likely.
const FIRST_LINE_DRAW := 60
## The narrator's facts that tell a land as newly open to the species.
const LAND_OPENED_FACTS: Array[String] = ["region_opened", "region_came_to_fit"]

const SLIDE_SECONDS := 0.25
const PARAGRAPH_GAP := 16
## The color of a region's name, so the player sees it can be tapped.
const LINK_COLOR := Color(0.55, 0.8, 1.0)

## The "history" lines of data/book.json, read once.
static var _lines: Dictionary = {}

var _sheet: PanelContainer
var _scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	name = "HistoryPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, "History", "HistoryCloseButton", close)
	_sheet = get_node("Sheet")
	_scroll = ScrollContainer.new()
	_scroll.name = "HistoryScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "HistoryList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", PARAGRAPH_GAP)
	_scroll.add_child(_list)
	DragScroll.attach(_scroll)
	# The paragraphs get their height only once laid out, so the scroll range grows after
	# open(). The content changes only there, so following it keeps the newest text shown.
	_scroll.get_v_scroll_bar().changed.connect(_scroll_to_bottom)


## Fills the panel with the beats and unlocks of game.narration.record and slides in.
func open(game: RefCounted) -> void:
	_fill(game)
	show()
	_scroll_to_bottom()
	if is_inside_tree():
		create_tween().tween_property(_sheet, "position:x", 0.0, SLIDE_SECONDS).from(size.x)


func close() -> void:
	hide()


func _scroll_to_bottom() -> void:
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


## One paragraph for each turn that told something, oldest first: the narrator's beats
## and a line for each trait the species evolved, in the order of the narrator's record.
func _fill(game: RefCounted) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	var sentences: Array[String] = []
	var paragraph_turn := -1
	var unlocks := first_unlock_line(game.world_seed)
	for entry: Dictionary in game.narration.record:
		var text := ""
		if entry["kind"] == Narration.RECORD_BEAT:
			text = _sentence(entry, game.narration.region_of(entry))
		elif entry["kind"] == Narration.RECORD_CHOICE and entry["choice"] == "unlock":
			text = unlock_line(told_slots(game.narration.record, entry), unlocks)
			text = text.replace("[", "[lb]")
			unlocks += 1
		if text.is_empty():
			continue
		if entry["turn"] != paragraph_turn and not sentences.is_empty():
			_list.add_child(_paragraph(sentences))
			sentences = []
		paragraph_turn = entry["turn"]
		sentences.append(text)
	if not sentences.is_empty():
		_list.add_child(_paragraph(sentences))


## The line that tells a trait evolved, from "history" in data/book.json: slots are the
## unlock's, {"trait", "lands"}, and the line names the lands when the trait opened any.
## index picks the line, so the unlocks of a game take turns through the list: the first
## unlock's index is first_unlock_line(), and each next one is one more.
static func unlock_line(slots: Dictionary, index: int) -> String:
	var list_name := "unlock" if slots.get("lands", "").is_empty() else "unlock_opens"
	var lines: Array = _history_lines()[list_name]
	var text: String = lines[index % lines.size()]
	for slot: String in slots:
		text = text.replace("{%s}" % slot, slots[slot])
	return text


## The slots of an unlock in the record as its line tells them: without "lands" when a
## beat of the same turn already tells one of those lands as opened, so the paragraph
## does not give the same news twice.
static func told_slots(record: Array, unlock: Dictionary) -> Dictionary:
	var lands: String = unlock["slots"].get("lands", "")
	for entry: Dictionary in record:
		if (
			entry["kind"] == Narration.RECORD_BEAT
			and entry["turn"] == unlock["turn"]
			and LAND_OPENED_FACTS.has(entry["fact"])
			and entry["slots"].has("region")
			and lands.contains("the %s" % HomeLands.bare_name(entry["slots"]["region"]))
		):
			return {"trait": unlock["slots"]["trait"]}
	return unlock["slots"]


## The index of the first unlock's line, drawn with the seed, so two games do not start
## on the same line, and the same seed always does.
static func first_unlock_line(world_seed: int) -> int:
	return SeedRng.new(SeedRng.derive(world_seed, "history_unlock")).next_int(FIRST_LINE_DRAW)


static func _history_lines() -> Dictionary:
	if _lines.is_empty():
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Book.DEFAULT_PATH))
		_lines = data["history"]
	return _lines


## The beat's text as BBCode. When it tells of a region, the region's name in it is a
## link, so a tap can show the region; the whole sentence is, if the name is not in it.
static func _sentence(beat: Dictionary, region_id: int) -> String:
	var told: String = beat.get(MomentPassage.TOLD, beat["text"])
	var text := told.replace("[", "[lb]")
	if region_id == Narration.NO_REGION:
		return text
	var region_name: String = beat["slots"].get("region", "")
	var at := text.find(region_name) if not region_name.is_empty() else -1
	if at < 0:
		return _link(region_id, text)
	var after := at + region_name.length()
	return text.left(at) + _link(region_id, region_name) + text.substr(after)


static func _link(region_id: int, text: String) -> String:
	return "[url=%d][color=#%s]%s[/color][/url]" % [region_id, LINK_COLOR.to_html(false), text]


func _paragraph(sentences: Array[String]) -> RichTextLabel:
	var paragraph := RichTextLabel.new()
	paragraph.bbcode_enabled = true
	paragraph.fit_content = true
	paragraph.scroll_active = false
	paragraph.meta_underlined = false
	paragraph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	paragraph.text = " ".join(sentences)
	paragraph.meta_clicked.connect(_on_region_link_clicked)
	return paragraph


func _on_region_link_clicked(meta: Variant) -> void:
	close()
	region_chosen.emit(int(str(meta)))
