## The trait card of the part-tree screen, src/game/part_tree_screen.gd: the frame, icon,
## chips and gem of three_tree_card.gd, with the lines of "How it looks" in
## research/concept.md, top to bottom: the journal note and the plain line, the stat chips
## now and after, why the trait is open, what it takes the place of, the lands it opens and
## closes, and what it opens next, tree by tree. A trait is never shed, so the card has no
## Shed. An answer shows as on the old screen, with show_three().
##
##   card.show_part(game, {"id": "fins", "biome": "plains", "part": "front", "why": why})
extends "res://src/game/three_tree_card.gd"

const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")

const GROW_TEXT := "Grow it"
const GROWS_FROM_TEXT := "Grows from %s"
const BRIDGE_TEXT := "Because it has %s"
const EVERYONE_TEXT := "Open to every animal"
const PLAN_TEXT := "Because of its %s body"
const REPLACES_TEXT := "Takes the place of %s"
const OPENS_LANDS_TEXT := "Opens %s"
const CLOSES_LANDS_TEXT := "Closes %s"
const OPENS_NEXT_TEXT := "Opens next"
const NEXT_TREE_TEXT := "%s: %s"
const MORE_TEXT := "%s and %d more"
## The names "Opens next" shows per tree before "and N more".
const NEXT_SHOWN := 3
const TREE_NAMES := {"body": "Body", "senses": "Senses", "metabolism": "Metabolism"}
const VOWELS := "AEIOU"


## The trait of the parts in look: "id", "biome" of the group shown, "part" it grows on,
## "why" as PartGrowth.choices() gives it, and "replaces", the id it takes the place of.
func show_part(game: RefCounted, look: Dictionary) -> void:
	var id: String = look["id"]
	var found := PartTraits.trait_by_id(id)
	var kind := String(TREE_KINDS.get(found["tree"], ""))
	_kind_color = KIND_COLORS.get(kind, DEFAULT_KIND_COLOR)
	_show_frame(false)
	_icon.texture = StatIcons.kind_texture(kind)
	_icon.tooltip_text = StatIcons.kind_name(kind)
	_icon.self_modulate = _kind_color
	_title.text = String(found["name"])
	_clear_body()
	_body.add_child(_note(ThreeTreeWords.note(id)))
	var does_text := ThreeTreeWords.does(id)
	if does_text != "":
		_body.add_child(_does_row(_does_line(Glyph.LEADS, does_text)))
	var effects := effects_of(game, id, look["biome"], look["part"])
	_body.add_child(_chip_flow(effects["chips"], 0))
	_body.add_child(_line_label(why_text(look["why"], game.three.growth), Color.WHITE))
	var replaces: String = look.get("replaces", "")
	if replaces != "":
		var old_name: String = PartTraits.trait_by_id(replaces)["name"]
		_body.add_child(_line_label(REPLACES_TEXT % old_name, Color.WHITE))
	if not effects["opens"].is_empty():
		var opens := OPENS_LANDS_TEXT % ", ".join(effects["opens"])
		_body.add_child(_line_label(opens, RISE_COLOR))
	if not effects["closes"].is_empty():
		var closes := CLOSES_LANDS_TEXT % ", ".join(effects["closes"])
		_body.add_child(_line_label(closes, FALL_COLOR))
	var next: Array[String] = effects["next"]
	if not next.is_empty():
		_body.add_child(_line_label(OPENS_NEXT_TEXT, Color.WHITE))
		for line: String in next:
			_body.add_child(_does_row(_does_line(Glyph.LEADS, line)))
	_evolve_button.text = GROW_TEXT
	_cost = game.three.cost(id, look["part"])
	_cost_color = FALL_COLOR if game.evolution_points < _cost else COST_TEXT_COLOR
	(_evolve_button.get_node("CostGem") as Control).queue_redraw()
	_gem.queue_redraw()


