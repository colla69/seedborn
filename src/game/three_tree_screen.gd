## The tree screen of the three trees, "Evolution: three trees" in research/concept.md. It
## opens instead of src/game/tree_screen.gd when the game plays the three trees. Top to
## bottom: the creature, the group's land and danger with an arrow each side to change the
## group, one tree, and four glass tabs: Body, Senses, Metabolism and the Spark of Mind. A
## tap on a tab or a swipe sideways changes the tree.
##
## The tree grows from the ground up: the trunk through the steps taken, a bare twig each
## side for the traits not chosen, and at the top the three choices of the next step. A
## side branch grows from its step to the side: gold when the group can evolve it. A tap on
## a pill opens the trait card, src/game/three_tree_card.gd, on a sheet over the bottom.
##
##   var screen: Control = preload("res://src/game/three_tree_screen.tscn").instantiate()
##   screen.start_with(game)
##   screen.closed.connect(_on_tree_closed)
##   add_child(screen)
extends Control

## The X was pressed while the screen lies over the map.
signal closed

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const SpeciesSheet := preload("res://src/game/species_sheet.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const GameClock := preload("res://src/game/game_clock.gd")
const EvolutionMoment := preload("res://src/game/evolution_moment.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

const TREE_IDS: Array[String] = ["body", "senses", "metabolism"]
const SPARK_TAB := "spark"
const TAB_NAMES := {
	"body": "Body", "senses": "Senses", "metabolism": "Metabolism", "spark": "Spark of Mind"
}
## The tab the screen opened on last, kept on the game.
const TAB_META := &"three_tree_tab"
const PILL_HEIGHT := 88.0
const TWIG_SIZE := 76.0
const GAP := 8.0
const ICON_WIDTH := 36
const SIDE_WIDTH := 248.0
## A row of the tree: a pill, and room under it for the answers of the other groups.
const ROW_MIN := 108.0
const ROW_MAX := 136.0
## Below the lowest row: the foot of the trunk.
const GROUND := 24.0
const OTHERS_FONT_SIZE := 16
const SWIPE_DISTANCE := 80.0
const SLIDE_SECONDS := 0.2
const MAX_SHEET_HEIGHT := 900.0
const CLOSED_ALPHA := 0.45
const TWIG_ALPHA := 0.7
const FADING_ALPHA := 0.6
## How far a taken step's fill leans from the glass toward its tree's colour.
const HELD_TINT := 0.35
const GOLD_LINE_WIDTH := 4
const FADES_TEXT := "%s\nFades soon"
const OTHERS_TEXT := "%s · %s"
const NO_DANGER_TEXT := "No danger here"
const DANGER_TEXT := "Danger: %s"
const SHED_TEXT := "Shed: +%d EP back"
const SPARK_TITLE := "The Spark of Mind"
const SPARK_HELD_TEXT := "Your species has woken."
const SPARK_NEED_TEXT := "%s %s"
const SPARK_PROGRESS_TEXT := "%s %s · %s"
const TRUNK_WIDTH := 22.0
const SIDE_WIDTH_LINE := 14.0
const TWIG_WIDTH := 8.0
## The light from the top left: a lighter stroke up and left of each branch.
const LIGHT_OFFSET := Vector2(-2, -3)
const LIGHT_SHARE := 0.4
const SHADE := 0.45
const LIGHT := 0.35
const GLOW_GROW := 10.0
const GLOW_ALPHA := 0.35

## How often the branches were painted, for the test that nothing redraws while nothing
## changes.
var branch_draws := 0
var _game: RefCounted
var _palette: Dictionary
var _years := 0.0
var _biomes: Array[String] = []
var _biome := ""
var _shown_creature: Dictionary = {}
var _tab := ""
## What the tree shows now, as tree_model() gives it, so a refresh with no change draws
## nothing.
var _shown: Array[Dictionary] = []
var _shown_key := ""
## Pill name → its look, as ThreeTreeCard.show_three() takes it.
var _looks: Dictionary = {}
## Pill name → the centre of its pill in the tree area, and branches to paint.
var _centers: Dictionary = {}
var _strokes: Array[Dictionary] = []
var _glows: Array[Rect2] = []
var _selected: Dictionary = {}
var _sheet_height := 0.0
var _slide: Tween
var _press_at := Vector2.ZERO
var _press_in_tree := false
var _swiped_frame := -1
var _species_sheet: SpeciesSheet
var _creature := CreatureView.new()
var _branches := Control.new()
var _spark_box := VBoxContainer.new()
## What the Spark tab shows now, so a refresh with no change builds nothing.
var _spark_key := ""
## The trait and the group of focus_on(), or "".
var _focus := ""
var _focus_biome := ""

@onready var _tree_area: Control = %TreeArea
@onready var _sheet: Control = %Sheet
@onready var _sheet_margin: MarginContainer = $Sheet/SheetMargin
@onready var _card: ThreeTreeCard = %SheetColumn
@onready var _details_scroll: ScrollContainer = %DetailsScroll
@onready var _unlock_button: Button = %UnlockButton
@onready var _shed_button: Button = %ShedButton


## Call before the screen enters the tree.
func start_with(game: RefCounted) -> void:
	_game = game


## Call before the screen enters the tree: the screen opens on the tree of the trait, on
## the group in biome when the species lives there, with the trait's card open while it
## has a pill.
func focus_on(trait_id: String, biome := "") -> void:
	_focus = trait_id
	_focus_biome = biome
	var found := ThreeTrees.trait_by_id(trait_id)
	if trait_id == TraitCatalog.SPARK_ID:
		_tab = SPARK_TAB
	elif found.has("tree"):
		_tab = found["tree"]


func _ready() -> void:
	_palette = PlanetPalette.current()
	_years = GameClock.years_kept_on(_game)
	%BackButton.pressed.connect(_on_back_pressed)
	_species_sheet = SpeciesSheet.new()
	add_child(_species_sheet)
	FullScreenSheet.keep_below(%TopBar, [_species_sheet] as Array[Control])
	%TopBar.stats_pressed.connect(_on_stats_pressed)
	%TopBar.show_game(_game, _years)
	%CloseButton.pressed.connect(_close_sheet)
	_unlock_button.pressed.connect(_on_unlock_pressed)
	_shed_button.pressed.connect(_on_shed_pressed)
	%PrevGroupButton.pressed.connect(_change_group.bind(-1))
	%NextGroupButton.pressed.connect(_change_group.bind(1))
	var sheet_style := PlanetPalette.box(
		_palette["background"], _palette["foam"], PlanetPalette.PANEL_RADIUS, 0
	)
	_sheet.add_theme_stylebox_override("panel", sheet_style)
	_card.frame = sheet_style
	DragScroll.attach(_details_scroll)
	_creature.name = "Creature"
	_creature.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_creature.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%CreatureBox.add_child(_creature)
	_branches.name = "Branches"
	_branches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_branches.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_branches.draw.connect(_draw_branches)
	_tree_area.add_child(_branches)
	_build_spark_box()
	_tree_area.gui_input.connect(_on_tree_area_input)
	_tree_area.resized.connect(_place_pills)
	for tab_button: Button in _tab_buttons():
		tab_button.pressed.connect(show_tab.bind(String(tab_button.get_meta(&"tab"))))
	_biomes = _game.three.held_biomes(_game)
	_biome = _focus_biome if _biomes.has(_focus_biome) else _opening_biome()
	if _tab == "":
		_tab = _opening_tab()
	_show_all()
	if _looks.has(_focus):
		_on_pill_pressed(_focus)


## The tab shown: a tree id or SPARK_TAB.
func tab() -> String:
	return _tab


## The biome of the group shown.
func group() -> String:
	return _biome


func show_tab(tab_id: String) -> void:
	if tab_id == _tab:
		return
	_tab = tab_id
	_game.set_meta(TAB_META, tab_id)
	_close_sheet()
	_show_all()


## Whether the tab glows gold: its tree has an answer the group shown can evolve, one that
## has a step to grow on.
func tab_glows(tab_id: String) -> bool:
	for offer: Dictionary in _game.three.groups.offers(_biome):
		if offer["tree"] == tab_id and offer["open"]:
			return true
	return false


## The pill or twig of the trait on the tree shown, or null.
func pill(trait_id: String) -> Button:
	return _tree_area.get_node_or_null(trait_id) as Button


## What the tree of the tab shows for the group, row by row from the ground up, each row
## {"step", "held", "twigs", "side", "others", "choices", "waiting"}: the look of the held
## trait or {}, those of the twigs, the side branch's or {}, the other groups' answers on
## it as text, the looks of the next step's choices, and of answers that have no step yet.
func tree_model() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	if _tab == SPARK_TAB:
		return rows
	var three: RefCounted = _game.three
	var growth: RefCounted = three.growth
	var height: int = growth.height(_tab)
	var on_step := {}
	var waiting: Array[Dictionary] = []
	for danger: String in _dangers():
		var look := _side_look(danger)
		var step: int = three.groups.branch_step(_tab, danger)
		if step == GroupAnswers.NO_STEP and not look.is_empty():
			step = _free_step(on_step, height)
		if step == GroupAnswers.NO_STEP:
			if not look.is_empty():
				waiting.append(look)
			continue
		on_step[step] = {"look": look, "others": _others(danger)}
	for step: int in range(1, height + 1):
		var held_id: String = growth.held_at(_tab, step)
		var twigs: Array[Dictionary] = []
		for path_id: String in growth.path_ids(_tab):
			var other: Dictionary = ThreeTrees.trait_at(_tab, path_id, step)
			if other["id"] != held_id:
				twigs.append(_look(other["id"], ThreeTreeCard.TWIG))
		var side: Dictionary = on_step.get(step, {})
		var row := _row(step)
		row["held"] = _look(held_id, ThreeTreeCard.HELD)
		row["twigs"] = twigs
		row["side"] = side.get("look", {})
		row["others"] = side.get("others", [] as Array[String])
		rows.append(row)
	var choices: Array[Dictionary] = []
	for choice: Dictionary in growth.choices(_tab):
		var look := _look(choice["id"], ThreeTreeCard.CHOICE)
		look["open"] = choice["open"]
		look["reason"] = choice["reason"]
		choices.append(look)
	if not choices.is_empty():
		var top := _row(height + 1)
		top["choices"] = choices
		rows.append(top)
	if not waiting.is_empty():
		var wait_row := _row(height + 2)
		wait_row["waiting"] = waiting
		rows.append(wait_row)
	return rows


## The page the map shows: the bar's year.
func show_time(years_into_skip: float) -> void:
	_years = years_into_skip
	%TopBar.show_year(_game, _years)


## After time changed the game: the bar, the groups, the tree and the open card. Only
## what changed is drawn again.
func show_changes(years_into_skip: float) -> void:
	_years = years_into_skip
	%TopBar.show_game(_game, _years)
	_biomes = _game.three.held_biomes(_game)
	if not _biomes.has(_biome):
		_biome = _opening_biome()
	_show_all()
	if _selected.is_empty() or _card.is_bursting():
		return
	# Time can take the pill away, such as an offer that faded: its card closes.
	if _selected["role"] != ThreeTreeCard.SPARK and not _looks.has(_selected["id"]):
		_close_sheet()
	else:
		_show_details()


## Opaque, as a screen of its own: the map it lies over must not show through.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), RenderingServer.get_default_clear_color())


func _show_all() -> void:
	_show_group()
	_show_creature()
	_show_tabs()
	_spark_box.visible = _tab == SPARK_TAB
	if _tab == SPARK_TAB:
		_fill_spark_box()
	_show_tree()


func _show_group() -> void:
	var several := _biomes.size() > 1
	%PrevGroupButton.visible = several
	%NextGroupButton.visible = several
	%LandLabel.text = _game.biome_name(_biome) if _biome != "" else ""
	var danger: String = ThreeTrees.land(_biome).get("danger", ThreeTrees.NO_DANGER)
	%DangerLabel.text = NO_DANGER_TEXT if danger == "" else DANGER_TEXT % danger.capitalize()


func _change_group(by: int) -> void:
	var at := _biomes.find(_biome)
	_biome = _biomes[posmod(at + by, _biomes.size())]
	_close_sheet()
	_show_all()


func _show_tabs() -> void:
	for tab_button: Button in _tab_buttons():
		var tab_id := String(tab_button.get_meta(&"tab"))
		tab_button.button_pressed = tab_id == _tab
		var glows := tab_glows(tab_id)
		if glows == tab_button.has_meta(&"glows"):
			continue
		if glows:
			tab_button.set_meta(&"glows", true)
			var gold := PlanetPalette.box(
				_palette["button"],
				PlanetPalette.ACTION,
				PlanetPalette.BUTTON_RADIUS,
				PlanetPalette.BUTTON_MARGIN
			)
			gold.line_width = GOLD_LINE_WIDTH
			# The open tab keeps the pale fill of a selected tab, so its dark name stays
			# readable and it still looks selected.
			var gold_open := PlanetPalette.box(
				_palette["foam"],
				PlanetPalette.ACTION,
				PlanetPalette.BUTTON_RADIUS,
				PlanetPalette.BUTTON_MARGIN
			)
			gold_open.line_width = GOLD_LINE_WIDTH
			for state: StringName in [&"normal", &"hover"]:
				tab_button.add_theme_stylebox_override(state, gold)
			for state: StringName in [&"pressed", &"hover_pressed"]:
				tab_button.add_theme_stylebox_override(state, gold_open)
		else:
			tab_button.remove_meta(&"glows")
			for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
				tab_button.remove_theme_stylebox_override(state)


func _tab_buttons() -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in %Tabs.get_children():
		found.append(child as Button)
	return found


## Builds the pills again only when what the tree shows changed.
func _show_tree() -> void:
	var rows := tree_model()
	var key := "%s/%s/%s" % [_tab, _biome, var_to_str(rows)]
	if key == _shown_key:
		return
	_shown_key = key
	_shown = rows
	for child: Node in _tree_area.get_children():
		if child != _branches and child != _spark_box:
			_tree_area.remove_child(child)
			child.queue_free()
	_looks = {}
	for row: Dictionary in rows:
		var looks: Array[Dictionary] = []
		if not row["held"].is_empty():
			looks.append(row["held"])
		looks.append_array(row["twigs"])
		if not row["side"].is_empty():
			looks.append(row["side"])
		looks.append_array(row["choices"])
		looks.append_array(row["waiting"])
		for look: Dictionary in looks:
			_add_pill(look)
		for text: String in row["others"]:
			_add_others_label(row["step"], text)
	_place_pills()


func _add_pill(look: Dictionary) -> void:
	var button := Button.new()
	button.name = look["id"]
	var kind: String = ThreeTreeCard.TREE_KINDS.get(_tab, "")
	button.icon = StatIcons.kind_texture(kind)
	button.add_theme_constant_override("icon_max_width", ICON_WIDTH)
	button.focus_mode = Control.FOCUS_NONE
	if look["role"] == ThreeTreeCard.TWIG:
		button.tooltip_text = look["name"]
		button.modulate.a = TWIG_ALPHA
	else:
		button.text = look["name"]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.clip_text = true
	if look["role"] == ThreeTreeCard.HELD:
		_tint_held(button, kind)
	if not look.get("open", true):
		button.modulate.a = CLOSED_ALPHA
	if look.get("fades", false):
		button.text = FADES_TEXT % look["name"]
		button.modulate.a = FADING_ALPHA
	button.pressed.connect(_on_pill_pressed.bind(look["id"]))
	_looks[look["id"]] = look
	_tree_area.add_child(button)


## A taken step has a fill lightly tinted in its tree's colour, so it does not look like
## an open choice.
func _tint_held(button: Button, kind: String) -> void:
	var glass: Color = _palette["glass"]
	var color: Color = ThreeTreeCard.KIND_COLORS.get(kind, ThreeTreeCard.DEFAULT_KIND_COLOR)
	var fill := glass.lerp(color, HELD_TINT)
	fill.a = glass.a
	var looks := {&"normal": fill, &"hover": fill.lightened(PlanetPalette.HOVER_LIGHTEN)}
	for state: StringName in looks:
		var box := PlanetPalette.box(
			looks[state], _palette["foam"], PlanetPalette.BUTTON_RADIUS, PlanetPalette.BUTTON_MARGIN
		)
		button.add_theme_stylebox_override(state, box)


func _add_others_label(step: int, text: String) -> void:
	var label := Label.new()
	label.name = "Others%d" % step
	if _tree_area.has_node(NodePath(label.name)):
		var shown: Label = _tree_area.get_node(NodePath(label.name))
		shown.text += ", " + text
		label.free()
		return
	label.text = text
	label.add_theme_font_size_override("font_size", OTHERS_FONT_SIZE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree_area.add_child(label)


## Places the pills of the shown tree in the tree area and paints the branches once.
func _place_pills() -> void:
	var width := _tree_area.size.x
	var height := _tree_area.size.y
	_centers = {}
	_strokes = []
	_glows = []
	if _tab == SPARK_TAB or width <= 0.0:
		_branches.queue_redraw()
		return
	var count := maxi(_shown.size(), 1)
	var row_height := clampf((height - GROUND) / count, ROW_MIN, ROW_MAX)
	var trunk := Vector2(width / 2, height)
	var trunk_points := PackedVector2Array([trunk])
	for index: int in _shown.size():
		var row: Dictionary = _shown[index]
		var top := height - GROUND - row_height * (index + 1)
		var middle := top + PILL_HEIGHT / 2
		var step: int = row["step"]
		if not row["held"].is_empty():
			var side_right := step % 2 == 1
			var twig_x := 0.0 if side_right else width - TWIG_SIZE
			var twig_step := TWIG_SIZE + GAP if side_right else -(TWIG_SIZE + GAP)
			var held_x := 2 * (TWIG_SIZE + GAP) if side_right else SIDE_WIDTH + GAP
			var held_width := width - 2 * (TWIG_SIZE + GAP) - SIDE_WIDTH - GAP
			var held_center := _put(row["held"]["id"], Rect2(held_x, top, held_width, PILL_HEIGHT))
			trunk_points.append(held_center)
			for twig_index: int in row["twigs"].size():
				var twig_rect := Rect2(
					twig_x + twig_step * twig_index, middle - TWIG_SIZE / 2, TWIG_SIZE, TWIG_SIZE
				)
				var twig_center := _put(row["twigs"][twig_index]["id"], twig_rect)
				_stroke(held_center, twig_center, TWIG_WIDTH)
			var side_x := width - SIDE_WIDTH if side_right else 0.0
			var side_rect := Rect2(side_x, top, SIDE_WIDTH, PILL_HEIGHT)
			if not row["side"].is_empty():
				_stroke(held_center, _put(row["side"]["id"], side_rect), SIDE_WIDTH_LINE)
				_glow_if_offer(row["side"], side_rect)
			var others: Label = _tree_area.get_node_or_null("Others%d" % step)
			if others != null:
				var below := PILL_HEIGHT if not row["side"].is_empty() else 0.0
				others.position = Vector2(side_x, top + below)
				others.size = Vector2(SIDE_WIDTH, row_height - below - 2)
				if row["side"].is_empty():
					_stroke(held_center, others.get_rect().get_center(), TWIG_WIDTH)
		for line_name: String in ["choices", "waiting"]:
			var looks: Array = row[line_name]
			if looks.is_empty():
				continue
			var pill_width := (width - GAP * (looks.size() - 1)) / looks.size()
			var from: Vector2 = trunk_points[trunk_points.size() - 1]
			for look_index: int in looks.size():
				var rect := Rect2((pill_width + GAP) * look_index, top, pill_width, PILL_HEIGHT)
				var center := _put(looks[look_index]["id"], rect)
				if line_name == "choices":
					_stroke(from, center, SIDE_WIDTH_LINE)
				_glow_if_offer(looks[look_index], rect)
	if trunk_points.size() > 1:
		for point_index: int in range(1, trunk_points.size()):
			_stroke(trunk_points[point_index - 1], trunk_points[point_index], TRUNK_WIDTH)
	_branches.queue_redraw()


func _put(id: String, rect: Rect2) -> Vector2:
	var button: Button = _tree_area.get_node(NodePath(id))
	button.position = rect.position
	button.size = rect.size
	_centers[id] = rect.get_center()
	return rect.get_center()


func _stroke(from: Vector2, to: Vector2, width: float) -> void:
	_strokes.append({"from": from, "to": to, "width": width})


func _glow_if_offer(look: Dictionary, rect: Rect2) -> void:
	if look["role"] == ThreeTreeCard.OFFER and look["open"]:
		_glows.append(rect.grow(GLOW_GROW))


## The branches in the colour of the tree's kind, shaded below and lit from the top left,
## with no outlines. The gold glow lies behind each offer.
func _draw_branches() -> void:
	branch_draws += 1
	var kind: String = ThreeTreeCard.TREE_KINDS.get(_tab, "")
	var color: Color = ThreeTreeCard.KIND_COLORS.get(kind, ThreeTreeCard.DEFAULT_KIND_COLOR)
	var shade := color.darkened(SHADE)
	var light := color.lightened(LIGHT)
	var gold := PlanetPalette.ACTION
	gold.a = GLOW_ALPHA
	for rect: Rect2 in _glows:
		var glow := StyleBoxFlat.new()
		glow.bg_color = gold
		glow.set_corner_radius_all(PlanetPalette.BUTTON_RADIUS)
		_branches.draw_style_box(glow, rect)
	for stroke: Dictionary in _strokes:
		var width: float = stroke["width"]
		_branches.draw_line(stroke["from"], stroke["to"], shade, width, true)
		_branches.draw_circle(stroke["to"], width / 2, shade)
		(
			_branches
			. draw_line(
				stroke["from"] + LIGHT_OFFSET,
				stroke["to"] + LIGHT_OFFSET,
				light,
				width * LIGHT_SHARE,
				true,
			)
		)


func _build_spark_box() -> void:
	_spark_box.name = "SparkBox"
	_spark_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_spark_box.add_theme_constant_override("separation", 16)
	_spark_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_tree_area.add_child(_spark_box)


## Builds the Spark tab again only when its needs or the Evolve button changed.
func _fill_spark_box() -> void:
	var needs: Array[Dictionary] = _game.three.growth.spark_needs(_game.evolution_points)
	var held: bool = _game.unlocked.has(TraitCatalog.SPARK_ID)
	var why_not: String = _game.three.can_unlock(_game, TraitCatalog.SPARK_ID, "")
	var key := var_to_str([held, why_not, needs])
	if key == _spark_key:
		return
	_spark_key = key
	for child: Node in _spark_box.get_children():
		_spark_box.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.text = SPARK_TITLE
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_spark_box.add_child(title)
	if held:
		_spark_box.add_child(_spark_line(SPARK_HELD_TEXT))
		return
	for need: Dictionary in needs:
		_spark_box.add_child(_spark_line(spark_need_text(need)))
	var evolve := Button.new()
	evolve.name = "SparkEvolveButton"
	evolve.text = ThreeTreeCard.EVOLVE_TEXT
	evolve.theme_type_variation = PlanetPalette.ACTION_TYPE
	evolve.custom_minimum_size.y = PILL_HEIGHT
	evolve.disabled = why_not != ""
	evolve.pressed.connect(_on_spark_pressed)
	_spark_box.add_child(evolve)


## A need of TreeGrowth.spark_needs() as the Spark tab writes it: its mark, its text and its
## progress, such as "○ Senses at step 4 · 2 of 4".
static func spark_need_text(need: Dictionary) -> String:
	var mark := ThreeTreeCard.MET_MARK if need["met"] else ThreeTreeCard.UNMET_MARK
	var progress: String = need.get("progress", "")
	if progress == "":
		return SPARK_NEED_TEXT % [mark, need["text"]]
	return SPARK_PROGRESS_TEXT % [mark, need["text"], progress]


func _spark_line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## A swipe sideways over the tree changes the tree. The release that ends a swipe opens
## no card.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT or _sheet.visible:
		return
	if press.pressed:
		_press_at = press.global_position
		_press_in_tree = _tree_area.get_global_rect().has_point(_press_at)
		return
	if not _press_in_tree:
		return
	_press_in_tree = false
	var moved := press.global_position - _press_at
	if absf(moved.x) < SWIPE_DISTANCE or absf(moved.x) < 2 * absf(moved.y):
		return
	_swiped_frame = Engine.get_process_frames()
	var tabs: Array[String] = TREE_IDS.duplicate()
	tabs.append(SPARK_TAB)
	var at := tabs.find(_tab)
	var to := at + (1 if moved.x < 0 else -1)
	if to >= 0 and to < tabs.size():
		show_tab(tabs[to])


## A tap on empty space of the tree closes the card.
func _on_tree_area_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press != null and not press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		if _swiped_frame != Engine.get_process_frames():
			_close_sheet()


func _on_pill_pressed(trait_id: String) -> void:
	if _swiped_frame == Engine.get_process_frames():
		return
	_selected = _looks[trait_id]
	var opening := not _sheet.visible
	_sheet.visible = true
	_show_details()
	if opening:
		_slide = create_tween()
		_slide.tween_property(_sheet, "position:y", size.y - _sheet_height, SLIDE_SECONDS).from(
			size.y
		)


func _close_sheet() -> void:
	_sheet.visible = false
	_selected = {}


## Fills the card of the selected pill, and the Evolve and Shed buttons under it.
func _show_details() -> void:
	var id: String = _selected["id"]
	var role: String = _selected["role"]
	if role != ThreeTreeCard.SPARK:
		_selected = _looks.get(id, _selected)
		role = _selected["role"]
	_card.show_three(_game, _selected)
	var can_evolve := (
		role == ThreeTreeCard.CHOICE or role == ThreeTreeCard.OFFER or role == ThreeTreeCard.SPARK
	)
	_unlock_button.visible = can_evolve and not _game.unlocked.has(id)
	_unlock_button.disabled = _game.three.can_unlock(_game, id, _biome_of(_selected)) != ""
	var shed_id: String = _selected.get("shed_id", "")
	_shed_button.visible = shed_id != ""
	if shed_id != "":
		var why_not: String = _game.three.why_not_shed(shed_id, _biome_of(_selected))
		_shed_button.disabled = why_not != ""
		_shed_button.text = why_not if why_not != "" else SHED_TEXT % _shed_back(shed_id)
	_fit_sheet()


## Evolves the trait and plays the creature moment over the screen. The tree shows the new
## branch when the moment closes.
func _on_unlock_pressed() -> void:
	var id: String = _selected["id"]
	var before: Variant = EvolutionMoment.before_of(_game, _creature_biome())
	if not _game.three.unlock(_game, id, _biome_of(_selected)):
		return
	_close_sheet()
	%TopBar.show_game(_game, _years)
	var moment := EvolutionMoment.play_over(self, before, _game, id, _creature_biome())
	moment.finished.connect(_after_evolving)


## The Spark of Mind plays its soft round glow on its card, and no moment.
func _on_spark_pressed() -> void:
	if not _game.three.unlock(_game, TraitCatalog.SPARK_ID, ""):
		return
	_selected = {"id": TraitCatalog.SPARK_ID, "biome": _biome, "role": ThreeTreeCard.SPARK}
	_sheet.visible = true
	_show_details()
	_unlock_button.visible = false
	%TopBar.show_game(_game, _years)
	_card.burst().finished.connect(_after_evolving)


func _after_evolving() -> void:
	_biomes = _game.three.held_biomes(_game)
	_show_all()


func _on_shed_pressed() -> void:
	var shed_id: String = _selected.get("shed_id", "")
	if _game.three.shed(_game, shed_id, _biome_of(_selected)):
		_close_sheet()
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


## Makes the sheet as tall as its content, up to MAX_SHEET_HEIGHT; the body scrolls inside
## it when it is longer.
func _fit_sheet() -> void:
	var margins := (
		_sheet_margin.get_theme_constant("margin_left")
		+ _sheet_margin.get_theme_constant("margin_right")
		+ _sheet.get_theme_stylebox("panel").get_minimum_size().x
	)
	var body_height := _card.body_height(size.x - margins)
	_details_scroll.custom_minimum_size.y = 0
	_sheet_margin.update_minimum_size()
	_sheet.update_minimum_size()
	var frame_height := _sheet.get_combined_minimum_size().y
	_sheet_height = minf(frame_height + body_height, MAX_SHEET_HEIGHT)
	_details_scroll.custom_minimum_size.y = _sheet_height - frame_height
	if _slide != null:
		_slide.kill()
	_sheet.offset_top = -_sheet_height
	_sheet.offset_bottom = 0


func _opening_biome() -> String:
	if _biomes.is_empty():
		return ""
	var home: String = _game.region_map.regions[_game.start_region]["biome"]
	return home if _biomes.has(home) else _biomes[0]


## The tab with a gold branch, or else the tab used last.
func _opening_tab() -> String:
	for tree_id: String in TREE_IDS:
		if tab_glows(tree_id):
			return tree_id
	return _game.get_meta(TAB_META, TREE_IDS[0])


## The dangers with a side branch on the tab's tree, held by any group, or offered to the
## group shown, each once.
func _dangers() -> Array[String]:
	var found: Array[String] = []
	for danger: String in _game.three.groups.branch_steps(_tab):
		found.append(danger)
	for offer: Dictionary in _game.three.groups.offers(_biome):
		if offer["tree"] == _tab and not found.has(offer["danger"]):
			found.append(offer["danger"])
	found.sort()
	return found


## The look of the group's side branch for the danger: its offer, which glows, or the
## answer it holds, or {} when it has neither.
func _side_look(danger: String) -> Dictionary:
	var groups: RefCounted = _game.three.groups
	var level: int = groups.held_level(_biome, danger, _tab)
	var held_id := ""
	if level > 0:
		held_id = ThreeTrees.answer(danger, _tab, level)["id"]
	for offer: Dictionary in groups.offers(_biome):
		if offer["tree"] == _tab and offer["danger"] == danger:
			var look := _look(offer["trait"], ThreeTreeCard.OFFER)
			look["open"] = offer["open"]
			look["reason"] = offer["reason"]
			look["shed_id"] = held_id
			return look
	if held_id == "":
		return {}
	var answer := _look(held_id, ThreeTreeCard.ANSWER)
	answer["fades"] = groups.fades_soon(_biome, danger, _tab)
	answer["shed_id"] = held_id
	return answer


## The other groups' answers on the side branch, as "Name · Land".
func _others(danger: String) -> Array[String]:
	var found: Array[String] = []
	for biome: String in _biomes:
		var level: int = _game.three.groups.held_level(biome, danger, _tab)
		if biome != _biome and level > 0:
			var answer: Dictionary = ThreeTrees.answer(danger, _tab, level)
			found.append(OTHERS_TEXT % [answer["name"], _game.biome_name(biome)])
	return found


## The lowest step at or below height with no side branch yet, or NO_STEP.
func _free_step(on_step: Dictionary, height: int) -> int:
	var taken := {}
	var steps: Dictionary = _game.three.groups.branch_steps(_tab)
	for danger: String in steps:
		taken[steps[danger]] = true
	for step: int in range(1, height + 1):
		if not taken.has(step) and not on_step.has(step):
			return step
	return GroupAnswers.NO_STEP


func _look(id: String, role: String) -> Dictionary:
	var look := {
		"id": id,
		"biome": _biome,
		"role": role,
		"name": ThreeTrees.trait_by_id(id)["name"],
		"open": true,
		"reason": "",
	}
	if (
		role == ThreeTreeCard.HELD
		and _game.three.growth.height(_tab) == ThreeTrees.trait_by_id(id)["step"]
	):
		look["shed_id"] = id
	return look


func _row(step: int) -> Dictionary:
	return {
		"step": step,
		"held": {},
		"twigs": [] as Array[Dictionary],
		"side": {},
		"others": [] as Array[String],
		"choices": [] as Array[Dictionary],
		"waiting": [] as Array[Dictionary],
	}


## The creature of the group shown, drawn again only when it changed.
func _show_creature() -> void:
	var creature := GroupCreature.of(_game, _creature_biome())
	if creature == _shown_creature:
		return
	_shown_creature = creature
	_creature.show_creature(creature)


## The creature the screen shows, as CreatureView.show_creature() got it.
func shown_creature() -> Dictionary:
	return _shown_creature


## The biome of the creature shown: the group shown, or the group of the whole species.
func _creature_biome() -> String:
	return _biome if _biome != "" else GroupCreature.shown_biome(_game)


## The group an answer is for, or NO_BIOME for a step of a tree.
func _biome_of(look: Dictionary) -> String:
	var role: String = look["role"]
	if role == ThreeTreeCard.OFFER or role == ThreeTreeCard.ANSWER:
		return look["biome"]
	return ""


## Half of what the trait cost, as shed() gives it back: an answer sheds all its levels.
func _shed_back(trait_id: String) -> int:
	var found := ThreeTrees.trait_by_id(trait_id)
	var paid := 0
	if found.has("level"):
		for level: int in range(1, int(found["level"]) + 1):
			paid += GroupAnswers.LEVEL_COST[level]
	else:
		paid = _game.three.growth.cost(trait_id)
	return floori(paid / 2.0)
