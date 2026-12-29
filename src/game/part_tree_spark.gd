## The Spark tab of the part-tree screen: the needs of the Spark of Mind with √ or ×, and the
## Evolve button. A tap on a need not met asks for the way to it. Built again only when the
## needs, the points or the Spark changed.
##
##   spark_box.way_asked.connect(_show_way_to)
##   spark_box.evolve_pressed.connect(_on_spark_pressed)
##   spark_box.show_game(game)
extends VBoxContainer

## A need not met was tapped: ability is what it asks for.
signal way_asked(ability: String)
signal evolve_pressed

const HeldTraits := preload("res://src/evolution/held_traits.gd")
const ThreeTreeCard := preload("res://src/game/three_tree_card.gd")
const PartTreeRules := preload("res://src/game/part_tree_rules.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")

const TITLE := "The Spark of Mind"
const HELD_TEXT := "Your species has woken."
const LINE_HEIGHT := 88.0
const SPARK_NEED_TEXT := "%s %s"
const SPARK_PROGRESS_TEXT := "%s %s · %s"

var _key := ""


## A need of PartGrowth.spark_needs() as the Spark tab writes it: its mark, its text and its
## progress, such as "○ Four senses · 2 of 4".
static func spark_need_text(need: Dictionary) -> String:
	var mark := ThreeTreeCard.MET_MARK if need["met"] else ThreeTreeCard.UNMET_MARK
	var progress: String = need.get("progress", "")
	if progress == "":
		return SPARK_NEED_TEXT % [mark, need["text"]]
	return SPARK_PROGRESS_TEXT % [mark, need["text"], progress]


func show_game(game: RefCounted) -> void:
	var needs: Array[Dictionary] = game.three.growth.spark_needs(game.evolution_points)
	var held: bool = game.unlocked.has(HeldTraits.SPARK_ID)
	var why_not: String = game.three.can_unlock(game, HeldTraits.SPARK_ID, "")
	var key := var_to_str([held, why_not, needs])
	if key == _key:
		return
	_key = key
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_add_label(TITLE).theme_type_variation = &"TitleLabel"
	if held:
		_add_label(HELD_TEXT)
		return
	for need: Dictionary in needs:
		var line := Button.new()
		line.text = spark_need_text(need)
		line.custom_minimum_size.y = LINE_HEIGHT
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ability := PartTreeRules.ability_of_need(need["text"])
		line.disabled = need["met"] or ability == ""
		line.pressed.connect(way_asked.emit.bind(ability))
		add_child(line)
	var evolve := Button.new()
	evolve.name = "SparkEvolveButton"
	evolve.text = ThreeTreeCard.EVOLVE_TEXT
	evolve.theme_type_variation = PlanetPalette.ACTION_TYPE
	evolve.custom_minimum_size.y = LINE_HEIGHT
	evolve.disabled = why_not != ""
	evolve.pressed.connect(evolve_pressed.emit)
	add_child(evolve)


func _add_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label
