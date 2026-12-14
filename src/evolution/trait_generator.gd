## Makes the traits of a skill tree from a seed, a planet and the biomes on its map, each
## from a part, a material and an effect, with the words in data/trait_words.json. A branch
## is three traits, tier 1 to 3, of one part and one material. Tier 1 takes a material this
## planet has; each higher tier keeps its parent's material and adds one effect to the
## parent's. A material can belong to a life chemistry: it then grows only in a species of
## that chemistry, and its branches come first. The first branches each open one biome of
## the map at tier 1, so every biome has a way in, with a part that biome lists in
## data/biomes.json. A few branches fork at the top into two tier 3 traits that exclude
## each other: the "or" pairs of the tree.
##
## The entries have the shape of data/traits.json, plus "material", "part" and the effects:
## "opens" (biome ids, as "opened_by" in data/biomes.json), "protects" (predator kind ids,
## as "protected_by" in data/predators.json) and "ep" (evolution points each turn).
## game_state.gd reads these effects. "stats" holds the trait's own stat changes, which
## trait_stats.gd works out from the part and the material. "requires" is the material's
## condition, the chemistry included, so the trait raises fit where the material is found.
##
##   var traits := TraitGenerator.generate(world_seed, planet, "iron", ["plains"], 49)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")

const WORDS_PATH := "res://data/trait_words.json"
const ROOT_ID := "seed_of_life"
## The highest tier of evolution; above it stands only the Spark of Mind.
const TOP_TIER := 5
## The tier a generated branch ends at, below TOP_TIER until the generator makes all five.
const BRANCH_TOP := 3
const KINDS: Array[String] = ["body", "sense", "metabolism"]
const OPENS := "opens"
const PROTECTS := "protects"
const EP := "ep"
## The effect each kind reaches for first, then the next ones in turn.
const EFFECT_ORDER := {
	"body": [OPENS, PROTECTS, EP],
	"sense": [PROTECTS, OPENS, EP],
	"metabolism": [EP, OPENS, PROTECTS],
}
const EP_PER_STEP := 1
## How many branches fork at the top when the count allows it. Each fork is one "or" pair.
const FORKS := 4
## The index in a part's "names" of the second tier 3 trait of a fork: after the names of
## the five tiers that a part can reach.
const FORK_FORM := 5
## A part marked so in data/trait_words.json is written but not yet in play: the tree never
## draws it, so adding words does not change the games that a seed gives.
const DRAFT := "draft"
const FORK_SUFFIX := "fork"

## The shipped data, loaded once: a tree is built for every new game and every rival check.
static var _words: Dictionary
static var _predators: Array
static var _biome_names := {}
static var _predator_names := {}
## Each biome id's "parts" from data/biomes.json, and each part by id with its "kind" added.
static var _biome_parts := {}
static var _parts_by_id := {}

var _rng: SeedRng
var _dials: Dictionary
var _materials: Array
var _map_biomes: Array
var _used_pairs := {}


## trait_count traits, tier 1 after the seed of life: as many whole branches as fit beside
## FORKS forks, the first ones opening the biomes of map_biomes in order, then a fork on
## the first branches until the count is reached. Fewer when the planet's materials and
## the parts run out of new pairs.
static func generate(
	world_seed: int, planet: Planet, chemistry_id: String, map_biomes: Array, trait_count: int
) -> Array[Dictionary]:
	var maker := new()
	maker._start(world_seed, planet, chemistry_id, map_biomes)
	var plans := maker._plans(floori((trait_count - FORKS) / float(BRANCH_TOP)))
	var forks := mini(trait_count - plans.size() * BRANCH_TOP, plans.size())
	var all_steps: Array = plans.map(
		func(plan: Dictionary) -> Array: return maker._effect_steps(plan)
	)
	var forked := _fork_picks(all_steps, forks)
	var traits: Array[Dictionary] = []
	for index: int in plans.size():
		traits.append_array(maker._branch(plans[index], all_steps[index], forked.has(index)))
	return traits


