# gdlint: disable=max-public-methods
extends "res://tests/test_case.gd"

const TraitGenerator := preload("res://src/evolution/trait_generator.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")
const Planet := preload("res://src/world/planet.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const PredatorMap := preload("res://src/world/predator_map.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")

const RegionMap := preload("res://src/world/region_map.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")

## The tree of SkillTree.TIER_SIZES without the root and the Spark of Mind.
const COUNT := SkillTree.TRAIT_COUNT - 2
## Each seed makes a 2,560-hex map, so the seeds are few.
const SEEDS := 10
## The seeds of the checks on the shape of the tree.
const SHAPE_SEEDS := 20
## Words a sentence may repeat without reading badly.
const JOINING_WORDS: Array[String] = [
	"a",
	"an",
	"the",
	"and",
	"or",
	"of",
	"to",
	"into",
	"in",
	"on",
	"at",
	"it",
	"its",
	"with",
	"as",
	"than"
]

## Each seed's biomes on its map, made once.
static var _map_biomes := {}


func test_the_same_seed_and_planet_give_the_same_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	assert_eq(_generate(7, planet), _generate(7, planet))


func test_another_seed_gives_other_traits() -> void:
	var planet := PlanetGenerator.generate(7, false)
	var first := _generate(7, planet)
	var other := _generate(8, planet)
	assert_true(first != other, "seeds 7 and 8 gave the same traits")


func test_generated_traits_pass_the_trait_catalog_checks() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var entries: Array = [_root()]
		entries.append_array(_generate(seed_value, planet))
		var catalog := TraitCatalog.from_data(entries)
		assert_eq(catalog.errors, [], "seed %d" % seed_value)
		assert_eq(catalog.traits.size(), 1 + COUNT, "seed %d" % seed_value)


func test_every_trait_has_an_effect_the_rules_read() -> void:
	var biome_ids: Array = BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes.map(
		func(biome: Dictionary) -> String: return biome["id"]
	)
	var predator_ids := PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH).map(
		func(kind: Dictionary) -> String: return kind["id"]
	)
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in _generate(seed_value, planet):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			assert_true(_power(entry) > 0, "%s has no effect" % label)
			for biome: String in entry["opens"]:
				assert_true(biome_ids.has(biome), "%s opens unknown %s" % [label, biome])
			for predator: String in entry["protects"]:
				assert_true(
					predator_ids.has(predator), "%s protects from unknown %s" % [label, predator]
				)
			assert_true(not entry["requires"].is_empty(), "%s does not raise fit" % label)


func test_a_child_keeps_its_parents_material_and_has_a_stronger_effect() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var traits := _generate(seed_value, planet)
		var by_id := _by_id(traits)
		for child: Dictionary in traits:
			if int(child["tier"]) == 1:
				continue
			var parent: Dictionary = by_id[child["after"][0]]
			var label := "seed %d, %s after %s" % [seed_value, child["id"], parent["id"]]
			assert_eq(child["material"], parent["material"], label)
			assert_true(child["part"] != parent["part"], label + ": the same part")
			assert_true(_power(child) > _power(parent), label + ": not stronger")
			assert_true(int(child["ep"]) >= int(parent["ep"]), label + ": less EP")
			for biome: String in parent["opens"]:
				assert_true(child["opens"].has(biome), label + ": lost " + biome)
			for predator: String in parent["protects"]:
				assert_true(child["protects"].has(predator), label + ": lost " + predator)


func test_tier_one_follows_the_planet() -> void:
	var ice := _generate(1, _ice_planet())
	var lava := _generate(1, _lava_planet())
	var ice_materials := _tier_one_materials(ice)
	var lava_materials := _tier_one_materials(lava)
	assert_true(ice_materials.has("frost"), str(ice_materials))
	assert_true(lava_materials.has("basalt"), str(lava_materials))
	for material: String in ice_materials:
		assert_true(not lava_materials.has(material), "both planets grow %s" % material)


