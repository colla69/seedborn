## The smaller sizes of the part-tree screen, src/game/part_tree_screen.gd, as the owner
## decided on 29 Dec 2026, so its gap shows more of the creature: thin margins that still
## clear a phone's notch, tabs with thin inner margins, and buttons lower than a thumb's
## 88 px. Its root sets the meta compact_buttons, so tests/ui/phone.gd allows them.
##
##   PartTreeSizes.apply(self)
extends RefCounted

const Notch := preload("res://src/ui/notch.gd")

## The part buttons, whose tap area reaches past them, and every other button, the X too.
const PART_HEIGHT := 64.0
const BUTTON_HEIGHT := 72.0
## The inner margins of a tab, smaller than the theme's, so its icon and name fit in it.
const TAB_MARGIN := 6.0
const TAB_STATES: Array[StringName] = [
	&"normal", &"hover", &"pressed", &"hover_pressed", &"focus", &"disabled"
]
## The top margin of the screen, and the room it keeps under a phone's notch.
const TOP_MARGIN := 16.0
const NOTCH_ROOM := 8.0


static func apply(screen: Control) -> void:
	var close: Control = screen.get_node("%BackButton")
	close.custom_minimum_size = Vector2(BUTTON_HEIGHT, BUTTON_HEIGHT)
	var top := maxf(TOP_MARGIN, Notch.height(screen) + NOTCH_ROOM)
	(screen.get_node("Margin") as Control).add_theme_constant_override("margin_top", roundi(top))
	(screen.get_node("%Tabs") as Control).theme = _tabs_theme(screen)


## A theme of the tabs' own with TAB_MARGIN, not overrides, so a gold edge laid on a tab and
## taken off again leaves it.
static func _tabs_theme(screen: Control) -> Theme:
	var tabs_theme := Theme.new()
	for state: StringName in TAB_STATES:
		var box := screen.get_theme_stylebox(state, &"Button").duplicate() as StyleBox
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			box.set_content_margin(side, TAB_MARGIN)
		tabs_theme.set_stylebox(state, &"Button", box)
	return tabs_theme
