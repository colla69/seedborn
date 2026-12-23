## What the species looks like, as plain data: its body plan and drop, what floats in the
## drop, its proportions and one part for each trait. The seed draws the plan and the
## proportions, the traits give the parts. CreaturePainter draws it.
##
##   var form := CreatureForm.of(game.world_seed, game.planet, game.species_traits())
##   if form.is_drop: ...
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const PLANS: Array[String] = ["walker", "coil", "star", "bell"]
## The drop each plan grows from.
const DROPS := {"walker": "round", "coil": "long", "star": "lobed", "bell": "floating"}
const CONTENTS: Array[String] = ["beads", "rings", "sparks", "threads"]
const EYES: Array[String] = ["one_big", "pair", "many_small"]
## Thickness and length, in whole percent.
const PROPORTION_MIN := 80
const PROPORTION_MAX := 120
## The trait kind that turns the drop into its plan.
const BODY_KIND := "body"
## Traits that are no part of the body.
const LEFT_OUT: Array[String] = ["seed_of_life", TraitCatalog.SPARK_ID]
## Trait id → {"part", "material"} for the handwritten traits of data/traits.json, which
## have neither.
const LOOKS_PATH := "res://data/creature_looks.json"
const NORMAL_SIZE := 100

static var _looks: Variant = null

var plan: String
var drop: String
var contents: String
var thickness: int
var length: int
var eyes: String
var is_drop: bool
## How large the creature grows, in whole percent: the largest "size" in
## data/creature_looks.json among its traits.
var size_percent := NORMAL_SIZE
## One entry per trait, in unlock order: id, kind, tier, part, material, fusion and after,
## the ids of its parents. A part or a material nobody knows is "".
var parts: Array[Dictionary] = []
## The planet the drop takes its colours from.
var planet: RefCounted


## The form of game's species now: its seed, its planet and its active traits.
static func of_game(game: RefCounted) -> RefCounted:
	return of(game.world_seed, game.planet, game.species_traits())


## The form of the species of world_seed that holds traits: tree entries as
## GameState.species_traits() returns them, the active traits in unlock order.
static func of(world_seed: int, planet_value: RefCounted, traits: Array) -> RefCounted:
	var form := new()
	form.planet = planet_value
	# Every value is drawn, in this order, also when it is not used, so a later draw
	# never shifts an earlier one.
	var rng := SeedRng.new(SeedRng.derive(world_seed, "creature"))
	form.plan = rng.pick(PLANS)
	form.contents = rng.pick(CONTENTS)
	form.thickness = rng.next_range(PROPORTION_MIN, PROPORTION_MAX)
	form.length = rng.next_range(PROPORTION_MIN, PROPORTION_MAX)
	form.eyes = rng.pick(EYES)
	form.drop = DROPS[form.plan]
	form.parts = _parts_of(traits)
	for entry: Dictionary in traits:
		var look: Dictionary = looks().get(entry["id"], {})
		form.size_percent = maxi(form.size_percent, int(look.get("size", NORMAL_SIZE)))
	form.is_drop = not form.parts.any(
		func(part: Dictionary) -> bool: return part["kind"] == BODY_KIND
	)
	return form


## A copy of this form on another plan, as a drop or as the body: the screenshot shows
## every step with it.
func on_plan(plan_value: String, drop_value: bool) -> RefCounted:
	var copy := new()
	copy.plan = plan_value
	copy.drop = DROPS[plan_value]
	copy.contents = contents
	copy.thickness = thickness
	copy.length = length
	copy.eyes = eyes
	copy.parts = parts.duplicate(true)
	copy.planet = planet
	copy.is_drop = drop_value
	copy.size_percent = size_percent
	return copy


## The material of the skin: the Body part with the highest tier, the last unlocked at a
## tie; "" with none.
func skin_material() -> String:
	var best: Dictionary = {}
	for part: Dictionary in parts:
		if part["kind"] == BODY_KIND and (best.is_empty() or part["tier"] >= best["tier"]):
			best = part
	return best.get("material", "")


static func _parts_of(traits: Array) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in traits:
		if LEFT_OUT.has(entry["id"]):
			continue
		var look: Dictionary = looks().get(entry["id"], {})
		(
			found
			. append(
				{
					"id": entry["id"],
					"kind": entry["kind"],
					"tier": int(entry["tier"]),
					"part": entry.get("part", look.get("part", "")),
					"material": entry.get("material", look.get("material", "")),
					"outside": look.get("outside", ""),
					"fusion": bool(entry.get(TraitCatalog.FUSION, false)),
					"after": (entry.get("after", []) as Array).duplicate(),
				}
			)
		)
	return found


static func looks() -> Dictionary:
	if _looks == null:
		_looks = JSON.parse_string(FileAccess.get_file_as_string(LOOKS_PATH))
	return _looks
