# gdlint: disable=max-file-lines
## The skill tree of one game as a map that reads left to right: a column for each tier,
## the tier 1 traits first, their children right of them, the branches under each other.
## The seed of life stands in a row of its own above the tier 1 traits, and its lines run
## down a trunk left of them. The traits stand in bands by kind, Body, Senses and
## Metabolism, each under a heading. The map shows one tier at a time, a page: its column
## in the middle, with a strip of the neighbouring columns beside it. A drag up or down
## scrolls the page, a swipe sideways moves to the next tier, and the tier tabs above the
## map, src/game/tier_tabs.gd, open a tier, as do the arrow keys. Tap a trait and it lights
## up with every trait that leads to it and every trait it opens, while the rest dims, and
## a sheet slides up over the bottom of the map: the trait's card, src/game/trait_card.gd,
## which shows what the trait does and evolves it. Close, or a tap on empty map space,
## hides the sheet and the path. Back returns to the map of the same game.
##
## The map opens the tree over itself, so time runs on while the player chooses:
##
##   tree.start_with(game)
##   tree.closed.connect(_on_tree_closed)
##   add_child(tree)
##   tree.show_time(clock.years_into_skip())   # each frame
##   tree.show_changes(clock.years_into_skip())   # after each inner step
extends Control

## Back was pressed on a tree opened over the map. Without a listener, Back swaps the tree
## for a new map screen instead.
signal closed

