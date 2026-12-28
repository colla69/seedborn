## The tree screen of a game of part trees: the animal is the skill tree. The group's
## creature stands at the top, as wide as the phone, with a glass tag for each part of the
## open tree. A tap on a tag opens the part's cards under the creature; a tap on a card puts
## the trait on the creature to try it on, and opens its card with the Grow it button.
## Nothing is paid until that button. The map opens it in place of three_tree_screen.gd
## when ThreeTreeGame.has_parts() is true, with the same start_with(), focus_on() and
## closed.
extends Control

signal closed

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")
const ThreeTreeScreen := preload("res://src/game/three_tree_screen.gd")
const PartTreeCard := preload("res://src/game/part_tree_card.gd")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")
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
const CreatureVolume := preload("res://src/render/creature_volume.gd")

const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"
const TREE_IDS := PartTreeRules.TREE_IDS
const SPARK_TAB := "spark"
const TAB_META := &"part_tree_tab"

const TAG_FONT_SIZE := 24
const LINE_WIDTH := 2.0
const DOT_RADIUS := 5.0
const CARD_HEIGHT := 300.0
const CARD_PICTURE := 200.0
const PICTURE_SIDE := 240
const PILL_HEIGHT := 88.0
const GOLD_LINE_WIDTH := 4
const SWIPE_DISTANCE := 80.0

const TAG_TEXT := "%s\n%d"
const COST_TEXT := "%d EP"
const WAY_TEXT := "A way there: %s"
const WAY_JOIN := " → "
const PLACES_TEXT := "%d places left"
const NO_DANGER_TEXT := "No danger here"
const DANGER_TEXT := "Danger: %s"
const SHED_TEXT := "Shed: +%d EP back"
const SPARK_TITLE := "The Spark of Mind"
const SPARK_HELD_TEXT := "Your species has woken."

## Paints the picture of a card: CreatureVolume.draw() by default. A test sets one that
## counts.
var drawer: Callable = CreatureVolume.draw
## How many card pictures the screen painted.
var paintings := 0

var _game: RefCounted
var _palette: Dictionary
var _years := 0.0
var _biomes: Array[String] = []
var _biome := ""
var _tab := ""
var _part := ""
## The choice tried on, as a card entry, or {}.
var _trying: Dictionary = {}
## The answer or offer whose card is open, as a look of ThreeTreeCard, or {}.
var _answer: Dictionary = {}
## Card entries of the open tab, part by part.
var _entries: Dictionary = {}
var _wanted: Array[String] = []
var _gold_ids: Dictionary = {}
var _gold_trees: Dictionary = {}
var _way: Array[String] = []
var _tags_key := ""
var _cards_key := ""
var _answers_key := ""
var _spark_key := ""
var _base_creature: Dictionary = {}
var _shown_creature: Dictionary = {}
var _pictures: Dictionary = {}
var _painting := false
var _tag_points: Array[Dictionary] = []
var _press_at := Vector2.ZERO
var _pressing := false
var _swiped_frame := -1
var _focus := ""
var _focus_biome := ""
var _species_sheet: SpeciesSheet
var _creature := CreatureView.new()
var _lines := Control.new()
var _gold_box: StyleBox
var _gold_open_box: StyleBox

