## Makes skill tree traits from a seed and a planet, each from a part, a material and an
## effect, with the words in data/trait_words.json. A branch is three traits, tier 1 to 3,
## of one part and one material. Tier 1 takes a material this planet has; each higher tier
## keeps its parent's material and adds one effect to the parent's.
##
## The entries have the shape of data/traits.json, plus "material", "part" and the effects:
## "opens" (biome ids, as "opened_by" in data/biomes.json), "protects" (predator kind ids,
## as "protected_by" in data/predators.json) and "ep" (evolution points each turn).
## game_state.gd reads these effects. "requires" is the material's planet condition, so the
## trait raises fit where the material is found.
##
##   var traits := TraitGenerator.generate(world_seed, planet, 6)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")

const WORDS_PATH := "res://data/trait_words.json"
const ROOT_ID := "seed_of_life"
const TOP_TIER := 3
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


## branch_count branches of TOP_TIER traits each, tier 1 after the seed of life. Fewer when
## the planet's materials and the parts run out of new pairs.
static func generate(world_seed: int, planet: Planet, branch_count: int) -> Array[Dictionary]:
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
	var rng := SeedRng.new(SeedRng.derive(world_seed, "traits"))
	var dials := planet.to_dict()
	var materials: Array = words["materials"].filter(
		func(material: Dictionary) -> bool: return Conditions.meets(dials, material["when"])
	)
	var biomes := _planet_biomes(dials)
	var predators := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH)
	_shuffle(materials, rng)
	var traits: Array[Dictionary] = []
	var used_pairs := {}
	for index: int in branch_count:
		var kind: String = KINDS[index % KINDS.size()]
		var material: Dictionary = materials[index % materials.size()]
		var parts: Array = words["parts"][kind].filter(
			func(option: Dictionary) -> bool: return Conditions.meets(dials, option.get("when", {}))
		)
		var part := _unused_part(parts, material, used_pairs, rng)
		if part.is_empty():
			continue
		var steps := _effect_steps(kind, material, biomes, predators, rng)
		var parent := ROOT_ID
		for tier: int in range(1, TOP_TIER + 1):
			var entry := _make_trait(words, kind, part, material, tier, steps.slice(0, tier), rng)
			entry["after"] = [parent]
			if tier == TOP_TIER and not traits[-2][OPENS].is_empty():
				entry["needs_region"] = traits[-2][OPENS].duplicate()
			traits.append(entry)
			parent = entry["id"]
	return traits


## Biome id → biome entry, for the biomes this planet can have.
static func _planet_biomes(dials: Dictionary) -> Dictionary:
	var found := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		if Conditions.meets(dials, biome["requires"]):
			found[biome["id"]] = biome
	return found


static func _unused_part(
	parts: Array, material: Dictionary, used_pairs: Dictionary, rng: SeedRng
) -> Dictionary:
	var order := parts.duplicate()
	_shuffle(order, rng)
	for part: Dictionary in order:
		var pair := "%s_%s" % [material["id"], part["id"]]
		if not used_pairs.has(pair):
			used_pairs[pair] = true
			return part
	return {}


## TOP_TIER effects, each {"opens": id}, {"protects": id} or {"ep": n}, taking the kind's
## effect types in turn. A type with nothing left on this planet is skipped; EP never runs out.
static func _effect_steps(
	kind: String, material: Dictionary, biomes: Dictionary, predators: Array, rng: SeedRng
) -> Array[Dictionary]:
	var lands: Array = material["biomes"].filter(func(id: String) -> bool: return biomes.has(id))
	var hunters: Array = predators.filter(
		func(predator: Dictionary) -> bool:
			return predator["biomes"].any(func(id: String) -> bool: return lands.has(id))
	)
	var candidates := {
		OPENS: lands.duplicate(),
		PROTECTS: hunters.map(func(predator: Dictionary) -> String: return predator["id"]),
		EP: [],
	}
	_shuffle(candidates[OPENS], rng)
	_shuffle(candidates[PROTECTS], rng)
	var steps: Array[Dictionary] = []
	while steps.size() < TOP_TIER:
		for effect: String in EFFECT_ORDER[kind]:
			if steps.size() == TOP_TIER:
				break
			if effect == EP:
				steps.append({EP: EP_PER_STEP})
			elif not candidates[effect].is_empty():
				steps.append({effect: candidates[effect].pop_front()})
	return steps


static func _make_trait(
	words: Dictionary,
	kind: String,
	part: Dictionary,
	material: Dictionary,
	tier: int,
	steps: Array[Dictionary],
	rng: SeedRng
) -> Dictionary:
	var entry := {
		"id": "%s_%s_%d" % [material["id"], part["id"], tier],
		"name": "%s %s" % [material["names"][tier - 1], part["names"][tier - 1]],
		"kind": kind,
		"tier": tier,
		"requires": _requires(material, part),
		"material": material["id"],
		"part": part["id"],
		OPENS: [],
		PROTECTS: [],
		EP: 0,
	}
	var phrases: Array[String] = []
	for step: Dictionary in steps:
		if step.has(EP):
			entry[EP] += step[EP]
		else:
			var effect: String = step.keys()[0]
			entry[effect].append(step[effect])
	for biome: String in entry[OPENS]:
		phrases.append(words["effects"][OPENS].format({"biome": _biome_name(biome)}))
	for predator: String in entry[PROTECTS]:
		phrases.append(words["effects"][PROTECTS].format({"predator": _predator_name(predator)}))
	if entry[EP] > 0:
		phrases.append(words["effects"][EP])
	var adjective: String = material["adjective"]
	var pattern: String = rng.pick(words["descriptions"][tier - 1])
	entry["description"] = (
		pattern
		. format(
			{
				"Adjective": adjective.left(1).to_upper() + adjective.substr(1),
				"adjective": adjective,
				"noun": part["noun"],
				"material": material["id"],
				"effects": _join(phrases),
			}
		)
	)
	return entry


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


## "a", "a and b", "a, b and c".
static func _join(phrases: Array[String]) -> String:
	if phrases.size() == 1:
		return phrases[0]
	return ", ".join(phrases.slice(0, -1)) + " and " + phrases[-1]


static func _biome_name(biome_id: String) -> String:
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		if biome["id"] == biome_id:
			return str(biome["name"]).to_lower()
	return biome_id


static func _predator_name(predator_id: String) -> String:
	for predator: Dictionary in PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH):
		if predator["id"] == predator_id:
			return predator["name"]
	return predator_id


## Fisher–Yates through the seeded stream, since Array.shuffle() uses the global random.
static func _shuffle(items: Array, rng: SeedRng) -> void:
	for index: int in range(items.size() - 1, 0, -1):
		var other := rng.next_int(index + 1)
		var held: Variant = items[index]
		items[index] = items[other]
		items[other] = held