func test_from_tier_three_a_trait_needs_a_land_its_parents_opened() -> void:
	var traits := _generate(1, _lava_planet())
	var by_id := _by_id(traits)
	var checked := 0
	for entry: Dictionary in traits:
		if int(entry["tier"]) < TraitGenerator.NEEDS_REGION_FROM:
			continue
		var opened: Array = []
		for parent_id: String in entry["after"]:
			opened.append_array(by_id[parent_id]["opens"])
		for land: String in entry.get("needs_region", []):
			assert_true(opened.has(land), "%s needs %s" % [entry["id"], land])
		if entry.has("needs_region"):
			for parent_id: String in entry["after"]:
				for land: String in by_id[parent_id]["opens"]:
					assert_true(
						entry["needs_region"].has(land), "%s lacks %s" % [entry["id"], land]
					)
		if not by_id[entry["after"][0]]["opens"].is_empty():
			assert_true(entry.has("needs_region"), entry["id"])
			checked += 1
	assert_true(checked > 0, "no parent opened a land")


func test_each_given_biome_has_a_tier_one_opener_and_no_other_biome_opens() -> void:
	var biomes := ["plains", "deep_caves", "ice_sheet"]
	for seed_value: int in SEEDS:
		var traits := TraitGenerator.generate(
			seed_value, _ice_planet(), "carbon", biomes, SkillTree.TIER_SIZES
		)
		for biome: String in biomes:
			var openers := traits.filter(
				func(entry: Dictionary) -> bool:
					return int(entry["tier"]) == 1 and entry["opens"].has(biome)
			)
			assert_true(not openers.is_empty(), "seed %d: nothing opens %s" % [seed_value, biome])
		for entry: Dictionary in traits:
			for biome: String in entry["opens"]:
				assert_true(biomes.has(biome), "%s opens %s, not on the map" % [entry["id"], biome])


## Openers took the first body part left, so the books read "Sun Fins" for the Plains.
func test_every_trait_that_opens_a_land_has_a_part_the_land_lists() -> void:
	var listed := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		listed[biome["id"]] = biome["parts"]
	for seed_value: int in SEEDS * 4:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var traits := _generate(seed_value, planet)
		var by_id := _by_id(traits)
		for entry: Dictionary in traits:
			var parent: Dictionary = by_id.get(entry["after"][0], {"opens": []})
			for biome: String in entry["opens"]:
				if parent["opens"].has(biome):
					continue
				var label := "seed %d: %s opens %s" % [seed_value, entry["id"], biome]
				assert_true(listed[biome].has(entry["part"]), label)


func test_each_biome_lists_known_parts_and_one_that_grows_on_any_planet() -> void:
	var parts := _parts_by_id()
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		var unconditional := 0
		for id: String in biome["parts"]:
			assert_true(parts.has(id), "%s lists unknown part %s" % [biome["id"], id])
			if parts.has(id) and not parts[id].has("when"):
				unconditional += 1
		assert_true(unconditional > 0, "%s has no part for every planet" % biome["id"])


func test_each_tier_has_its_size() -> void:
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		for tier: int in SkillTree.TIER_SIZES:
			assert_eq(
				_at_tier(traits, tier).size(), SkillTree.TIER_SIZES[tier], "seed %d" % seed_value
			)


func test_every_trait_below_the_top_leads_on_and_half_offer_a_choice() -> void:
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		var children := {}
		for entry: Dictionary in traits:
			for parent_id: String in entry["after"]:
				children[parent_id] = int(children.get(parent_id, 0)) + 1
		for tier: int in range(1, TraitGenerator.TOP_TIER):
			var at_tier := _at_tier(traits, tier)
			var choices := 0
			for entry: Dictionary in at_tier:
				var count: int = children.get(entry["id"], 0)
				assert_true(count > 0, "seed %d: %s leads nowhere" % [seed_value, entry["id"]])
				choices += 1 if count > 1 else 0
			assert_true(choices * 2 >= at_tier.size(), "seed %d, tier %d" % [seed_value, tier])


