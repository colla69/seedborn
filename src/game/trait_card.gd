## The frame, icon, body and Evolve button of the trait card, "The trait card" in
## research/concept.md, which three_tree_card.gd fills: a frame and gem in the colour of the
## trait's kind, the kind's icon large and the name, the parts of the body (a journal note
## in Outfit light, stat chips, lines on what the trait does), and the Evolve button with
## its cost in a gem. Evolving the Spark of Mind plays a burst: the icon grows and glows.
## The tree screen decides which buttons show; the card fills them in and draws everything
## else.
##
##   card.frame = sheet_style
##   card.show_three(game, look)
##   card.burst().finished.connect(_show_tree)
extends VBoxContainer

enum Glyph { THRIVES, OPENS, LEADS, CLOSES }

const ConditionIcons := preload("res://src/ui/condition_icons.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TideBox := preload("res://src/ui/tide_box.gd")

## The frame and gem of a trait, by its kind.
const KIND_COLORS := {
	"body": Color("e07a5f"),
	"sense": Color("6fb7ff"),
	"metabolism": Color("8fd16a"),
	"origin": Color("f2c14e"),
}
const DEFAULT_KIND_COLOR := Color("c9c9c9")
const FRAME_WIDTH := 4
## A rare trait's frame runs to this colour and back, slowly.
const SHIMMER_COLOR := Color("fff4d6")
const SHIMMER_SECONDS := 1.2
const ICON_SIZE := 96.0
const CHIP_ICON_SIZE := 24.0
const CHIP_MARGIN := 6
const RISE_COLOR := Color("9be38a")
const FALL_COLOR := Color("ff7b6b")
const WARNING_COLOR := FALL_COLOR
const LINE_GLYPH_SIZE := 24.0
const NOTE_COLOR := Color("d8cfbd")
const SPARK_TEXT := "Wakes the mind: ends chapter 1"
const UPKEEP_TEXT := "Upkeep +%d"
const EVOLVE_TEXT := "Evolve"
# Not ✓ and ✗: the default font lacks them, and the web build has no system font to fall
# back on.
const MET_MARK := "√"
const UNMET_MARK := "×"
const BURST_SECONDS := 1.2
## The icon's size and brightness at the height of the burst.
const BURST_SCALE := 1.35
const BURST_GLOW := Color(2.2, 2.2, 1.8)
## Dark, since BURST_GLOW brightens it with the icon: it shows as gold.
const GLOW_COLOR := Color("735a24")
## The light behind the icon is this many times as wide as the icon is high.
const GLOW_WIDTH := 2.2
const GEM_SIZE := Vector2(40, 52)
## The cost gem on the Evolve button.
const COST_GEM_SIZE := Vector2(76, 76)
const COST_GEM_FONT_SIZE := 22
const COST_TEXT_COLOR := Color("1e2229")

## The sheet's panel style, whose line is the card's frame.
var frame: TideBox
var _kind_color := DEFAULT_KIND_COLOR
var _shimmer: Tween
var _burst: Tween
## The soft light behind the icon, seen only during the burst.
var _glow := Control.new()
var _palette: Dictionary
var _cost := 0
var _cost_color := COST_TEXT_COLOR

@onready var _gem: Control = %Gem
@onready var _icon: TextureRect = %KindIcon
@onready var _title: Label = %Title
@onready var _body: VBoxContainer = %Body
@onready var _evolve_button: Button = %UnlockButton


func _ready() -> void:
	_gem.draw.connect(_draw_gem)
	_glow.name = "Glow"
	_glow.draw.connect(_draw_glow.bind(_light_texture()))
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.show_behind_parent = true
	_glow.modulate.a = 0.0
	_icon.add_child(_glow)
	_palette = PlanetPalette.current()
	_evolve_button.text = EVOLVE_TEXT
	_evolve_button.theme_type_variation = PlanetPalette.ACTION_TYPE
	var cost_gem := Control.new()
	cost_gem.name = "CostGem"
	cost_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_gem.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	cost_gem.custom_minimum_size = COST_GEM_SIZE
	cost_gem.offset_left = -COST_GEM_SIZE.x - 8
	cost_gem.offset_right = -8
	cost_gem.offset_top = -COST_GEM_SIZE.y / 2
	cost_gem.offset_bottom = COST_GEM_SIZE.y / 2
	cost_gem.draw.connect(_draw_cost_gem.bind(cost_gem))
	_evolve_button.add_child(cost_gem)


func clear() -> void:
	_title.text = ""
	_icon.texture = null
	_clear_body()
	_show_frame(false)


## Plays the burst on the icon: it grows and glows for BURST_SECONDS. Connect to the
## returned tween's finished to show the card again afterwards.
func burst() -> Tween:
	if _burst != null:
		_burst.kill()
	_icon.pivot_offset = _icon.size / 2
	_glow.size = Vector2.ONE * _icon.size.y * GLOW_WIDTH
	_glow.position = (_icon.size - _glow.size) / 2
	_burst = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var half := BURST_SECONDS / 2
	_burst.tween_property(_icon, "scale", Vector2.ONE * BURST_SCALE, half)
	_burst.tween_property(_icon, "modulate", BURST_GLOW, half)
	_burst.tween_property(_glow, "modulate:a", 1.0, half)
	_burst.chain().tween_property(_icon, "scale", Vector2.ONE, half)
	_burst.tween_property(_icon, "modulate", Color.WHITE, half)
	_burst.tween_property(_glow, "modulate:a", 0.0, half)
	return _burst


func is_bursting() -> bool:
	return _burst != null and _burst.is_running()


func is_shimmering() -> bool:
	return _shimmer != null and _shimmer.is_running()


## Lays the card out at width now, since the sheet sizes itself before the containers have
## placed it, and returns the height its scrolling body takes.
func body_height(width: float) -> float:
	size.x = width
	_lay_out(self)
	return _body.get_combined_minimum_size().y


## Every text the card shows, one per line, for tests and for finding the longest card.
func all_text() -> String:
	var texts: Array[String] = [_title.text]
	_collect_text(_body, texts)
	return "\n".join(texts)


## The cost shown in the Evolve button's gem, and its colour: red when the points fall
## short. 0 on a trait the species holds or can no longer evolve.
func shown_cost() -> int:
	return _cost


func shown_cost_color() -> Color:
	return _cost_color


static func _does_line(glyph: Glyph, text: String, warning: bool = false) -> Dictionary:
	return {"glyph": glyph, "text": text, "warning": warning}


func _show_frame(rare: bool) -> void:
	if _shimmer != null:
		_shimmer.kill()
		_shimmer = null
	if frame == null:
		return
	frame.line_width = FRAME_WIDTH
	frame.line = _kind_color
	if rare:
		_shimmer = create_tween().set_loops()
		_shimmer.tween_property(frame, "line", SHIMMER_COLOR, SHIMMER_SECONDS)
		_shimmer.tween_property(frame, "line", _kind_color, SHIMMER_SECONDS)


func _clear_body() -> void:
	for child: Node in _body.get_children():
		_body.remove_child(child)
		child.queue_free()


func _note(text: String) -> Label:
	var note := _line_label(text, NOTE_COLOR)
	note.name = "Note"
	note.add_theme_font_override("font", PlanetPalette.light_font())
	return note


func _line_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color", color)
	return label


## The stat chips, and a chip for the upkeep when it is above 0.
func _chip_flow(values: Array[Dictionary], upkeep: int) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "Chips"
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	for value: Dictionary in values:
		flow.add_child(_chip(value))
	if upkeep > 0:
		var chip := _chip_panel("Upkeep")
		chip.add_child(_chip_text(UPKEEP_TEXT % upkeep, WARNING_COLOR))
		flow.add_child(chip)
	return flow


## "[icon] Strength 4 → 6" on a rounded chip, green when the stat rises, red when it falls.
func _chip(value: Dictionary) -> PanelContainer:
	var color := RISE_COLOR if value["after"] >= value["now"] else FALL_COLOR
	var chip := _chip_panel(value["id"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	chip.add_child(row)
	var icon := TextureRect.new()
	icon.texture = StatIcons.texture(value["id"])
	icon.tooltip_text = value["name"]
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2.ONE * CHIP_ICON_SIZE
	icon.self_modulate = _stat_color(value["id"])
	row.add_child(icon)
	var now := _chip_text("%s %d" % [value["name"], value["now"]], color)
	now.name = "Now"
	row.add_child(now)
	row.add_child(_glyph(Glyph.LEADS, color))
	var after := _chip_text(str(value["after"]), color)
	after.name = "After"
	row.add_child(after)
	return chip


func _chip_panel(chip_name: String) -> PanelContainer:
	var chip := PanelContainer.new()
	chip.name = chip_name
	var style := PlanetPalette.box(
		_palette["glass"], _palette["foam"], PlanetPalette.BUTTON_RADIUS, CHIP_MARGIN
	)
	style.content_margin_left = 10
	style.content_margin_right = 12
	chip.add_theme_stylebox_override("panel", style)
	return chip


func _chip_text(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	return label


func _does_row(line: Dictionary) -> HBoxContainer:
	var color := WARNING_COLOR if line["warning"] else Color.WHITE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var glyph := _glyph(line["glyph"], color)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(glyph)
	row.add_child(_line_label(line["text"], color))
	return row


## A small drawn icon of a line of the card: a sprout for the lands it thrives in, the
## map's ground hex for land it opens, an arrow from a value now to the value after, a
## cross for what it closes.
func _glyph(glyph: Glyph, color: Color) -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2.ONE * LINE_GLYPH_SIZE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(_draw_glyph.bind(mark, glyph, color))
	return mark


func _draw_glyph(mark: Control, glyph: Glyph, color: Color) -> void:
	var center := mark.size / 2
	var radius := LINE_GLYPH_SIZE * 0.4
	match glyph:
		Glyph.THRIVES:
			mark.draw_line(
				center + Vector2(0, radius), center + Vector2(0, -radius / 3), RISE_COLOR, 3
			)
			mark.draw_circle(center + Vector2(-radius / 2, -radius / 2), radius / 2, RISE_COLOR)
			mark.draw_circle(center + Vector2(radius / 2, -radius / 1.5), radius / 2, RISE_COLOR)
		Glyph.OPENS:
			var corners := PackedVector2Array()
			for corner: int in 6:
				var angle := deg_to_rad(60.0 * corner - 90.0)
				corners.append(center + Vector2(cos(angle), sin(angle)) * radius)
			mark.draw_colored_polygon(corners, Color("ffe14d"))
		Glyph.LEADS:
			var tip := center + Vector2(radius, 0)
			mark.draw_line(center - Vector2(radius, 0), tip, color, 3)
			mark.draw_line(tip, tip + Vector2(-radius / 1.5, -radius / 1.5), color, 3)
			mark.draw_line(tip, tip + Vector2(-radius / 1.5, radius / 1.5), color, 3)
		Glyph.CLOSES:
			mark.draw_line(center - Vector2.ONE * radius, center + Vector2.ONE * radius, color, 3)
			mark.draw_line(
				center + Vector2(radius, -radius), center + Vector2(-radius, radius), color, 3
			)


func _draw_gem() -> void:
	draw_diamond(_gem, _gem.size / 2, GEM_SIZE / 2, _kind_color)


## A cut gem in the colour, with a light facet on its upper left. The tree cards draw their
## cost in one too.
static func draw_diamond(target: Control, center: Vector2, half: Vector2, color: Color) -> void:
	var top := center - Vector2(0, half.y)
	var right := center + Vector2(half.x, 0)
	var bottom := center + Vector2(0, half.y)
	var left := center - Vector2(half.x, 0)
	target.draw_colored_polygon(PackedVector2Array([top, right, bottom, left]), color)
	target.draw_colored_polygon(PackedVector2Array([top, center, left]), color.lightened(0.45))
	target.draw_colored_polygon(PackedVector2Array([bottom, center, right]), color.darkened(0.3))


func _draw_cost_gem(gem: Control) -> void:
	var center := gem.size / 2
	draw_diamond(gem, center, gem.size / 2, _kind_color)
	var font := get_theme_default_font()
	var text := str(_cost)
	var baseline := Vector2(0, center.y + font.get_ascent(COST_GEM_FONT_SIZE) / 2 - 2)
	gem.draw_string(
		font,
		baseline,
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		gem.size.x,
		COST_GEM_FONT_SIZE,
		_cost_color
	)


func _draw_glow(light: Texture2D) -> void:
	_glow.draw_texture_rect(light, Rect2(Vector2.ZERO, _glow.size), false)


## A round light, full in the middle and gone at the edge.
func _light_texture() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, GLOW_COLOR)
	fade.set_color(1, Color(GLOW_COLOR, 0.0))
	var light := GradientTexture2D.new()
	light.gradient = fade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	return light


func _stat_color(stat_id: String) -> Color:
	for stat: Dictionary in TraitStats.all():
		if stat["id"] == stat_id:
			return Color(stat["color"])
	return Color.WHITE


## Sorts container and the containers in it now, so autowrapped labels get their width,
## then has every control measure its height at that width again.
func _lay_out(container: Container) -> void:
	container.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for child: Node in container.get_children():
		if child is Container:
			_lay_out(child)
		else:
			(child as Control).update_minimum_size()
	container.update_minimum_size()
	container.notification(Container.NOTIFICATION_SORT_CHILDREN)


func _collect_text(node: Node, texts: Array[String]) -> void:
	if node is Label:
		texts.append((node as Label).text)
	elif node is RichTextLabel:
		texts.append((node as RichTextLabel).get_parsed_text())
	elif node is Button:
		texts.append((node as Button).text)
	for child: Node in node.get_children():
		_collect_text(child, texts)