## The indexes of the count branches that fork: first those whose two tier 3 choices
## differ, in order, so an "or" pair is a real choice; twins only when nothing else is left.
static func _fork_picks(all_steps: Array, count: int) -> Array[int]:
	var picks: Array[int] = []
	for twins: bool in [false, true]:
		for index: int in all_steps.size():
			var steps: Array = all_steps[index]
			var same: bool = steps[BRANCH_TOP - 1] == steps[BRANCH_TOP]
			if picks.size() < count and same == twins:
				picks.append(index)
	return picks


func _start(world_seed: int, planet: Planet, chemistry_id: String, map_biomes: Array) -> void:
	_load_data()
	_rng = SeedRng.new(SeedRng.derive(world_seed, "traits"))
	_dials = planet.to_dict()
	_dials[Conditions.CHEMISTRY_DIAL] = chemistry_id
	_map_biomes = map_biomes
	var allowed: Array = _words["materials"].filter(
		func(material: Dictionary) -> bool: return Conditions.meets(_dials, material["when"])
	)
	_shuffle(allowed, _rng)
	# The chemistry's own materials first, so its traits show in every tree that allows them.
	_materials = allowed.filter(is_of_chemistry)
	_materials.append_array(
		allowed.filter(func(material: Dictionary) -> bool: return not is_of_chemistry(material))
	)


## True when material grows only in one life chemistry.
static func is_of_chemistry(material: Dictionary) -> bool:
	return material["when"].has(Conditions.CHEMISTRY_DIAL)


## The noun of the part in data/trait_words.json, such as "swimmer", or "" for an id that
## names no part in play.
static func part_noun(part_id: String) -> String:
	_load_data()
	return _parts_by_id.get(part_id, {}).get("noun", "")


static func _load_data() -> void:
	if not _words.is_empty():
		return
	_words = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
	_predators = PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
	for predator: Dictionary in _predators:
		_predator_names[predator["id"]] = predator["name"]
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		_biome_names[biome["id"]] = str(biome["name"]).to_lower()
		_biome_parts[biome["id"]] = biome["parts"]
	for kind: String in _words["parts"]:
		_words["parts"][kind] = _words["parts"][kind].filter(
			func(part: Dictionary) -> bool: return not part.get(DRAFT, false)
		)
		for part: Dictionary in _words["parts"][kind]:
			part["kind"] = kind
			_parts_by_id[part["id"]] = part


## Up to wanted branch plans, each {"kind", "material", "part", "opened"}: first one that
## opens each map biome, then the kinds in turn with the materials in turn.
func _plans(wanted: int) -> Array[Dictionary]:
	var plans: Array[Dictionary] = []
	for biome: String in _map_biomes:
		if plans.size() < wanted:
			var plan := _opener_plan(biome)
			if not plan.is_empty():
				plans.append(plan)
	var index := 0
	var misses := 0
	while plans.size() < wanted and misses < KINDS.size() * _materials.size():
		var plan := _plan(KINDS[index % KINDS.size()], _materials[index % _materials.size()])
		index += 1
		misses = misses + 1 if plan.is_empty() else 0
		if not plan.is_empty():
			plans.append(plan)
	return plans


## A branch whose tier 1 opens biome: of a part the biome lists in data/biomes.json, and
## of a material found there when the planet has one. Any part of any kind when every
## listed part is used with every material, so the biome still has a way in.
func _opener_plan(biome: String) -> Dictionary:
	var materials := _materials.filter(
		func(material: Dictionary) -> bool: return material["biomes"].has(biome)
	)
	materials.append_array(
		_materials.filter(
			func(material: Dictionary) -> bool: return not material["biomes"].has(biome)
		)
	)
	var listed: Array = _biome_parts[biome].map(
		func(id: String) -> Dictionary: return _parts_by_id[id]
	)
	var fitting := _grown(listed)
	for material: Dictionary in materials:
		var plan := _claim(fitting, material)
		if not plan.is_empty():
			plan["opened"] = [biome]
			return plan
	for material: Dictionary in materials:
		for kind: String in KINDS:
			var plan := _plan(kind, material)
			if not plan.is_empty():
				plan["opened"] = [biome]
				return plan
	return {}


