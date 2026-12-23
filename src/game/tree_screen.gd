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
const TraitCard := preload("res://src/game/trait_card.gd")
const TraitShedding := preload("res://src/game/trait_shedding.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const Forms := preload("res://src/game/forms.gd")
const TreeCard := preload("res://src/game/tree_card.gd")
const TreeFacts := preload("res://src/game/tree_facts.gd")
const TraitTies := preload("res://src/game/trait_ties.gd")
const TieBubble := preload("res://src/game/tie_bubble.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const TierTabs := preload("res://src/game/tier_tabs.gd")
const EvolutionMoment := preload("res://src/game/evolution_moment.gd")
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const SHED_TEXT := "Shed"
const SHED_BACK_TEXT := "Shed: +%d EP back"
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

## Half the width of a phone, so a page shows its tier and a strip of the next ones.
const NODE_SIZE := TreeCard.SIZE
## Between columns at least: room for the lanes of the lines. A tree with more lanes in a
## gap than fit at LANE_MIN_GAP gets wider gaps.
const COLUMN_GAP := 80.0
## Between rows: room for the gem across the top edge of the card below, and a little more.
const ROW_GAP := TreeCard.GEM_RISE + 9.0
## Extra space above each branch but the first, so the branches read apart.
const BRANCH_GAP := 16.0
## Above the first row of each band: room for its banner and for the gems of that row.
const HEADING_HEIGHT := 72.0 + TreeCard.GEM_RISE
## Above the first card on the canvas: room for its gem or check mark.
const CANVAS_TOP := TreeCard.GEM_RISE + 6.0
## Clear above and below a band's banner, inside HEADING_HEIGHT.
const BANNER_MARGIN := 6.0
## A banner's height: HEADING_HEIGHT less its margins and the room for the first row's gems.
const BANNER_HEIGHT := HEADING_HEIGHT - TreeCard.GEM_RISE - 2 * BANNER_MARGIN
const BANNER_FONT_SIZE := 28
## The banner over the top of the scroll area, for the band scrolled up past its own.
const STICKY_NAME := "StickyHeading"
## The frame over the scroll area that holds and clips the sticky banner.
const STICKY_CLIP_NAME := "StickyClip"
## The heading of each band, by the kind of its traits.
const BAND_HEADINGS := {"body": "Body", "sense": "Senses", "metabolism": "Metabolism"}
## The colour of each band: the fill of its banner and the medallion of its traits.
const BAND_COLORS := {
	"body": Color("e0895f"), "sense": Color("5fa8e0"), "metabolism": Color("4fc1b0")
}
## Dark text on the light band colours, for a contrast of at least 4.5:1.
const BANNER_TEXT_COLOR := Color("1c2129")
## Right of the last column, so its shadow does not touch the canvas edge.
const RIGHT_MARGIN := 2 * LANE_START
const SIDE_PADDING := 8
## The room left of the tier 1 traits for the trunk of the seed's lines.
const TRUNK_MARGIN := 2 * LANE_START
## The meta of a ScrollContainer that pans both ways, which tests/ui/phone.gd reads.
const PAN_META := &"pans_both_ways"
## The lines between cards are foam, 4 px: a line from a held trait full, a shut one faint.
const LINE_PX := 4.0
const OPEN_LINE := {"alpha": 1.0}
const SHUT_LINE := {"alpha": 0.35}
## A line on the path of the tapped trait, and any other line while a trait is tapped.
const PATH_LINE := {"alpha": 1.0, "path": true}
const DIM_LINE := {"alpha": 0.12, "path": false}
## A trait off the path of the tapped trait.
const DIM_MODULATE := Color(1, 1, 1, 0.3)
## How far left of a column the lane 0 runs, and how far apart the lanes are at most.
## Lanes move closer when more of them have to fit into a gap, but never closer than
## LANE_MIN_GAP, so two lanes still read as two lines.
const LANE_START := 8.0
const LANE_GAP := 12.0
const LANE_MIN_GAP := 6.0
## The border of the cards that the bubble of a trait names as its opposites.
const EXCLUSIVE_COLOR := TreeCard.EXCLUSIVE_COLOR
const EXCLUSIVE_WIDTH := 4
## How long a finger rests on a card before its bubble shows.
const HOLD_SECONDS := 0.5
## A reshape line is dashed: the parent turns into the child.
const RESHAPE_DASH := 12.0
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
## A card the species has not evolved: the background, a little see-through.
const OPEN_FILL_ALPHA := 0.7
## The foam line of a card the species has not evolved, and of a closed one.
const WAITING_LINE_ALPHA := 0.45
const LINE_WIDTH := 2
const CLOSED_TEXT := Color("8f8f8f")
const SELECTED_BORDER := 4

## How many times the cards were filled, for the test that guards the work.
var card_fills := 0

var _game: RefCounted
## The app's colours, looked up once when the screen opens.
var _palette: Dictionary
## The glass box every band banner shares.
var _banner_style: StyleBox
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
## What the Lines showed when they were last drawn: the tapped trait, the held traits and
## the room the cards were placed in.
var _lines_shown := []
## What the cards were last filled from: the tapped trait, the bubble's and TreeFacts.
var _cards_shown := []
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
var _bubble: TieBubble
## The trait whose bubble shows, or "", and whether a finger's hold opened it.
var _bubble_id := ""
var _bubble_by_hold := false
## The trait a finger rests on, and a count that tells a running hold from an old one.
var _hold_id := ""
var _hold_count := 0
## The trait whose next press the release of a hold swallows, or "".
var _swallowed_id := ""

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
	_palette = PlanetPalette.current()
	_years = GameClock.years_kept_on(_game)
	# The scene puts the X after the shared bar's values and Stats, at the far right.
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
	# Opaque like the map's menus, so the map under the sheet does not show through.
	var sheet_style := PlanetPalette.box(
		_palette["background"], _palette["foam"], PlanetPalette.PANEL_RADIUS, 0
	)
	_sheet.add_theme_stylebox_override("panel", sheet_style)
	_card.frame = sheet_style
	_card.link_pressed.connect(_on_node_pressed)
	_drag = DragScroll.attach(_scroll)
	_drag.drag_started.connect(_on_drag_started)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	_scroll.get_h_scroll_bar().value_changed.connect(_on_scrolled)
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
	# Last, so it lies above the map, the sheets and the bar.
	_bubble = TieBubble.new()
	add_child(_bubble)
	_show_tree()
	if _focus != "":
		_drag.show_page(page_of(_focus), 0, false)
		# The sheet and the scroll to the card need the sizes known after layout.
		get_tree().process_frame.connect(_on_node_pressed.bind(_focus), CONNECT_ONE_SHOT)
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
func _show_tab_dots(states: Dictionary) -> void:
	var flags: Array[bool] = []
	for ids: Array in _page_ids:
		var any := false
		for id: String in ids:
			any = any or states[id] == GameState.NodeState.CAN_UNLOCK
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
	# The release that ends a hold opened a bubble, not the sheet. The button can send
	# pressed before or after the card's gui_input sees that release.
	if trait_id == _swallowed_id or (_bubble_by_hold and _bubble_id == trait_id):
		_swallowed_id = ""
		return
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


## Evolves the trait and shows it held on the tree at once. The card plays its burst, then
## the evolution moment shows the creature change, and the card shows the trait as held
## when the moment closes. The Spark of Mind, which has its own ending, plays no moment. A
## step that splits the species goes back to the map after that, where the split's card waits.
func _on_unlock_pressed() -> void:
	var before := _form()
	if not _game.unlock(_selected):
		return
	_show_nodes()
	_unlock_button.visible = false
	var then := _on_back_pressed if _game.split.waits() else _show_tree
	var burst := _card.burst()
	if _selected == TraitCatalog.SPARK_ID:
		burst.finished.connect(then)
		return
	var trait_name := String(_entries[_selected]["name"])
	burst.finished.connect(_play_moment.bind(before, _form(), trait_name, then))


func _form() -> RefCounted:
	return CreatureForm.of(_game.world_seed, _game.planet, _game.species_traits())


func _play_moment(
	before: RefCounted, after: RefCounted, trait_name: String, then: Callable
) -> void:
	var moment := EvolutionMoment.new()
	add_child(moment)
	moment.finished.connect(then)
	moment.play(before, after, trait_name)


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
	_style_banner(banner)
	return banner


## The band names stand out from the small text on the map: foam text on the shared glass.
func _style_banner(banner: Label) -> void:
	if _banner_style == null:
		_banner_style = PlanetPalette.box(
			_palette["glass"], _palette["foam"], PlanetPalette.PANEL_RADIUS, 0
		)
		_banner_style.content_margin_left = SIDE_PADDING * 2
		_banner_style.content_margin_right = SIDE_PADDING * 2
	banner.add_theme_stylebox_override("normal", _banner_style)
	banner.add_theme_color_override("font_color", _palette["foam"])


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
	var root_room := CANVAS_TOP + NODE_SIZE.y + ROW_GAP if _root_id != "" else CANVAS_TOP
	var trunk := TRUNK_MARGIN if _root_id != "" else 0.0
	var step := NODE_SIZE.x + _column_gap
	var view := _room_x()
	_placed_room = view
	var first_x := maxf(0.0, (view - NODE_SIZE.x) / 2 - trunk) + trunk
	var far_corner := Vector2.ZERO
	for id: String in _cells:
		var cell: Vector2i = _cells[id]
		var top: float = CANVAS_TOP if id == _root_id else tops[cell.y] + root_room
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
		heading.size.y = BANNER_HEIGHT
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


## The lane step at which the most lanes of any gap fit into it.
func _fit_lanes() -> float:
	return minf(LANE_GAP, _lane_room(_column_gap) / maxi(_lane_count() - 1, 1))


## COLUMN_GAP, or wider when the most lanes of any gap need it to keep LANE_MIN_GAP apart.
func _fit_column_gap() -> float:
	var needed := COLUMN_GAP - _lane_room(COLUMN_GAP) + (_lane_count() - 1) * LANE_MIN_GAP
	return maxf(COLUMN_GAP, needed)


## The room in a gap for the lanes after lane 0, clear of the column left of it.
static func _lane_room(gap: float) -> float:
	return gap - 2 * LANE_START - EXCLUSIVE_WIDTH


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
	var id: String = entry["id"]
	var card: TreeCard = TreeCard.new()
	card.setup(entry)
	card.pressed.connect(_on_node_pressed.bind(id))
	card.gui_input.connect(_on_card_input.bind(id))
	card.mouse_exited.connect(_on_card_left.bind(id))
	_canvas.add_child(card)
	_buttons[id] = card


## The bubble of a trait with an opposite: a mouse shows it while it rests on the card, a
## finger after a hold of HOLD_SECONDS until it lifts. The mouse events that a touch
## emulates are not a mouse resting on the card.
func _on_card_input(event: InputEvent, trait_id: String) -> void:
	var touch := event.device == InputEvent.DEVICE_ID_EMULATION
	if event is InputEventMouseMotion and not touch:
		if _bubble_id != trait_id and _has_bubble(trait_id):
			_show_bubble(trait_id, false)
		return
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_swallowed_id = ""
		if touch and _has_bubble(trait_id):
			_start_hold(trait_id)
	elif touch:
		if _bubble_by_hold and _bubble_id == trait_id:
			# gui_input comes before the button's own release, which then presses it.
			_swallowed_id = trait_id
		_end_hold()


func _on_card_left(trait_id: String) -> void:
	if _bubble_id == trait_id and not _bubble_by_hold:
		_hide_bubble()


func _start_hold(trait_id: String) -> void:
	_hold_id = trait_id
	_hold_count += 1
	var count := _hold_count
	get_tree().create_timer(HOLD_SECONDS).timeout.connect(_on_hold_timeout.bind(count))


func _on_hold_timeout(count: int) -> void:
	if count == _hold_count and _hold_id != "":
		_show_bubble(_hold_id, true)


## Ends a running hold and hides a bubble that a hold showed, such as when the finger
## lifts or starts to drag the map.
func _end_hold() -> void:
	_hold_id = ""
	_hold_count += 1
	if _bubble_by_hold:
		_hide_bubble()


## A drag moves the cards away from under any bubble, the mouse's one too.
func _on_drag_started() -> void:
	_end_hold()
	_hide_bubble()


func _on_scrolled(_value: float) -> void:
	_on_drag_started()


func _has_bubble(trait_id: String) -> bool:
	return not TraitTies.opposites(_game, trait_id).is_empty()


func _show_bubble(trait_id: String, by_hold: bool) -> void:
	_bubble_id = trait_id
	_bubble_by_hold = by_hold
	var card: Control = _buttons[trait_id]
	var card_rect := Rect2(card.global_position - global_position, card.size)
	_bubble.show_over(TraitTies.bubble_text(_game, trait_id), card_rect, Rect2(Vector2.ZERO, size))
	_show_nodes()


func _hide_bubble() -> void:
	if _bubble_id == "":
		return
	_bubble_id = ""
	_bubble_by_hold = false
	_bubble.visible = false
	# A card's mouse_exited also fires while the screen is freed and its top bar is gone.
	if get_node_or_null("%TopBar") != null:
		_show_nodes()


## The trait whose bubble shows, or "".
func bubble_trait() -> String:
	return _bubble_id


func bubble() -> Control:
	return _bubble


func _show_tree() -> void:
	_show_nodes()
	_show_details()


func _show_nodes() -> void:
	%TopBar.show_game(_game, _years)
	_show_cards()
	# The lines follow the tapped trait, the held traits and where the cards stand.
	var lines_show := [_selected, _game.unlocked.duplicate(), _placed_room]
	if lines_show != _lines_shown:
		_lines_shown = lines_show
		(_canvas.get_node("Lines") as Control).queue_redraw()


## Fills the cards and the tab dots, unless nothing they show has changed.
func _show_cards() -> void:
	var cards_show := [_selected, _bubble_id, TreeFacts.of(_game)]
	if cards_show == _cards_shown:
		return
	_cards_shown = cards_show
	card_fills += 1
	var states := {}
	var paired: Array[String] = []
	if _bubble_id != "":
		paired = TraitTies.opposites(_game, _bubble_id)
	for entry: Dictionary in _game.tree:
		var state: GameState.NodeState = _game.node_state(entry["id"])
		states[entry["id"]] = state
		_show_node(entry, state, paired)
	_show_tab_dots(states)


## Paired are the traits the open bubble names.
func _show_node(entry: Dictionary, state: GameState.NodeState, paired: Array[String]) -> void:
	var id: String = entry["id"]
	var look := look_of(entry, state)
	var card: TreeCard = _buttons[id]
	var shut := state == GameState.NodeState.CLOSED
	var shown := {
		"ties": TraitTies.card_lines(_game, id),
		"look": look,
		"fill": look["fill"],
		"medallion": _medallion_color(entry, state),
		"shut": shut,
		"border": TreeCard.NO_BORDER,
		"top": TreeCard.Top.NONE,
		"cost": 0,
		"cost_color": Color.WHITE,
		"ground": not shut and not _game.opens_ground(id).is_empty(),
		"drift": _game.drift.warned(id),
	}
	if id == _selected:
		shown["border"] = {"width": SELECTED_BORDER, "color": _palette["foam"]}
	elif paired.has(id):
		shown["border"] = {"width": EXCLUSIVE_WIDTH, "color": EXCLUSIVE_COLOR}
	if state == GameState.NodeState.UNLOCKED:
		shown["top"] = TreeCard.Top.HELD
	elif not shut:
		var cost: int = _game.cost(id)
		shown["top"] = TreeCard.Top.COST
		shown["cost"] = cost
		if _game.evolution_points < cost:
			shown["cost_color"] = TraitCard.FALL_COLOR
		else:
			shown["cost_color"] = TraitCard.COST_TEXT_COLOR
	card.show_card(shown)
	card.modulate = Color.WHITE
	if not is_lit(id):
		card.modulate = DIM_MODULATE
	elif _game.reshaped_by(id) != "":
		card.modulate = RESHAPED_MODULATE


## The look of a card in the state: "fill", "outline", "outline_width" and "text". A held
## trait is filled with its band's colour, or the chemistry colour on the seed of life,
## with a full foam line. Every other trait has the see-through background: an affordable
## one with a gold line, a locked one or one that waits for a region with a faint foam
## line, and a closed one with none and grey text.
func look_of(entry: Dictionary, state: GameState.NodeState) -> Dictionary:
	var foam: Color = _palette["foam"]
	var waiting := Color(_palette["background"] as Color, OPEN_FILL_ALPHA)
	match state:
		GameState.NodeState.UNLOCKED:
			var fill: Color = BAND_COLORS.get(entry.get("kind", ""), _chemistry_color())
			if entry["id"] == _root_id:
				# Some chemistry colours are mid-tones that no text reads well on.
				fill = PlanetPalette.readable(_chemistry_color(), PlanetPalette.TEXT_COLOR)
			return {
				"fill": fill, "outline": foam, "outline_width": LINE_WIDTH, "text": _text_on(fill)
			}
		GameState.NodeState.CAN_UNLOCK:
			return {
				"fill": waiting,
				"outline": TierTabs.DOT_COLOR,
				"outline_width": SELECTED_BORDER,
				"text": Color.WHITE,
			}
		GameState.NodeState.CLOSED:
			return {
				"fill": waiting,
				"outline": Color.TRANSPARENT,
				"outline_width": 0,
				"text": CLOSED_TEXT
			}
	return {
		"fill": waiting,
		"outline": Color(foam, WAITING_LINE_ALPHA),
		"outline_width": LINE_WIDTH,
		"text": Color(1, 1, 1, 0.4),
	}


## Dark text on a light fill and white on a dark one, whichever reads better.
static func _text_on(fill: Color) -> Color:
	var dark := PlanetPalette.contrast(fill, BANNER_TEXT_COLOR)
	return BANNER_TEXT_COLOR if dark >= PlanetPalette.contrast(fill, Color.WHITE) else Color.WHITE


## The band's colour on a trait the species holds or can evolve, grey on any other, and
## the chemistry colour on the seed of life, which has no band.
func _medallion_color(entry: Dictionary, state: GameState.NodeState) -> Color:
	if entry["id"] == _root_id:
		return _chemistry_color()
	var open := state == GameState.NodeState.UNLOCKED or state == GameState.NodeState.CAN_UNLOCK
	return (
		BAND_COLORS.get(entry.get("kind", ""), TreeCard.MUTED_MEDALLION)
		if open
		else TreeCard.MUTED_MEDALLION
	)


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
	var color: Color = _palette["foam"]
	if Forms.is_fusion(entry):
		color = BAND_COLORS.get(entry.get("kind", ""), color)
	color.a = base["alpha"]
	var dashed: bool = entry.get(TraitCatalog.RESHAPES, "") == parent_id
	return {"color": color, "width": LINE_PX, "dashed": dashed}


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
