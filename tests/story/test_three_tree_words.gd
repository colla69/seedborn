extends "res://tests/test_case.gd"

const ThreeTreeWords := preload("res://src/story/three_tree_words.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")

## The 180 path traits of "The traits" and "The paths of the planets" in
## research/concept.md, name → "What it does".
const PATH_TRAITS := {
	"Strong Legs": "Walks far",
	"Knuckle Walk": "Leans on its fists",
	"Upright Walk": "Stands and frees its hands",
	"Tool Hands": "Makes tools; can wake the mind",
	"Giant Body": "Too big to be prey",
	"Fins": "Swims to new shores",
	"Gliding Fins": "Sails from trees and cliffs",
	"Sucker Arms": "Never lets go",
	"Four Wings": "Hovers and turns fast",
	"Sky Wings": "Crosses any land",
	"Eight Legs": "Walks over anything",
	"Pincers": "Cracks shells",
	"Quills": "Nobody bites twice",
	"Sting Tail": "Strikes over its back",
	"Great Horns": "Pushes rivals away",
	"Big Eyes": "Finds food sooner",
	"Eight Eyes": "Sees behind itself",
	"Hawk Sight": "Sees prey from far away",
	"Third Eye": "Sees what hides",
	"Star Sight": "Reads the sky",
	"Big Ears": "Hears steps early",
	"Turning Ears": "Hears all around",
	"Sound Map": "Sees with sound",
	"Deep Call": "Talks across valleys",
	"World Hearing": "Hears the ground move",
	"Long Whiskers": "Feels its way",
	"Long Feelers": "Tastes the air",
	"Smell Horn": "Smells water and prey",
	"Spark Sense": "Feels living bodies",
	"Mind Touch": "Shares a thought",
	"Sun Skin": "Eats light",
	"Leaf Skin": "Needs less food",
	"Sun Sail": "Catches more light",
	"Light Store": "Keeps light for the night",
	"Star Blood": "Burns like a small sun",
	"Hunter Gut": "Lives on meat",
	"Big Jaws": "Takes bigger prey",
	"Blood Rush": "Runs on fury",
	"Glow Veins": "Heals at night",
	"Eat Anything": "Never picky",
	"Stone Gut": "Digests rock",
	"Twin Humps": "Carries food and water",
	"Brood Pouch": "Keeps the young safe",
	"Slow Burn": "Lives on little",
	"Ageless Blood": "Hardly grows old",
	"Shard Feet": "Holds on to smooth stone",
	"Crystal Spikes": "Hurts to touch",
	"Clear Skin": "Can hardly be seen",
	"Ringing Plates": "Rings when danger is near",
	"Facet Body": "Throws the light back",
	"Clinging Roots": "Holds on to any slope",
	"Bark Hide": "Looks like an old stump",
	"Branch Arms": "Reaches high and far",
	"Seed Pods": "Throws its young far away",
	"Walking Tree": "A forest that moves",
	"Glass Threads": "Climbs on its own thread",
	"Trip Lines": "Knows who touched them",
	"Snare Net": "Lets the food come to it",
	"Thread Wings": "Flies on a sheet of threads",
	"Great Web": "Lives in what it wove",
	"Iron Nose": "Feels where north is",
	"Rust Whorls": "Feels iron in the ground",
	"Path Memory": "Never gets lost",
	"Pull Sense": "Feels bodies move nearby",
	"Field Sight": "Sees the lines around the world",
	"Copper Blood": "Tingles to the touch",
	"Shock Skin": "Gives small shocks",
	"Charge Coils": "Saves its shocks up",
	"Arc Spines": "Sparks jump between its spines",
	"Living Lightning": "Strikes and is gone",
	"Yellow Gut": "Eats yellow stone",
	"Gas Bladder": "Leaves a stink behind",
	"Boiling Belly": "Cooks what it swallows",
	"Etched Teeth": "Bites through rock",
	"Acid Heart": "Even its blood fights back",
	"Float Bladder": "Bobs over the ground",
	"Trailing Threads": "Fishes from above",
	"Wind Sail": "Rides the wind",
	"Cloud Body": "Looks like a cloud",
	"Living Island": "Carries its young on its back",
	"Low Legs": "Stands firm on short legs",
	"Thick Plates": "Shrugs off bites",
	"Ram Head": "Breaks what is in its way",
	"Rolling Shell": "Rolls down on its enemies",
	"Living Rock": "Nothing can move it",
	"Listening Feet": "Feels steps in the ground",
	"Drum Belly": "Answers with a thump",
	"Ground Map": "Knows the land by its echo",
	"Step Reader": "Knows who is coming",
	"Land Feeler": "Feels the whole land at once",
	"Wide Nostrils": "Tastes the wind",
	"Forked Tongue": "Knows where a smell comes from",
	"Scent Trail": "Marks the way home",
	"Scent Mask": "Smells like nothing at all",
	"Weather Nose": "Smells tomorrow's storm",
	"Big Lungs": "Needs few breaths",
	"Air Sacs": "Carries air along",
	"Breathing Skin": "Breathes all over",
	"Air Garden": "Grows its own air",
	"Breathless": "Lives without air",
	"Thin Legs": "Stands on the oily sea",
	"Oil Feet": "Leaves no ripple",
	"Stilt Legs": "Looks over everything",
	"Skate Fins": "Glides over the sea",
	"Sea Strider": "Walks from shore to shore",
	"Slag Fins": "Paddles through lava",
	"Crust Feet": "Climbs out and cools down",
	"Fire Mane": "Trails flames behind it",
	"Glass Hide": "Wears what the lava left",
	"Lava Whale": "The fire sea carries it",
	"Digging Claws": "Digs for water",
	"Drill Nose": "Goes down head first",
	"Ring Body": "Squeezes through the ground",
	"Tunnel Builder": "Raises its young below",
	"Great Burrower": "The ground moves with it",
	"Flow Line": "Feels the flow on its sides",
	"Ripple Sense": "Feels who swims where",
	"Tide Clock": "Knows when the sea turns",
	"Deep Ear": "Hears the bottom of the sea",
	"Sea Reader": "Reads the whole sea",
	"Sieve Mouth": "Strains tiny food",
	"Comb Gills": "Eats while it breathes",
	"Throat Pouch": "Gulps a whole pond",
	"Food Net": "Spreads a net of slime",
	"Swarm Gulp": "Swallows whole swarms",
	"Bitter Blood": "Drinks the stinging sea",
	"Salt Beads": "Sweats out the sting",
	"Sting Mist": "Its breath keeps others away",
	"Bitter Milk": "Feeds its young the sting",
	"Burning Sweat": "Nobody bites it twice",
	"Belly Slide": "Slides on its belly",
	"Ice Hooks": "Never slips",
	"Snow Paddles": "Digs and swims through snow",
	"Long Tusks": "Opens the ice",
	"Ice Breaker": "Goes straight through",
	"Soft Hum": "Hums to its own kind",
	"Huddle Call": "Calls all to one warm heap",
	"Shared Alarm": "One sees it, all know it",
	"Joined Feelers": "Passes on what it learned",
	"One Mind": "Many bodies, one thought",
	"Warm Spots": "Feels warmth on its face",
	"Heat Eyes": "Sees who is warm",
	"Track Sight": "Sees where feet have been",
	"Ember Sight": "Sees the fire in the rock",
	"Stone Sight": "Sees through stone",
	"Slow Blood": "Hardly feels the cold",
	"Frost Crystals": "Wears the frost as armour",
	"Cold Breath": "Freezes its prey",
	"Ice Heart": "Rests between two beats",
	"Frozen Sleep": "Freezes and wakes again",
	"Warm Belly": "Keeps a coal inside",
	"Smoke Vents": "Lets the heat out",
	"Ash Coat": "Hides in grey dust",
	"Fire Glands": "Spits sparks",
	"Fire Breath": "Breathes fire",
	"Quick Skin": "Its wounds close fast",
	"Spare Limbs": "Has one leg too many",
	"Lost Tail": "Leaves its tail to the hunter",
	"Twin Heads": "One sleeps, one watches",
	"Endless Body": "Grows back from one piece",
	"Glow Spots": "Makes a little light",
	"Lure Lamp": "Lets the food come closer",
	"Light Beam": "Lights up what it looks at",
	"Flash Burst": "Blinds a hunter",
	"Light Speech": "Talks in light",
	"Shaded Eyes": "Sees through the glare",
	"Prism Eyes": "Sees more colours",
	"Bent Sight": "Sees around corners",
	"Mirror Eyes": "Dazzles who looks at it",
	"Light Weaver": "Paints pictures in the air",
	"Rot Gut": "Eats what is dead",
	"Mould Skin": "Wears a soft green fur",
	"Spore Cloud": "Hides in its own dust",
	"Root Threads": "Feeds through the ground",
	"Fungus Garden": "Grows food on its back",
	"Ray Skin": "Feeds on the rays",
	"Dark Coat": "Drinks in every ray",
	"Ray Sacs": "Saves rays for bad days",
	"Burning Touch": "Nobody holds it for long",
	"Inner Sun": "Glows with all it has eaten",
}