func test_every_biome_of_the_map_has_a_tier_one_opener_and_tier_one_has_every_kind() -> void:
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		var tier_one := _at_tier(traits, 1)
		for biome: String in _map_biomes[seed_value]:
			var openers := tier_one.filter(
				func(entry: Dictionary) -> bool: return entry["opens"].has(biome)
			)
			assert_true(not openers.is_empty(), "seed %d: nothing opens %s" % [seed_value, biome])
		for kind: String in TraitGenerator.KINDS:
			var of_kind := tier_one.filter(
				func(entry: Dictionary) -> bool: return entry["kind"] == kind
			)
			assert_true(not of_kind.is_empty(), "seed %d: no %s at tier 1" % [seed_value, kind])


func test_a_reshape_reshapes_its_parent_into_a_part_it_becomes() -> void:
	var parts := _parts_by_id()
	var reshapes := 0
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		var by_id := _by_id(traits)
		for entry: Dictionary in traits:
			if entry.get(TraitCatalog.STEP, "") != TraitCatalog.RESHAPE:
				continue
			var parent: Dictionary = by_id[entry["after"][0]]
			assert_eq(entry[TraitCatalog.RESHAPES], parent["id"], entry["id"])
			assert_true(parts[parent["part"]]["becomes"].has(entry["part"]), entry["id"])
			assert_eq(int(entry[TraitCatalog.UPKEEP]), 0, entry["id"])
			reshapes += 1
	assert_true(reshapes >= SHAPE_SEEDS, "only %d reshapes" % reshapes)


## A second parent of a reshape would let a species that never held the reshaped trait
## take the reshape as a grow without upkeep.
func test_a_reshape_has_only_the_parent_it_reshapes() -> void:
	for seed_value: int in SHAPE_SEEDS:
		for entry: Dictionary in _shape_tree(seed_value):
			if entry.get(TraitCatalog.STEP, "") == TraitCatalog.RESHAPE:
				assert_eq(entry["after"], [entry[TraitCatalog.RESHAPES]], entry["id"])


func test_a_grow_costs_upkeep_by_its_tier() -> void:
	for seed_value: int in SHAPE_SEEDS:
		for entry: Dictionary in _shape_tree(seed_value):
			var tier := int(entry["tier"])
			if tier == 1 or entry.get(TraitCatalog.STEP, "") != TraitCatalog.GROW:
				continue
			var upkeep := 1 + floori(tier / 2.0)
			if entry.get(TraitCatalog.FUSION, false):
				upkeep = TraitGenerator.FUSION_UPKEEP
			assert_eq(int(entry[TraitCatalog.UPKEEP]), upkeep, entry["id"])


func test_opposite_parts_exclude_each_other_except_on_one_line() -> void:
	var parts := _parts_by_id()
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		var by_id := _by_id(traits)
		var pairs := 0
		for entry: Dictionary in traits:
			var below := _ancestors(entry, by_id)
			var opposites: Array = parts.get(entry["part"], {}).get("opposite", [])
			for other_id: String in entry.get("excludes", []):
				var other: Dictionary = by_id[other_id]
				var label := "seed %d, %s or %s" % [seed_value, entry["id"], other_id]
				assert_true(opposites.has(other["part"]), label)
				assert_true(other.get("excludes", []).has(entry["id"]), label + ": one way")
				assert_true(not below.has(other_id), label + ": on one line")
				pairs += 1
			for other: Dictionary in traits:
				var opposite: bool = opposites.has(other["part"])
				var related := below.has(other["id"]) or _ancestors(other, by_id).has(entry["id"])
				if opposite and not related:
					assert_true(entry.get("excludes", []).has(other["id"]), entry["id"])
		assert_true(pairs >= 2 * TraitGenerator.OPPOSITES, "seed %d: %d" % [seed_value, pairs])