@onready var _animal: Control = %Animal
@onready var _scroll: ScrollContainer = %Scroll
@onready var _cards: GridContainer = %Cards
@onready var _card_panel: PanelContainer = %CardPanel
@onready var _card: PartTreeCard = %CardColumn
@onready var _unlock_button: Button = %UnlockButton
@onready var _shed_button: Button = %ShedButton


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
	_species_sheet = SpeciesSheet.new()
	add_child(_species_sheet)
	FullScreenSheet.keep_below(%TopBar, [_species_sheet] as Array[Control])
	%TopBar.stats_pressed.connect(_on_stats_pressed)
	%TopBar.show_game(_game, _years)
	%CloseButton.pressed.connect(_close_card)
	_unlock_button.pressed.connect(_on_unlock_pressed)
	_shed_button.pressed.connect(_on_shed_pressed)
	%PrevGroupButton.pressed.connect(_change_group.bind(-1))
	%NextGroupButton.pressed.connect(_change_group.bind(1))
	%WayButton.pressed.connect(_on_way_pressed)
	var card_style := PlanetPalette.box(
		_palette["background"], _palette["foam"], PlanetPalette.PANEL_RADIUS, 0
	)
	_card_panel.add_theme_stylebox_override("panel", card_style)
	_card.frame = card_style
	_gold_box = _gold(_palette["button"])
	_gold_open_box = _gold(_palette["foam"])
	DragScroll.attach(_scroll).covers.append(_species_sheet)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	_creature.name = "Creature"
	_creature.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_creature.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_animal.add_child(_creature)
	_lines.name = "Lines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lines.draw.connect(_draw_lines)
	_animal.add_child(_lines)
	_animal.resized.connect(_place_tags)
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


## The part whose cards are open, or "".
func open_part() -> String:
	return _part


## The trait tried on, or "".
func trying() -> String:
	return _trying.get("id", "")


func show_tab(tab_id: String) -> void:
	if tab_id == _tab:
		return
	_tab = tab_id
	_game.set_meta(TAB_META, tab_id)
	_part = ""
	_close_card()
	_show_all()


## Opens the part's cards under the creature; a second tap closes them.
func open(part: String) -> void:
	if _swiped_frame == Engine.get_process_frames():
		return
	_part = "" if part == _part else part
	_close_card()
	_show_cards()


## Puts the trait of the card on the creature and opens its card; a second tap takes it off.
func try_on(trait_id: String) -> void:
	if _swiped_frame == Engine.get_process_frames():
		return
	if trying() == trait_id:
		_close_card()
		return
	for entry: Dictionary in _entries.get(_part, []):
		if entry["id"] == trait_id:
			_answer = {}
			_trying = entry
			_show_creature()
			_show_card()
			return


## Whether the tab glows gold: a trait on its tree gives what the group needs, or an answer
## of the tree is offered and can grow.
func tab_glows(tab_id: String) -> bool:
	if _gold_trees.has(tab_id):
		return true
	for offer: Dictionary in _game.three.groups.offers(_biome):
		if offer["tree"] == tab_id and offer["open"]:
			return true
	return false


## Whether a trait the part can grow now gives what the group needs.
func part_glows(part: String) -> bool:
	for entry: Dictionary in _entries_of(part):
		if _gold_ids.has(entry["id"]):
			return true
	return false


## Whether the card of the trait glows gold.
func card_glows(trait_id: String) -> bool:
	return _gold_ids.has(trait_id)


## The tag of the part, or null.
func tag(part: String) -> Button:
	return _animal.get_node_or_null(part) as Button


## The card of the trait among the open part's cards, or null.
func card(trait_id: String) -> Button:
	return _cards.get_node_or_null(trait_id) as Button


## The text of the line of a way, or "" when none shows.
func way_text() -> String:
	return %WayButton.text if %WayButton.visible else ""


## The page the map shows: the bar's year.
func show_time(years_into_skip: float) -> void:
	_years = years_into_skip
	%TopBar.show_year(_game, _years)


## After time changed the game: the bar, the group, the tags, the cards and the open card.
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
	_show_group()
	_show_creature()
	_show_tabs()
	_place_tags()
	_show_answers()
	_show_way()
	_show_cards()
	_show_spark()
	if not _trying.is_empty() or not _answer.is_empty():
		_show_card()


## The card entries of each part of the tab and what glows, worked out once per change.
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
		for entry: Dictionary in _tree_entries(_tab):
			if not _entries.has(entry["shown_part"]):
				_entries[entry["shown_part"]] = [] as Array[Dictionary]
			_entries[entry["shown_part"]].append(entry)
	if not _trying.is_empty() and not _has_entry(_trying["id"]):
		_trying = {}


