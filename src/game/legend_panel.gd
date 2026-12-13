## The Map guide of the map screen: what each biome color and each mark on the board means.
## It is a glass popup over the map, and scrolls up and down. A tap anywhere closes it, also on the
## Map guide button under it, but a drag only scrolls. The colors and the marks come from
## hex_board.gd, so the guide shows what the board draws.
##
##   var panel: Control = LegendPanel.new()
##   add_child(panel)
##   panel.show_rivals(["Threnkari", "Ossuvel"])
##   panel.open()
extends Control

const HexBoard := preload("res://src/game/hex_board.gd")
const MapPlane := preload("res://src/game/map_plane.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")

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
const PADDING := 24

## The marks drawn on a hex of this biome, so a see-through mark shows as on the board.
const MARK_GROUND := "plains"
const NO_PRESS := Vector2(-INF, -INF)
const TITLE := "Map guide"

var _list: VBoxContainer
## The index in _list of the first rival row.
var _rival_rows := 0
## Where the finger went down on the open panel, or NO_PRESS.
var _press_at := NO_PRESS


func _init() -> void:
	name = "LegendPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var sheet := FullScreenSheet.popup(self, close)
	var inner := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, PADDING)
	sheet.add_child(inner)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	inner.add_child(column)
	var title := Label.new()
	title.name = "GuideTitle"
	title.text = TITLE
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
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()


## A tap on the panel closes it wherever it lands; a press that moves farther is a drag that
## scrolls. A tap above it, on the top bar, is left to the bar's buttons: the Map guide
## button closes the panel itself.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if not visible or button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_press_at = button.position
		return
	var tapped := _press_at.distance_to(button.position) <= DragScroll.DRAG_THRESHOLD
	_press_at = NO_PRESS
	if tapped and get_global_rect().has_point(button.position) and not _covered_at(button.position):
		close()


## True when a shown control that lies above the panel, such as a choice's popup, takes a
## tap at point, so the tap is not on the panel.
func _covered_at(point: Vector2) -> bool:
	var parent := get_parent()
	for index: int in range(get_index() + 1, parent.get_child_count()):
		var above := parent.get_child(index) as Control
		if above == null or not above.visible or above.mouse_filter == MOUSE_FILTER_IGNORE:
			continue
		if above.get_global_rect().has_point(point):
			return true
	return false


func _fill(names: Dictionary) -> void:
	for biome_id: String in HexBoard.BIOME_COLORS:
		var swatch := Swatch.new()
		swatch.ground = HexBoard.BIOME_COLORS[biome_id]
		_add_row(
			"Biome_" + biome_id, swatch, names.get(biome_id, ""), BIOME_LINES.get(biome_id, "")
		)
	for mark: Dictionary in HexBoard.MARKS:
		if mark.get("per_rival", false):
			_rival_rows = _list.get_child_count()
			var no_rivals: Array[String] = []
			_add_rival_rows(mark, no_rivals)
		else:
			_add_mark("Mark_" + mark["id"], mark["title"], mark["line"], mark["swatch"])


## One row per rival, named and in its color, in place of the one generic rival row.
## names in the order of the game's rivals.
func show_rivals(names: Array[String]) -> void:
	for row: Node in _list.get_children():
		if row.name.begins_with("Mark_Rival"):
			_list.remove_child(row)
			row.free()
	for mark: Dictionary in HexBoard.MARKS:
		if mark.get("per_rival", false):
			_add_rival_rows(mark, names)


func _add_rival_rows(mark: Dictionary, names: Array[String]) -> void:
	if names.is_empty():
		_add_mark("Mark_" + mark["id"], mark["title"], mark["line"], mark["swatch"])
		_list.move_child(_list.get_child(-1), _rival_rows)
		return
	for index: int in names.size():
		var swatch: Dictionary = mark["swatch"].duplicate()
		swatch["circle"] = HexBoard.RIVAL_COLORS[index % HexBoard.RIVAL_COLORS.size()]
		_add_mark("Mark_%s_%d" % [mark["id"], index], names[index], mark["line"], swatch)
		_list.move_child(_list.get_child(-1), _rival_rows + index)


