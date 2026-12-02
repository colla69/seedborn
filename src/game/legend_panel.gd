## The Key panel of the map screen: what each biome color and each mark on the board means.
## It lies over the map and scrolls up and down. A tap anywhere closes it, also on the Key
## button under it, but a drag only scrolls. The colors come from hex_board.gd, so the key
## shows what the board draws.
##
##   var panel: Control = LegendPanel.new()
##   add_child(panel)
##   panel.open()
extends Control

const HexBoard := preload("res://src/game/hex_board.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")

## One short line for each biome in HexBoard.BIOME_COLORS.
const BIOME_LINES := {
	"plains": "Open grassland on firm ground.",
	"highlands": "High, cold ground with thin air and more light.",
	"deep_caves": "Dark tunnels under the ground.",
	"open_sea": "Deep water far from the coast.",
	"shallows": "Shallow water along the coast.",
	"ice_sheet": "Frozen ground on a cold planet.",
	"volcanic_vents": "Hot cracks that breathe out gas.",
	"lava_field": "Ground covered by molten rock.",
	"crystal_spires": "Tall towers of crystal.",
	"dust_desert": "Dry dust and sand.",
}
const SWATCH_SIZE := Vector2(64, 64)
const DIM_COLOR := Color(0, 0, 0, 0.5)
## Room for a phone's status bar at the top, as on the map screen.
const MARGIN_TOP := 64
const MARGIN_SIDE := 24
const MARGIN_BOTTOM := 32
const PADDING := 24

## The marks drawn on a hex of this biome, so a see-through mark shows as on the board.
const MARK_GROUND := "plains"
const NO_PRESS := Vector2(-INF, -INF)

var _list: VBoxContainer
## Where the finger went down on the open panel, or NO_PRESS.
var _press_at := NO_PRESS


func _init() -> void:
	name = "LegendPanel"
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
	var title := Label.new()
	title.text = "Key"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "LegendScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "LegendList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 16)
	scroll.add_child(_list)
	DragScroll.attach(scroll)
	_fill(_biome_names())


func open() -> void:
	_press_at = NO_PRESS
	show()


func close() -> void:
	hide()


## A tap closes the panel wherever it lands; a press that moves farther is a drag that
## scrolls. The panel lies over the Key button and takes its press, so a tap there only
## closes it.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if not visible or button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_press_at = button.position
		return
	var tapped := _press_at.distance_to(button.position) <= DragScroll.DRAG_THRESHOLD
	_press_at = NO_PRESS
	if tapped:
		close()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DIM_COLOR)


func _fill(names: Dictionary) -> void:
	for biome_id: String in HexBoard.BIOME_COLORS:
		var swatch := Swatch.new()
		swatch.ground = HexBoard.BIOME_COLORS[biome_id]
		_add_row(
			"Biome_" + biome_id, swatch, names.get(biome_id, ""), BIOME_LINES.get(biome_id, "")
		)
	_add_mark(
		"Lit", "Reachable", "Your species can spread or move here.", {"outline": HexBoard.LIT_COLOR}
	)
	_add_mark("Selected", "Selected", "The hex you tapped.", {"outline": HexBoard.SELECTED_COLOR})
	_add_mark(
		"Warning",
		"Event coming",
		"An event will strike here soon.",
		{"inset": HexBoard.WARNING_COLOR}
	)
	_add_mark("Struck", "Event", "An event strikes here now.", {"tint": HexBoard.STRUCK_COLOR})
	_add_mark(
		"Closed",
		"Closed",
		"Your species needs a new trait to enter.",
		{"tint": HexBoard.CLOSED_COLOR}
	)
	_add_mark(
		"Population", "Population", "How many of your species live here.", {"population": true}
	)
	_add_mark(
		"Predators",
		"Predators",
		"Predators here, and how many.",
		{"badge": HexBoard.PREDATOR_COLOR}
	)


## mark sets the Swatch fields that differ from a plain hex of MARK_GROUND.
func _add_mark(id: String, title: String, line: String, mark: Dictionary) -> void:
	var swatch := Swatch.new()
	swatch.ground = HexBoard.BIOME_COLORS[MARK_GROUND]
	for field: String in mark:
		swatch.set(field, mark[field])
	_add_row("Mark_" + id, swatch, title, line)


func _add_row(row_name: String, swatch: Control, title: String, line: String) -> void:
	var row := HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", 16)
	swatch.custom_minimum_size = SWATCH_SIZE
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	var title_label := Label.new()
	title_label.name = "Title"
	title_label.text = title
	text.add_child(title_label)
	var line_label := Label.new()
	line_label.name = "Line"
	line_label.text = line
	line_label.theme_type_variation = &"SmallLabel"
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(line_label)
	_list.add_child(row)


static func _biome_names() -> Dictionary:
	var names := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		names[biome["id"]] = biome["name"]
	return names


## One hex drawn the way the board draws it, with at most the given marks.
class Swatch:
	extends Control

	const CLEAR := Color(0, 0, 0, 0)
	const SAMPLE_NUMBER := "7"

	var ground: Color
	var tint := CLEAR
	var outline := CLEAR
	var inset := CLEAR
	var population := false
	## The predator badge, at the top of the hex as on the board.
	var badge := CLEAR

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size / 2.0
		var radius := minf(size.x / sqrt(3.0), size.y / 2.0)
		var corners := HexBoard.corners(center, radius)
		draw_colored_polygon(corners.slice(0, 6), ground)
		draw_colored_polygon(corners.slice(0, 6), tint)
		draw_polyline(corners, HexBoard.EDGE_COLOR, HexBoard.EDGE_WIDTH)
		var width := HexBoard.OUTLINE_WIDTH / 2.0
		draw_polyline(HexBoard.corners(center, radius - width * 2.0), inset, width)
		draw_polyline(HexBoard.corners(center, radius - width), outline, width)
		if population:
			draw_circle(center, radius * HexBoard.MAX_CIRCLE * 0.7, HexBoard.POPULATION_COLOR)
			_draw_number(center, roundi(HexBoard.NUMBER_SIZE * 0.8))
		if badge.a > 0.0:
			var badge_center := center - Vector2(0, radius * HexBoard.PREDATOR_LIFT)
			var half := Vector2.ONE * radius * HexBoard.PREDATOR_BADGE
			draw_rect(Rect2(badge_center - half, half * 2.0), badge)
			_draw_number(badge_center, roundi(HexBoard.PREDATOR_NUMBER_SIZE * 0.8))

	func _draw_number(at: Vector2, font_size: int) -> void:
		var font := get_theme_default_font()
		var text_size := font.get_string_size(
			SAMPLE_NUMBER, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size
		)
		var baseline := at + Vector2(-text_size.x / 2.0, text_size.y / 4.0)
		draw_string(
			font,
			baseline,
			SAMPLE_NUMBER,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			HexBoard.NUMBER_COLOR
		)
