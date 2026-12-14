## The shape of data/trait_words.json: five tiers of words for every part, the parts each
## one can change into, the pairs that rule each other out, and the fusions of two kinds.
extends "res://tests/test_case.gd"

const TraitGenerator := preload("res://src/evolution/trait_generator.gd")

const TIERS := 5
const FUSION_TIERS := 2
const MIN_PARTS := {"body": 30, "sense": 20, "metabolism": 20}
const MIN_FUSIONS := 24
const MIN_OPPOSITE_PAIRS := 8
## Seedborn's creatures are alien: nothing of a human hand.
const HAND_WORDS: Array[String] = ["hand", "finger", "thumb", "palm"]


func test_every_kind_has_its_least_number_of_parts() -> void:
	var words := _words()
	for kind: String in MIN_PARTS:
		var count: int = words["parts"][kind].size()
		assert_true(count >= MIN_PARTS[kind], "%s has %d parts" % [kind, count])
	assert_true(words["fusions"].size() >= MIN_FUSIONS, "%d fusions" % words["fusions"].size())


func test_every_part_has_five_tier_names_a_fork_name_and_five_looks() -> void:
	for part: Dictionary in _parts().values():
		assert_eq(part["names"].size(), TIERS + 1, "names of %s" % part["id"])
		assert_eq(part["looks"].size(), TIERS, "looks of %s" % part["id"])
		assert_eq(TraitGenerator.FORK_FORM, TIERS, "the fork name follows the tier names")
		for field: String in ["up", "does", "noun"]:
			assert_true(str(part.get(field, "")) != "", "%s has no %s" % [part["id"], field])


func test_every_fusion_has_two_names_and_two_looks() -> void:
	for fusion: Dictionary in _words()["fusions"]:
		assert_eq(fusion["names"].size(), FUSION_TIERS, "names of %s" % fusion["id"])
		assert_eq(fusion["looks"].size(), FUSION_TIERS, "looks of %s" % fusion["id"])
		for field: String in ["up", "down", "does", "noun"]:
			assert_true(str(fusion.get(field, "")) != "", "%s has no %s" % [fusion["id"], field])


func test_descriptions_cover_five_tiers_and_fusions() -> void:
	var words := _words()
	assert_eq(words["descriptions"].size(), TIERS)
	assert_true(not words["fusion_descriptions"].is_empty(), "no fusion descriptions")


func test_every_part_becomes_at_least_one_other_part_that_exists() -> void:
	var parts := _parts()
	for part: Dictionary in parts.values():
		assert_true(not part["becomes"].is_empty(), "%s becomes nothing" % part["id"])
		for id: String in part["becomes"]:
			assert_true(parts.has(id), "%s becomes unknown %s" % [part["id"], id])
			assert_true(id != part["id"], "%s becomes itself" % id)


func test_opposites_exist_and_name_each_other() -> void:
	var parts := _parts()
	var pairs := {}
	for part: Dictionary in parts.values():
		for id: String in part["opposite"]:
			assert_true(parts.has(id), "%s is opposite unknown %s" % [part["id"], id])
			if parts.has(id):
				var back: Array = parts[id]["opposite"]
				assert_true(back.has(part["id"]), "%s is opposite %s, not back" % [part["id"], id])
			var pair: Array = [part["id"], id]
			pair.sort()
			pairs["-".join(pair)] = true
	assert_true(pairs.size() >= MIN_OPPOSITE_PAIRS, "%d opposite pairs" % pairs.size())


## Legs against wings would read as the whole of a creature's evolution: walk or fly.
func test_legs_and_wings_are_never_opposites() -> void:
	var parts := _parts()
	assert_true(not parts["legs"]["opposite"].has("wings"), "legs are opposite wings")
	assert_true(not parts["wings"]["opposite"].has("legs"), "wings are opposite legs")


func test_a_fusion_joins_two_groups_of_existing_parts_of_different_kinds() -> void:
	var parts := _parts()
	for fusion: Dictionary in _words()["fusions"]:
		assert_eq(fusion["from"].size(), 2, "groups of %s" % fusion["id"])
		var kinds: Array[String] = []
		for group: Array in fusion["from"]:
			assert_true(not group.is_empty(), "%s has an empty group" % fusion["id"])
			var group_kinds := {}
			for id: String in group:
				assert_true(parts.has(id), "%s needs unknown %s" % [fusion["id"], id])
				if parts.has(id):
					group_kinds[parts[id]["kind"]] = true
			assert_eq(group_kinds.size(), 1, "%s mixes kinds in one group" % fusion["id"])
			kinds.append_array(group_kinds.keys())
		assert_true(kinds.size() == 2 and kinds[0] != kinds[1], "%s: %s" % [fusion["id"], kinds])


func test_no_id_or_name_is_a_hand() -> void:
	var words := _words()
	var entries: Array = _parts().values() + words["fusions"]
	for entry: Dictionary in entries:
		for text: String in [entry["id"]] + entry["names"]:
			for hand: String in HAND_WORDS:
				assert_true(not text.to_lower().contains(hand), "%s holds %s" % [text, hand])


func test_ids_and_names_are_unique() -> void:
	var words := _words()
	var ids := {}
	var names := {}
	var entries: Array = _parts().values() + words["fusions"]
	for entry: Dictionary in entries:
		assert_true(not ids.has(entry["id"]), "id %s twice" % entry["id"])
		ids[entry["id"]] = true
		for name: String in entry["names"]:
			assert_true(
				not names.has(name), "name %s in %s and %s" % [name, names.get(name), entry["id"]]
			)
			names[name] = entry["id"]


## Draft parts are written but kept out of play, so the words of #474 do not move any game.
func test_the_tree_never_draws_a_draft_part() -> void:
	TraitGenerator._load_data()
	for kind: String in TraitGenerator._words["parts"]:
		for part: Dictionary in TraitGenerator._words["parts"][kind]:
			assert_true(not part.get(TraitGenerator.DRAFT, false), "%s is in play" % part["id"])
	assert_true(not TraitGenerator._parts_by_id.has("wings"), "a draft part is in play")


## Each part by id, with its "kind" added.
static func _parts() -> Dictionary:
	var found := {}
	var words := _words()
	for kind: String in words["parts"]:
		for part: Dictionary in words["parts"][kind]:
			part["kind"] = kind
			found[part["id"]] = part
	return found


static func _words() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(TraitGenerator.WORDS_PATH))