## The choices of the tree as cards: each with "shown_part", the part it stands in. A trait
## that fits both limbs, while there are none, grows on the front but stands in both.
func _tree_entries(tree_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var growth: RefCounted = _game.three.growth
	var on_back := {}
	for choice: Dictionary in growth.choices(tree_id):
		var entry := choice.duplicate()
		entry["shown_part"] = choice["part"]
		found.append(entry)
		if choice["part"] == PartGrowth.BACK:
			on_back[choice["id"]] = true
	if not PartTraits.parts_of(tree_id).has(PartGrowth.BACK):
		return found
	var limbs: Dictionary = growth.limbs()
	for entry: Dictionary in found.duplicate():
		var fits_both: bool = (entry["parts"] as Array).has(PartGrowth.BACK)
		if (
			entry["part"] == PartGrowth.FRONT
			and fits_both
			and limbs[PartGrowth.BACK] == ""
			and not on_back.has(entry["id"])
		):
			var back := entry.duplicate()
			back["shown_part"] = PartGrowth.BACK
			found.append(back)
	return found


func _entries_of(part: String) -> Array:
	return _entries.get(part, [])


func _has_entry(trait_id: String) -> bool:
	for entry: Dictionary in _entries_of(_part):
		if entry["id"] == trait_id:
			return true
	return false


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
	_close_card()
	_show_all()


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


## The tags of the tab's parts: built again only when the tab, the counts or the gold
## changed; placed again when the box changes size.
func _place_tags() -> void:
	var parts: Array[String] = []
	if _tab != SPARK_TAB:
		parts = PartTraits.parts_of(_tab)
	var counts: Array = []
	for part: String in parts:
		counts.append([part, _entries_of(part).size(), part_glows(part), part == _part])
	var key := var_to_str([_tab, counts, _animal.size, _plan()])
	if key == _tags_key:
		return
	_tags_key = key
	for child: Node in _animal.get_children():
		if child is Button:
			_animal.remove_child(child)
			child.queue_free()
	_tag_points = []
	var placed := {}
	if not parts.is_empty():
		placed = PartTreeRules.layout(_plan(), _tab, _animal.size)
	for part: String in parts:
		var tag_button := Button.new()
		tag_button.name = part
		tag_button.text = TAG_TEXT % [PartTraits.part_name(part), _entries_of(part).size()]
		tag_button.toggle_mode = true
		tag_button.button_pressed = part == _part
		tag_button.clip_text = true
		tag_button.add_theme_font_size_override("font_size", TAG_FONT_SIZE)
		var rect: Rect2 = placed[part]["rect"]
		tag_button.position = rect.position
		tag_button.size = rect.size
		tag_button.custom_minimum_size = rect.size
		_set_gold(tag_button, part_glows(part))
		tag_button.pressed.connect(open.bind(part))
		_animal.add_child(tag_button)
		var near_x := rect.end.x if rect.position.x == 0.0 else rect.position.x
		_tag_points.append(
			{"from": Vector2(near_x, rect.get_center().y), "to": placed[part]["point"]}
		)
	_lines.queue_redraw()


func _draw_lines() -> void:
	var color: Color = _palette["foam"]
	for line: Dictionary in _tag_points:
		_lines.draw_line(line["from"], line["to"], color, LINE_WIDTH, true)
		_lines.draw_circle(line["to"], DOT_RADIUS, color)


## The gold pills of the tab's answers for the group, and the places left on the tree.
func _show_answers() -> void:
	var box: HFlowContainer = %Answers
	var looks: Array[Dictionary] = []
	if _tab != SPARK_TAB:
		looks = _answer_looks()
	var key := var_to_str([_tab, looks, _places_left()])
	if key == _answers_key:
		return
	_answers_key = key
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.visible = _tab != SPARK_TAB
	if _tab == SPARK_TAB:
		return
	for look: Dictionary in looks:
		var pill := Button.new()
		pill.name = look["id"]
		pill.text = look["name"]
		pill.custom_minimum_size.y = PILL_HEIGHT
		pill.icon = StatIcons.kind_texture(ThreeTreeCard.TREE_KINDS.get(_tab, ""))
		pill.expand_icon = true
		pill.add_theme_constant_override("icon_max_width", 36)
		_set_gold(pill, look["role"] == ThreeTreeCard.OFFER and look["open"])
		pill.pressed.connect(_on_answer_pressed.bind(look["id"]))
		box.add_child(pill)
	var places := Label.new()
	places.name = "PlacesLeft"
	places.text = PLACES_TEXT % _places_left()
	places.custom_minimum_size.y = PILL_HEIGHT
	places.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(places)


## The group's answers on the tab's tree, as the old screen's side branches: an offer, or
## the answer held, for each danger.
func _answer_looks() -> Array[Dictionary]:
	var groups: RefCounted = _game.three.groups
	var dangers: Array[String] = []
	for danger: String in groups.branch_steps(_tab):
		dangers.append(danger)
	var offers: Dictionary = {}
	for offer: Dictionary in groups.offers(_biome):
		if offer["tree"] == _tab:
			offers[offer["danger"]] = offer
			if not dangers.has(offer["danger"]):
				dangers.append(offer["danger"])
	dangers.sort()
	var looks: Array[Dictionary] = []
	for danger: String in dangers:
		var level: int = groups.held_level(_biome, danger, _tab)
		var held_id := ""
		if level > 0:
			held_id = ThreeTrees.answer(danger, _tab, level)["id"]
		if offers.has(danger):
			var offer: Dictionary = offers[danger]
			var look := _answer_look(offer["trait"], ThreeTreeCard.OFFER)
			look["open"] = offer["open"]
			look["reason"] = offer["reason"]
			look["shed_id"] = held_id
			looks.append(look)
		elif held_id != "":
			var answer := _answer_look(held_id, ThreeTreeCard.ANSWER)
			answer["fades"] = groups.fades_soon(_biome, danger, _tab)
			answer["shed_id"] = held_id
			looks.append(answer)
	return looks


func _answer_look(id: String, role: String) -> Dictionary:
	return {
		"id": id,
		"biome": _biome,
		"role": role,
		"name": ThreeTrees.trait_by_id(id)["name"],
		"open": true,
		"reason": "",
	}


func _places_left() -> int:
	if _tab == SPARK_TAB:
		return 0
	var steps: Dictionary = _game.three.groups.branch_steps(_tab)
	return maxi(_game.three.growth.height(_tab) - steps.size(), 0)


## The line "A way there: A → B → C" when nothing glows yet; a tap opens the first.
func _show_way() -> void:
	var way_button: Button = %WayButton
	way_button.visible = not _way.is_empty()
	if _way.is_empty():
		return
	var names: Array[String] = []
	for id: String in _way:
		names.append(PartTraits.trait_by_id(id)["name"])
	way_button.text = WAY_TEXT % WAY_JOIN.join(names)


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


## The cards of the open part, three in a row, or the line why it has none. Built again
## only when the part or its choices changed.
func _show_cards() -> void:
	var entries: Array = _entries_of(_part)
	var empty: Label = %EmptyLabel
	var growth: RefCounted = _game.three.growth
	empty.visible = _part != "" and entries.is_empty() and _tab != SPARK_TAB
	if empty.visible:
		empty.text = PartTreeRules.empty_text(growth, _part)
	var costs: Array = []
	for entry: Dictionary in entries:
		costs.append([entry["id"], _game.three.cost(entry["id"], entry["part"])])
	var key := var_to_str([_tab, _part, costs, _gold_ids])
	for child: Node in _animal.get_children():
		if child is Button:
			(child as Button).set_pressed_no_signal(child.name == _part)
	if key == _cards_key:
		_mark_tried()
		return
	_cards_key = key
	for child: Node in _cards.get_children():
		_cards.remove_child(child)
		child.queue_free()
	for entry: Dictionary in entries:
		_cards.add_child(_card_button(entry))
	_mark_tried()
	_queue_paintings()


func _card_button(entry: Dictionary) -> Button:
	var id: String = entry["id"]
	var button := Button.new()
	button.name = id
	button.toggle_mode = true
	button.custom_minimum_size = Vector2(0, CARD_HEIGHT)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_gold(button, card_glows(id))
	button.pressed.connect(try_on.bind(id))
	var column := VBoxContainer.new()
	column.name = "Column"
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.custom_minimum_size.y = CARD_PICTURE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kind := String(ThreeTreeCard.TREE_KINDS.get(_tab, ""))
	picture.texture = _pictures.get(_picture_key(entry), StatIcons.kind_texture(kind))
	column.add_child(picture)
	var name_label := Label.new()
	name_label.text = entry["name"]
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)
	var cost_label := Label.new()
	cost_label.text = COST_TEXT % _game.three.cost(id, entry["part"])
	cost_label.theme_type_variation = &"SmallLabel"
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(cost_label)
	button.set_meta(&"entry", entry)
	return button


