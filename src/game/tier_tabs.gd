## The tier dots of the skill tree, between the top bar and the map: a row of dots joined by
## a foam line, one for each page by the tier of its traits, the Spark of Mind a turned
## square. The open page is a foam pill that names its tier, "Tier 2" or "Mind". A gold dot
## marks a tier that holds a trait the species can evolve now; on the open pill it is a gold
## ring.
##
##   tabs.build([1, 2, 3, 4, 5, TraitCatalog.SPARK_TIER])
##   tabs.tab_pressed.connect(go_to_page)
##   tabs.show_page(2)
##   tabs.show_dots([true, false, false, false, false, false])
extends VBoxContainer

signal tab_pressed(index: int)

const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

## As high as a thumb needs.
const TAB_HEIGHT := 88.0
## The narrowest tap area of a dot, and the share of the row the open one takes.
const MIN_TAB_WIDTH := 80.0
const OPEN_TAB_WIDTH := 180.0
const OPEN_STRETCH := 2.0
const DOT_SIZE := 22.0
const DOT_RING := 3.0
const PILL_SIZE := Vector2(172, 58)
const GOLD_RING := 4.0
const GOLD_GAP := 4.0
const LINE_WIDTH := 4.0
const LINE_ALPHA := 0.55
const GROW_SECONDS := 0.2
## The gold of a tier with a trait the species can evolve now.
const DOT_COLOR := Color("ffd34d")
const MIND_TAB := "Mind"
const TIER_TAB := "Tier %d"
const TIER_TIP := "Tier %d of %d"
const MIND_TIP := "Spark of Mind"

var _tabs: Array[Button] = []
var _tiers: Array[int] = []
var _dots: Array[bool] = []
## How far each tab has grown into the open pill, from 0 to 1.
var _grown: Array[float] = []
var _from: Array[float] = []
var _current := -1
var _tween: Tween
var _background: Color
var _foam: Color

@onready var _row: HBoxContainer = $TierTabs


## A dot for each page, by the tier of its traits.
func build(tiers: Array[int]) -> void:
	_tiers = tiers
	var palette := PlanetPalette.current()
	_background = palette["background"]
	_foam = palette["foam"]
	_row.draw.connect(_draw_line)
	_row.sort_children.connect(_row.queue_redraw)
	for index: int in tiers.size():
		var button := Button.new()
		button.name = "TierTab%d" % index
		button.flat = true
		button.custom_minimum_size = Vector2(MIN_TAB_WIDTH, TAB_HEIGHT)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = _tip(tiers[index])
		button.pressed.connect(tab_pressed.emit.bind(index))
		var mark := Control.new()
		mark.name = "Mark"
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.set_anchors_preset(Control.PRESET_FULL_RECT)
		mark.draw.connect(_draw_mark.bind(index))
		button.add_child(mark)
		var label := Label.new()
		label.name = "Name"
		label.text = (
			MIND_TAB if tiers[index] == TraitCatalog.SPARK_TIER else TIER_TAB % tiers[index]
		)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_color", _background)
		label.visible = false
		button.add_child(label)
		_row.add_child(button)
		_tabs.append(button)
		_dots.append(false)
		_grown.append(0.0)


## Opens the pill of the page. After the first page, the pills grow and shrink in 0.2 s.
func show_page(current: int) -> void:
	if current == _current or current >= _tabs.size():
		return
	var previous := _current
	_current = current
	for index: int in _tabs.size():
		name_label(index).visible = index == current
	if _tween != null:
		_tween.kill()
	_from = _grown.duplicate()
	if previous < 0 or not is_inside_tree():
		_grow_to(1.0)
		return
	_tween = create_tween()
	_tween.tween_method(_grow_to, 0.0, 1.0, GROW_SECONDS)


## A gold dot on each tier whose flag is true.
func show_dots(flags: Array[bool]) -> void:
	for index: int in _tabs.size():
		if _dots[index] != flags[index]:
			_dots[index] = flags[index]
			_mark(index).queue_redraw()


func tab(index: int) -> Button:
	return _tabs[index]


## The label of the tier's pill. Only the open one shows.
func name_label(index: int) -> Label:
	return _tabs[index].get_node("Name") as Label


func has_dot(index: int) -> bool:
	return _dots[index]