## The 30 answers of "The answers" in research/concept.md, name → the danger that calls them.
const ANSWERS := {
	"Hard Shell": "hunters",
	"Thorn Shell": "hunters",
	"Watch Eyes": "hunters",
	"Echo Clicks": "hunters",
	"Poison Bite": "hunters",
	"Burning Bite": "hunters",
	"Dust Plates": "storm",
	"Storm Anchor": "storm",
	"Storm Sense": "storm",
	"Storm Eyes": "storm",
	"Dust Filter": "storm",
	"Held Breath": "storm",
	"Winter Down": "cold",
	"Deep Down": "cold",
	"Heat Pits": "cold",
	"Snow Sight": "cold",
	"Quick Warmth": "cold",
	"Lava Belly": "cold",
	"Pale Skin": "heat",
	"Heat Shield": "heat",
	"Cooling Ears": "heat",
	"Shade Sense": "heat",
	"Water Store": "heat",
	"Salt Blood": "heat",
	"Fat Belt": "famine",
	"Double Belt": "famine",
	"Trail Nose": "famine",
	"Far Scent": "famine",
	"Long Sleep": "famine",
	"Endless Store": "famine",
}

## Words that tell the player about the game instead of the creature.
const GAME_WORDS: Array[String] = [
	"point",
	"points",
	"stat",
	"stats",
	"level",
	"levels",
	"ep",
	"xp",
	"hp",
	"ability",
	"abilities",
	"skill",
	"skills",
	"tier",
	"unlock",
	"unlocks",
	"upgrade",
	"bonus",
	"damage",
	"evolve",
	"mutation",
]

