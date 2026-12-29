## The tree screen of a game of part trees: the animal is the skill tree. One page that never
## scrolls up or down. The group's creature on its land fills the screen behind it; under
## the tabs, a gap shows it, with the zoom bar at the left and the answers of every group on
## glass at the right; a tap on an answer shows its group. Under the gap
## stand the parts of the tab, a head line and the tiles of the chosen part, which scroll
## sideways. A tap on a tile tries the trait on and opens its card in the place of the tiles,
## with the Grow it button. Nothing is paid until that button. The view glides to the part
## or the trait in a close-up, and back to the whole animal. The map opens it with
## start_with(), focus_on() and closed.
extends Control

signal closed

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")
const PartTreeGold := preload("res://src/game/part_tree_gold.gd")
const PartTreeCard := preload("res://src/game/part_tree_card.gd")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const EvolutionMoment := preload("res://src/game/evolution_moment.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const CreatureBackdrop := preload("res://src/ui/creature_backdrop.gd")
const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreaturePlaces := preload("res://src/render/creature_places.gd")
const PartTreeSizes := preload("res://src/game/part_tree_sizes.gd")
const ReachButton := preload("res://src/ui/reach_button.gd")
const PartTreeAnswers := preload("res://src/game/part_tree_answers.gd")
const PartTreeZoom := preload("res://src/game/part_tree_zoom.gd")
const PartTreeTile := preload("res://src/game/part_tree_tile.gd")

const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"
const TREE_IDS := PartTreeRules.TREE_IDS
const SPARK_TAB := "spark"
const TAB_META := &"part_tree_tab"

const PART_FONT_SIZE := 22
const PICTURE_SIDE := 240
const PILL_HEIGHT := PartTreeSizes.BUTTON_HEIGHT
const PILLS_SHOWN := 3
const ANSWER_WIDTH := 280.0
const GAP_SPACE := 8.0
const ROW_SPACE := 8
## A part has more tiles than this, they stand in two rows.
const ONE_ROW_TILES := 3
const SWIPE_DISTANCE := 80.0

const PART_TEXT := "%s %d"
const WAY_TEXT := "A way there: %s"
const WAY_JOIN := " → "
const HAS_TEXT := "Has %s"
const NOTHING_GROWN_TEXT := "Nothing grown yet"
const NAME_JOIN := ", "
const PLACES_TEXT := "%d places left"
const EACH_TEXT := "%s · %d EP each"
const SHED_TEXT := "Shed: +%d EP back"

## Paints the picture of a tile: CreatureVolume.draw() by default. A test sets one that
## counts.
var drawer: Callable = CreatureVolume.draw
## How many tile pictures the screen painted.
var paintings := 0

var _game: RefCounted
var _palette: Dictionary
var _years := 0.0
var _biomes: Array[String] = []
var _biome := ""
var _tab := ""
var _part := ""
## Whether the view shows the part close, at the zoom PartTreeRules.close_zoom() picks.
var _close_up := false
## The zoom the bar chose, while the view shows no automatic close-up: 1 is the whole animal.
var _zoom := 1.0
## The zoom the view shows, either of the two.
var _shown_zoom := 1.0
## The choice tried on, as a tile entry, or {}.
var _trying: Dictionary = {}
## The answer or offer whose card is open, as a look of ThreeTreeCard, or {}.
var _answer: Dictionary = {}
## Tile entries of the open tab, part by part.
var _entries: Dictionary = {}
var _wanted: Array[String] = []
var _gold_ids: Dictionary = {}
var _gold_trees: Dictionary = {}
var _way: Array[String] = []
var _parts_key := ""
var _tiles_key := ""
var _answers_key := ""
var _view_key := []
var _base_creature: Dictionary = {}
var _shown_creature: Dictionary = {}
var _pictures: Dictionary = {}
var _painting := false
var _tiles_scroll_at := 0
var _press_at := Vector2.ZERO
var _pressing := false
var _gap_press_at := Vector2.ZERO
var _swiped_frame := -1
var _focus := ""
var _focus_biome := ""
var _species_sheet: SpeciesSheet
var _gold: PartTreeGold

@onready var _creature: CreatureBackdrop = %Creature
@onready var _gap: Control = %Gap
@onready var _parts: VBoxContainer = %Parts
@onready var _tiles_box: Control = %TilesBox
@onready var _tile_scroll: ScrollContainer = %TileScroll
@onready var _tiles: GridContainer = %Tiles
@onready var _answer_scroll: ScrollContainer = %AnswerScroll
@onready var _card_panel: PanelContainer = %CardPanel
@onready var _card: PartTreeCard = %CardColumn
@onready var _spark_panel: PanelContainer = %SparkPanel
@onready var _unlock_button: Button = %UnlockButton
@onready var _shed_button: Button = %ShedButton
@onready var _zoom_bar: PartTreeZoom = %ZoomBar


## Call before the screen enters the tree.
func start_with(game: RefCounted) -> void:
	_game = game


## Call before the screen enters the tree: the screen opens on the tree of the trait, on the
## group in biome when the species lives there, with the trait tried on when it can grow.
func focus_on(trait_id: String, biome := "") -> void:
	_focus = trait_id
	_focus_biome = biome
	var found := ThreeTrees.trait_by_id(trait_id)
	if trait_id == HeldTraits.SPARK_ID:
		_tab = SPARK_TAB
	elif found.has("tree"):
		_tab = found["tree"]


func _ready() -> void:
	_palette = PlanetPalette.current()
	_years = GameClock.years_kept_on(_game)
	%BackButton.pressed.connect(_on_back_pressed)
	PartTreeSizes.apply(self)
	_species_sheet = SpeciesSheet.new()
	add_child(_species_sheet)
	FullScreenSheet.keep_below(%TopBar, [_species_sheet] as Array[Control])
	%TopBar.stats_pressed.connect(_on_stats_pressed)
	%TopBar.show_game(_game, _years)
	%CardBackButton.pressed.connect(_close_card)
	%PrevTraitButton.pressed.connect(_step_trait.bind(-1))
	%NextTraitButton.pressed.connect(_step_trait.bind(1))
	_unlock_button.pressed.connect(_on_unlock_pressed)
	_shed_button.pressed.connect(_on_shed_pressed)
	_zoom_bar.moved.connect(_on_zoom_moved)
	_zoom_bar.chosen.connect(_on_zoom_chosen)
	%WayButton.pressed.connect(_on_way_pressed)
	%SparkBox.way_asked.connect(_show_way_to)
	%SparkBox.evolve_pressed.connect(_on_spark_pressed)
	var card_style := PlanetPalette.box(
		_palette["glass"], _palette["foam"], PlanetPalette.PANEL_RADIUS, 0
	)
	_card_panel.add_theme_stylebox_override("panel", card_style)
	_card.frame = card_style
	_gold = PartTreeGold.new(_palette)
	for scroll: ScrollContainer in [_tile_scroll, _answer_scroll, %CardScroll, %SparkScroll]:
		DragScroll.attach(scroll).covers.append(_species_sheet)
	_tile_scroll.get_h_scroll_bar().value_changed.connect(_on_scrolled)
	_gap.gui_input.connect(_on_gap_input)
	_gap.resized.connect(_on_resized)
	_tiles.resized.connect(_queue_paintings)
	_tile_scroll.resized.connect(_queue_paintings)
	_creature.resized.connect(_on_resized)
	for tab_button: Button in _tab_buttons():
		tab_button.pressed.connect(show_tab.bind(String(tab_button.get_meta(&"tab"))))
	_biomes = _game.three.held_biomes(_game)
	_biome = _focus_biome if _biomes.has(_focus_biome) else _opening_biome()
	if _tab == "":
		_tab = _game.get_meta(TAB_META, TREE_IDS[0])
	set_process(false)
	_show_all()
	_open_focus()


## The tab shown: a tree id or SPARK_TAB.
func tab() -> String:
	return _tab


## The biome of the group shown.
func group() -> String:
	return _biome


## The part whose tiles are open, or "" on the Spark tab.
func open_part() -> String:
	return _part


## The trait tried on, or "".
func trying() -> String:
	return _trying.get("id", "")


## Whether the view shows the part close, else the whole animal.
func is_close_up() -> bool:
	return _close_up or _zoom > 1.0


## The zoom the view shows, as a multiple of the whole animal, as the zoom bar shows it.
func zoom() -> float:
	return _shown_zoom


## The window of the creature's picture the view shows, or moves to.
func view_window() -> Rect2:
	return _creature.shown_window()


func show_tab(tab_id: String) -> void:
	if tab_id == _tab:
		return
	_tab = tab_id
	_game.set_meta(TAB_META, tab_id)
	_part = ""
	_close_up = false
	_zoom = 1.0
	_trying = {}
	_answer = {}
	_show_all()


## Opens the part's tiles and moves the view close to it. A second tap keeps it open.
func open(part: String) -> void:
	if _swiped_frame == Engine.get_process_frames():
		return
	_part = part
	_close_up = true
	_close_card()
	_show_parts()
	_show_head()
	_show_tiles()
	_show_view(true)


## Puts the trait of the tile on the creature and opens its card in the place of the tiles;
## a second call takes it off.
func try_on(trait_id: String) -> void:
	if _swiped_frame == Engine.get_process_frames():
		return
	if trying() == trait_id:
		_close_card()
		return
	for entry: Dictionary in _entries_of(_part):
		if entry["id"] == trait_id:
			if _card_panel.visible == false:
				_tiles_scroll_at = _tile_scroll.scroll_horizontal
			_answer = {}
			_trying = entry
			_close_up = true
			_mark_tried()
			_show_creature()
			_show_card()
			return


## Whether the tab glows gold: a trait on its tree gives what the group shown needs, or an
## answer of the tree is offered to any group and can grow.
func tab_glows(tab_id: String) -> bool:
	return (
		_gold_trees.has(tab_id)
		or PartTreeAnswers.with_offer(_game.three.groups, _groups(), tab_id) != ""
	)


## Whether a trait the part can grow now gives what the group needs.
func part_glows(part: String) -> bool:
	for entry: Dictionary in _entries_of(part):
		if _gold_ids.has(entry["id"]):
			return true
	return false


## Whether the tile of the trait glows gold.
func card_glows(trait_id: String) -> bool:
	return _gold_ids.has(trait_id)


## The tile of the trait among the open part's tiles, or null.
func card(trait_id: String) -> Button:
	return _tiles.get_node_or_null(trait_id) as Button


## The text of the line of a way, or "" when none shows.
func way_text() -> String:
	return %WayButton.text if %WayButton.visible else ""


## The page the map shows: the bar's year.
func show_time(years_into_skip: float) -> void:
	_years = years_into_skip
	%TopBar.show_year(_game, _years)


## After time changed the game: the bar, the group, the parts, the tiles and the open card.
## Only what changed is built again.
func show_changes(years_into_skip: float) -> void:
	_years = years_into_skip
	%TopBar.show_game(_game, _years)
	_biomes = _game.three.held_biomes(_game)
	if not _biomes.has(_biome):
		_biome = _opening_biome()
	_show_all()


## Opaque, as a screen of its own: the map it lies over must not show through.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), RenderingServer.get_default_clear_color())


func _show_all() -> void:
	_find_entries()
	_choose_part()
	_show_tabs()
	_show_parts()
	_show_answers()
	_show_way()
	_show_head()
	_show_tiles()
	_show_spark()
	_show_creature()
	if _card_open():
		_show_card()
	else:
		_show_lower()


## The tile entries of each part of the tab and what glows, worked out once per change.
func _find_entries() -> void:
	_entries = {}
	_wanted = PartTreeRules.wanted_abilities(_game, _biome)
	var gold := PartTreeRules.gold_of(_game.three.growth, _wanted, _biome)
	_way = gold["way"]
	_gold_ids = {}
	_gold_trees = {}
	for id: String in gold["ids"]:
		_gold_trees[gold["ids"][id]] = true
		if gold["ids"][id] == _tab:
			_gold_ids[id] = true
	if _tab != SPARK_TAB:
		for entry: Dictionary in PartTreeRules.tree_entries(_game.three.growth, _tab):
			if not _entries.has(entry["shown_part"]):
				_entries[entry["shown_part"]] = [] as Array[Dictionary]
			_entries[entry["shown_part"]].append(entry)
	if not _trying.is_empty() and not _has_entry(_trying["id"]):
		_trying = {}


## A part is always chosen on a tree's tab: the one open, else the first with choices, else
## the first.
func _choose_part() -> void:
	if _tab == SPARK_TAB:
		_part = ""
		return
	var parts: Array[String] = PartTraits.parts_of(_tab)
	if parts.has(_part):
		return
	_part = parts[0]
	for part: String in parts:
		if not _entries_of(part).is_empty():
			_part = part
			return


func _entries_of(part: String) -> Array:
	return _entries.get(part, [])


func _has_entry(trait_id: String) -> bool:
	for entry: Dictionary in _entries_of(_part):
		if entry["id"] == trait_id:
			return true
	return false


func _show_tabs() -> void:
	for tab_button: Button in _tab_buttons():
		var tab_id := String(tab_button.get_meta(&"tab"))
		tab_button.button_pressed = tab_id == _tab
		_set_gold(tab_button, tab_id != SPARK_TAB and tab_glows(tab_id))


func _tab_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	for child: Node in %Tabs.get_children():
		buttons.append(child as Button)
	return buttons


## The buttons of the tab's parts, PartTreeRules.parts_per_row() in a row: built again only
## when the tab, the counts or the gold changed, else only pressed again.
func _show_parts() -> void:
	_parts.visible = _tab != SPARK_TAB
	var parts: Array[String] = []
	if _tab != SPARK_TAB:
		parts = PartTraits.parts_of(_tab)
	var counts: Array = []
	for part: String in parts:
		counts.append([part, _entries_of(part).size(), part_glows(part)])
	var key := var_to_str([_tab, counts])
	if key != _parts_key:
		_parts_key = key
		_build_parts(parts)
	for row: Node in _parts.get_children():
		for child: Node in row.get_children():
			(child as Button).set_pressed_no_signal(child.name == _part)


func _build_parts(parts: Array[String]) -> void:
	for child: Node in _parts.get_children():
		_parts.remove_child(child)
		child.queue_free()
	var row: HBoxContainer = null
	var per_row := PartTreeRules.parts_per_row(parts.size())
	for at: int in parts.size():
		if at % per_row == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", ROW_SPACE)
			_parts.add_child(row)
		var part := parts[at]
		var button := ReachButton.new()
		button.name = part
		button.text = PART_TEXT % [PartTraits.part_name(part), _entries_of(part).size()]
		button.toggle_mode = true
		button.clip_text = true
		button.custom_minimum_size.y = PartTreeSizes.PART_HEIGHT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", PART_FONT_SIZE)
		_set_gold(button, part_glows(part))
		button.pressed.connect(open.bind(part))
		row.add_child(button)


## The pills of the tab's answers of every group, a column at the right of the gap.
func _show_answers() -> void:
	var looks: Array[Dictionary] = []
	if _tab != SPARK_TAB:
		looks = _answer_looks()
	var key := var_to_str([_tab, looks])
	if key == _answers_key:
		return
	_answers_key = key
	_answer_scroll.visible = not looks.is_empty()
	PartTreeAnswers.build(%Answers, looks, _tab, _game, _gold, _on_answer_pressed)
	_lay_out_gap.call_deferred()


func _answer_looks() -> Array[Dictionary]:
	return PartTreeAnswers.looks_of(_game.three.groups, _groups(), _tab)


## The groups whose answers show: the group shown first, then the others in _biomes.
func _groups() -> Array[String]:
	return PartTreeAnswers.first_of(_biome, _biomes)


func _places_left() -> int:
	if _tab == SPARK_TAB:
		return 0
	var steps: Dictionary = _game.three.groups.branch_steps(_tab)
	return maxi(_game.three.growth.height(_tab) - steps.size(), 0)


## The line "A way there: A → B → C" when nothing glows yet; a tap opens the first.
func _show_way() -> void:
	var way_button: Button = %WayButton
	way_button.visible = not _way.is_empty()
	if not _way.is_empty():
		var names: Array[String] = []
		for id: String in _way:
			names.append(PartTraits.trait_by_id(id)["name"])
		way_button.text = WAY_TEXT % WAY_JOIN.join(names)
	_lay_out_gap.call_deferred()


func _on_way_pressed() -> void:
	if _way.is_empty():
		return
	_open_trait(_way[0])


## Opens the tab, the part and the card of a trait that can grow now.
func _open_trait(trait_id: String) -> void:
	var found := PartTraits.trait_by_id(trait_id)
	if found.is_empty():
		return
	show_tab(found["tree"])
	for part: String in _entries:
		for entry: Dictionary in _entries[part]:
			if entry["id"] == trait_id:
				if _part != part:
					open(part)
				try_on(trait_id)
				return


## The pieces in the gap: the zoom bar at the left, the answers at the top right, as high as
## PILLS_SHOWN pills at most, and the way line at the bottom, which neither covers.
func _lay_out_gap() -> void:
	if not is_inside_tree():
		return
	var way_button: Button = %WayButton
	var room := _gap.size.y
	if way_button.visible:
		room -= way_button.size.y + GAP_SPACE
	var pills := mini(%Answers.get_child_count(), PILLS_SHOWN)
	var high := pills * PILL_HEIGHT + maxi(pills - 1, 0) * GAP_SPACE
	_answer_scroll.size = Vector2(ANSWER_WIDTH, maxf(minf(high, room), PILL_HEIGHT))
	_answer_scroll.position = Vector2(_gap.size.x - ANSWER_WIDTH, 0)
	_zoom_bar.lay_out(room)


## "Has <trait>" or "Nothing grown yet", and the places left with the price of the part.
func _show_head() -> void:
	if _tab == SPARK_TAB:
		return
	var growth: RefCounted = _game.three.growth
	var names: Array[String] = []
	for id: String in growth.held():
		if growth.part_of(id) == _part:
			names.append(PartTraits.trait_by_id(id)["name"])
	%HasLabel.text = NOTHING_GROWN_TEXT if names.is_empty() else HAS_TEXT % NAME_JOIN.join(names)
	var places := PLACES_TEXT % _places_left()
	var entries := _entries_of(_part)
	if not entries.is_empty():
		var first: Dictionary = entries[0]
		places = EACH_TEXT % [places, _game.three.cost(first["id"], first["part"])]
	%PlacesLabel.text = places


## The tiles of the open part, in one row for up to ONE_ROW_TILES, else two that scroll
## sideways, or the line why it has none. Built again only when the part or its choices
## changed.
func _show_tiles() -> void:
	var entries: Array = _entries_of(_part)
	var empty: Label = %EmptyLabel
	var growth: RefCounted = _game.three.growth
	empty.visible = _part != "" and entries.is_empty()
	_tile_scroll.visible = not empty.visible
	if empty.visible:
		empty.text = PartTreeRules.empty_text(growth, _part)
	var costs: Array = []
	for entry: Dictionary in entries:
		costs.append([entry["id"], _game.three.cost(entry["id"], entry["part"])])
	var key := var_to_str([_tab, _part, costs, _gold_ids])
	if key == _tiles_key:
		_mark_tried()
		return
	_tiles_key = key
	for child: Node in _tiles.get_children():
		_tiles.remove_child(child)
		child.queue_free()
	_tiles.columns = maxi(entries.size(), 1)
	if entries.size() > ONE_ROW_TILES:
		_tiles.columns = ceili(entries.size() / 2.0)
	for entry: Dictionary in entries:
		_tiles.add_child(_tile(entry))
	_tile_scroll.scroll_horizontal = 0
	_mark_tried()
	_queue_paintings()


func _tile(entry: Dictionary) -> Button:
	var kind := String(ThreeTreeCard.TREE_KINDS.get(_tab, ""))
	var picture: Texture2D = _pictures.get(_picture_key(entry), StatIcons.kind_texture(kind))
	var button := PartTreeTile.of(entry, picture)
	_set_gold(button, card_glows(entry["id"]))
	button.pressed.connect(try_on.bind(entry["id"]))
	return button


func _mark_tried() -> void:
	for child: Node in _tiles.get_children():
		(child as Button).set_pressed_no_signal(child.name == trying())


## Which panel stands under the parts: the tiles, the open card, or on the Spark tab the
## Spark's panel in the place of the parts and the tiles.
func _show_lower() -> void:
	var spark := _tab == SPARK_TAB
	var open_card := _card_open() and not spark
	_spark_panel.visible = spark
	_card_panel.visible = open_card
	_tiles_box.visible = not spark and not open_card


func _card_open() -> bool:
	return not _trying.is_empty() or not _answer.is_empty()


func _show_spark() -> void:
	if _tab == SPARK_TAB:
		%SparkBox.show_game(_game)


## The way line to one ability of a need of the Spark.
func _show_way_to(ability: String) -> void:
	_way = _game.three.growth.way_to([ability] as Array[String])
	_show_way()


## The card in the place of the head line and the tiles: the trait tried on, or the answer
## tapped.
func _show_card() -> void:
	_show_lower()
	%CardScroll.scroll_vertical = 0
	var stepping := _answer.is_empty() and _entries_of(_part).size() > 1
	%PrevTraitButton.visible = stepping
	%NextTraitButton.visible = stepping
	if not _answer.is_empty():
		_card.show_three(_game, _answer)
		var id: String = _answer["id"]
		_unlock_button.visible = (
			_answer["role"] == ThreeTreeCard.OFFER and not _game.unlocked.has(id)
		)
		_unlock_button.disabled = _game.three.can_unlock(_game, id, _biome) != ""
		var shed_id: String = _answer.get("shed_id", "")
		_shed_button.visible = shed_id != ""
		if shed_id != "":
			var why_not: String = _game.three.why_not_shed(shed_id, _biome)
			_shed_button.disabled = why_not != ""
			_shed_button.text = (
				why_not if why_not != "" else SHED_TEXT % PartTreeRules.shed_back(shed_id)
			)
		return
	var look := {
		"id": _trying["id"],
		"biome": _biome,
		"part": _trying["part"],
		"why": _trying["why"],
		"replaces": _trying["replaces"],
	}
	_card.show_part(_game, look)
	_shed_button.visible = false
	_unlock_button.visible = true
	_unlock_button.disabled = (
		_game.three.can_unlock(_game, _trying["id"], "", _trying["part"]) != ""
	)


## Back to the tiles, at the place they were scrolled to, with the trait taken off.
func _close_card() -> void:
	var was_trying := not _trying.is_empty()
	var was_open := _card_open()
	_trying = {}
	_answer = {}
	_show_lower()
	_mark_tried()
	if was_open:
		_tile_scroll.scroll_horizontal = _tiles_scroll_at
	if was_trying:
		_show_creature()


## The trait before or after the one tried on, among the part's tiles, round at the ends.
func _step_trait(by: int) -> void:
	var entries := _entries_of(_part)
	var at := -1
	for index: int in entries.size():
		if entries[index]["id"] == trying():
			at = index
	if at < 0 or entries.size() < 2:
		return
	try_on(entries[posmod(at + by, entries.size())]["id"])


## Opens the card of the answer of the group in biome, and shows that group: growing and
## shedding then go to it.
func _on_answer_pressed(answer_id: String, biome: String) -> void:
	if biome != _biome:
		_biome = biome
		_trying = {}
		_answer = {}
		_show_all()
	for look: Dictionary in _answer_looks():
		if look["id"] == answer_id and look["biome"] == biome:
			if not _card_open():
				_tiles_scroll_at = _tile_scroll.scroll_horizontal
			var was_trying := not _trying.is_empty()
			_trying = {}
			_answer = look
			_mark_tried()
			if was_trying:
				_show_creature()
			_show_card()
			return


## Grows the trait tried on, or the answer, and plays the creature moment over the screen.
## The screen comes back on the same part when the moment closes.
func _on_unlock_pressed() -> void:
	var biome := _creature_biome()
	var before: Variant = EvolutionMoment.before_of(_game, biome)
	var id := ""
	if not _answer.is_empty():
		id = _answer["id"]
		if not _game.three.unlock(_game, id, _biome):
			return
	else:
		id = _trying["id"]
		if not _game.three.unlock(_game, id, "", _trying["part"]):
			return
	_trying = {}
	_answer = {}
	_show_lower()
	%TopBar.show_game(_game, _years)
	var moment := EvolutionMoment.play_over(self, before, _game, id, biome)
	moment.finished.connect(_after_evolving)


func _on_spark_pressed() -> void:
	if not _game.three.unlock(_game, HeldTraits.SPARK_ID, ""):
		return
	%TopBar.show_game(_game, _years)
	_after_evolving()


func _after_evolving() -> void:
	_biomes = _game.three.held_biomes(_game)
	_show_all()


func _on_shed_pressed() -> void:
	var shed_id: String = _answer.get("shed_id", "")
	if _game.three.shed(_game, shed_id, _biome):
		_close_card()
		%TopBar.show_game(_game, _years)
		_show_all()


func _on_back_pressed() -> void:
	if closed.has_connections():
		closed.emit()
		return
	var map: Control = (load(MAP_SCREEN_PATH) as PackedScene).instantiate()
	map.start_with(_game)
	ScreenSwap.replace(self, map)


func _on_stats_pressed() -> void:
	if _species_sheet.visible:
		_species_sheet.close()
	else:
		_species_sheet.open(_game)


## A swipe sideways that starts in the gap, but not on the zoom bar, changes the tab. The
## release that ends a swipe opens nothing.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_press_at = press.global_position
		_pressing = (
			_gap.get_global_rect().has_point(_press_at)
			and not _zoom_bar.get_global_rect().has_point(_press_at)
			and not _species_sheet.is_visible_in_tree()
		)
		return
	if not _pressing:
		return
	_pressing = false
	var moved := press.global_position - _press_at
	if absf(moved.x) < SWIPE_DISTANCE or absf(moved.x) < 2 * absf(moved.y):
		return
	_swiped_frame = Engine.get_process_frames()
	var tabs: Array[String] = TREE_IDS.duplicate()
	tabs.append(SPARK_TAB)
	var to := tabs.find(_tab) + (1 if moved.x < 0 else -1)
	if to >= 0 and to < tabs.size():
		show_tab(tabs[to])


## A tap on the creature in the gap goes to the whole animal when the view is not on it, else
## to the close-up of the part.
func _on_gap_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_gap_press_at = press.global_position
		return
	if press.global_position.distance_to(_gap_press_at) > DragScroll.DRAG_THRESHOLD:
		return
	if _close_up or not is_equal_approx(_shown_zoom, 1.0):
		_close_up = false
		_zoom = 1.0
	elif _part != "":
		_close_up = true
	else:
		return
	_show_view(true)


## While a finger drags the bar, the view only scales and shifts the pictures it has.
func _on_zoom_moved(to: float) -> void:
	if not _aim_zoom():
		return
	_close_up = false
	_zoom = to
	_shown_zoom = to
	_creature.move_to(_zoom_bar.window_at(to), _zoom_bar.widest())


## The bar let go, or moved without a finger: the view shows the zoom at once, painted sharp.
func _on_zoom_chosen(to: float) -> void:
	_close_up = false
	_zoom = to
	_show_view(false)


func _on_resized() -> void:
	_lay_out_gap()
	_show_view(false)


## The creature of the group, wearing the trait tried on. The tile pictures are painted
## again only when the group's own creature changed.
func _show_creature() -> void:
	var biome := _creature_biome()
	var base := GroupCreature.of(_game, biome)
	if base != _base_creature:
		_base_creature = base
		_pictures = {}
		_tiles_key = ""
		_show_tiles()
	var creature := base
	if not _trying.is_empty():
		creature = _wearing(_trying)
	_shown_creature = creature
	_show_view(true)


## Moves the view to the zoom of the bar, or close to the part or the trait tried on, and
## moves the bar to it without its signal. Only a new window or a new creature paints, and
## only a new window glides.
func _show_view(glide: bool) -> void:
	if not _aim_zoom():
		return
	var zoom_to := _zoom_bar.close_zoom() if _close_up else _zoom
	_shown_zoom = zoom_to
	_zoom_bar.show_zoom(zoom_to)
	var window := _zoom_bar.close_window() if _close_up else _zoom_bar.window_at(zoom_to)
	var key := [_shown_creature.hash(), window]
	if key == _view_key:
		return
	# A new creature, such as a trait tried on, swaps in place: only the same creature glides.
	var same_creature: bool = not _view_key.is_empty() and _view_key[0] == key[0]
	_view_key = key
	_creature.show_at(_shown_creature, window, _zoom_bar.widest(), glide and same_creature)


## Aims the zoom bar at the trait tried on, else the part, else the whole animal. False
## before the screen is laid out.
func _aim_zoom() -> bool:
	if _shown_creature.is_empty() or not is_inside_tree() or _creature.size.x <= 0.0:
		return false
	var places: Dictionary = _shown_creature.get("places", {})
	var animal: Rect2 = places.get(CreaturePlaces.ANIMAL, CreatureVolume.WHOLE)
	var place := animal if _part == "" else _close_up_place()
	var area := animal
	if _part != "":
		area = PartTreeRules.area_of(place, _trying.get("part", _part), places)
	var at := _gap.get_global_rect().position - _creature.get_global_rect().position
	_zoom_bar.aim(_creature.size, Rect2(at, _gap.size), animal, place, area)
	return true


## Where a zoom looks, in shares of the picture: the trait tried on, else the part.
func _close_up_place() -> Rect2:
	var places: Dictionary = _shown_creature.get("places", {})
	if not _trying.is_empty():
		return CreaturePlaces.of_trait(_base_creature, _shown_creature, _trying["part"])
	return places.get(_part, places.get(CreaturePlaces.ANIMAL, CreatureVolume.WHOLE))


## The creature of the group as it would be with the entry's trait grown.
func _wearing(entry: Dictionary) -> Dictionary:
	var biome := _creature_biome()
	return ThreeTreeGame.try_with(
		_game.three,
		entry["id"],
		"",
		func() -> Dictionary: return GroupCreature.of(_game, biome),
		entry["part"]
	)


## The creature the screen shows, as CreatureView.show_creature() got it, without a window.
func shown_creature() -> Dictionary:
	return _shown_creature


func _creature_biome() -> String:
	return _biome if _biome != "" else GroupCreature.shown_biome(_game)


func _picture_key(entry: Dictionary) -> String:
	return "%s|%s" % [entry["id"], entry["part"]]


## Paints the pictures of the tiles on screen that have none, one per frame.
func _queue_paintings() -> void:
	set_process(_next_to_paint() != null)


func _on_scrolled(_value: float) -> void:
	_queue_paintings()


func _process(_delta: float) -> void:
	if _painting:
		return
	var next := _next_to_paint()
	if next == null:
		set_process(false)
		return
	_paint(next)


func _next_to_paint() -> Button:
	if not is_inside_tree() or not _tile_scroll.is_visible_in_tree():
		return null
	var seen := _tile_scroll.get_global_rect()
	for child: Node in _tiles.get_children():
		var button := child as Button
		if button.is_queued_for_deletion() or not button.has_meta(&"entry"):
			continue
		if _pictures.has(_picture_key(button.get_meta(&"entry"))):
			continue
		if seen.intersects(button.get_global_rect()):
			return button
	return null


## Paints one tile: the square around the trait on the creature wearing it. A picture that
## cannot be drawn, such as in a test with no screen, keeps the trait's icon and is not
## tried again.
func _paint(button: Button) -> void:
	var entry: Dictionary = button.get_meta(&"entry")
	var key := _picture_key(entry)
	_painting = true
	paintings += 1
	var wearing := _wearing(entry)
	var place := CreaturePlaces.of_trait(_base_creature, wearing, entry["part"])
	wearing["window"] = PartTreeRules.tile_window(place)
	var host: Node = get_tree().root
	var picture: Texture2D = await drawer.call(host, wearing, PICTURE_SIDE)
	_painting = false
	_pictures[key] = picture
	if picture != null and is_instance_valid(button):
		(button.get_node("Column/Picture") as TextureRect).texture = picture


func _open_focus() -> void:
	if _focus == "":
		return
	for look: Dictionary in _answer_looks():
		if look["id"] == _focus:
			_on_answer_pressed(_focus, look["biome"])
			return
	for part: String in _entries:
		for entry: Dictionary in _entries[part]:
			if entry["id"] == _focus:
				open(part)
				try_on(_focus)
				return


## The group the page opens on: home when it has an answer on offer that can be taken, else
## the first group that has one, else home, else the first group.
func _opening_biome() -> String:
	if _biomes.is_empty():
		return ""
	var home: String = _game.region_map.regions[_game.start_region]["biome"]
	var groups := PartTreeAnswers.first_of(home if _biomes.has(home) else _biomes[0], _biomes)
	var offered := PartTreeAnswers.with_offer(_game.three.groups, groups, "")
	return offered if offered != "" else groups[0]


func _set_gold(button: Button, glows: bool) -> void:
	_gold.mark(button, glows)
