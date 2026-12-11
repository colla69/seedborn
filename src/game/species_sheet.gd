## The Species sheet of the map screen, titled with the species' name: its eight stats, in
## the order of data/stats.json, each with its short name, its name, the species' value and
## one line that says where it weighs most. It is an opaque sheet over the whole screen that
## slides in from the right, and closes on Close.
##
##   var sheet: Control = SpeciesSheet.new()
##   add_child(sheet)
##   sheet.open(game)
extends Control

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")

const SLIDE_SECONDS := 0.25
const ROW_GAP := 16
const SHORT_WIDTH := 88
## Each situation of TraitStats.SITUATIONS as the line names it.
const SITUATION_NAMES := {
	"growth": "growth",
	"attack": "attacks",
	"defence": "defence",
	"predator": "predators",
	"event": "planet events",
	"spread": "spreading",
	"move": "moving",
}

var _sheet: PanelContainer
var _list: VBoxContainer


func _init() -> void:
	name = "SpeciesSheet"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, "Species", "SpeciesCloseButton", close)
	_sheet = get_node("Sheet")
	var scroll := ScrollContainer.new()
	scroll.name = "SpeciesScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "StatList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", ROW_GAP)
	scroll.add_child(_list)
	DragScroll.attach(scroll)


## Fills the sheet with the stats of the species of game now, and slides in.
func open(game: RefCounted) -> void:
	title().text = game.species_name
	_fill(TraitStats.of(game.species_traits()))
	show()
	if is_inside_tree():
		create_tween().tween_property(_sheet, "position:x", 0.0, SLIDE_SECONDS).from(size.x)


func close() -> void:
	hide()


## The sheet's title: the species' name once the sheet has opened.
func title() -> Label:
	return _sheet.find_child("Title", true, false)


## The value the sheet shows for each stat id.
func shown_values() -> Dictionary:
	var values := {}
	for row: Node in _list.get_children():
		values[String(row.name)] = int((row.find_child("Value", true, false) as Label).text)
	return values


## The line under a stat: "Weighs most in attacks, spreading and moving."
static func weighs_most_line(stat: Dictionary) -> String:
	var names: Array[String] = []
	for situation: String in TraitStats.weighs_most(stat):
		names.append(SITUATION_NAMES[situation])
	var listed: String = names.back()
	if names.size() > 1:
		listed = "%s and %s" % [", ".join(names.slice(0, -1)), names.back()]
	return "Weighs most in %s." % listed


func _fill(values: Dictionary) -> void:
	for old: Node in _list.get_children():
		_list.remove_child(old)
		old.queue_free()
	for stat: Dictionary in TraitStats.all():
		_list.add_child(_row(stat, int(values[stat["id"]])))


func _row(stat: Dictionary, value: int) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.name = stat["id"]
	var top := HBoxContainer.new()
	row.add_child(top)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = StatIcons.texture(stat["id"])
	icon.tooltip_text = stat["name"]
	icon.modulate = Color(stat["color"])
	icon.custom_minimum_size = Vector2(StatIcons.ICON_SIZE, StatIcons.ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(icon)
	var short := Label.new()
	short.text = stat["short"]
	short.custom_minimum_size.x = SHORT_WIDTH
	short.add_theme_color_override("font_color", Color(stat["color"]))
	top.add_child(short)
	var stat_name := Label.new()
	stat_name.text = stat["name"]
	stat_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(stat_name)
	var shown := Label.new()
	shown.name = "Value"
	shown.text = str(value)
	top.add_child(shown)
	var line := Label.new()
	line.text = weighs_most_line(stat)
	line.theme_type_variation = &"SmallLabel"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(line)
	return row