## The approved examples of "The words" in research/concept.md, used as they are.
const APPROVED := {
	"tool_hands":
	"Their hands had nothing left to carry. One of them picked up a stone and did not put it down.",
	"sun_sail":
	"At dawn a great skin opens on their backs and turns with the light. They eat standing still.",
	"winter_down":
	"The cold took the thin-skinned ones first. What is left wears its winter all year.",
}

## Words in a note that name its danger; "famine" may be told as hunger.
const DANGER_WORDS := {
	"hunters": ["hunter", "hunted", "hunt"],
	"storm": ["storm", "quake", "dust", "wind"],
	"cold": ["cold", "ice", "frost", "snow", "winter", "freez"],
	"heat": ["heat", "hot", "burn", "fire", "sun", "scorch"],
	"famine": ["famine", "hunger", "hungry", "starv", "lean"],
}

const DANGERS: Array[String] = ["hunters", "storm", "cold", "heat", "famine"]
## The dangers a land's hardship opens, from "Getting there and living there".
const HARDSHIP_DANGERS: Array[String] = ["cold", "famine", "heat", "hunters"]
const PLAIN_LINES: Array[String] = [
	"answer_taken",
	"answer_fading",
	"answer_faded",
	"mutation_offer",
	"mutation_kept",
	"mutation_let_go",
]