## A plan with an unused part of kind for material, or {} when none is left.
func _plan(kind: String, material: Dictionary) -> Dictionary:
	return _claim(_grown(_words["parts"][kind]), material)


## The parts whose needs the planet meets, shuffled.
func _grown(parts: Array) -> Array:
	var grown := parts.filter(
		func(option: Dictionary) -> bool: return Conditions.meets(_dials, option.get("when", {}))
	)
	_shuffle(grown, _rng)
	return grown


## A plan with the first of parts not used yet with material, or {} when none is left.
func _claim(parts: Array, material: Dictionary) -> Dictionary:
	for part: Dictionary in parts:
		var pair := "%s_%s" % [material["id"], part["id"]]
		if not _used_pairs.has(pair):
			_used_pairs[pair] = true
			return {"kind": part["kind"], "material": material, "part": part, "opened": []}
	return {}


## The BRANCH_TOP traits of the plan, and with forked a second tier 3 trait that takes the
## next effect of steps in place of the last one. The two tier 3 traits exclude each other.
func _branch(plan: Dictionary, steps: Array[Dictionary], forked: bool) -> Array[Dictionary]:
	var traits: Array[Dictionary] = []
	var parent := {"id": ROOT_ID}
	for tier: int in range(1, BRANCH_TOP + 1):
		traits.append(_make_trait(plan, tier, tier - 1, steps.slice(0, tier), parent))
		parent = traits[-1]
	if forked:
		var fork_steps := steps.slice(0, BRANCH_TOP - 1)
		fork_steps.append(steps[BRANCH_TOP])
		var fork := _make_trait(plan, BRANCH_TOP, FORK_FORM, fork_steps, traits[-2])
		traits[-1]["excludes"] = [fork["id"]]
		fork["excludes"] = [traits[-1]["id"]]
		traits.append(fork)
	return traits


## BRANCH_TOP + 1 effects, each {"opens": id}, {"protects": id} or {"ep": n}: the plan's
## opened biomes first, then the kind's effect types in turn. A branch opens only lands of
## its material that list its part. A type with nothing left on this map is skipped; EP
## never runs out.
func _effect_steps(plan: Dictionary) -> Array[Dictionary]:
	var material: Dictionary = plan["material"]
	var opened: Array = plan["opened"]
	var part_id: String = plan["part"]["id"]
	var lands: Array = material["biomes"].filter(
		func(id: String) -> bool:
			return _map_biomes.has(id) and not opened.has(id) and _biome_parts[id].has(part_id)
	)
	var around: Array = lands + opened
	var hunters: Array = _predators.filter(
		func(predator: Dictionary) -> bool:
			return predator["biomes"].any(func(id: String) -> bool: return around.has(id))
	)
	var candidates := {
		OPENS: lands.duplicate(),
		PROTECTS: hunters.map(func(predator: Dictionary) -> String: return predator["id"]),
		EP: [],
	}
	_shuffle(candidates[OPENS], _rng)
	_shuffle(candidates[PROTECTS], _rng)
	var steps: Array[Dictionary] = []
	for biome: String in opened:
		steps.append({OPENS: biome})
	while steps.size() <= BRANCH_TOP:
		for effect: String in EFFECT_ORDER[plan["kind"]]:
			if steps.size() > BRANCH_TOP:
				break
			if effect == EP:
				steps.append({EP: EP_PER_STEP})
			elif not candidates[effect].is_empty():
				steps.append({effect: candidates[effect].pop_front()})
	return steps