func _mark_tried() -> void:
	for child: Node in _cards.get_children():
		(child as Button).set_pressed_no_signal(child.name == trying())


## The Spark tab: its needs with √ or ×, and the Evolve button. A tap on a need not met
## shows the way to it.
func _show_spark() -> void:
	var box: VBoxContainer = %SparkBox
	box.visible = _tab == SPARK_TAB
	if _tab != SPARK_TAB:
		return
	var needs: Array[Dictionary] = _game.three.growth.spark_needs(_game.evolution_points)
	var held: bool = _game.unlocked.has(HeldTraits.SPARK_ID)
	var why_not: String = _game.three.can_unlock(_game, HeldTraits.SPARK_ID, "")
	var key := var_to_str([held, why_not, needs])
	if key == _spark_key:
		return
	_spark_key = key
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
	var title := Label.new()
	title.text = SPARK_TITLE
	title.theme_type_variation = &"TitleLabel"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if held:
		var woke := Label.new()
		woke.text = SPARK_HELD_TEXT
		woke.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(woke)
		return
	for need: Dictionary in needs:
		var line := Button.new()
		line.text = ThreeTreeScreen.spark_need_text(need)
		line.custom_minimum_size.y = PILL_HEIGHT
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ability := PartTreeRules.ability_of_need(need["text"])
		line.disabled = need["met"] or ability == ""
		line.pressed.connect(_show_way_to.bind(ability))
		box.add_child(line)
	var evolve := Button.new()
	evolve.name = "SparkEvolveButton"
	evolve.text = ThreeTreeCard.EVOLVE_TEXT
	evolve.theme_type_variation = PlanetPalette.ACTION_TYPE
	evolve.custom_minimum_size.y = PILL_HEIGHT
	evolve.disabled = why_not != ""
	evolve.pressed.connect(_on_spark_pressed)
	box.add_child(evolve)