func test_every_trait_has_a_note_and_a_does_line() -> void:
	var names := _all_names()
	assert_eq(names.size(), _path_names().size() + ANSWERS.size())
	for name: String in names:
		var id := _id(name)
		assert_true(not ThreeTreeWords.note(id).is_empty(), "note of " + id)
		assert_true(not ThreeTreeWords.does(id).is_empty(), "does of " + id)


func test_no_two_notes_are_the_same() -> void:
	var seen := {}
	for name: String in _all_names():
		var note := ThreeTreeWords.note(_id(name))
		assert_true(not seen.has(note), "%s repeats %s" % [name, seen.get(note, "")])
		seen[note] = name


func test_a_note_is_one_or_two_sentences_of_at_most_160_characters() -> void:
	var sentence_end := RegEx.create_from_string("[.!?](\\s|$)")
	for name: String in _all_names():
		var note := ThreeTreeWords.note(_id(name))
		assert_true(note.length() <= 160, "%s: %d characters" % [name, note.length()])
		var sentences := sentence_end.search_all(note).size()
		assert_true(sentences >= 1 and sentences <= 2, "%s: %d sentences" % [name, sentences])


func test_a_does_line_is_at_most_40_characters() -> void:
	for name: String in _all_names():
		var does := ThreeTreeWords.does(_id(name))
		assert_true(does.length() <= 40, "%s: %s" % [name, does])


## The story tells a step as "The {species} grew {trait}, {trait_does}." (issue #668).
func test_every_step_has_its_own_to_phrase_of_at_most_40_characters() -> void:
	var seen := {}
	for name: String in _path_names():
		var to := ThreeTreeWords.to(_id(name))
		assert_true(to.begins_with("to ") and to.length() <= 40, "%s: %s" % [name, to])
		assert_true(not seen.has(to), "%s repeats %s" % [name, seen.get(to, "")])
		seen[to] = name
	assert_eq(seen.size(), _path_names().size())


## An answer is told by its answer_taken line, so it has no phrase for the evolved beat.
func test_an_answer_has_no_to_phrase() -> void:
	for name: String in ANSWERS:
		assert_eq(ThreeTreeWords.to(_id(name)), "", name)


func test_a_path_trait_does_what_the_concept_says_word_for_word() -> void:
	for name: String in _path_names():
		assert_eq(ThreeTreeWords.does(_id(name)), PATH_TRAITS[name], name)


func test_no_note_names_its_own_trait() -> void:
	for name: String in _all_names():
		var note := ThreeTreeWords.note(_id(name)).to_lower()
		assert_true(not note.contains(name.to_lower()), "%s: %s" % [name, note])


# A species can cross to the Sight path and keep its eyes, so no note may say it has none.
func test_no_note_says_the_creature_has_no_eyes() -> void:
	for name: String in _all_names():
		var note := ThreeTreeWords.note(_id(name)).to_lower()
		assert_true(not note.contains("no eyes"), "%s: %s" % [name, note])


func test_an_answer_names_its_danger() -> void:
	for name: String in ANSWERS:
		var note := ThreeTreeWords.note(_id(name)).to_lower()
		var named := false
		for word: String in DANGER_WORDS[ANSWERS[name]]:
			named = named or note.contains(word)
		assert_true(named, "%s: %s" % [name, note])


func test_the_approved_examples_are_used_as_they_are() -> void:
	for id: String in APPROVED:
		assert_eq(ThreeTreeWords.note(id), APPROVED[id], id)


func test_no_text_uses_a_game_word() -> void:
	for text: String in _all_texts():
		var words := _words_of(text)
		for word: String in GAME_WORDS:
			assert_true(not words.has(word), "%s: %s" % [word, text])