const GameState := preload("res://src/game/game_state.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const TreeLayout := preload("res://src/game/tree_layout.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TraitCard := preload("res://src/game/trait_card.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const TraitShedding := preload("res://src/game/trait_shedding.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Forms := preload("res://src/game/forms.gd")
const TraitMarks := preload("res://src/game/trait_marks.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const TierTabs := preload("res://src/game/tier_tabs.gd")
const SHED_TEXT := "Shed"
const SHED_BACK_TEXT := "Shed: +%d EP back"
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

## Half the width of a phone, so a page shows its tier and a strip of the next ones.
const NODE_SIZE := Vector2(360, 112)
## Between columns at least: room for the lanes of the lines and for an "or" beside a
## column. A tree with more lanes in a gap than fit at LANE_MIN_GAP gets wider gaps.
const COLUMN_GAP := 80.0
const ROW_GAP := 16.0
## Extra space above each branch but the first, so the branches read apart.
const BRANCH_GAP := 16.0
## Above the first row of each band: room for its banner.
const HEADING_HEIGHT := 72.0
## Clear above and below a band's banner, inside HEADING_HEIGHT.
const BANNER_MARGIN := 6.0
const BANNER_FONT_SIZE := 28
const BANNER_CORNER := 6
## The banner over the top of the scroll area, for the band scrolled up past its own.
const STICKY_NAME := "StickyHeading"
## The frame over the scroll area that holds and clips the sticky banner.
const STICKY_CLIP_NAME := "StickyClip"
## The heading of each band, by the kind of its traits.
const BAND_HEADINGS := {"body": "Body", "sense": "Senses", "metabolism": "Metabolism"}
## The colour of each band: the fill of its banner and the stripe on its traits.
const BAND_COLORS := {
	"body": Color("e0895f"), "sense": Color("5fa8e0"), "metabolism": Color("4fc1b0")
}
## Dark text on the light band colours, for a contrast of at least 4.5:1.
const BANNER_TEXT_COLOR := Color("1c2129")
## Along the left edge of a trait of a band.
const STRIPE_WIDTH := 6
const NODE_CORNER := 10
## Right of the last column: room for the "or" of a pair in that column.
const RIGHT_MARGIN := 2 * OR_REACH + 1
## The theme type variation of a trait node, which gives its font size.
const NODE_THEME_TYPE := &"SmallButton"
const SIDE_PADDING := 8
## The stat changes of a trait, one line under its name.
## Smaller than the name, so three changes fit one line.
const STATS_FONT_SIZE := 18
## The stat icons on that line, a little taller than its text.
const STATS_ICON_SIZE := 22
## Narrower spaces between the changes on that line, in px.
const STATS_SPACE_SPACING := -3
## Room at the bottom of a node for the stat line; the name centers in the rest.
const STATS_ROOM := 26.0
## Left and right of the stat line, inside the node's border.
const STATS_INSET := 4.0
## The room left of the tier 1 traits for the trunk of the seed's lines.
const TRUNK_MARGIN := 2 * LANE_START
## The meta of a ScrollContainer that pans both ways, which tests/ui/phone.gd reads.
const PAN_META := &"pans_both_ways"
const OPEN_LINE := {"color": Color("9be38a"), "width": 7.0}
const SHUT_LINE := {"color": Color(1, 1, 1, 0.35), "width": 4.0}
## A line on the path of the tapped trait, and any other line while a trait is tapped.
const PATH_LINE := {"color": Color.WHITE, "width": 7.0}
const DIM_LINE := {"color": Color(1, 1, 1, 0.12), "width": 3.0}
## A trait off the path of the tapped trait.
const DIM_MODULATE := Color(1, 1, 1, 0.3)
## How far left of a column the lane 0 runs, and how far apart the lanes are at most.
## Lanes move closer when more of them have to fit into a gap, but never closer than
## LANE_MIN_GAP, so two lanes still read as two lines.
const LANE_START := 8.0
const LANE_GAP := 12.0
const LANE_MIN_GAP := 6.0
## The "or" mark of a trait with an opposite: a circle just right of the node, below the
## lines that leave it, so it reads however far apart the two traits stand. Inside the node
## it would cover the stat line or the ground mark.
const EXCLUSIVE_COLOR := Color("ff9f43")
const EXCLUSIVE_WIDTH := TraitMarks.BADGE_RING_WIDTH
const OR_RADIUS := 15.0
const OR_FONT_SIZE := 15
## How far the "or" mark reaches from its center, its ring included.
const OR_REACH := OR_RADIUS + EXCLUSIVE_WIDTH / 2
## A reshape line is dashed: the parent turns into the child.
const RESHAPE_DASH := 12.0
## The "+" where the two lines of a fusion meet it, on its left side.
const FUSION_MARK_RADIUS := 11.0
const FUSION_MARK_FONT_SIZE := 18
## A trait reshaped away by a held trait: its unlocked look, faded, as the part is gone.
const RESHAPED_MODULATE := Color(1, 1, 1, 0.5)
## The details sheet is as tall as its content, up to 60% of the 1280 px screen. Longer
## text scrolls inside it. The map has this much room below its last row, so that any
## trait can scroll up above the open sheet.
const MAX_SHEET_HEIGHT := 768.0
const SLIDE_SECONDS := DragScroll.SLIDE_SECONDS
## The fill of an unlocked trait, by the life chemistry of the game.
const CHEMISTRY_COLORS := {
	"carbon": Color("3f8f3a"),
	"iron": Color("9a4b3c"),
	"copper": Color("b5733a"),
	"crystal": Color("5a7fc0"),
	"silicon": Color("8a7a5a"),
	"sulfur": Color("a89a2a"),
}
const DEFAULT_CHEMISTRY_COLOR := Color("3f8f3a")
const LOCKED_LOOK := {
	"fill": Color("252a32"),
	"outline": Color.TRANSPARENT,
	"outline_width": 0,
	"text": Color(1, 1, 1, 0.4),
}
## The look of a node in each state. A null fill is the chemistry color. A trait that
## waits for a region looks like any other locked one. Owned, affordable and locked
## traits have three fills apart in brightness, so the states read at a glance.
const LOOKS := {
	GameState.NodeState.UNLOCKED:
	{"fill": null, "outline": Color.TRANSPARENT, "outline_width": 0, "text": Color.WHITE},
	GameState.NodeState.CAN_UNLOCK:
	{
		# At least 0.08 brighter than a locked trait, and as far below the darkest owned fill.
		"fill": Color("3a4556"),
		"outline": TierTabs.DOT_COLOR,
		"outline_width": 4,
		"text": Color.WHITE,
	},
	GameState.NodeState.LOCKED: LOCKED_LOOK,
	GameState.NodeState.NEEDS_REGION: LOCKED_LOOK,
	GameState.NodeState.CLOSED:
	{
		"fill": Color("2a2a2a"),
		"outline": Color.TRANSPARENT,
		"outline_width": 0,
		"text": Color("7a7a7a"),
	},
}
const SELECTED_BORDER := 4
const STRIKE_WIDTH := 3.0

var _game: RefCounted
var _selected := ""
## Trait id → its button on the canvas.
var _buttons: Dictionary = {}
## Trait id → its tree entry.
var _entries: Dictionary = {}
## Trait id → the ids of its parents and of its children in the tree.
var _parents: Dictionary = {}
var _children: Dictionary = {}
## Child id → its lane left of its column, from TreeLayout.lanes.
var _lanes: Dictionary = {}
var _lane_step := LANE_GAP
var _column_gap := COLUMN_GAP
## Trait id → Vector2i(column, row), from TreeLayout.arrange.
var _cells: Dictionary = {}
## Kind → Vector2i(first row, last row) of its band, from TreeLayout.bands.
var _bands: Dictionary = {}
## Kind → the heading above its band.
var _headings: Dictionary = {}
var _sticky: Label
var _sticky_clip: Control
## The kind the sticky banner shows, or "" while it is hidden.
var _sticky_kind := ""
## The single root of the tree, such as the seed of life, or "". It stands in a row above
## the tier 1 traits, on their page.
var _root_id := ""
## Page → the ids of its traits. A page is a column, the root's on the page after it.
var _page_ids: Array[Array] = []
## Where the band headings may start and end on the canvas: right of the trunk, to the
## right edge of the last column.
var _heading_left := 0.0
var _heading_right := 0.0
## The DragScroll of the map, which holds the page.
var _drag: Node
## The width of the map the traits were placed for.
var _placed_room := 0.0
## The traits that lead to the tapped one and the traits it opens, the tapped one in both.
var _ancestors: Dictionary = {}
var _descendants: Dictionary = {}
## Where a press on empty map space started, to tell a tap from a drag.
var _press_at := Vector2.INF
var _sheet_height := 0.0
var _slide: Tween
## The trait to tap once the screen is ready, or "".
var _focus := ""
var _species_sheet: Control
## The years into the running skip that the top bar shows.
var _years := 0.0

@onready var _canvas: Control = %Canvas
@onready var _scroll: ScrollContainer = %Scroll
@onready var _margin: MarginContainer = $Margin
@onready var _sheet: Control = %Sheet
@onready var _sheet_margin: MarginContainer = $Sheet/SheetMargin
@onready var _card: TraitCard = %SheetColumn
@onready var _details_scroll: ScrollContainer = %DetailsScroll
@onready var _unlock_button: Button = %UnlockButton
@onready var _shed_button: Button = %ShedButton
@onready var _tier_tabs: TierTabs = %Pages


## Call before the screen enters the tree.
func start_with(game: RefCounted) -> void:
	_game = game


## Call before the screen enters the tree: the screen opens with the trait tapped.
func focus_on(trait_id: String) -> void:
	_focus = trait_id


func _ready() -> void:
	_years = GameClock.years_kept_on(_game)
	# The shared bar holds the values and Stats; Back comes first, left of them.
	%TopBar.move_child(%BackButton, 0)
	%BackButton.pressed.connect(_on_back_pressed)
	# Last, so it lies above the trait sheet, and below the bar, so Stats closes it again.
	_species_sheet = SpeciesSheet.new()
	add_child(_species_sheet)
	FullScreenSheet.keep_below(%TopBar, [_species_sheet] as Array[Control])
	%TopBar.stats_pressed.connect(_on_stats_pressed)
	%CloseButton.pressed.connect(_close_sheet)
	_unlock_button.pressed.connect(_on_unlock_pressed)
	_shed_button.pressed.connect(_on_shed_pressed)
	_canvas.gui_input.connect(_on_canvas_input)
	var sheet_style := StyleBoxFlat.new()
	# Opaque, so the map under the sheet does not show through.
	sheet_style.bg_color = PlanetPalette.current()["background"]
	sheet_style.corner_radius_top_left = 24
	sheet_style.corner_radius_top_right = 24
	_sheet.add_theme_stylebox_override("panel", sheet_style)
	_card.frame = sheet_style
	var pairs := Control.new()
	pairs.name = "Pairs"
	pairs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pairs.set_anchors_preset(Control.PRESET_FULL_RECT)
	pairs.draw.connect(_draw_marks.bind(pairs))
	# An internal child at the back is drawn after, so above, every button.
	_canvas.add_child(pairs, false, Node.INTERNAL_MODE_BACK)
	_drag = DragScroll.attach(_scroll)
	# The open sheet lies over the scroll area, and a drag on it must not move the map.
	_drag.covers = [_sheet, _species_sheet] as Array[Control]
	_drag.land_on = _landing_scroll
	_drag.page_changed.connect(_on_page_changed.unbind(1))
	DragScroll.attach(%DetailsScroll)
	_build_nodes()
	_build_tabs()
	_add_sticky_heading()
	_scroll.get_h_scroll_bar().value_changed.connect(_place_headings.unbind(1))
	resized.connect(_on_resized)
	_show_tree()
	if _focus != "":
		_drag.show_page(page_of(_focus), 0, false)
		# Deferred: the sheet slides up from the screen's height, known after layout.
		_on_node_pressed.call_deferred(_focus)
	else:
		_drag.show_page(_opening_page(), 0, false)
	_tier_tabs.show_page(_drag.page())


## The page the map shows: 0 for the tier 1 traits and the seed of life.
func page() -> int:
	return _drag.page()


func page_count() -> int:
	return _page_ids.size()


## The page that holds the trait.
func page_of(trait_id: String) -> int:
	var first_column := 1 if _root_id != "" else 0
	return maxi((_cells[trait_id] as Vector2i).x - first_column, 0)


## The ids of the traits on the page.
func page_traits(index: int) -> Array:
	return _page_ids[index]


## Slides to the page, scrolled up or down so that a trait of it shows.
func go_to_page(index: int) -> void:
	var to := clampi(index, 0, _page_ids.size() - 1)
	if to != _drag.page():
		_drag.show_page(to, _landing_scroll(to), true)


## The vertical scroll for a move to the page: the scroll of now if a trait of the page
## shows whole above the sheet, or the nearest scroll at which one does. With a trait
## tapped, the trait is a lit parent or child of it, if the page holds one.
func _landing_scroll(index: int) -> int:
	var ids: Array = _page_ids[index]
	if _selected != "":
		var lit := ids.filter(func(id: String) -> bool: return id != _selected and is_lit(id))
		if not lit.is_empty():
			ids = lit
	var view := _view_rows()
	var now := float(_scroll.scroll_vertical)
	var best := now
	var best_move := INF
	for id: String in ids:
		var rect := (_buttons[id] as Button).get_rect().grow(ROW_GAP)
		var lowest := rect.end.y - view.y
		var highest := maxf(rect.position.y - view.x, lowest)
		var to := clampf(now, lowest, highest)
		if absf(to - now) < best_move:
			best_move = absf(to - now)
			best = to
	var most := maxf(_canvas.custom_minimum_size.y - _scroll.size.y, 0.0)
	return roundi(clampf(best, 0.0, most))


## The rows of the scroll area a trait may stand in, as Vector2(top, bottom) from its top:
## below the room of the sticky banner, and above the open sheet.
func _view_rows() -> Vector2:
	var bottom := _scroll.size.y
	if _sheet.visible:
		var sheet_top := get_global_rect().end.y - _sheet_height
		bottom = minf(bottom, sheet_top - _scroll.get_global_rect().position.y)
	return Vector2(HEADING_HEIGHT, bottom)


## The lowest page with a trait the species can evolve now, or the first page.
func _opening_page() -> int:
	for index: int in _page_ids.size():
		for id: String in _page_ids[index]:
			if _game.node_state(id) == GameState.NodeState.CAN_UNLOCK:
				return index
	return 0


## Left and right arrow keys move a page, on a computer.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or not is_visible_in_tree():
		return
	if key.keycode == KEY_LEFT or key.keycode == KEY_RIGHT:
		go_to_page(_drag.page() + (1 if key.keycode == KEY_RIGHT else -1))
		get_viewport().set_input_as_handled()


func _on_page_changed() -> void:
	_tier_tabs.show_page(_drag.page())
	_place_headings()


## A tab for each page, by the tier of its traits, the seed of life aside.
func _build_tabs() -> void:
	var tiers: Array[int] = []
	for ids: Array in _page_ids:
		var tier := TraitCatalog.ROOT_TIER
		for id: String in ids:
			if id != _root_id:
				tier = int(_entries[id]["tier"])
		tiers.append(tier)
	_tier_tabs.build(tiers)
	_tier_tabs.tab_pressed.connect(go_to_page)


## A gold dot on each tab whose tier holds a trait the species can evolve now.
func _show_tab_dots() -> void:
	var flags: Array[bool] = []
	for ids: Array in _page_ids:
		var any := false
		for id: String in ids:
			any = any or _game.node_state(id) == GameState.NodeState.CAN_UNLOCK
		flags.append(any)
	_tier_tabs.show_dots(flags)


## Whether the trait is on the path of the tapped trait, or no trait is tapped.
func is_lit(trait_id: String) -> bool:
	return _selected == "" or _ancestors.has(trait_id) or _descendants.has(trait_id)


## Whether the line from the parent to the child is on the path of the tapped trait: both
## lead to it, or it opens both.
func is_lit_line(parent_id: String, child_id: String) -> bool:
	if _selected == "":
		return false
	var leads := _ancestors.has(parent_id) and _ancestors.has(child_id)
	var opens := _descendants.has(parent_id) and _descendants.has(child_id)
	return leads or opens


## The year as the clock of the map below moves it.
func show_time(years_into_skip: float) -> void:
	_years = years_into_skip
	%TopBar.show_year(_game, _years)


## After time changed the game: the bar's values, which traits the species can afford, and
## the open card. A card that plays its burst keeps it, and shows the change when it ends.
func show_changes(years_into_skip: float) -> void:
	_years = years_into_skip
	_show_nodes()
	if _selected != "" and not _card.is_bursting():
		_show_details()


## Opaque, as a screen of its own: the map it lies over must not show through.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), RenderingServer.get_default_clear_color())


func _on_back_pressed() -> void:
	if closed.has_connections():
		closed.emit()
		return
	var map: Control = (load(MAP_SCREEN_PATH) as PackedScene).instantiate()
	map.start_with(_game)
	ScreenSwap.replace(self, map)


## Opens the Species sheet over the tree, or closes it when it is open.
func _on_stats_pressed() -> void:
	if _species_sheet.visible:
		_species_sheet.close()
	else:
		_species_sheet.open(_game)


func _on_node_pressed(trait_id: String) -> void:
	_selected = trait_id
	_ancestors = _reach(trait_id, _parents)
	_descendants = _reach(trait_id, _children)
	var opening := not _sheet.visible
	# Visible before the card fills it: a hidden container does not lay out its children,
	# and the sheet measures the laid out card.
	_sheet.visible = true
	_show_tree()
	if opening:
		_open_sheet()
	_scroll_into_view(_buttons[trait_id])


## The trait and every trait reached from it through links, as keys.
func _reach(trait_id: String, links: Dictionary) -> Dictionary:
	var found := {trait_id: true}
	var waiting: Array[String] = [trait_id]
	while not waiting.is_empty():
		var id: String = waiting.pop_back()
		for other: String in links[id]:
			if not found.has(other):
				found[other] = true
				waiting.append(other)
	return found


func _open_sheet() -> void:
	var shown_y := size.y - _sheet_height
	_slide = create_tween()
	_slide.tween_property(_sheet, "position:y", shown_y, SLIDE_SECONDS).from(size.y)


func _close_sheet() -> void:
	_sheet.visible = false
	_selected = ""
	_ancestors = {}
	_descendants = {}
	_show_tree()


## Slides to the page of the button and scrolls the map so that the button lies inside the
## scroll area and above the open sheet, with a row gap to spare. The sheet's place is
## where it ends its slide.
func _scroll_into_view(button: Button) -> void:
	# In canvas rows, since the scroll may still slide: below the sticky banner, above the sheet.
	var view := _view_rows()
	var rect := button.get_rect().grow(ROW_GAP)
	var lowest := ceilf(rect.end.y - view.y)
	var scroll_y := clampf(_scroll.scroll_vertical, lowest, maxf(rect.position.y - view.x, lowest))
	_drag.show_page(page_of(String(button.name)), roundi(scroll_y), true)


## A tap on empty map space closes the sheet. A drag there scrolls the map and does not.
func _on_canvas_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_press_at = press.global_position
	elif press.global_position.distance_to(_press_at) <= DragScroll.DRAG_THRESHOLD:
		_close_sheet()


## Evolves the trait and shows it held on the tree at once. The card plays its burst and
## shows the trait as held when the burst ends. A step that splits the species goes back
## to the map after the burst, where the split's card waits.
func _on_unlock_pressed() -> void:
	if not _game.unlock(_selected):
		return
	_show_nodes()
	_unlock_button.visible = false
	_card.burst().finished.connect(_on_back_pressed if _game.split.waits() else _show_tree)


func _on_shed_pressed() -> void:
	if TraitShedding.shed(_game, _selected):
		_show_tree()


func _build_nodes() -> void:
	_cells = TreeLayout.arrange(_game.tree)
	_bands = TreeLayout.bands(_game.tree, _cells)
	_parents = TreeLayout.parents_in_tree(_game.tree)
	_children = TreeLayout.children_in_tree(_game.tree)
	_lanes = TreeLayout.lanes(_game.tree, _cells)
	_column_gap = _fit_column_gap()
	_lane_step = _fit_lanes()
	var roots: Array = _cells.keys().filter(
		func(id: String) -> bool: return (_cells[id] as Vector2i).x == 0
	)
	_root_id = roots[0] if roots.size() == 1 else ""
	for entry: Dictionary in _game.tree:
		var id: String = entry["id"]
		_entries[id] = entry
		_add_node(entry)
		while _page_ids.size() <= page_of(id):
			_page_ids.append([])
		_page_ids[page_of(id)].append(id)
	for kind: String in _bands:
		_add_heading(kind)
	_add_lines_layer()
	_place_nodes()


## A banner above the band. Internal, so it is not one of the trait buttons among the
## canvas's children, and at the front, so it lies behind the buttons.
func _add_heading(kind: String) -> void:
	var heading := _new_banner()
	_color_banner(heading, kind)
	heading.name = "Heading_%s" % kind
	heading.text = BAND_HEADINGS.get(kind, kind.capitalize())
	_canvas.add_child(heading, false, Node.INTERNAL_MODE_FRONT)
	_headings[kind] = heading


## The lines between traits. Internal at the front, after the banners: a line that runs
## from one band to another crosses a banner and must stay above it, and below the buttons.
func _add_lines_layer() -> void:
	var lines := Control.new()
	lines.name = "Lines"
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.draw.connect(_draw_lines.bind(lines))
	_canvas.add_child(lines, false, Node.INTERNAL_MODE_FRONT)


## The heading above the band of the kind, on the canvas.
func band_heading(kind: String) -> Label:
	return _headings[kind]


## The kind of the band the sticky banner shows, or "" while it is hidden.
func sticky_band() -> String:
	return _sticky_kind


func _new_banner() -> Label:
	var banner := Label.new()
	banner.add_theme_font_size_override("font_size", BANNER_FONT_SIZE)
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.clip_text = true
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return banner


## The band names stand out from the small text on the map: dark text on the band's colour,
## or light text on the dark fill of the top bar for a kind without one.
func _color_banner(banner: Label, kind: String) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = BAND_COLORS.get(kind, PlanetPalette.current()["bar"])
	style.set_corner_radius_all(BANNER_CORNER)
	style.content_margin_left = SIDE_PADDING * 2
	style.content_margin_right = SIDE_PADDING * 2
	banner.add_theme_stylebox_override("normal", style)
	var text := BANNER_TEXT_COLOR if BAND_COLORS.has(kind) else Color.WHITE
	banner.add_theme_color_override("font_color", text)


## Over the scroll area, not in it, so it stays at the top while the map moves under it,
## and below the sheets, which slide over it. A frame over the scroll area clips it, so a
## banner that reaches past the edge of the map, or is pushed up, is cut like the map.
func _add_sticky_heading() -> void:
	_sticky_clip = Control.new()
	_sticky_clip.name = STICKY_CLIP_NAME
	_sticky_clip.clip_contents = true
	_sticky_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sticky_clip)
	move_child(_sticky_clip, _margin.get_index() + 1)
	_sticky = _new_banner()
	_sticky.name = STICKY_NAME
	_sticky_clip.add_child(_sticky)
	_scroll.get_v_scroll_bar().value_changed.connect(_show_sticky_heading.unbind(1))
	_scroll.resized.connect(_show_sticky_heading)
	_show_sticky_heading()


## Shows the last band whose banner has scrolled up past the top of the scroll area, in the
## place and size of the part of that banner in the scroll area, at the top. The next
## banner pushes it up and out.
func _show_sticky_heading() -> void:
	_sticky_kind = ""
	var shown_top := -INF
	var next_top := INF
	for kind: String in _headings:
		var top: float = (_headings[kind] as Label).position.y
		if top < _scroll.scroll_vertical and top > shown_top:
			shown_top = top
			_sticky_kind = kind
		elif top >= _scroll.scroll_vertical:
			next_top = minf(next_top, top)
	_sticky_clip.visible = _sticky_kind != ""
	if _sticky_kind == "":
		return
	var heading: Label = _headings[_sticky_kind]
	_sticky.text = heading.text
	_color_banner(_sticky, _sticky_kind)
	_sticky_clip.position = _scroll.get_global_rect().position - get_global_rect().position
	_sticky_clip.size = _scroll.size
	var pushed := minf(0.0, next_top - _scroll.scroll_vertical - HEADING_HEIGHT)
	# Only the part over the scroll area, so on a map panned sideways the name stays in sight.
	var left := heading.position.x - _scroll.scroll_horizontal
	var right := minf(left + heading.size.x, _scroll.size.x)
	_sticky.position = Vector2(maxf(left, 0.0), pushed)
	_sticky.size = Vector2(maxf(right - _sticky.position.x, 0.0), heading.size.y)


## Places the nodes again for a new width, so that each page still centers its column.
func _on_resized() -> void:
	if not is_equal_approx(_room_x(), _placed_room):
		_place_nodes()
		_show_tree()


## The width the map has on the screen: the screen's, or the window's before the screen
## has a size.
func _room_x() -> float:
	var sides := (
		_margin.get_theme_constant("margin_left") + _margin.get_theme_constant("margin_right")
	)
	var width := size.x if size.x > 0.0 else get_viewport_rect().size.x
	return width - sides


## Each page's column a step right of the one before. Empty room left of the first column
## and right of the last lets those center on their pages too.
func _place_nodes() -> void:
	var tops := _row_tops(_cells)
	var root_room := NODE_SIZE.y + ROW_GAP if _root_id != "" else 0.0
	var trunk := TRUNK_MARGIN if _root_id != "" else 0.0
	var step := NODE_SIZE.x + _column_gap
	var view := _room_x()
	_placed_room = view
	var first_x := maxf(0.0, (view - NODE_SIZE.x) / 2 - trunk) + trunk
	var far_corner := Vector2.ZERO
	for id: String in _cells:
		var cell: Vector2i = _cells[id]
		var top: float = 0.0 if id == _root_id else tops[cell.y] + root_room
		var at := Vector2(first_x + page_of(id) * step, top)
		var button: Button = _buttons[id]
		button.position = at
		# A long name can widen a button before its style sets the padding, and a control
		# never shrinks back on its own.
		button.size = NODE_SIZE
		far_corner = far_corner.max(at + NODE_SIZE)
	var scrolls := PackedFloat32Array()
	for index: int in _page_ids.size():
		scrolls.append(maxf(0.0, first_x + index * step + (NODE_SIZE.x - view) / 2))
	# From the first column, which is clear of the trunk's lines, to the right edge.
	_heading_left = first_x
	_heading_right = far_corner.x
	for kind: String in _headings:
		var first_row: int = (_bands[kind] as Vector2i).x
		var heading: Label = _headings[kind]
		heading.position.y = tops[first_row] - HEADING_HEIGHT + root_room + BANNER_MARGIN
		heading.size.y = HEADING_HEIGHT - 2 * BANNER_MARGIN
	var width := maxf(far_corner.x + RIGHT_MARGIN, scrolls[-1] + view)
	_canvas.custom_minimum_size = Vector2(width, far_corner.y + MAX_SHEET_HEIGHT)
	# The canvas is wider than the screen, though it moves sideways only a page at a time.
	_scroll.set_meta(PAN_META, true)
	_drag.set_pages(scrolls)
	_place_headings()


## Each band's banner over the part of the map on the screen, so its name reads on every
## page, but never left of the first column.
func _place_headings() -> void:
	var left := maxf(_heading_left, _scroll.scroll_horizontal)
	var right := minf(_heading_right, _scroll.scroll_horizontal + _room_x())
	for heading: Label in _headings.values():
		heading.position.x = left
		heading.size.x = maxf(right - left, 0.0)
	if _sticky != null:
		_show_sticky_heading()


## The x where the lines from a child's parents run along its lane.
func lane_x(child_id: String) -> float:
	var left: float = (_buttons[child_id] as Button).position.x
	return left - LANE_START - _lane_step * int(_lanes.get(child_id, 0))


## The space between two columns.
func column_gap() -> float:
	return _column_gap


## The lane step at which the most lanes of any gap fit beside the "or" marks left of it.
func _fit_lanes() -> float:
	return minf(LANE_GAP, _lane_room(_column_gap) / maxi(_lane_count() - 1, 1))


## COLUMN_GAP, or wider when the most lanes of any gap need it to keep LANE_MIN_GAP apart.
func _fit_column_gap() -> float:
	var needed := COLUMN_GAP - _lane_room(COLUMN_GAP) + (_lane_count() - 1) * LANE_MIN_GAP
	return maxf(COLUMN_GAP, needed)


## The room in a gap for the lanes after lane 0, beside the "or" marks.
static func _lane_room(gap: float) -> float:
	return gap - LANE_START - 2 * OR_REACH - EXCLUSIVE_WIDTH


## The most lanes of any gap.
func _lane_count() -> int:
	var count := 1
	for child_id: String in _lanes:
		count = maxi(count, int(_lanes[child_id]) + 1)
	return count


## Row → its top on the canvas. A row that starts a band is HEADING_HEIGHT lower, and any
## other row that starts a branch BRANCH_GAP lower. Under a single root, such as the seed
## of life, the branches start in the column after it.
func _row_tops(cells: Dictionary) -> Dictionary:
	var starts_band := {}
	for rows: Vector2i in _bands.values():
		starts_band[rows.x] = true
	var roots := cells.values().filter(func(cell: Vector2i) -> bool: return cell.x == 0)
	var branch_column := 1 if roots.size() == 1 else 0
	var rows := 0
	var starts_branch := {}
	for id: String in cells:
		var cell: Vector2i = cells[id]
		rows = maxi(rows, cell.y + 1)
		if cell.x == branch_column:
			starts_branch[cell.y] = true
	var tops := {}
	var top := 0.0
	for row: int in rows:
		if starts_band.has(row):
			top += HEADING_HEIGHT
		elif row > 0 and starts_branch.has(row):
			top += BRANCH_GAP
		tops[row] = top
		top += NODE_SIZE.y + ROW_GAP
	return tops


func _add_node(entry: Dictionary) -> void:
	var button := Button.new()
	button.name = entry["id"]
	button.text = entry["name"]
	button.size = NODE_SIZE
	button.custom_minimum_size = NODE_SIZE
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.clip_text = true
	button.theme_type_variation = NODE_THEME_TYPE
	button.pressed.connect(_on_node_pressed.bind(entry["id"]))
	var kind: String = entry.get("kind", "")
	if BAND_COLORS.has(kind):
		button.add_child(_new_stripe(BAND_COLORS[kind]))
	var strike := Control.new()
	strike.name = "Strike"
	strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strike.set_anchors_preset(Control.PRESET_FULL_RECT)
	strike.draw.connect(_draw_strike.bind(strike, button))
	button.add_child(strike)
	var ground := Control.new()
	ground.name = "Ground"
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_preset(Control.PRESET_FULL_RECT)
	ground.draw.connect(TraitMarks.draw_ground.bind(ground, NODE_SIZE.x))
	button.add_child(ground)
	var rare := Control.new()
	rare.name = "Rare"
	rare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rare.set_anchors_preset(Control.PRESET_FULL_RECT)
	rare.visible = entry.get(SkillTree.RARE, false)
	rare.draw.connect(TraitMarks.draw_rare.bind(rare))
	button.add_child(rare)
	var drift := Control.new()
	drift.name = "Drift"
	drift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drift.set_anchors_preset(Control.PRESET_FULL_RECT)
	drift.draw.connect(TraitMarks.draw_drift.bind(drift, NODE_SIZE.x))
	button.add_child(drift)
	var stats := RichTextLabel.new()
	stats.name = "Stats"
	stats.bbcode_enabled = true
	stats.scroll_active = false
	stats.autowrap_mode = TextServer.AUTOWRAP_OFF
	stats.text = StatIcons.bbcode(entry.get(TraitStats.FIELD, {}), STATS_ICON_SIZE)
	stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("normal_font_size", STATS_FONT_SIZE)
	stats.add_theme_font_override("normal_font", _stats_font())
	stats.position = Vector2(STATS_INSET, NODE_SIZE.y - STATS_ROOM)
	stats.size = Vector2(NODE_SIZE.x - 2 * STATS_INSET, STATS_ROOM)
	button.add_child(stats)
	_canvas.add_child(button)
	_buttons[entry["id"]] = button


## The theme's font with narrower spaces, so three changes in the large stat size fit one
## line of a node.
func _stats_font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.spacing_space = STATS_SPACE_SPACING
	return font


## The band's colour along the left edge of a trait. A left border on the node's rounded
## shape, so the stripe follows its corners.
func _new_stripe(color: Color) -> Panel:
	var stripe := Panel.new()
	stripe.name = "Stripe"
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripe.set_anchors_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_width_left = STRIPE_WIDTH
	style.border_color = color
	style.set_corner_radius_all(NODE_CORNER)
	stripe.add_theme_stylebox_override("panel", style)
	return stripe


func _show_tree() -> void:
	_show_nodes()
	_show_details()


func _show_nodes() -> void:
	%TopBar.show_game(_game, _years)
	for entry: Dictionary in _game.tree:
		_show_node(entry)
	_show_tab_dots()
	(_canvas.get_node("Lines") as Control).queue_redraw()
	(_canvas.get_node("Pairs") as Control).queue_redraw()


func _show_node(entry: Dictionary) -> void:
	var id: String = entry["id"]
	var state: GameState.NodeState = _game.node_state(id)
	var look: Dictionary = LOOKS[state]
	var button: Button = _buttons[id]
	button.get_node("Strike").visible = state == GameState.NodeState.CLOSED
	button.get_node("Drift").visible = _game.drift.warned(id)
	if button.has_node("Stripe"):
		button.get_node("Stripe").visible = state != GameState.NodeState.CLOSED
	button.get_node("Ground").visible = (
		state != GameState.NodeState.CLOSED and not _game.opens_ground(id).is_empty()
	)
	button.modulate = Color.WHITE
	if not is_lit(id):
		button.modulate = DIM_MODULATE
	elif _game.reshaped_by(id) != "":
		button.modulate = RESHAPED_MODULATE
	var style := StyleBoxFlat.new()
	style.bg_color = look["fill"] if look["fill"] != null else _chemistry_color()
	style.set_corner_radius_all(NODE_CORNER)
	style.content_margin_left = SIDE_PADDING
	style.content_margin_right = SIDE_PADDING
	style.content_margin_bottom = _stats_room(button)
	style.set_border_width_all(look["outline_width"])
	style.border_color = look["outline"]
	if id == _selected:
		style.set_border_width_all(SELECTED_BORDER)
		style.border_color = PlanetPalette.current()["accent"]
	for style_name: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(style_name, style)
	for color_name: String in [
		"font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
	]:
		button.add_theme_color_override(color_name, look["text"])
	# The stat icons carry their own tint, which default_color does not reach.
	(button.get_node("Stats") as RichTextLabel).self_modulate = look["text"]


## The room at the bottom of button that its stat line takes: none for a trait without
## stat changes, such as the seed of life, so its name stays in the middle.
func _stats_room(button: Button) -> float:
	return STATS_ROOM if (button.get_node("Stats") as RichTextLabel).text != "" else 0.0


func _chemistry_color() -> Color:
	return CHEMISTRY_COLORS.get(_game.chemistry["id"], DEFAULT_CHEMISTRY_COLOR)


func _show_details() -> void:
	_unlock_button.visible = false
	_shed_button.visible = false
	if _selected == "":
		_card.clear()
		return
	var entry: Dictionary = _entries[_selected]
	_card.show_trait(_game, entry)
	_unlock_button.visible = TraitCard.can_still_evolve(_game, _selected)
	_unlock_button.disabled = _game.can_unlock(_selected) != ""
	_show_shed_button(entry)
	_fit_sheet()


## On a trait the species holds, other than the seed of life: "Shed" with the EP it gives
## back, or, greyed out, the reason it cannot be shed.
func _show_shed_button(entry: Dictionary) -> void:
	var held: bool = _game.unlocked.has(_selected)
	_shed_button.visible = held and int(entry["tier"]) != TraitCatalog.ROOT_TIER
	var why_not := TraitShedding.why_not(_game, _selected)
	_shed_button.disabled = why_not != ""
	var back := TraitShedding.refund(_game, _selected)
	if why_not != "":
		_shed_button.text = why_not
	elif back > 0:
		_shed_button.text = SHED_BACK_TEXT % back
	else:
		_shed_button.text = SHED_TEXT


## Makes the sheet as tall as its content, up to MAX_SHEET_HEIGHT; the card's body scrolls
## inside it when it is longer. Measured at the width the body gets on the sheet, since the
## sheet may not have been laid out yet.
func _fit_sheet() -> void:
	var margins := (
		_sheet_margin.get_theme_constant("margin_left")
		+ _sheet_margin.get_theme_constant("margin_right")
		+ _sheet.get_theme_stylebox("panel").get_minimum_size().x
	)
	var body_height := _card.body_height(_sheet.size.x - margins)
	_details_scroll.custom_minimum_size.y = 0
	_sheet_margin.update_minimum_size()
	_sheet.update_minimum_size()
	var frame_height := _sheet.get_combined_minimum_size().y
	_sheet_height = minf(frame_height + body_height, MAX_SHEET_HEIGHT)
	_details_scroll.custom_minimum_size.y = _sheet_height - frame_height
	# A slide still running would end where the sheet of the trait tapped before ends.
	if _slide != null:
		_slide.kill()
	_sheet.offset_top = -_sheet_height
	_sheet.offset_bottom = 0


## Lines to parents, the faint ones first so the open paths, or the path of the tapped
## trait, lie on top.
func _draw_lines(layer: Control) -> void:
	for on_top: bool in [false, true]:
		for child_id: String in _parents:
			for parent_id: String in _parents[child_id]:
				var base := _base_line_look(parent_id, child_id)
				if (base == OPEN_LINE or base == PATH_LINE) == on_top:
					var line := line_look(parent_id, child_id)
					_draw_round_polyline(layer, parent_line(parent_id, child_id), line)


## A smooth line with round corners: a dot as wide as the line on each corner. A dashed
## line gets dashes along each segment.
func _draw_round_polyline(layer: Control, points: PackedVector2Array, line: Dictionary) -> void:
	var width: float = line["width"]
	var color: Color = line["color"]
	if line["dashed"]:
		for index: int in points.size() - 1:
			layer.draw_dashed_line(points[index], points[index + 1], color, width, RESHAPE_DASH)
	else:
		layer.draw_polyline(points, color, width, true)
	for index: int in range(1, points.size() - 1):
		layer.draw_circle(points[index], width / 2, color, true, -1.0, true)


## The look of the line from the parent to the child: "color", "width" and "dashed". A
## fusion's lines take the colour of its band, at the brightness of any other line. The line
## from a reshape step to the parent it reshapes is dashed.
func line_look(parent_id: String, child_id: String) -> Dictionary:
	var base := _base_line_look(parent_id, child_id)
	var entry: Dictionary = _entries[child_id]
	var color: Color = base["color"]
	if Forms.is_fusion(entry):
		var band: Color = BAND_COLORS.get(entry.get("kind", ""), OPEN_LINE["color"])
		color = Color(band, color.a)
	var dashed: bool = entry.get(TraitCatalog.RESHAPES, "") == parent_id
	return {"color": color, "width": base["width"], "dashed": dashed}


func _base_line_look(parent_id: String, child_id: String) -> Dictionary:
	if _selected != "":
		return PATH_LINE if is_lit_line(parent_id, child_id) else DIM_LINE
	return OPEN_LINE if _game.unlocked.has(parent_id) else SHUT_LINE


## The corners of the line from a parent's right side to a child's left side. In one row
## it is straight. From another row it runs along the child's lane in the gap left of the
## child, so it crosses no trait. The line from the root above the child leaves the root's
## left side and runs down the trunk left of the child.
func parent_line(parent_id: String, child_id: String) -> PackedVector2Array:
	var parent := (_buttons[parent_id] as Button).get_rect()
	var child := (_buttons[child_id] as Button).get_rect()
	var from := Vector2(parent.end.x, parent.get_center().y)
	var to := Vector2(child.position.x, child.get_center().y)
	if parent_id == _root_id:
		from.x = parent.position.x
		var trunk_x := child.position.x - LANE_START
		return PackedVector2Array([from, Vector2(trunk_x, from.y), Vector2(trunk_x, to.y), to])
	if is_equal_approx(from.y, to.y):
		return PackedVector2Array([from, to])
	var x := lane_x(child_id)
	return PackedVector2Array([from, Vector2(x, from.y), Vector2(x, to.y), to])


## The marks on the traits, drawn on a layer above the buttons so that no trait hides one:
## an "or" on each trait with an opposite, and a "+" where the lines of a fusion meet it.
func _draw_marks(layer: Control) -> void:
	for entry: Dictionary in _game.tree:
		var id: String = entry["id"]
		if or_mark_center(id) != Vector2.INF:
			_draw_or_mark(layer, id)
		if fusion_mark_center(id) != Vector2.INF:
			_draw_fusion_mark(layer, id)


## The center of the trait's "or" mark, just right of its lower half, or Vector2.INF for a
## trait without an opposite in the tree.
func or_mark_center(trait_id: String) -> Vector2:
	var opposites: Array = _entries[trait_id].get("excludes", [])
	if not opposites.any(func(other_id: String) -> bool: return _buttons.has(other_id)):
		return Vector2.INF
	var rect := (_buttons[trait_id] as Button).get_rect()
	return Vector2(rect.end.x + OR_REACH, rect.end.y - OR_REACH)


## The center of the "+" where the two lines of a fusion meet it, on its left side, or
## Vector2.INF for a trait that is not a fusion of two parents in the tree.
func fusion_mark_center(trait_id: String) -> Vector2:
	if not Forms.is_fusion(_entries[trait_id]) or (_parents[trait_id] as Array).size() < 2:
		return Vector2.INF
	var rect := (_buttons[trait_id] as Button).get_rect()
	return Vector2(rect.position.x, rect.get_center().y)


func _draw_or_mark(layer: Control, trait_id: String) -> void:
	var color := EXCLUSIVE_COLOR
	if not is_lit(trait_id):
		color.a = DIM_MODULATE.a
	var center := or_mark_center(trait_id)
	var background: Color = PlanetPalette.current()["background"]
	TraitMarks.draw_badge(layer, center, OR_RADIUS, color, "or", OR_FONT_SIZE, background)


func _draw_fusion_mark(layer: Control, trait_id: String) -> void:
	var line := line_look((_parents[trait_id] as Array)[0], trait_id)
	var color: Color = line["color"]
	color.a = 1.0 if is_lit(trait_id) else DIM_MODULATE.a
	var center := fusion_mark_center(trait_id)
	var background: Color = PlanetPalette.current()["background"]
	TraitMarks.draw_badge(
		layer, center, FUSION_MARK_RADIUS, color, "+", FUSION_MARK_FONT_SIZE, background
	)


## A line through each line of the name.
func _draw_strike(strike: Control, button: Button) -> void:
	var font := button.get_theme_font("font")
	var font_size := button.get_theme_font_size("font_size")
	var width := NODE_SIZE.x - 2 * SIDE_PADDING
	var flags := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	var name_size := font.get_multiline_string_size(
		button.text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, -1, flags
	)
	var line_height := font.get_height(font_size)
	var name_lines := maxi(roundi(name_size.y / line_height), 1)
	var top := (NODE_SIZE.y - _stats_room(button) - name_lines * line_height) / 2
	var left := (NODE_SIZE.x - name_size.x) / 2
	for line: int in name_lines:
		var y := top + (line + 0.5) * line_height
		strike.draw_line(
			Vector2(left, y),
			Vector2(left + name_size.x, y),
			LOOKS[GameState.NodeState.CLOSED]["text"],
			STRIKE_WIDTH
		)