func test_a_fusion_joins_two_parents_of_different_kinds_that_match_its_recipe() -> void:
	var fusions := {}
	for fusion: Dictionary in _words()["fusions"]:
		fusions[fusion["id"]] = fusion
	var count := 0
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		var by_id := _by_id(traits)
		for entry: Dictionary in traits:
			if not entry.get(TraitCatalog.FUSION, false):
				continue
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			var first: Dictionary = by_id[entry["after"][0]]
			var second: Dictionary = by_id[entry["after"][1]]
			assert_eq(entry["after"].size(), 2, label)
			assert_true(first["kind"] != second["kind"], label)
			assert_true(fusions[entry["part"]]["from"][0].has(first["part"]), label)
			assert_true(fusions[entry["part"]]["from"][1].has(second["part"]), label)
			assert_true(int(entry["tier"]) >= TraitGenerator.FUSION_TIER, label)
			count += 1
	assert_true(count >= SHAPE_SEEDS, "only %d fusions" % count)


func test_no_part_appears_twice_on_a_line_or_more_than_twice_in_a_tree() -> void:
	for seed_value: int in SHAPE_SEEDS:
		var traits := _shape_tree(seed_value)
		var by_id := _by_id(traits)
		var uses := {}
		for entry: Dictionary in traits:
			uses[entry["part"]] = int(uses.get(entry["part"], 0)) + 1
			for ancestor: String in _ancestors(entry, by_id):
				var label := "seed %d: %s over %s" % [seed_value, entry["id"], ancestor]
				assert_true(by_id[ancestor]["part"] != entry["part"], label)
		for part: String in uses:
			assert_true(uses[part] <= TraitGenerator.MOST_USES, "seed %d: %s" % [seed_value, part])


func test_a_part_grows_only_where_the_planet_meets_its_needs() -> void:
	var parts := _parts_and_fusions()
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		var dials := planet.to_dict()
		for entry: Dictionary in _generate(seed_value, planet):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			var needs: Dictionary = parts[entry["part"]].get("when", {})
			assert_true(Conditions.meets(dials, needs), label + ": planet fails the part")
			for dial: String in needs:
				for bound: String in needs[dial]:
					assert_true(
						entry["requires"].get(dial, {}).has(bound),
						label + ": requires lacks " + dial
					)


func test_a_dark_airless_planet_grows_no_eyes_and_no_lungs() -> void:
	var planet := _ice_planet()
	planet.light = 0
	planet.atmosphere = 0
	for seed_value: int in SEEDS:
		for entry: Dictionary in _generate(seed_value, planet):
			var label := "seed %d, %s" % [seed_value, entry["id"]]
			assert_true(not ["eyes", "lungs"].has(entry["part"]), label)


## Gliders on a gravity 4 planet read as a break: the handwritten Glider Flaps also
## needs gravity 2 or less.
func test_flaps_never_grow_where_gravity_is_above_two() -> void:
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for chemistry: Dictionary in ChemistryPicker.all_chemistries():
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				if entry["part"] == "flaps":
					var label := (
						"seed %d, %s at gravity %d" % [seed_value, entry["name"], planet.gravity]
					)
					assert_true(planet.gravity <= 2, label)


func test_each_description_shows_its_part_at_its_tier_and_its_material() -> void:
	var parts := _parts_and_fusions()
	var touches := {}
	for material: Dictionary in _words()["materials"]:
		touches[material["id"]] = material["touch"]
	for seed_value: int in SEEDS:
		var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
		for entry: Dictionary in _generate(seed_value, planet):
			var text: String = entry["description"]
			var first_tier := TraitGenerator.FUSION_TIER if entry.has(TraitCatalog.FUSION) else 1
			var look: String = parts[entry["part"]]["looks"][int(entry["tier"]) - first_tier]
			assert_true(text.begins_with(look + ", "), "seed %d: %s" % [seed_value, text])
			assert_true(
				text.contains(touches[entry["material"]]), "seed %d: %s" % [seed_value, text]
			)