func test_every_line_has_three_variants_with_text_and_spoken() -> void:
	for line: String in PLAIN_LINES:
		_assert_three_variants(ThreeTreeWords.variants(line), line)
	for danger: String in DANGERS:
		_assert_three_variants(
			ThreeTreeWords.variants("danger_came", danger), "danger_came " + danger
		)
	for danger: String in HARDSHIP_DANGERS:
		_assert_three_variants(
			ThreeTreeWords.variants("arrived_harsh", danger), "arrived_harsh " + danger
		)


func test_a_line_uses_only_the_trait_and_land_placeholders() -> void:
	var brace := RegEx.create_from_string("\\{[^}]*\\}|[{}]")
	for text: String in _line_texts():
		for found: RegExMatch in brace.search_all(text):
			assert_true(
				found.get_string() in ["{trait}", "{land}"], "%s: %s" % [found.get_string(), text]
			)


## Many trait names are plural (Dust Plates, Heat Pits), so no verb or pronoun may
## have to agree with {trait}.
func test_no_line_makes_a_word_agree_with_the_trait() -> void:
	var singular_verb := RegEx.create_from_string("\\{trait\\} (was|is|has|does)\\b")
	for text: String in _line_texts():
		if not text.contains("{trait}"):
			continue
		assert_eq(singular_verb.search(text), null, text)
		for word: String in ["it", "its"]:
			assert_true(word not in _words_of(text), "%s: %s" % [word, text])


## The same answer can grow in two groups, and a mutation can bring an answer that a
## danger did call for, so a line speaks only of its own group.
func test_no_line_claims_what_other_groups_or_dangers_did() -> void:
	for text: String in _line_texts():
		for phrase: String in ["the others", "the rest", "nothing had asked", "never carried"]:
			assert_true(not text.to_lower().contains(phrase), "%s: %s" % [phrase, text])


func test_an_unknown_id_or_line_is_empty() -> void:
	assert_eq(ThreeTreeWords.note("no_such_trait"), "")
	assert_eq(ThreeTreeWords.does("no_such_trait"), "")
	assert_eq(ThreeTreeWords.to("no_such_trait"), "")
	assert_eq(ThreeTreeWords.variants("no_such_line").size(), 0)
	assert_eq(ThreeTreeWords.variants("danger_came", "no_such_danger").size(), 0)


func _assert_three_variants(variants: Array[Dictionary], label: String) -> void:
	assert_eq(variants.size(), 3, label)
	for variant: Dictionary in variants:
		for key: String in ["text", "spoken"]:
			var value: Variant = variant.get(key, "")
			assert_true(
				value is String and not (value as String).is_empty(), "%s %s" % [label, key]
			)


func _all_names() -> Array[String]:
	var names: Array[String] = []
	names.assign(_path_names() + ANSWERS.keys())
	return names


## The names of PATH_TRAITS that are traits of the part trees today.
func _path_names() -> Array[String]:
	var names: Array[String] = []
	for name: String in PATH_TRAITS:
		if not PartTraits.trait_by_id(_id(name)).is_empty():
			names.append(name)
	return names


func _id(name: String) -> String:
	return name.to_lower().replace(" ", "_")


func _all_texts() -> Array[String]:
	var texts: Array[String] = _line_texts()
	for name: String in _all_names():
		texts.append(ThreeTreeWords.note(_id(name)))
		texts.append(ThreeTreeWords.does(_id(name)))
		texts.append(ThreeTreeWords.to(_id(name)))
	return texts


func _line_texts() -> Array[String]:
	var all: Array[Dictionary] = []
	for line: String in PLAIN_LINES:
		all.append_array(ThreeTreeWords.variants(line))
	for danger: String in DANGERS:
		all.append_array(ThreeTreeWords.variants("danger_came", danger))
		all.append_array(ThreeTreeWords.variants("arrived_harsh", danger))
	var texts: Array[String] = []
	for variant: Dictionary in all:
		texts.append(variant.get("text", ""))
		texts.append(variant.get("spoken", ""))
	return texts


func _words_of(text: String) -> PackedStringArray:
	var words := PackedStringArray()
	for found: RegExMatch in RegEx.create_from_string("[a-z]+").search_all(text.to_lower()):
		words.append(found.get_string())
	return words
