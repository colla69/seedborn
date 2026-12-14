## Makes the traits of a skill tree from a seed, a planet and the biomes on its map: five
## tiers of forms, each trait a part with a material and its effects, in the words of
## data/trait_words.json. "Evolution changes form" in research/concept.md.
##
## Tier 1 opens every biome of the map, with a part that biome lists in data/biomes.json,
## and covers the three kinds. A material can belong to a life chemistry: it then grows only
## in a species of that chemistry, and comes first. Each higher tier spreads its traits over
## the traits of the tier below, so every trait of tiers 1 to 4 has a child and at least half
## have two or more: a choice at every step. A child keeps its parent's material, changes
## the part, and adds one effect to its parent's:
## - a reshape turns the parent's part into one of its "becomes", and costs no upkeep;
## - a grow adds a part of the parent's kind, or now and then of another kind;
## - a fusion at tier 4 or 5 joins two parents of different kinds whose parts match one of
##   the "fusions".
## A part appears at most MOST_USES times in a tree and never twice on one line. A child can
## have more than one parent, any of which unlocks it, so the tree is a web. Two traits whose
## parts are "opposite" exclude each other, unless one leads to the other.
##
## The entries have the shape of data/traits.json, plus "material", "part" (a fusion's id for
## a fusion) and the effects: "opens" (biome ids, as "opened_by" in data/biomes.json),
## "protects" (predator kind ids, as "protected_by" in data/predators.json) and "ep" (evolution
## points each turn). game_state.gd reads these effects. "stats" holds the trait's own stat
## changes, which trait_stats.gd works out from the part and the material. "requires" is the
## material's condition, the chemistry included, so the trait raises fit where it is found.
##
##   var traits := TraitGenerator.generate(seed, planet, "iron", ["plains"], {1: 12, 2: 24})
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")
const TraitStats := preload("res://src/evolution/trait_stats.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const WORDS_PATH := "res://data/trait_words.json"
const ROOT_ID := "seed_of_life"
## The highest tier of evolution; above it stands only the Spark of Mind.
const TOP_TIER := 5
const KINDS: Array[String] = ["body", "sense", "metabolism"]
const OPENS := "opens"
const PROTECTS := "protects"
const EP := "ep"
## The effect each kind reaches for first, then the next ones in turn, one tier further on
## for each tier.
const EFFECT_ORDER := {
	"body": [OPENS, PROTECTS, EP],
	"sense": [PROTECTS, OPENS, EP],
	"metabolism": [EP, OPENS, PROTECTS],
}
const EP_PER_STEP := 1
## The least number of pairs of traits that exclude each other because their parts are
## opposites. Parts are picked for that purpose while a tree has fewer.
const OPPOSITES := 4
## The fusions wanted at each tier, when the tier below holds parents that match them.
const FUSIONS := {4: 6, 5: 2}
## The tier of a fusion's first name and look; its second is the tier above.
const FUSION_TIER := 4
const FUSION_UPKEEP := 2
## How many times a part can appear in one tree.
const MOST_USES := 2
## One child in RESHAPE_ONE_IN is a reshape, when its parent's part becomes one that fits.
const RESHAPE_ONE_IN := 3
## One grow child in OTHER_KIND_ONE_IN takes a part of another kind than its parent's.
const OTHER_KIND_ONE_IN := 4
## From this tier up, a trait needs a region of a land that its parents opened.
const NEEDS_REGION_FROM := 3
## The metabolism parts that each are a way of life, offered first at tier 1.
const WAYS_OF_LIFE: Array[String] = [
	"vent_gills", "sun_skin", "hunter_stomach", "scavenger_stomach"
]

## The shipped data, loaded once: a tree is built for every new game and every rival check.
static var _words: Dictionary
static var _predators: Array
static var _biome_names := {}
static var _predator_names := {}
## Each biome id's "parts" from data/biomes.json, and each part by id with its "kind" added.
static var _biome_parts := {}
static var _parts_by_id := {}
static var _all_parts: Array = []

## Parts, materials, effects and descriptions.
var _rng: SeedRng
## Which parent each child grows from, and the extra parents of a child.
var _spread: SeedRng
## Whether a child is a reshape, and the kind of a grow child.
var _steps: SeedRng
## Which fusions grow.
var _fusing: SeedRng
var _dials: Dictionary
var _materials: Array
var _map_biomes: Array
var _traits: Array[Dictionary] = []
var _by_tier := {}
## Each trait's id → {"part", "material", "parts": the part ids on its lines,
## "ancestors": the ids it grows from, all the way down}.
var _forms := {}
## Each trait's id → the ids of its children.
var _children := {}
var _uses := {}
var _material_uses := {}
var _used_fusions := {}
var _pairs := 0


## The traits of a tree with sizes[tier] traits at each tier from 1 to TOP_TIER, tier 1 after
## the seed of life. Fewer at a tier when the planet's parts run out.
static func generate(
	world_seed: int, planet: Planet, chemistry_id: String, map_biomes: Array, sizes: Dictionary
) -> Array[Dictionary]:
	var maker := new()
	maker._start(world_seed, planet, chemistry_id, map_biomes)
	maker._grow_tier_one(int(sizes.get(1, 0)))
	for tier: int in range(2, TOP_TIER + 1):
		maker._grow_tier(tier, int(sizes.get(tier, 0)))
	maker._exclude_opposites()
	return maker._traits


func _start(world_seed: int, planet: Planet, chemistry_id: String, map_biomes: Array) -> void:
	_load_data()
	_rng = SeedRng.new(SeedRng.derive(world_seed, "traits"))
	_spread = SeedRng.new(SeedRng.derive(world_seed, "trait_children"))
	_steps = SeedRng.new(SeedRng.derive(world_seed, "trait_steps"))
	_fusing = SeedRng.new(SeedRng.derive(world_seed, "trait_fusions"))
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
		for part: Dictionary in _words["parts"][kind]:
			part["kind"] = kind
			_parts_by_id[part["id"]] = part
			_all_parts.append(part)


## First an opener for each biome of the map, then the kinds in turn, a missing kind first.
func _grow_tier_one(wanted: int) -> void:
	for biome: String in _map_biomes:
		if _tier(1).size() < wanted:
			_add_opener(biome)
	var turn := 0
	while _tier(1).size() < wanted and turn < wanted * KINDS.size():
		var missing := KINDS.filter(func(kind: String) -> bool: return not _has_kind(1, kind))
		var kind: String = missing[0] if not missing.is_empty() else KINDS[turn % KINDS.size()]
		turn += 1
		var part := _best(_free_parts(_words["parts"][kind], {}, []), _way_of_life_first)
		if not part.is_empty():
			_add_trait(1, part, _least_used(_materials), [], TraitCatalog.GROW, {})


## A tier 1 trait that opens biome: of a part the biome lists, a kind tier 1 lacks first, and
## of a material found there when the planet has one. A listed part is used a third time
## rather than leave the biome without a way in.
func _add_opener(biome: String) -> void:
	var listed: Array = _biome_parts[biome].map(
		func(id: String) -> Dictionary: return _parts_by_id[id]
	)
	var parts := _free_parts(listed, {}, [])
	if parts.is_empty():
		parts = listed.filter(_grows_here)
	var part := _best(
		parts,
		func(option: Dictionary) -> int:
			return (0 if _has_kind(1, option["kind"]) else -MOST_USES) + _uses.get(option["id"], 0)
	)
	if part.is_empty():
		return
	var found := _materials.filter(
		func(material: Dictionary) -> bool: return material["biomes"].has(biome)
	)
	var material := _least_used(found if not found.is_empty() else _materials)
	_add_trait(1, part, material, [], TraitCatalog.GROW, {OPENS: biome})


## Fusions first, then a child for each parent with the fewest children, until the tier
## holds wanted traits; then extra parents, so every trait below has a child and at least
## half have two.
func _grow_tier(tier: int, wanted: int) -> void:
	var parents: Array = _tier(tier - 1)
	if parents.is_empty() or wanted <= 0:
		return
	var made := _add_fusions(tier, mini(FUSIONS.get(tier, 0), wanted), parents)
	var open: Array = parents.duplicate()
	while made < wanted and not open.is_empty():
		var parent := _fewest_children(open)
		if _add_child(parent, tier):
			made += 1
		else:
			open.erase(parent)
	_link_parents(tier, parents)


## Up to count fusions at tier, each of a "fusions" entry whose two groups match the parts
## of two parents of different kinds. Returns how many grew.
func _add_fusions(tier: int, count: int, parents: Array) -> int:
	var matches: Array = []
	for recipe: Dictionary in _words["fusions"]:
		for first: Dictionary in parents:
			if not recipe["from"][0].has(first["part"]):
				continue
			for second: Dictionary in parents:
				if recipe["from"][1].has(second["part"]) and first["kind"] != second["kind"]:
					matches.append([recipe, first, second])
	var made := 0
	while made < count and not matches.is_empty():
		var picked: Array = matches.pop_at(_fusing.next_int(matches.size()))
		var recipe: Dictionary = picked[0]
		if _used_fusions.has(recipe["id"]):
			continue
		_used_fusions[recipe["id"]] = true
		var first: Dictionary = picked[1]
		_add_trait(
			tier, recipe, _forms[first["id"]]["material"], picked.slice(1), TraitCatalog.GROW, {}
		)
		made += 1
	return made


## A child of parent at tier: a reshape now and then, else a grow. While the tree has fewer
## than OPPOSITES opposite pairs, a grow child takes a part that makes one when it can.
## False when no part fits.
func _add_child(parent: Dictionary, tier: int) -> bool:
	var form: Dictionary = _forms[parent["id"]]
	var line: Dictionary = form["parts"]
	var siblings: Array = _children[parent["id"]].map(
		func(id: String) -> String: return _forms[id]["part"]["id"]
	)
	var material: Dictionary = form["material"]
	var becomes: Array = form["part"].get("becomes", [])
	if _steps.next_int(RESHAPE_ONE_IN) == 0 and not becomes.is_empty():
		var shapes := _free_parts(
			becomes.map(func(id: String) -> Dictionary: return _parts_by_id[id]), line, siblings
		)
		if not shapes.is_empty():
			_add_trait(tier, _best(shapes, _least_used_part), material, [parent], "reshape", {})
			return true
	var kind: String = parent["kind"]
	if _steps.next_int(OTHER_KIND_ONE_IN) == 0:
		var others := KINDS.filter(func(other: String) -> bool: return other != kind)
		kind = others[_steps.next_int(others.size())]
	var parts := _free_parts(_words["parts"][kind], line, siblings)
	var anywhere := _free_parts(_all_parts, line, siblings)
	if _pairs < OPPOSITES:
		var ancestors: Dictionary = form["ancestors"].duplicate()
		ancestors[parent["id"]] = true
		var pairing := anywhere.filter(
			func(part: Dictionary) -> bool: return _pairs_with(part, ancestors) > 0
		)
		if not pairing.is_empty():
			parts = pairing
	if parts.is_empty():
		parts = anywhere
	if parts.is_empty():
		return false
	_add_trait(tier, _best(parts, _least_used_part), material, [parent], TraitCatalog.GROW, {})
	return true


## Each trait of the tier below without a child gets one more, and then traits with one
## child get a second, until at least half have two. A grow child of tier gets the parent
## added to its "after" when the parent's lines hold neither its part nor an opposite of it.
## A reshape keeps its one parent: a second would let a species that never held the
## reshaped trait take the reshape as a grow without upkeep.
func _link_parents(tier: int, parents: Array) -> void:
	var children: Array = _tier(tier).filter(
		func(child: Dictionary) -> bool:
			return (
				not child.has(TraitCatalog.FUSION)
				and child.get(TraitCatalog.STEP, "") != TraitCatalog.RESHAPE
			)
	)
	var order: Array = parents.duplicate()
	_shuffle(order, _spread)
	for parent: Dictionary in order:
		if _children[parent["id"]].is_empty():
			_link(parent, children)
	var wanted := ceili(parents.size() / 2.0)
	for parent: Dictionary in order:
		var choices := parents.filter(
			func(entry: Dictionary) -> bool: return _children[entry["id"]].size() > 1
		)
		if choices.size() >= wanted:
			return
		if _children[parent["id"]].size() == 1:
			_link(parent, children)


func _link(parent: Dictionary, children: Array) -> void:
	var line: Dictionary = _forms[parent["id"]]["parts"]
	var siblings: Array = _children[parent["id"]].map(
		func(id: String) -> String: return _forms[id]["part"]["id"]
	)
	var options := children.filter(
		func(child: Dictionary) -> bool:
			var part: Dictionary = _forms[child["id"]]["part"]
			return (
				not child["after"].has(parent["id"])
				and not line.has(part["id"])
				and not siblings.has(part["id"])
				and not part.get("opposite", []).any(func(id: String) -> bool: return line.has(id))
			)
	)
	if options.is_empty():
		return
	var child := _fewest(
		options, func(option: Dictionary) -> int: return option["after"].size(), _spread
	)
	child["after"].append(parent["id"])
	# A land of either parent will do, so the new parent's line is no dead end.
	if child.has("needs_region"):
		for land: String in parent[OPENS]:
			if not child["needs_region"].has(land):
				child["needs_region"].append(land)
	var form: Dictionary = _forms[child["id"]]
	form["parts"].merge(line)
	form["ancestors"].merge(_forms[parent["id"]]["ancestors"])
	form["ancestors"][parent["id"]] = true
	_children[parent["id"]].append(child["id"])


## Every two traits whose parts are opposite exclude each other, unless one leads to the
## other.
func _exclude_opposites() -> void:
	for index: int in _traits.size():
		var first: Dictionary = _traits[index]
		var opposite: Array = _forms[first["id"]]["part"].get("opposite", [])
		for other: int in range(index + 1, _traits.size()):
			var second: Dictionary = _traits[other]
			if opposite.has(second["part"]) and not _related(first["id"], second["id"]):
				first["excludes"] = first.get("excludes", []) + [second["id"]]
				second["excludes"] = second.get("excludes", []) + [first["id"]]


func _related(first: String, second: String) -> bool:
	return _forms[first]["ancestors"].has(second) or _forms[second]["ancestors"].has(first)


## How many traits of the tree, outside ancestors, have a part opposite to part.
func _pairs_with(part: Dictionary, ancestors: Dictionary) -> int:
	var opposite: Array = part.get("opposite", [])
	if opposite.is_empty():
		return 0
	var count := 0
	for entry: Dictionary in _traits:
		if opposite.has(entry["part"]) and not ancestors.has(entry["id"]):
			count += 1
	return count


## The trait of part (or a fusion) and material at tier, after parents, with its parent's
## effects and one more: effect, or else the next one its kind reaches for.
func _add_trait(
	tier: int,
	part: Dictionary,
	material: Dictionary,
	parents: Array,
	step: String,
	effect: Dictionary
) -> Dictionary:
	var is_fusion := part.has("from")
	var first: Dictionary = parents[0] if not parents.is_empty() else {"id": ROOT_ID}
	var kind: String = first["kind"] if is_fusion else part["kind"]
	var form := tier - FUSION_TIER if is_fusion else tier - 1
	var entry := {
		"id": _new_id(material, part, tier),
		"name": "%s %s" % [_material_name(material, tier), part["names"][form]],
		"kind": kind,
		"tier": tier,
		"after": parents.map(func(parent: Dictionary) -> String: return parent["id"]),
		"requires": _requires(material, part),
		"material": material["id"],
		"part": part["id"],
		OPENS: first.get(OPENS, []).duplicate(),
		PROTECTS: first.get(PROTECTS, []).duplicate(),
		EP: int(first.get(EP, 0)),
		TraitStats.FIELD: _stats(part, material, tier, first, is_fusion),
	}
	if parents.is_empty():
		entry["after"] = [ROOT_ID]
	else:
		_add_step(entry, step, is_fusion, first["id"])
	var added := effect if not effect.is_empty() else _next_effect(entry, kind, material)
	if added.has(EP):
		entry[EP] += added[EP]
	else:
		var key: String = added.keys()[0]
		entry[key].append(added[key])
	if tier >= NEEDS_REGION_FROM:
		var lands: Array = []
		for parent: Dictionary in parents:
			for land: String in parent[OPENS]:
				if not lands.has(land):
					lands.append(land)
		if not lands.is_empty():
			entry["needs_region"] = lands
	var patterns: Array = (
		_words["fusion_descriptions"] if is_fusion else _words["descriptions"][tier - 1]
	)
	entry["description"] = _description(entry, part["looks"][form], material, patterns)
	_register(entry, part, material, parents)
	return entry


## The stat changes of part and material at tier. An ordinary child gives back half of its
## parent's falls in the stats it changes itself, so a node's stat line stays as short as
## its part's; a fusion keeps its own up and down.
static func _stats(
	part: Dictionary, material: Dictionary, tier: int, parent: Dictionary, is_fusion: bool
) -> Dictionary:
	var own := TraitStats.changes(part, material, tier)
	if is_fusion:
		return own
	var falls := {}
	var parent_stats: Dictionary = parent.get(TraitStats.FIELD, {})
	for id: String in parent_stats:
		if own.has(id):
			falls[id] = parent_stats[id]
	return TraitStats.softened(own, falls)


## The step fields of a child: a fusion grows at FUSION_UPKEEP, a reshape replaces the
## parent at no upkeep, and a grow costs more upkeep the higher it is.
static func _add_step(entry: Dictionary, step: String, is_fusion: bool, parent_id: String) -> void:
	entry[TraitCatalog.STEP] = step
	if is_fusion:
		entry[TraitCatalog.FUSION] = true
		entry[TraitCatalog.UPKEEP] = FUSION_UPKEEP
	elif step == TraitCatalog.RESHAPE:
		entry[TraitCatalog.RESHAPES] = parent_id
		entry[TraitCatalog.UPKEEP] = 0
	else:
		entry[TraitCatalog.UPKEEP] = 1 + floori(int(entry["tier"]) / 2.0)


func _register(entry: Dictionary, part: Dictionary, material: Dictionary, parents: Array) -> void:
	var parts := {part["id"]: true}
	var ancestors := {}
	for parent: Dictionary in parents:
		parts.merge(_forms[parent["id"]]["parts"])
		ancestors.merge(_forms[parent["id"]]["ancestors"])
		ancestors[parent["id"]] = true
		_children[parent["id"]].append(entry["id"])
	_pairs += _pairs_with(part, ancestors)
	_forms[entry["id"]] = {
		"part": part, "material": material, "parts": parts, "ancestors": ancestors
	}
	_children[entry["id"]] = []
	_uses[part["id"]] = int(_uses.get(part["id"], 0)) + 1
	_material_uses[material["id"]] = int(_material_uses.get(material["id"], 0)) + 1
	_traits.append(entry)
	if not _by_tier.has(entry["tier"]):
		_by_tier[entry["tier"]] = []
	_by_tier[entry["tier"]].append(entry)


## The next effect for entry, which holds its parent's: the first of its kind's effect types,
## starting one further on for each tier, that has something left. A trait opens only lands
## of its material that list its part, and fends off hunters of the lands it opens or could;
## EP never runs out.
func _next_effect(entry: Dictionary, kind: String, material: Dictionary) -> Dictionary:
	var opened: Array = entry[OPENS]
	var part_id: String = entry["part"]
	var lands: Array = material["biomes"].filter(
		func(id: String) -> bool:
			return _map_biomes.has(id) and not opened.has(id) and _biome_parts[id].has(part_id)
	)
	var around: Array = lands + opened
	var hunters: Array = []
	for predator: Dictionary in _predators:
		var near: bool = predator["biomes"].any(func(id: String) -> bool: return around.has(id))
		if near and not entry[PROTECTS].has(predator["id"]):
			hunters.append(predator["id"])
	var order: Array = EFFECT_ORDER[kind]
	for turn: int in order.size():
		var effect: String = order[(int(entry["tier"]) - 1 + turn) % order.size()]
		var options: Array = lands if effect == OPENS else hunters
		if effect == EP:
			return {EP: EP_PER_STEP}
		if not options.is_empty():
			return {effect: options[_rng.next_int(options.size())]}
	return {EP: EP_PER_STEP}


## "<material>_<part>_<tier>", with a count added when a part appears twice with one
## material at one tier.
func _new_id(material: Dictionary, part: Dictionary, tier: int) -> String:
	var id := "%s_%s_%d" % [material["id"], part["id"], tier]
	var count := 2
	var found := id
	while _forms.has(found):
		found = "%s_%d" % [id, count]
		count += 1
	return found


## A material has names up to tier 3; the higher tiers keep its last.
static func _material_name(material: Dictionary, tier: int) -> String:
	var names: Array = material["names"]
	return names[mini(tier, names.size()) - 1]


## The parts of options that the planet grows, used fewer than MOST_USES times, and on none
## of line's parts or siblings' parts.
func _free_parts(options: Array, line: Dictionary, siblings: Array) -> Array:
	return options.filter(
		func(part: Dictionary) -> bool:
			return (
				_grows_here(part)
				and int(_uses.get(part["id"], 0)) < MOST_USES
				and not line.has(part["id"])
				and not siblings.has(part["id"])
			)
	)


func _grows_here(part: Dictionary) -> bool:
	return Conditions.meets(_dials, part.get("when", {}))


func _least_used_part(part: Dictionary) -> int:
	return int(_uses.get(part["id"], 0))


## A part not used yet first, a way of life before other metabolism parts.
func _way_of_life_first(part: Dictionary) -> int:
	return 2 * int(_uses.get(part["id"], 0)) + (0 if WAYS_OF_LIFE.has(part["id"]) else 1)


## The option with the lowest score, drawn among the lowest by the seed; {} for no options.
func _best(options: Array, score: Callable) -> Dictionary:
	return _fewest(options, score, _rng)


static func _fewest(options: Array, score: Callable, rng: SeedRng) -> Dictionary:
	if options.is_empty():
		return {}
	var lowest: int = options.map(score).min()
	var best := options.filter(
		func(option: Dictionary) -> bool: return score.call(option) == lowest
	)
	return best[rng.next_int(best.size())]


func _fewest_children(parents: Array) -> Dictionary:
	return _fewest(
		parents, func(parent: Dictionary) -> int: return _children[parent["id"]].size(), _spread
	)


## The first of materials used the fewest times.
func _least_used(materials: Array) -> Dictionary:
	var best: Dictionary = materials[0]
	for material: Dictionary in materials:
		if _material_uses.get(material["id"], 0) < _material_uses.get(best["id"], 0):
			best = material
	return best


func _tier(tier: int) -> Array:
	return _by_tier.get(tier, [])


func _has_kind(tier: int, kind: String) -> bool:
	return _tier(tier).any(func(entry: Dictionary) -> bool: return entry["kind"] == kind)


func _description(entry: Dictionary, look: String, material: Dictionary, patterns: Array) -> String:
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
	var pattern: String = _rng.pick(patterns)
	return pattern.format({"look": look, "touch": material["touch"], "effects": _join(phrases)})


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