## "Frost Frost Fins" or "carry life into the caves and carry life into the plains" reads
## as a bug. Small joining words may repeat. The seeds miss many part and material pairs,
## so every look, touch and pattern is also filled with all three effects, and none of
## their words may sound like a land or a hunter the effects name.
func test_no_name_or_description_repeats_a_word() -> void:
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		for seed_value: int in SEEDS:
			var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				for text: String in [entry["name"], entry["description"]]:
					var repeated := _repeated_word(text)
					assert_eq(repeated, "", "seed %d, %s: %s" % [seed_value, entry["id"], text])
	var words := _words()
	var all_effects := _all_effects_without_names(words["effects"])
	var named := _words_of_lands_and_hunters()
	# Every tier a part can reach, and every fusion, not only those in play today.
	var pictures: Array[Array] = []
	for part: Dictionary in _parts_by_id().values():
		for tier: int in range(1, words["descriptions"].size() + 1):
			pictures.append([part["looks"][tier - 1], words["descriptions"][tier - 1]])
	for fusion: Dictionary in words["fusions"]:
		for look: String in fusion["looks"]:
			pictures.append([look, words["fusion_descriptions"]])
	for look_and_patterns: Array in pictures:
		for material: Dictionary in words["materials"]:
			var picture := {"look": look_and_patterns[0], "touch": material["touch"]}
			for pattern: String in look_and_patterns[1]:
				var text := pattern.format(picture.merged({"effects": all_effects}))
				assert_eq(_repeated_word(text), "", text)
			for word: String in _plain_words("%s %s" % [picture["look"], picture["touch"]]):
				assert_true(not named.has(word), "%s names a land or hunter: %s" % [word, picture])


func test_every_pattern_fills_without_a_missing_word() -> void:
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		for seed_value: int in SEEDS:
			var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				for text: String in [entry["name"], entry["description"]]:
					var label := "seed %d, %s: %s" % [seed_value, entry["id"], text]
					assert_true(not text.contains("{") and not text.contains("}"), label)
					assert_true(not text.contains("  ") and text == text.strip_edges(), label)
					assert_true(not text.contains(" ,") and not text.contains(" ."), label)
				assert_true(str(entry["description"]).ends_with("."), entry["description"])
				assert_eq(str(entry["description"]).count(". "), 0, entry["description"])


func test_each_chemistry_grows_its_own_traits_and_never_those_of_another() -> void:
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		var own := 0
		for seed_value: int in SEEDS:
			var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
			for entry: Dictionary in _generate_for(seed_value, planet, chemistry["id"]):
				var needs: Dictionary = entry["requires"].get(Conditions.CHEMISTRY_DIAL, {})
				if not needs.is_empty():
					assert_eq(
						needs["any"], [chemistry["id"]], "seed %d, %s" % [seed_value, entry["id"]]
					)
					own += 1
		assert_true(own > 0, "%s never grew a trait of its own" % chemistry["id"])


func test_a_chemistry_material_also_needs_a_planet_dial_or_a_liquid() -> void:
	var words := _words()
	var chemistries := {}
	for material: Dictionary in words["materials"]:
		if TraitGenerator.is_of_chemistry(material):
			assert_true(material["when"].size() > 1, "%s needs only a chemistry" % material["id"])
			chemistries[material["when"][Conditions.CHEMISTRY_DIAL]["any"][0]] = true
	for chemistry: Dictionary in ChemistryPicker.all_chemistries():
		assert_true(chemistries.has(chemistry["id"]), "%s has no material" % chemistry["id"])


static func _generate(seed_value: int, planet: Planet) -> Array[Dictionary]:
	var chemistry_id: String = ChemistryPicker.chemistry(seed_value, planet)["id"]
	return _generate_for(seed_value, planet, chemistry_id)


static func _generate_for(
	seed_value: int, planet: Planet, chemistry_id: String
) -> Array[Dictionary]:
	var key := "%d %s" % [seed_value, planet.to_dict()]
	if not _map_biomes.has(key):
		_map_biomes[key] = SkillTree.biomes_on(RegionMap.generate(seed_value, planet))
	return TraitGenerator.generate(
		seed_value, planet, chemistry_id, _map_biomes[key], SkillTree.TIER_SIZES
	)


## The tree of seed_value's planet, whose map biomes are then in _map_biomes[seed_value].
static func _shape_tree(seed_value: int) -> Array[Dictionary]:
	var planet := PlanetGenerator.generate(seed_value, seed_value % 2 == 0)
	var traits := _generate(seed_value, planet)
	_map_biomes[seed_value] = _map_biomes["%d %s" % [seed_value, planet.to_dict()]]
	return traits


