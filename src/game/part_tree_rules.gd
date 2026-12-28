## The plain rules of the part-tree screen, src/game/part_tree_screen.gd, apart from its
## nodes so tests reach them headless: where the tags stand, why an empty part has no card,
## what a group wants, what glows gold and the way when nothing does.
##
##   var placed := PartTreeRules.layout("walker", "body", Vector2(672, 420))
extends RefCounted

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")

const TREE_IDS: Array[String] = ["body", "senses", "metabolism"]
const PLANS: Array[String] = ["walker", "coil", "star", "bell"]
const TAG_SIZE := Vector2(184, 88)
const TAGS_PER_SIDE := 3

const NO_FOOD_TEXT := "First choose what it eats."
const NO_GUT_TEXT := "First it needs a food and a gut."
const FULL_TEXT := "This part is fully grown."
const NOTHING_TEXT := "Nothing grows here now. Another part may open it."

## Where each part's line meets the creature, as a share of the animal box, plan by plan.
## The tags stand at the sides; the line runs from the tag to this point.
const POINTS := {
	"walker":
	{
		"front": Vector2(0.36, 0.72),
		"back": Vector2(0.64, 0.74),
		"skin": Vector2(0.5, 0.5),
		"head": Vector2(0.38, 0.3),
		"tail": Vector2(0.7, 0.48),
		"breath": Vector2(0.44, 0.42),
		"eyes": Vector2(0.4, 0.28),
		"ears": Vector2(0.6, 0.26),
		"nose": Vector2(0.44, 0.38),
		"feelers": Vector2(0.56, 0.22),
		"voice": Vector2(0.58, 0.42),
		"food": Vector2(0.42, 0.4),
		"gut": Vector2(0.52, 0.56),
		"energy": Vector2(0.6, 0.5),
	},
	"coil":
	{
		"front": Vector2(0.4, 0.62),
		"back": Vector2(0.62, 0.7),
		"skin": Vector2(0.5, 0.52),
		"head": Vector2(0.42, 0.26),
		"tail": Vector2(0.66, 0.78),
		"breath": Vector2(0.46, 0.38),
		"eyes": Vector2(0.42, 0.24),
		"ears": Vector2(0.58, 0.24),
		"nose": Vector2(0.46, 0.32),
		"feelers": Vector2(0.54, 0.18),
		"voice": Vector2(0.56, 0.36),
		"food": Vector2(0.44, 0.34),
		"gut": Vector2(0.52, 0.56),
		"energy": Vector2(0.58, 0.48),
	},
	"star":
	{
		"front": Vector2(0.34, 0.4),
		"back": Vector2(0.66, 0.6),
		"skin": Vector2(0.5, 0.5),
		"head": Vector2(0.5, 0.24),
		"tail": Vector2(0.5, 0.8),
		"breath": Vector2(0.44, 0.56),
		"eyes": Vector2(0.42, 0.34),
		"ears": Vector2(0.62, 0.36),
		"nose": Vector2(0.46, 0.46),
		"feelers": Vector2(0.56, 0.24),
		"voice": Vector2(0.58, 0.54),
		"food": Vector2(0.46, 0.44),
		"gut": Vector2(0.5, 0.56),
		"energy": Vector2(0.56, 0.5),
	},
	"bell":
	{
		"front": Vector2(0.4, 0.76),
		"back": Vector2(0.6, 0.8),
		"skin": Vector2(0.5, 0.4),
		"head": Vector2(0.5, 0.22),
		"tail": Vector2(0.54, 0.86),
		"breath": Vector2(0.44, 0.5),
		"eyes": Vector2(0.42, 0.3),
		"ears": Vector2(0.6, 0.3),
		"nose": Vector2(0.46, 0.4),
		"feelers": Vector2(0.54, 0.16),
		"voice": Vector2(0.58, 0.46),
		"food": Vector2(0.44, 0.46),
		"gut": Vector2(0.5, 0.56),
		"energy": Vector2(0.58, 0.52),
	},
}