## The way line to one ability of a need of the Spark.
func _show_way_to(ability: String) -> void:
	_way = _game.three.growth.way_to([ability] as Array[String])
	_show_way()


## The card under the creature: the trait tried on, or the answer tapped.
func _show_card() -> void:
	_card_panel.visible = true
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
			_shed_button.text = why_not if why_not != "" else SHED_TEXT % _shed_back(shed_id)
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


func _close_card() -> void:
	var was_trying := not _trying.is_empty()
	_trying = {}
	_answer = {}
	_card_panel.visible = false
	_mark_tried()
	if was_trying:
		_show_creature()


func _on_answer_pressed(answer_id: String) -> void:
	for look: Dictionary in _answer_looks():
		if look["id"] == answer_id:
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
	_card_panel.visible = false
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


## A swipe sideways changes the tab. The release that ends a swipe opens nothing.
func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if press.pressed:
		_press_at = press.global_position
		_pressing = (
			_animal.get_global_rect().has_point(_press_at)
			or _scroll.get_global_rect().has_point(_press_at)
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


## The creature of the group, wearing the trait tried on. The card pictures are painted
## again only when the group's own creature changed.
func _show_creature() -> void:
	var biome := _creature_biome()
	var base := GroupCreature.of(_game, biome)
	if base != _base_creature:
		_base_creature = base
		_pictures = {}
		_cards_key = ""
	var creature := base
	if not _trying.is_empty():
		creature = _wearing(_trying)
	if creature == _shown_creature:
		return
	_shown_creature = creature
	_creature.show_creature(creature)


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


## The creature the screen shows, as CreatureView.show_creature() got it.
func shown_creature() -> Dictionary:
	return _shown_creature


func _creature_biome() -> String:
	return _biome if _biome != "" else GroupCreature.shown_biome(_game)


func _plan() -> String:
	return _game.three.growth.body_plan()


func _picture_key(entry: Dictionary) -> String:
	return "%s|%s" % [entry["id"], entry["part"]]


## Paints the pictures of the cards on screen that have none, one per frame.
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
	if not is_inside_tree():
		return null
	var seen := _scroll.get_global_rect()
	for child: Node in _cards.get_children():
		var button := child as Button
		if button.is_queued_for_deletion() or not button.has_meta(&"entry"):
			continue
		if _pictures.has(_picture_key(button.get_meta(&"entry"))):
			continue
		if seen.intersects(button.get_global_rect()):
			return button
	return null


## Paints one card: the creature wearing its trait. A picture that cannot be drawn, such as
## in a test with no screen, keeps the trait's icon and is not tried again.
func _paint(button: Button) -> void:
	var entry: Dictionary = button.get_meta(&"entry")
	var key := _picture_key(entry)
	_painting = true
	paintings += 1
	var host: Node = get_tree().root
	var picture: Texture2D = await drawer.call(host, _wearing(entry), PICTURE_SIDE)
	_painting = false
	_pictures[key] = picture
	if picture != null and is_instance_valid(button):
		(button.get_node("Column/Picture") as TextureRect).texture = picture


func _open_focus() -> void:
	if _focus == "":
		return
	for look: Dictionary in _answer_looks():
		if look["id"] == _focus:
			_on_answer_pressed(_focus)
			return
	for part: String in _entries:
		for entry: Dictionary in _entries[part]:
			if entry["id"] == _focus:
				open(part)
				try_on(_focus)
				return


func _opening_biome() -> String:
	if _biomes.is_empty():
		return ""
	var home: String = _game.region_map.regions[_game.start_region]["biome"]
	return home if _biomes.has(home) else _biomes[0]


func _gold(fill: Color) -> StyleBox:
	var gold := PlanetPalette.box(
		fill, PlanetPalette.ACTION, PlanetPalette.BUTTON_RADIUS, PlanetPalette.BUTTON_MARGIN
	)
	gold.line_width = GOLD_LINE_WIDTH
	return gold


## Gives the button a gold edge, or takes it off, only when that changed.
func _set_gold(button: Button, glows: bool) -> void:
	if glows == button.has_meta(&"glows"):
		return
	if glows:
		button.set_meta(&"glows", true)
		for state: StringName in [&"normal", &"hover"]:
			button.add_theme_stylebox_override(state, _gold_box)
		for state: StringName in [&"pressed", &"hover_pressed"]:
			button.add_theme_stylebox_override(state, _gold_open_box)
	else:
		button.remove_meta(&"glows")
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			button.remove_theme_stylebox_override(state)


## Half of what the answer cost, as shed() gives it back: an answer sheds all its levels.
func _shed_back(trait_id: String) -> int:
	var found := ThreeTrees.trait_by_id(trait_id)
	var paid := 0
	for level: int in range(1, int(found.get("level", 0)) + 1):
		paid += GroupAnswers.LEVEL_COST[level]
	return floori(paid / 2.0)
