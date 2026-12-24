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
const CreatureForm := preload("res://src/evolution/creature_form.gd")
const CreatureView := preload("res://src/ui/creature_view.gd")
const CreatureFullView := preload("res://src/ui/creature_full_view.gd")
const GroupCreature := preload("res://src/game/group_creature.gd")

const ROW_GAP := 16
const VALUE_WIDTH := 64
const CREATURE_HEIGHT := 360
const LIFESPAN_LINE := "Short lives grow and fall fast. Long lives hold on, but grow slowly."

var _sheet: PanelContainer
var _list: VBoxContainer
var _full_view: Control
var _creature: CreatureView
## The form the sheet shows, for the full view, in a game of the old tree.
var _form: RefCounted
## The creature the sheet shows, for the full view, in a game on the three trees.
var _new_creature: Dictionary = {}
var _press_at := Vector2.INF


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
	DragScroll.attach(scroll).drag_started.connect(func() -> void: _press_at = Vector2.INF)
	_creature = _creature_view()
	# Last, so it covers the sheet, its dim and the top bar.
	_full_view = CreatureFullView.new()
	add_child(_full_view)
	# A screen may hide the sheet without close(), such as when another cover opens.
	visibility_changed.connect(
		func() -> void:
			if not visible:
				_full_view.close()
	)


## Fills the sheet with the stats of the species of game now, and fades in.
func open(game: RefCounted) -> void:
	title().text = game.species_name
	var stats := Bond.species_stats(game)
	_fill(stats, Bond.species_bonuses(game))
	var about := _about_block(SpeciesDescription.of(game))
	_list.add_child(about)
	_list.move_child(about, 0)
	if _creature.get_parent() == null:
		_list.add_child(_creature)
	_list.move_child(_creature, 0)
	_form = null
	_new_creature = {}
	if GroupCreature.is_new(game):
		_new_creature = GroupCreature.of(game, GroupCreature.shown_biome(game))
		_creature.show_creature(_new_creature)
	else:
		_form = CreatureForm.of(game.world_seed, game.planet, game.species_traits())
		_creature.show_form(_form)
	_full_view.close()
	show()
	FullScreenSheet.fade_in(self)


func close() -> void:
	hide()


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
		if _new_creature.is_empty():
			_full_view.open(_form)
		else:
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