## Where each tag of the tree stands in an animal box of box_size, and where its line meets
## the creature: part id to {"rect": Rect2, "point": Vector2}. The parts left of the middle
## stand on the left, up to TAGS_PER_SIDE a side, each side spread from top to bottom in the
## order of their points, so no tag covers another.
static func layout(plan: String, tree_id: String, box_size: Vector2) -> Dictionary:
	var points: Dictionary = POINTS.get(plan, POINTS[PLANS[0]])
	var parts: Array[String] = PartTraits.parts_of(tree_id).duplicate()
	parts.sort_custom(func(a: String, b: String) -> bool: return points[a].x < points[b].x)
	var left_count := mini(ceili(parts.size() / 2.0), TAGS_PER_SIDE)
	var sides: Array[Array] = [parts.slice(0, left_count), parts.slice(left_count)]
	var placed := {}
	for side: int in sides.size():
		var on_side: Array = sides[side]
		on_side.sort_custom(func(a: String, b: String) -> bool: return points[a].y < points[b].y)
		var x := 0.0 if side == 0 else box_size.x - TAG_SIZE.x
		var room := box_size.y - TAG_SIZE.y
		for at: int in on_side.size():
			var y := room / 2.0
			if on_side.size() > 1:
				y = room * at / (on_side.size() - 1)
			var part: String = on_side[at]
			placed[part] = {
				"rect": Rect2(Vector2(x, y), TAG_SIZE),
				"point": (points[part] as Vector2) * box_size,
			}
	return placed


## Why a part shows no card, in the order of "Empty parts" in research/concept.md: no food
## yet for a gut, no food and gut yet for an energy, a part that is full, or another part
## that has to grow first.
static func empty_text(growth: RefCounted, part: String) -> String:
	var held_on := {}
	for id: String in growth.held():
		held_on[growth.part_of(id)] = true
	if part == PartGrowth.GUT and not held_on.has(PartGrowth.FOOD):
		return NO_FOOD_TEXT
	if (
		part == PartGrowth.ENERGY
		and not (held_on.has(PartGrowth.FOOD) and held_on.has(PartGrowth.GUT))
	):
		return NO_GUT_TEXT
	if growth.is_full(part):
		return FULL_TEXT
	return NOTHING_TEXT


## The abilities the group in biome is missing: one of what its land asks to live there,
## when the traits do not give it yet. Empty at home and where it lives by its traits.
static func wanted_abilities(game: RefCounted, biome: String) -> Array[String]:
	var wanted: Array[String] = []
	if biome == "" or biome == game.region_map.regions[game.start_region]["biome"]:
		return wanted
	var needs: Array = ThreeTrees.land(biome).get("live", [])
	if game.three.growth.abilities(biome).any(needs.has):
		return wanted
	wanted.assign(needs)
	return wanted


## What glows gold for the wanted abilities: "ids", each trait that can grow now and gives
## one, to its tree; and "way", when none does, the traits to grow until one does, from
## way_to(), else empty.
static func gold_of(growth: RefCounted, wanted: Array[String], biome: String) -> Dictionary:
	var ids := {}
	var way: Array[String] = []
	if wanted.is_empty():
		return {"ids": ids, "way": way}
	for tree_id: String in TREE_IDS:
		for choice: Dictionary in growth.choices(tree_id):
			var gives := (choice["abilities"] as Array).any(wanted.has)
			if gives and not PartTraits.is_useless_in(choice["id"], biome):
				ids[choice["id"]] = tree_id
	if ids.is_empty():
		way = growth.way_to(wanted)
	return {"ids": ids, "way": way}


## The ability a need of the Spark asks for, or "" for a need that is no ability.
static func ability_of_need(text: String) -> String:
	match text:
		PartGrowth.HOLD_TEXT:
			return PartGrowth.HOLD
		PartGrowth.LATE_SENSE_TEXT:
			return PartGrowth.LATE_SENSE
		PartGrowth.LATE_ENERGY_TEXT:
			return PartGrowth.LATE_ENERGY
	return ""
