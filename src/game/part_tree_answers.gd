## The answers of the part-tree screen, src/game/part_tree_screen.gd: the answers of every
## group on a tree, and their pills in the column at the right of the gap. A pill shows the
## answer's name and, under it, smaller, its land. Two groups can have the same answer, so a
## pill is named <id>_<biome>.
##
##   var looks := PartTreeAnswers.looks_of(game.three.groups, [shown, other], "body")
##   PartTreeAnswers.build(box, looks, "body", game, gold, _on_answer_pressed)
extends RefCounted

const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const PartTreeSizes := preload("res://src/game/part_tree_sizes.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")
const PartTreeGold := preload("res://src/game/part_tree_gold.gd")
const StatIcons := preload("res://src/ui/stat_icons.gd")

const PILL_HEIGHT := PartTreeSizes.BUTTON_HEIGHT
const ICON_SIDE := 36.0
const MARGIN := 10
const LINE_SPACE := 0


## The answers on the tree of the groups in biomes, the group shown first: group by group in
## the order given, and within a group the offers that can be taken, then the other offers,
## then the answers held. Each is a look of ThreeTreeCard with its "biome".
static func looks_of(
	groups: RefCounted, biomes: Array[String], tree_id: String
) -> Array[Dictionary]:
	var looks: Array[Dictionary] = []
	for biome: String in biomes:
		var own := PartTreeRules.answer_looks(groups, biome, tree_id)
		for rank: int in 3:
			for look: Dictionary in own:
				if _rank(look) == rank:
					looks.append(look)
	return looks


## first, then the other biomes in their order. Without first when it is "".
static func first_of(first: String, biomes: Array[String]) -> Array[String]:
	var ordered: Array[String] = []
	if first != "":
		ordered.append(first)
	for biome: String in biomes:
		if biome != first:
			ordered.append(biome)
	return ordered


## The first of biomes whose group has an offer that can be taken on tree_id, or on any tree
## when tree_id is "". "" when none has.
static func with_offer(groups: RefCounted, biomes: Array[String], tree_id: String) -> String:
	for biome: String in biomes:
		for offer: Dictionary in groups.offers(biome):
			if offer["open"] and (tree_id == "" or offer["tree"] == tree_id):
				return biome
	return ""


## The name of the pill of the answer in biome.
static func pill_name(answer_id: String, biome: String) -> String:
	return "%s_%s" % [answer_id, biome]


## Builds a pill for each look in box, in place of the pills it has. A tap calls pressed
## with the answer's id and land; an offer that can be taken glows gold.
static func build(
	box: Container,
	looks: Array[Dictionary],
	tree_id: String,
	game: RefCounted,
	gold: PartTreeGold,
	pressed: Callable
) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()
	if looks.is_empty():
		return
	var icon := StatIcons.kind_texture(ThreeTreeCard.TREE_KINDS.get(tree_id, ""))
	for look: Dictionary in looks:
		var pill := _pill(look, icon, game)
		gold.mark(pill, look["role"] == ThreeTreeCard.OFFER and look["open"])
		pill.pressed.connect(pressed.bind(look["id"], look["biome"]))
		box.add_child(pill)


static func _rank(look: Dictionary) -> int:
	if look["role"] != ThreeTreeCard.OFFER:
		return 2
	return 0 if look["open"] else 1


static func _pill(look: Dictionary, kind_icon: Texture2D, game: RefCounted) -> Button:
	var pill := Button.new()
	pill.name = pill_name(look["id"], look["biome"])
	pill.custom_minimum_size = Vector2(0, PILL_HEIGHT)
	pill.clip_contents = true
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, MARGIN)
	pill.add_child(margin)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var icon := TextureRect.new()
	icon.texture = kind_icon
	icon.custom_minimum_size = Vector2(ICON_SIDE, ICON_SIDE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation", LINE_SPACE)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	lines.add_child(_line("NameLabel", look["name"], &""))
	lines.add_child(_line("LandLabel", game.biome_name(look["biome"]), &"SmallLabel"))
	return pill


static func _line(node_name: String, text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.name = node_name
	label.text = text
	label.theme_type_variation = variation
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