## form is the index of the name in the part's and the material's "names": tier - 1, or
## FORK_FORM for the second tier 3 trait of a fork. parent is the trait before it in the
## branch, or only {"id": ROOT_ID} at tier 1; the trait softens the parent's falls.
func _make_trait(
	plan: Dictionary, tier: int, form: int, steps: Array[Dictionary], parent: Dictionary
) -> Dictionary:
	var material: Dictionary = plan["material"]
	var part: Dictionary = plan["part"]
	var suffix := FORK_SUFFIX if form == FORK_FORM else str(tier)
	var entry := {
		"id": "%s_%s_%s" % [material["id"], part["id"], suffix],
		"name": "%s %s" % [material["names"][tier - 1], part["names"][form]],
		"kind": plan["kind"],
		"tier": tier,
		"after": [parent["id"]],
		"requires": _requires(material, part),
		"material": material["id"],
		"part": part["id"],
		OPENS: [],
		PROTECTS: [],
		EP: 0,
		TraitStats.FIELD:
		TraitStats.softened(
			TraitStats.changes(part, material, tier), parent.get(TraitStats.FIELD, {})
		),
	}
	for step: Dictionary in steps:
		if step.has(EP):
			entry[EP] += step[EP]
		else:
			var effect: String = step.keys()[0]
			entry[effect].append(step[effect])
	if tier == BRANCH_TOP:
		_add_needed_region(entry, steps.slice(0, BRANCH_TOP - 1))
	entry["description"] = _description(entry, part, material)
	return entry


## A tier 3 trait needs the land that its tier 2 parent opened, from parent_steps, if any.
static func _add_needed_region(entry: Dictionary, parent_steps: Array[Dictionary]) -> void:
	var lands: Array = []
	for step: Dictionary in parent_steps:
		if step.has(OPENS):
			lands.append(step[OPENS])
	if not lands.is_empty():
		entry["needs_region"] = lands


func _description(entry: Dictionary, part: Dictionary, material: Dictionary) -> String:
	var effects: Dictionary = _words["effects"]
	var phrases: Array[String] = []
	# One phrase per effect type, so two lands read "reach the caves and the plains".
	if not entry[OPENS].is_empty():
		var lands := _named(entry[OPENS], _biome_names, effects["land"], "biome")
		phrases.append(effects[OPENS].format({"lands": _join(lands)}))
	if not entry[PROTECTS].is_empty():
		var hunters := _named(entry[PROTECTS], _predator_names, effects["hunter"], "predator")
		phrases.append(effects[PROTECTS].format({"hunters": _join(hunters)}))
	if entry[EP] > 0:
		phrases.append(effects[EP])
	var tier := int(entry["tier"])
	var pattern: String = _rng.pick(_words["descriptions"][tier - 1])
	return pattern.format(
		{"look": part["looks"][tier - 1], "touch": material["touch"], "effects": _join(phrases)}
	)


## The material's condition and the part's own, such as light for eyes. A dial both name
## keeps both bounds; the planet met both, so they never contradict.
static func _requires(material: Dictionary, part: Dictionary) -> Dictionary:
	var requires: Dictionary = material["when"].duplicate(true)
	var needs: Dictionary = part.get("when", {})
	for dial: String in needs:
		if requires.has(dial):
			requires[dial].merge(needs[dial])
		else:
			requires[dial] = needs[dial].duplicate(true)
	return requires


## Each id's name from names, put into pattern at its slot, such as "the {biome}".
static func _named(ids: Array, names: Dictionary, pattern: String, slot: String) -> Array[String]:
	var named: Array[String] = []
	for id: String in ids:
		named.append(pattern.format({slot: names.get(id, id)}))
	return named


## "a", "a and b", "a, b and c". When a phrase has its own "and", a comma marks where the
## last phrase starts: "reach the caves and the plains, and fend off the Cave Lurker".
static func _join(phrases: Array[String]) -> String:
	if phrases.size() == 1:
		return phrases[0]
	var inner := phrases.any(func(phrase: String) -> bool: return phrase.contains(" and "))
	var last := ", and " if inner else " and "
	return ", ".join(phrases.slice(0, -1)) + last + phrases[-1]


## Fisher–Yates through the seeded stream, since Array.shuffle() uses the global random.
static func _shuffle(items: Array, rng: SeedRng) -> void:
	for index: int in range(items.size() - 1, 0, -1):
		var other := rng.next_int(index + 1)
		var held: Variant = items[index]
		items[index] = items[other]
		items[other] = held
