## The Species sheet of the map screen, titled with the species' name: its eight stats, in
## the order of data/stats.json, each with its icon, the species' value in the stat's
## colour, its name and its line from data/stats.json that says what the stat does. It is
## a glass popup over the screen that fades in, and closes on Close or a tap beside it.
## Over the stats, who the species is, from SpeciesDescription, with its lifespan, and a
## line on what the lifespan means. Over all of it, a picture of the creature as wide as
## the sheet. A tap on it, a press that lifts within DragScroll.DRAG_THRESHOLD of where it
## went down, opens the creature over the whole screen, in CreatureFullView; a drag on it
## scrolls the sheet.
##
## On the three trees the sheet has a page for each group, one tab per land it lives in:
## the group's creature, its people, its stats and its answers. The traits of the trees,
## which all groups share, are listed once under the page.
##
##   var sheet: Control = SpeciesSheet.new()
##   add_child(sheet)
##   sheet.open(game)
extends Control

const DragScroll := preload("res://src/ui/drag_scroll.gd")
const FullScreenSheet := preload("res://src/ui/full_screen_sheet.gd")
const Bond := preload("res://src/game/bond.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")
const SpeciesDescription := preload("res://src/game/species_description.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const CreatureFullView := preload("res://src/ui/creature_full_view.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")

const ROW_GAP := 16
const VALUE_WIDTH := 64
const CREATURE_HEIGHT := 360
const LIFESPAN_LINE := "Short lives grow and fall fast. Long lives hold on, but grow slowly."
const PEOPLE_TEXT := "%s of them live in the %s."
const ANSWERS_TEXT := "Answers here: %s"
const NO_ANSWERS := "No answers here yet."
const TRAITS_TEXT := "Traits of the trees, shared by every group: %s"
const NO_TRAITS := "The trees have no traits yet."
const PARTS_TITLE := "Traits of the trees, shared by every group:"
const TREE_TEXT := "%s — %s"
const PART_TEXT := "%s: %s"
const TAB_GAP := 8
## A group's tab is as tall as a finger needs.
const TAB_HEIGHT := 88

var _sheet: PanelContainer
var _list: VBoxContainer
var _full_view: Control
var _creature: CreatureView
## The creature the sheet shows, for the full view.
var _new_creature: Dictionary = {}
var _press_at := Vector2.INF
## The game the sheet last opened on, for the tab of a group.
var _game: RefCounted
## The biome of the group whose page shows, on the three trees.
var _group: String = ""


func _init() -> void:
	name = "SpeciesSheet"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var column := FullScreenSheet.build(self, "Species", "SpeciesCloseButton", close)
	_sheet = get_node("Sheet")
	var scroll := ScrollContainer.new()
	scroll.name = "SpeciesScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list = VBoxContainer.new()
	_list.name = "StatList"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", ROW_GAP)
	scroll.add_child(_list)
	# A press that became a drag is no tap, even if it comes back to where it went down.
	var drag := DragScroll.attach(scroll)
	drag.drag_started.connect(func() -> void: _press_at = Vector2.INF)
	_creature = _creature_view()
	# Last, so it covers the sheet, its dim and the top bar.
	_full_view = CreatureFullView.new()
	add_child(_full_view)
	drag.covers.append(_full_view)
	# A screen may hide the sheet without close(), such as when another cover opens.
	visibility_changed.connect(
		func() -> void:
			if not visible:
				_full_view.close()
	)


## Fills the sheet with the stats of the species of game now, and fades in. On the three
## trees it shows the page of the group that GroupCreature.shown_biome() names.
func open(game: RefCounted) -> void:
	title().text = game.species_name
	_game = game
	_new_creature = {}
	show_group(GroupCreature.shown_biome(game))
	_full_view.close()
	show()
	FullScreenSheet.fade_in(self)


## On the three trees, the page of the group in the biome: the tabs of every group, its
## creature, who the species is, its people and its answers, its stats, then the traits
## of the trees.
func show_group(biome: String) -> void:
	_group = biome
	var region_ids := _regions_of(biome)
	var stats: Dictionary = (
		Bond.species_stats(_game)
		if region_ids.is_empty()
		else Bond.group_stats(_game, region_ids[0])
	)
	_fill(stats, Bond.species_bonuses(_game))
	var about := _about_block(SpeciesDescription.of(_game))
	about.add_child(_small_line("People", _people_text(biome, region_ids)))
	about.add_child(_small_line("Answers", answers_text(biome)))
	_put_on_top(about)
	_put_on_top(_creature)
	_put_on_top(_group_tabs())
	_list.add_child(_small_line("Traits", traits_text()))
	_new_creature = GroupCreature.of(_game, biome)
	_creature.show_creature(_new_creature)


## The biome of the group whose page shows, on the three trees.
func shown_group() -> String:
	return _group


## The tab of each group on the three trees, one per land in biome id order.
func group_tabs() -> Array[Button]:
	var tabs: Array[Button] = []
	var row: Node = _list.get_node_or_null("GroupTabs")
	if row != null:
		for tab: Node in row.get_children():
			tabs.append(tab as Button)
	return tabs


## The answers line of the group in the biome: the answers it holds, at their level.
func answers_text(biome: String) -> String:
	var names: Array[String] = []
	for found: Dictionary in ThreeTrees.answers():
		var level: int = _game.three.groups.held_level(biome, found["danger"], found["tree"])
		if int(found["level"]) == level:
			names.append(found["name"])
	return ANSWERS_TEXT % ", ".join(names) if not names.is_empty() else NO_ANSWERS


## The traits of the trees, each once, in the order the trees hold them. On the part
## trees one line per tree, its held traits by part: "Body — Front limbs: Thin Legs;
## Hide: Scales, Spines". A trait that another took the place of is not held, so not shown.
func traits_text() -> String:
	if ThreeTreeGame.has_parts(_game.three):
		return _parts_text()
	var names: Array[String] = []
	for trait_id: String in _game.three.growth.held():
		names.append(_game.three.name_of(trait_id))
	return TRAITS_TEXT % ", ".join(names) if not names.is_empty() else NO_TRAITS


func close() -> void:
	hide()


func _parts_text() -> String:
	var growth: RefCounted = _game.three.growth
	var by_part := {}
	for trait_id: String in growth.held():
		var part: String = growth.part_of(trait_id)
		if not by_part.has(part):
			by_part[part] = [] as Array[String]
		(by_part[part] as Array[String]).append(_game.three.name_of(trait_id))
	if by_part.is_empty():
		return NO_TRAITS
	var lines: Array[String] = [PARTS_TITLE]
	for tree: Dictionary in ThreeTrees.trees():
		var parts: Array[String] = []
		for part: String in PartTraits.parts_of(tree["id"]):
			if by_part.has(part):
				var held: Array[String] = by_part[part]
				parts.append(PART_TEXT % [PartTraits.part_name(part), ", ".join(held)])
		if not parts.is_empty():
			lines.append(TREE_TEXT % [tree["name"], "; ".join(parts)])
	return "\n".join(lines)


## A sheet that never opened still holds its creature outside the tree.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _creature.get_parent() == null:
		_creature.free()


## The creature over the whole screen, open after a tap on the picture.
func full_view() -> Control:
	return _full_view


## Whether the creature shows over the whole screen.
func shows_full_view() -> bool:
	return _full_view.is_visible_in_tree()


## The sheet's title: the species' name once the sheet has opened.
func title() -> Label:
	return _sheet.find_child("Title", true, false)


## The value the sheet shows for each stat id.
func shown_values() -> Dictionary:
	var values := {}
	for id: String in TraitStats.ids():
		var value: Label = _list.get_node(id).find_child("Value", true, false)
		values[id] = int(value.text)
	return values


## The description over the stats, such as "The Vellani live about 3,800 years. …".
func description_text() -> String:
	return (_list.get_node("About/Description") as Label).text


## The bond lines the sheet shows under the stat id, oldest bond first.
func bond_lines(stat_id: String) -> Array[String]:
	var lines: Array[String] = []
	for line: Node in _list.get_node(stat_id).find_children("BondLine*", "Label", false, false):
		lines.append((line as Label).text)
	return lines


## Puts the node at the top of the list, adding it first if it is not in it.
func _put_on_top(node: Control) -> void:
	if node.get_parent() == null:
		_list.add_child(node)
	_list.move_child(node, 0)


func _group_tabs() -> HFlowContainer:
	var row := HFlowContainer.new()
	row.name = "GroupTabs"
	row.add_theme_constant_override("h_separation", TAB_GAP)
	row.add_theme_constant_override("v_separation", TAB_GAP)
	for biome: String in _game.three.held_biomes(_game):
		var tab := Button.new()
		tab.name = "Group_" + biome
		tab.text = _game.biome_name(biome)
		tab.theme_type_variation = &"SmallButton"
		tab.custom_minimum_size.y = TAB_HEIGHT
		tab.disabled = biome == _group
		tab.pressed.connect(show_group.bind(biome))
		row.add_child(tab)
	return row


## The regions of the species in the biome, by id.
func _regions_of(biome: String) -> Array[int]:
	var found: Array[int] = []
	for region_id: int in _game.populations:
		if _game.region_map.regions[region_id]["biome"] == biome:
			found.append(region_id)
	found.sort()
	return found


func _people_text(biome: String, region_ids: Array[int]) -> String:
	var people := 0
	for region_id: int in region_ids:
		people += int(_game.populations[region_id])
	return PEOPLE_TEXT % [_game.grouped(people), _game.biome_name(biome)]


func _small_line(node_name: String, text: String) -> Label:
	var line := Label.new()
	line.name = node_name
	line.text = text
	line.theme_type_variation = &"SmallLabel"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


func _fill(values: Dictionary, bonuses: Array[Dictionary]) -> void:
	for old: Node in _list.get_children():
		# The creature stays, and keeps its pictures, see CreatureView.CACHED.
		if old == _creature:
			continue
		_list.remove_child(old)
		old.queue_free()
	for stat: Dictionary in TraitStats.all():
		var row := _row(stat, int(values[stat["id"]]))
		for bonus: Dictionary in bonuses:
			if bonus["stat"] == stat["id"]:
				row.add_child(_bond_line(bonus["rival"], row.get_child_count()))
		_list.add_child(row)


## A line under a stat for one bond; at is its place in the row, for a name of its own.
func _bond_line(rival_name: String, at: int) -> Label:
	var line := Label.new()
	line.name = "BondLine%d" % at
	line.text = "+%d from the bond with the %s" % [Bond.BONUS, rival_name]
	line.theme_type_variation = &"SmallLabel"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return line


func _row(stat: Dictionary, value: int) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.name = stat["id"]
	var top := HBoxContainer.new()
	row.add_child(top)
	var icon := TextureRect.new()
	icon.name = "Icon"
	icon.texture = StatIcons.texture(stat["id"])
	icon.tooltip_text = stat["name"]
	icon.modulate = Color(stat["color"])
	icon.custom_minimum_size = Vector2(StatIcons.ICON_SIZE, StatIcons.ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top.add_child(icon)
	var shown := Label.new()
	shown.name = "Value"
	shown.text = str(value)
	shown.theme_type_variation = &"TitleLabel"
	shown.custom_minimum_size.x = VALUE_WIDTH
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shown.add_theme_color_override("font_color", Color(stat["color"]))
	top.add_child(shown)
	var stat_name := Label.new()
	stat_name.name = "Name"
	stat_name.text = stat["name"]
	stat_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(stat_name)
	var line := Label.new()
	line.name = "Line"
	line.text = stat["line"]
	line.theme_type_variation = &"SmallLabel"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(line)
	return row


func _creature_view() -> CreatureView:
	var view := CreatureView.new()
	view.name = "Creature"
	# PASS, so the scroll around it still gets the drag.
	view.mouse_filter = Control.MOUSE_FILTER_PASS
	view.custom_minimum_size.y = CREATURE_HEIGHT
	view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	view.gui_input.connect(_on_creature_input)
	return view


func _on_creature_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_press_at = button.global_position
	elif button.global_position.distance_to(_press_at) <= DragScroll.DRAG_THRESHOLD:
		_press_at = Vector2.INF
		if not _new_creature.is_empty():
			_full_view.open_creature(_new_creature)


func _about_block(description: String) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.name = "About"
	var shown := Label.new()
	shown.name = "Description"
	shown.text = description
	shown.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(shown)
	var line := Label.new()
	line.name = "Line"
	line.text = LIFESPAN_LINE
	line.theme_type_variation = &"SmallLabel"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(line)
	return row