## swatch_fields sets the Swatch fields that differ from a plain hex of MARK_GROUND.
func _add_mark(row_name: String, title: String, line: String, swatch_fields: Dictionary) -> void:
	var swatch := Swatch.new()
	swatch.ground = HexBoard.BIOME_COLORS[MARK_GROUND]
	for field: String in swatch_fields:
		swatch.set(field, swatch_fields[field])
	_add_row(row_name, swatch, title, line)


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
	## The population circle with a sample number, as on the board.
	var circle := CLEAR
	## The ring around a rival's circle.
	var circle_edge := CLEAR
	## A rival's circle beside the population circle, as the board draws a shared region.
	var side_circle := CLEAR
	## The predator badge, at the top of the hex as on the board.
	var badge := CLEAR
	## An icon at the bottom of the hex in icon_color, as the board draws the fight icon.
	var icon: Texture2D = null
	var icon_color := CLEAR
	## A spark at the top right of the hex, as on the board, which draws it in these colors.
	var spark := CLEAR
	var spark_glow := CLEAR
	## The shrink mark at the bottom left of the hex, as on the board.
	var shrink := CLEAR
	## The hex lifted off the map, grown and over a shadow in the shadow color, as the board
	## draws the selected hex.
	var lift := false
	var shadow := CLEAR
	## The dot the board draws far out where the species lives.
	var dot := CLEAR
	## The compass needle over the hex, its north half in this color.
	var compass := CLEAR
	## The find-species mark over the hex, a dot in a ring, its dot in this color.
	var find_species := CLEAR

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var center := size / 2.0
		var radius := minf(size.x / sqrt(3.0), size.y / 2.0)
		if lift:
			# Smaller, so the grown hex and its shadow still fit the swatch.
			var offset := HexBoard.LIFT_SHADOW_OFFSET / 2.0
			radius = (radius - offset.y) / HexBoard.LIFT_SCALE
			center -= offset
			draw_colored_polygon(
				MapPlane.corners(center + offset * 2.0, radius * HexBoard.LIFT_SCALE).slice(0, 6),
				shadow
			)
			radius *= HexBoard.LIFT_SCALE
		var corners := MapPlane.corners(center, radius)
		draw_colored_polygon(corners.slice(0, 6), ground)
		draw_colored_polygon(corners.slice(0, 6), tint)
		draw_polyline(corners, HexBoard.EDGE_COLOR, HexBoard.EDGE_WIDTH)
		var width := HexBoard.OUTLINE_WIDTH / 2.0
		draw_polyline(MapPlane.corners(center, radius - width * 2.0), inset, width)
		draw_polyline(MapPlane.corners(center, radius - width), outline, width)
		if side_circle.a > 0.0:
			_draw_shared(center, radius)
		elif circle.a > 0.0:
			var circle_radius := radius * HexBoard.MAX_CIRCLE * 0.7
			draw_circle(center, circle_radius, circle)
			draw_arc(center, circle_radius, 0.0, TAU, 24, circle_edge, HexBoard.EDGE_WIDTH)
			_draw_number(center, roundi(HexBoard.NUMBER_SIZE * 0.8))
		if badge.a > 0.0:
			var badge_center := center - Vector2(0, radius * HexBoard.PREDATOR_LIFT)
			var half := Vector2.ONE * radius * HexBoard.PREDATOR_BADGE
			draw_rect(Rect2(badge_center - half, half * 2.0), badge)
			_draw_number(badge_center, roundi(HexBoard.PREDATOR_NUMBER_SIZE * 0.8))
		if icon != null:
			var icon_center := center + Vector2(0, radius * HexBoard.PREDATOR_LIFT)
			var icon_half := Vector2.ONE * radius * HexBoard.PREDATOR_BADGE
			draw_texture_rect(
				icon, Rect2(icon_center - icon_half, icon_half * 2.0), false, icon_color
			)
		if spark.a > 0.0:
			var spark_half := Vector2.ONE * radius * HexBoard.SPARK_SIZE
			var spark_center := center + HexBoard.SPARK_OFFSET * radius
			HexBoard.draw_spark(self, Rect2(spark_center - spark_half, spark_half * 2.0), 1.0)
		if shrink.a > 0.0:
			var shrink_half := Vector2.ONE * radius * HexBoard.SHRINK_SIZE
			var shrink_center := center + HexBoard.SHRINK_OFFSET * radius
			HexBoard.draw_shrink(self, Rect2(shrink_center - shrink_half, shrink_half * 2.0))
		if dot.a > 0.0:
			draw_circle(center, radius * HexBoard.DOT_SIZE, dot)
		if compass.a > 0.0:
			HexBoard.CompassButton.draw_needle(self, center, radius * 0.8, true)
		if find_species.a > 0.0:
			HexBoard.FindSpeciesButton.draw_mark(self, center, radius * 0.6)

	func _draw_shared(center: Vector2, radius: float) -> void:
		var shift := Vector2(radius * HexBoard.SHARED_SHIFT, 0)
		var circle_radius := radius * HexBoard.MAX_CIRCLE * 0.5
		var font_size := roundi(HexBoard.NUMBER_SIZE * 0.6)
		draw_circle(center - shift, circle_radius, circle)
		draw_circle(center + shift, circle_radius, side_circle)
		draw_arc(
			center + shift,
			circle_radius,
			0.0,
			TAU,
			24,
			HexBoard.RIVAL_EDGE_COLOR,
			HexBoard.EDGE_WIDTH
		)
		_draw_number(center - shift, font_size)
		_draw_number(center + shift, font_size)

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