## An answer or the Spark, as the old screen shows them, with the Evolve button.
func show_three(game: RefCounted, look: Dictionary) -> void:
	_evolve_button.text = EVOLVE_TEXT
	super(game, look)


## Why the trait is open, from the "why" of PartGrowth.choices(): "Grows from Fins",
## "Because it has a Gas Belly", "Open to every animal" or "Because of its coil body".
static func why_text(why: Dictionary, growth: RefCounted) -> String:
	var from_name: String = PartTraits.trait_by_id(why.get("id", "")).get("name", "")
	match why["kind"]:
		PartGrowth.GROWS_FROM:
			return GROWS_FROM_TEXT % from_name
		PartGrowth.BRIDGE:
			return BRIDGE_TEXT % with_article(from_name)
		PartGrowth.PLAN:
			return PLAN_TEXT % growth.body_plan()
	return EVERYONE_TEXT


## "a Gas Belly", "an Ink Sac", and a name that ends in s as it is: "Fins".
static func with_article(trait_name: String) -> String:
	if trait_name.ends_with("s") and not trait_name.ends_with("ss"):
		return trait_name
	if VOWELS.contains(trait_name.left(1)):
		return "an " + trait_name
	return "a " + trait_name


## What growing the trait on the part would change, worked out once on a copy that
## ThreeTreeGame.try_with() throws away: "chips" for the stats of the group in biome now
## and after, with a replaced trait taken off; the names of the lands it "opens" and
## "closes"; and "next", a line per tree of the traits it opens.
static func effects_of(
	game: RefCounted, trait_id: String, biome: String, part: String
) -> Dictionary:
	var before := _measure(game, biome)
	var after: Dictionary = ThreeTreeGame.try_with(
		game.three, trait_id, biome, _measure.bind(game, biome), part
	)
	var chips: Array[Dictionary] = []
	for stat: Dictionary in TraitStats.all():
		var now := int(before["stats"].get(stat["id"], 0))
		var then := int(after["stats"].get(stat["id"], 0))
		if now != then:
			chips.append({"id": stat["id"], "name": stat["name"], "now": now, "after": then})
	var opens: Array[String] = []
	var closes: Array[String] = []
	for land: String in before["lands"]:
		if after["lands"][land] and not before["lands"][land]:
			opens.append(game.biome_name(land))
		elif before["lands"][land] and not after["lands"][land]:
			closes.append(game.biome_name(land))
	var next: Array[String] = []
	for tree: String in PartTraits.trees():
		var names: Array[String] = []
		for found_name: String in after["choices"][tree]:
			if not before["choices"][tree].has(found_name) and not names.has(found_name):
				names.append(found_name)
		if not names.is_empty():
			next.append(NEXT_TREE_TEXT % [TREE_NAMES[tree], next_names(names)])
	return {"chips": chips, "opens": opens, "closes": closes, "next": next}


## Up to NEXT_SHOWN names, and "and N more" for the rest.
static func next_names(names: Array[String]) -> String:
	var shown := ", ".join(names.slice(0, NEXT_SHOWN))
	if names.size() <= NEXT_SHOWN:
		return shown
	return MORE_TEXT % [shown, names.size() - NEXT_SHOWN]


## The group's stats in biome, whether the species gets into and lives in each land, and the
## names of the traits each tree can grow.
static func _measure(game: RefCounted, biome: String) -> Dictionary:
	var three: RefCounted = game.three
	var lands := {}
	for land: Dictionary in ThreeTrees.lands():
		var land_id: String = land["biome"]
		lands[land_id] = three.reaches(game, land_id) and three.lives_in(game, land_id)
	var choices := {}
	for tree: String in PartTraits.trees():
		var names: Array[String] = []
		for choice: Dictionary in three.growth.choices(tree):
			names.append(choice["name"])
		choices[tree] = names
	return {"stats": three.group_stats(game, biome).duplicate(), "lands": lands, "choices": choices}
