## The trait card of the three-tree screen, src/game/three_tree_screen.gd: the look of the
## old card, src/game/trait_card.gd, with the lines of "Evolution: three trees" in
## research/concept.md. Top to bottom: the journal note, what the trait does, a chip per
## stat now and after, where it lets the group go, where it lets the group live, what it
## needs from the planet, why it is closed, the traits it closes and, on an answer that has
## gone unused, that it fades soon. The screen decides which buttons show.
##
##   card.show_three(game, {"id": "fins", "biome": "plains", "role": ThreeTreeCard.CHOICE})
extends "res://src/game/trait_card.gd"

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const Conditions := preload("res://src/evolution/conditions.gd")

## What the tapped pill is on the tree.
const HELD := "held"
const CHOICE := "choice"
const TWIG := "twig"
const ANSWER := "answer"
const OFFER := "offer"
const SPARK := "spark"

## The trait kind of each tree, for its colour and icon.
const TREE_KINDS := {"body": "body", "senses": "sense", "metabolism": "metabolism"}
const SPARK_KIND := "origin"
const GETS_TO_TEXT := "Gets to %s"
const LIVES_IN_TEXT := "Lives in %s"
const NEEDS_PLANET_TEXT := "%s Needs %s"
const CLOSES_HELD_TEXT := "Closes %s while you hold it"
const FADES_TEXT := "Fades soon: the danger has not come for a long time"


## Fills the card with the trait of look: "id", "biome" of the group the screen shows,
## "role", and for a closed choice its "reason", for an answer "fades".
func show_three(game: RefCounted, look: Dictionary) -> void:
	var id: String = look["id"]
	var role: String = look["role"]
	var found := ThreeTrees.trait_by_id(id)
	var kind := SPARK_KIND if role == SPARK else String(TREE_KINDS.get(found.get("tree", ""), ""))
	_kind_color = KIND_COLORS.get(kind, DEFAULT_KIND_COLOR)
	_show_frame(false)
	_icon.texture = StatIcons.kind_texture(kind)
	_icon.tooltip_text = StatIcons.kind_name(kind)
	_icon.self_modulate = _kind_color
	_title.text = "Spark of Mind" if role == SPARK else String(found["name"])
	_clear_body()
	if role == SPARK:
		_body.add_child(_note(game.tree_index.entry(game.tree, id).get("description", "")))
		_body.add_child(_does_row(_does_line(Glyph.LEADS, SPARK_TEXT)))
		_show_cost(game, id, true)
		return
	_body.add_child(_note(ThreeTreeWords.note(id)))
	var does_text := ThreeTreeWords.does(id)
	if does_text != "":
		_body.add_child(_does_row(_does_line(Glyph.LEADS, does_text)))
	_body.add_child(_chip_flow(stat_chips(game, id, look["biome"], role), 0))
	for line: Dictionary in land_lines(game, found):
		_body.add_child(_does_row(line))
	var planet: Dictionary = found.get("planet", {})
	if not planet.is_empty():
		var met := Conditions.meets(game.planet.to_dict(), planet)
		var needs := RichTextLabel.new()
		needs.name = "Needs"
		needs.bbcode_enabled = true
		needs.fit_content = true
		needs.scroll_active = false
		needs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		needs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		needs.text = (
			NEEDS_PLANET_TEXT
			% [MET_MARK if met else UNMET_MARK, ConditionIcons.requires(planet)]
		)
		_body.add_child(needs)
	if String(look.get("reason", "")) != "":
		_body.add_child(_line_label(look["reason"], WARNING_COLOR))
	if role == HELD or role == CHOICE:
		var closing: Array[String] = game.three.growth.closed_by(id)
		_body.add_child(
			_does_row(_does_line(Glyph.CLOSES, CLOSES_HELD_TEXT % ", ".join(closing), true))
		)
	if look.get("fades", false):
		_body.add_child(_line_label(FADES_TEXT, WARNING_COLOR))
	_show_cost(game, id, role == CHOICE or role == OFFER)


## One chip per stat the trait changes, as {"id", "name", "now", "after"}: the group's value
## without the trait and with it, so a held trait shows the change it made.
static func stat_chips(
	game: RefCounted, trait_id: String, biome: String, role: String
) -> Array[Dictionary]:
	var own := ThreeTrees.stats(trait_id)
	var stats: Dictionary = game.three.group_stats(game, biome)
	var held := role == HELD or role == ANSWER
	var found: Array[Dictionary] = []
	for stat: Dictionary in TraitStats.all():
		var change := int(own.get(stat["id"], 0))
		if change == 0:
			continue
		var value := int(stats.get(stat["id"], 0))
		var now := value - change if held else value
		(
			found
			. append(
				{"id": stat["id"], "name": stat["name"], "now": now, "after": now + change}
			)
		)
	return found


## The lines on the lands the trait's abilities reach and the lands they let the group
## live in, by the lands' names.
static func land_lines(game: RefCounted, found: Dictionary) -> Array[Dictionary]:
	var abilities: Array = found.get("abilities", [])
	var reach: Array[String] = []
	var live: Array[String] = []
	for land: Dictionary in ThreeTrees.lands():
		var land_name: String = game.biome_name(land["biome"])
		if abilities.any((land["reach"] as Array).has):
			reach.append(land_name)
		if abilities.any((land["live"] as Array).has):
			live.append(land_name)
	var lines: Array[Dictionary] = []
	if not reach.is_empty():
		lines.append(_does_line(Glyph.OPENS, GETS_TO_TEXT % ", ".join(reach)))
	if not live.is_empty():
		lines.append(_does_line(Glyph.THRIVES, LIVES_IN_TEXT % ", ".join(live)))
	return lines


## The cost in the Evolve button's gem, red when the points fall short, or no cost.
func _show_cost(game: RefCounted, trait_id: String, can_evolve: bool) -> void:
	_cost = game.three.cost(trait_id) if can_evolve else 0
	_cost_color = FALL_COLOR if game.evolution_points < _cost else COST_TEXT_COLOR
	(_evolve_button.get_node("CostGem") as Control).queue_redraw()
	_gem.queue_redraw()
