## The tier tabs of the skill tree, between the top bar and the map: a tab for each page,
## "1" to "5" by its tier and "Mind" for the Spark of Mind, the current one filled with the
## accent, and under them the line "Tier 2 of 5" or "Spark of Mind". A gold dot marks the tab
## of a tier that holds a trait the species can evolve now.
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
const DOT_RADIUS := 9.0
const DOT_INSET := 14.0
## The gold of the outline of a trait the species can evolve now.
const DOT_COLOR := Color("ffd34d")
## Dark, like the banner text: the ring of the dot and the text of the filled tab.
const DARK := Color("1c2129")
const CORNER := 6
const MIND_TAB := "Mind"
const TIER_LINE := "Tier %d of %d"
const MIND_LINE := "Spark of Mind"

var _tabs: Array[Button] = []
var _tiers: Array[int] = []

@onready var _row: HBoxContainer = $TierTabs
@onready var _line: Label = $PageLine


## A tab for each page, by the tier of its traits.
func build(tiers: Array[int]) -> void:
	_tiers = tiers
	for index: int in tiers.size():
		var button := Button.new()
		button.name = "TierTab%d" % index
		button.text = MIND_TAB if tiers[index] == TraitCatalog.SPARK_TIER else str(tiers[index])
		button.custom_minimum_size.y = TAB_HEIGHT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(tab_pressed.emit.bind(index))
		var dot := Control.new()
		dot.name = "Dot"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_anchors_preset(Control.PRESET_FULL_RECT)
		dot.draw.connect(_draw_dot.bind(dot))
		button.add_child(dot)
		_row.add_child(button)
		_tabs.append(button)
	_line.visible = not tiers.is_empty()


## Fills the tab of the page and names its tier in the line under the tabs.
func show_page(current: int) -> void:
	var filled := StyleBoxFlat.new()
	filled.bg_color = PlanetPalette.current()["accent"]
	filled.set_corner_radius_all(CORNER)
	for index: int in _tabs.size():
		var button := _tabs[index]
		for style_name: String in ["normal", "hover", "pressed"]:
			if index == current:
				button.add_theme_stylebox_override(style_name, filled)
			else:
				button.remove_theme_stylebox_override(style_name)
		for color_name: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			if index == current:
				button.add_theme_color_override(color_name, DARK)
			else:
				button.remove_theme_color_override(color_name)
	if current < _tiers.size():
		var tier := _tiers[current]
		_line.text = (
			MIND_LINE if tier == TraitCatalog.SPARK_TIER else TIER_LINE % [tier, _last_tier()]
		)


## A dot on each tab whose flag is true.
func show_dots(flags: Array[bool]) -> void:
	for index: int in _tabs.size():
		(_tabs[index].get_node("Dot") as Control).visible = flags[index]


func tab(index: int) -> Button:
	return _tabs[index]


func has_dot(index: int) -> bool:
	return (_tabs[index].get_node("Dot") as Control).visible


## The highest tier below the Spark of Mind.
func _last_tier() -> int:
	var last := 0
	for tier: int in _tiers:
		if tier != TraitCatalog.SPARK_TIER:
			last = maxi(last, tier)
	return last


func _draw_dot(dot: Control) -> void:
	var center := Vector2(dot.size.x - DOT_INSET, DOT_INSET)
	# A dark ring, so the dot reads on the filled tab of the current page too.
	dot.draw_circle(center, DOT_RADIUS + 2, DARK)
	dot.draw_circle(center, DOT_RADIUS, DOT_COLOR)