## The fill of the tier's mark: foam for the open pill, gold for a closed tier with a trait
## to evolve now, and the background for the others.
func fill(index: int) -> Color:
	if index == _current:
		return _foam
	return DOT_COLOR if _dots[index] else _background


## The ring of the tier's mark: gold around the open pill of a tier with a trait to evolve
## now, none around another open pill, and foam around a dot.
func ring(index: int) -> Color:
	if index == _current:
		return DOT_COLOR if _dots[index] else Color.TRANSPARENT
	return DOT_COLOR if _dots[index] else _foam


## Moves each tab from where it stood toward its look for the open page: step 1 is the end.
func _grow_to(step: float) -> void:
	for index: int in _tabs.size():
		var target := 1.0 if index == _current else 0.0
		if _grown[index] == target and _from[index] == target:
			continue
		_grown[index] = lerpf(_from[index], target, step)
		_set_grown(index, _grown[index])


func _set_grown(index: int, grown: float) -> void:
	var button := _tabs[index]
	button.custom_minimum_size.x = lerpf(MIN_TAB_WIDTH, OPEN_TAB_WIDTH, grown)
	button.size_flags_stretch_ratio = lerpf(1.0, OPEN_STRETCH, grown)
	name_label(index).modulate.a = grown
	_mark(index).queue_redraw()


func _mark(index: int) -> Control:
	return _tabs[index].get_node("Mark") as Control


func _tip(tier: int) -> String:
	return MIND_TIP if tier == TraitCatalog.SPARK_TIER else TIER_TIP % [tier, _last_tier()]


## The highest tier below the Spark of Mind.
func _last_tier() -> int:
	var last := 0
	for tier: int in _tiers:
		if tier != TraitCatalog.SPARK_TIER:
			last = maxi(last, tier)
	return last


## The foam line from the first dot to the last, behind the dots.
func _draw_line() -> void:
	if _tabs.size() < 2:
		return
	var first := _tabs[0].get_rect().get_center()
	var last := _tabs[_tabs.size() - 1].get_rect().get_center()
	_row.draw_line(first, last, Color(_foam, LINE_ALPHA * _foam.a), LINE_WIDTH)


func _draw_mark(index: int) -> void:
	var mark := _mark(index)
	var grown := _grown[index]
	var center := mark.size / 2.0
	if grown > 0.0:
		var size := Vector2(DOT_SIZE, DOT_SIZE).lerp(PILL_SIZE, grown)
		if _dots[index]:
			_draw_pill(mark, center, size + Vector2.ONE * 2.0 * (GOLD_GAP + GOLD_RING), DOT_COLOR)
			_draw_pill(mark, center, size + Vector2.ONE * 2.0 * GOLD_GAP, _background)
		_draw_pill(mark, center, size, _foam)
		return
	var outer := ring(index)
	var inner := fill(index)
	if _tiers[index] == TraitCatalog.SPARK_TIER:
		_draw_diamond(mark, center, DOT_SIZE, outer)
		_draw_diamond(mark, center, DOT_SIZE - 2.0 * DOT_RING, inner)
		return
	mark.draw_circle(center, DOT_SIZE / 2.0, outer)
	mark.draw_circle(center, DOT_SIZE / 2.0 - DOT_RING, inner)


## A rounded bar with fully round ends, drawn without a StyleBox so it can grow smoothly.
func _draw_pill(mark: Control, center: Vector2, size: Vector2, color: Color) -> void:
	var radius := size.y / 2.0
	var half := maxf(size.x / 2.0 - radius, 0.0)
	mark.draw_rect(Rect2(center - Vector2(half, radius), Vector2(2.0 * half, size.y)), color)
	mark.draw_circle(center - Vector2(half, 0), radius, color)
	mark.draw_circle(center + Vector2(half, 0), radius, color)


## A square of the given side turned by 45°.
func _draw_diamond(mark: Control, center: Vector2, side: float, color: Color) -> void:
	var reach := side / sqrt(2.0)
	var points := PackedVector2Array(
		[
			center + Vector2(0, -reach),
			center + Vector2(reach, 0),
			center + Vector2(0, reach),
			center + Vector2(-reach, 0),
		]
	)
	mark.draw_colored_polygon(points, color)
