## Who the species is, for the species sheet: its lifespan, where its speck landed and on
## what kind of world, one sentence for each trait kind, and a closing line. The words come
## from data/species_words.json, picked with the seed, so the same seed and the same traits
## give the same text. A new trait rewrites only the sentence of its kind.
##
##   label.text = SpeciesDescription.of(game)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")
const Lifespan := preload("res://src/game/lifespan.gd")
const GameState := preload("res://src/game/game_state.gd")

const WORDS_PATH := "res://data/species_words.json"
const LABEL := "species_description"
## The trait kinds with a sentence of their own, in the order the text tells them. The
## origin kind has the origin line instead.
const KINDS: Array[String] = ["body", "metabolism", "sense"]
## The number of world words in the origin line.
const WORLD_WORDS := 2
const VOWELS := "aeiou"

static var _words: Dictionary = {}


static func of(game: RefCounted) -> String:
	var base := SeedRng.derive(game.world_seed, LABEL)
	var sentences := PackedStringArray([_lifespan_line(game), _origin_line(game, base)])
	sentences.append_array(_kind_lines(game, base))
	sentences.append(_closing_line(game, base))
	return " ".join(sentences)


## The data of data/species_words.json, read once.
static func words() -> Dictionary:
	if _words.is_empty():
		_words = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
	return _words


static func _lifespan_line(game: RefCounted) -> String:
	var years := Lifespan.rounded(Lifespan.of_species(game))
	return "The %s live about %s years." % [game.species_name, GameState.grouped(years)]


static func _origin_line(game: RefCounted, base: int) -> String:
	var rng := SeedRng.new(SeedRng.derive(base, "origin"))
	var line: String = rng.pick(words()["origin"])
	var biome: String = game.region_map.regions[game.start_region]["biome"]
	var world := ", ".join(_world_words(game.planet, SeedRng.new(SeedRng.derive(base, "world"))))
	var article := "an" if VOWELS.contains(world.left(1)) else "a"
	return line.format({"biome": game.biome_name(biome), "a_world": "%s %s" % [article, world]})


## The words of the dials farthest from the middle level, the most telling first; the seed
## breaks a tie.
static func _world_words(planet: Planet, rng: SeedRng) -> PackedStringArray:
	var dials: Array[String] = Planet.LEVEL_DIALS.duplicate()
	for index: int in range(dials.size() - 1, 0, -1):
		var other := rng.next_int(index + 1)
		var held := dials[index]
		dials[index] = dials[other]
		dials[other] = held
	var middle := floori((Planet.LEVEL_MIN + Planet.LEVEL_MAX) / 2.0)
	var chosen := PackedStringArray()
	for _round: int in WORLD_WORDS:
		var best := ""
		for dial: String in dials:
			if best == "" or _distance(planet, dial, middle) > _distance(planet, best, middle):
				best = dial
		dials.erase(best)
		chosen.append(words()["world"][best][int(planet.get(best))])
	return chosen


static func _distance(planet: Planet, dial: String, middle: int) -> int:
	return absi(int(planet.get(dial)) - middle)


## The trait line of the newest trait of each kind, then one sentence that joins the bare
## fragments of the kinds with no trait yet.
static func _kind_lines(game: RefCounted, base: int) -> PackedStringArray:
	var newest := {}
	for entry: Dictionary in game.species_traits():
		newest[entry.get("kind", "")] = entry
	var lines := PackedStringArray()
	var bare := PackedStringArray()
	for kind: String in KINDS:
		if newest.has(kind):
			lines.append(trait_line(newest[kind]))
		else:
			var rng := SeedRng.new(SeedRng.derive(base, "bare_" + kind))
			bare.append(rng.pick(words()["bare"][kind]))
	if not bare.is_empty():
		lines.append(_joined(bare))
	return lines


## The sentence of a trait: its own line for a trait of data/traits.json, or the line of
## its part with its material for a trait made from a part and a material.
static func trait_line(entry: Dictionary) -> String:
	if words()["trait"].has(entry["id"]):
		return words()["trait"][entry["id"]]
	return String(words()["part"][entry["part"]]).format({"material": entry["material"]})


## "soft", "slow", "blind" → "Soft, slow and blind."
static func _joined(fragments: PackedStringArray) -> String:
	var text := fragments[fragments.size() - 1]
	if fragments.size() > 1:
		text = "%s and %s" % [", ".join(fragments.slice(0, fragments.size() - 1)), text]
	return "%s%s." % [text.left(1).to_upper(), text.substr(1)]


static func _closing_line(game: RefCounted, base: int) -> String:
	var rng := SeedRng.new(SeedRng.derive(base, "closing"))
	return rng.pick(words()["closing"]["met" if met(game) else "unmet"])


## Whether a rival or a predator has met the species: a rival's choice opened or a fight
## was fought, or the species lives in a region that predators hunt.
static func met(game: RefCounted) -> bool:
	if not game.contact.answers.is_empty() or not game.contact.fights.is_empty():
		return true
	for region_id: int in game.predators:
		if game.populations.get(region_id, 0) > 0:
			return true
	return false