static func _at_tier(traits: Array[Dictionary], tier: int) -> Array[Dictionary]:
	return traits.filter(func(entry: Dictionary) -> bool: return int(entry["tier"]) == tier)


## The ids of every trait entry grows from, all the way down to tier 1.
static func _ancestors(entry: Dictionary, by_id: Dictionary) -> Dictionary:
	var found := {}
	var open: Array = entry["after"].duplicate()
	while not open.is_empty():
		var id: String = open.pop_back()
		if found.has(id) or not by_id.has(id):
			continue
		found[id] = true
		open.append_array(by_id[id]["after"])
	return found


static func _by_id(traits: Array[Dictionary]) -> Dictionary:
	var found := {}
	for entry: Dictionary in traits:
		found[entry["id"]] = entry
	return found


static func _words() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH))


static func _parts_by_id() -> Dictionary:
	var words := _words()
	var found := {}
	for kind: String in words["parts"]:
		for part: Dictionary in words["parts"][kind]:
			found[part["id"]] = part
	return found


## The parts by id and the fusions by id, as a trait's "part" names them.
static func _parts_and_fusions() -> Dictionary:
	var found := _parts_by_id()
	for fusion: Dictionary in _words()["fusions"]:
		found[fusion["id"]] = fusion
	return found


## The three effect phrases joined as the generator joins them, with the land and the
## hunter left blank: their names are checked on their own.
static func _all_effects_without_names(effects: Dictionary) -> String:
	var lands: String = effects["opens"].format({"lands": effects["land"].format({"biome": ""})})
	var hunter: String = effects["hunter"].format({"predator": ""})
	var hunters: String = effects["protects"].format({"hunters": hunter})
	var phrases: Array[String] = [lands, hunters, effects["ep"]]
	return TraitGenerator._join(phrases)


## Every word of a biome or predator name, as a set.
static func _words_of_lands_and_hunters() -> Dictionary:
	var names: Array = []
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		names.append(biome["name"])
	for kind: Dictionary in PredatorMap.load_kinds(PredatorMap.DEFAULT_PATH):
		names.append(kind["name"])
	var found := {}
	for word: String in _plain_words(" ".join(names)):
		found[word] = true
	return found


## The first word of text, ignoring case and punctuation, that comes twice, or "".
static func _repeated_word(text: String) -> String:
	var seen := {}
	for word: String in _plain_words(text):
		if seen.has(word):
			return word
		seen[word] = true
	return ""


## The words of text in lower case, without punctuation and joining words.
static func _plain_words(text: String) -> Array[String]:
	var found: Array[String] = []
	for raw: String in text.to_lower().split(" ", false):
		var word := raw.strip_edges().trim_suffix(",").trim_suffix(".")
		if not JOINING_WORDS.has(word):
			found.append(word)
	return found


static func _power(entry: Dictionary) -> int:
	return entry["opens"].size() + entry["protects"].size() + int(entry["ep"])


static func _tier_one_materials(traits: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in traits:
		if int(entry["tier"]) == 1 and not found.has(entry["material"]):
			found.append(entry["material"])
	return found


static func _root() -> Dictionary:
	return {
		"id": TraitGenerator.ROOT_ID,
		"name": "Seed of Life",
		"description": "A small speck of life.",
		"kind": "origin",
		"tier": 0,
		"after": [],
		"requires": {},
	}


static func _ice_planet() -> Planet:
	var planet := Planet.new()
	planet.temperature = 0
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 0
	planet.atmosphere = 2
	planet.liquid = "water"
	planet.geology = ["carbon", "iron"]
	return planet


static func _lava_planet() -> Planet:
	var planet := Planet.new()
	planet.temperature = 4
	planet.light = 2
	planet.gravity = 2
	planet.radiation = 3
	planet.atmosphere = 1
	planet.liquid = "molten_rock"
	planet.geology = ["sulfur", "crystal"]
	return planet
