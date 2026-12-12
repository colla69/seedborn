## What the globe page tells about a planet: a short ambient text and one row per biome on
## its map, with the lines the writer keeps in data/planet_words.json. Plain data, no nodes.
## Every pick draws on its own child seed, so the description never shifts a generator.
##
##   var text := PlanetDescription.ambient(world_seed, planet)
##   for row: Dictionary in PlanetDescription.biome_rows(world_seed, map): print(row["line"])
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")
const Story := preload("res://src/evolution/story.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")

const WORDS_PATH := "res://data/planet_words.json"
const SEED_LABEL := "planet_description"
## A dial at one of these levels is striking enough for a third sentence of the ambient.
const STRIKING_LEVELS: Array[int] = [Planet.LEVEL_MIN, Planet.LEVEL_MAX]

static var _words: Dictionary = {}
## Biome id → its name, from data/biomes.json.
static var _names: Dictionary = {}


## Two or three sentences: an opening, one about the planet's liquid, and one about a dial
## at its lowest or highest level when the planet has one.
static func ambient(world_seed: int, planet: Planet) -> String:
	var lines: Dictionary = _loaded()["ambient"]
	var rng := _rng(world_seed, "ambient")
	var sentences: Array[String] = [
		rng.pick(lines["opening"]),
		rng.pick(lines["liquid"][planet.liquid]),
	]
	var striking := _striking_keys(planet)
	if not striking.is_empty():
		sentences.append(rng.pick(lines["striking"][rng.pick(striking)]))
	return " ".join(sentences).format(_placeholders(planet))


## One {"id", "name", "share", "line"} per biome on the map, largest share first. The
## shares are whole percents of the regions and add up to exactly 100.
static func biome_rows(world_seed: int, region_map: RefCounted) -> Array[Dictionary]:
	var counts := _counts(region_map)
	var shares := _percents(counts)
	var lines: Dictionary = _loaded()["biomes"]
	var rows: Array[Dictionary] = []
	for id: String in counts:
		var rng := _rng(world_seed, "biome:" + id)
		rows.append(
			{"id": id, "name": _biome_names()[id], "share": shares[id], "line": rng.pick(lines[id])}
		)
	rows.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			if a["share"] != b["share"]:
				return int(a["share"]) > int(b["share"])
			return String(a["name"]) < String(b["name"])
	)
	return rows


static func _rng(world_seed: int, part: String) -> SeedRng:
	return SeedRng.new(SeedRng.derive(SeedRng.derive(world_seed, SEED_LABEL), part))


## Keys such as "radiation:4", in the order of Planet.LEVEL_DIALS.
static func _striking_keys(planet: Planet) -> Array[String]:
	var keys: Array[String] = []
	for dial: String in Planet.LEVEL_DIALS:
		var level: int = planet.get(dial)
		if level in STRIKING_LEVELS:
			keys.append("%s:%d" % [dial, level])
	return keys


static func _placeholders(planet: Planet) -> Dictionary:
	var words := {"liquid": Story.LIQUID_WORDS[planet.liquid]}
	for dial: String in Planet.LEVEL_DIALS:
		words[dial] = Story.LEVEL_WORDS[dial][planet.get(dial)]
	return words


## Biome id → its number of regions, in the order the biomes first appear on the map.
static func _counts(region_map: RefCounted) -> Dictionary:
	var counts := {}
	for region: Dictionary in region_map.regions:
		counts[region["biome"]] = int(counts.get(region["biome"], 0)) + 1
	return counts


## Largest remainder: floor every percent, then give the missing points to the biomes that
## lost the most to the floor, so the shares add up to 100.
static func _percents(counts: Dictionary) -> Dictionary:
	var total := 0
	for id: String in counts:
		total += int(counts[id])
	var shares := {}
	var given := 0
	for id: String in counts:
		shares[id] = floori(int(counts[id]) * 100.0 / total)
		given += int(shares[id])
	var by_remainder: Array = counts.keys()
	by_remainder.sort_custom(
		func(a: String, b: String) -> bool:
			var left := int(counts[a]) * 100 % total
			var right := int(counts[b]) * 100 % total
			return left > right if left != right else a < b
	)
	for index: int in 100 - given:
		shares[by_remainder[index]] += 1
	return shares


static func _loaded() -> Dictionary:
	if _words.is_empty():
		_words = JSON.parse_string(FileAccess.get_file_as_string(WORDS_PATH))
	return _words


static func _biome_names() -> Dictionary:
	if _names.is_empty():
		for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
			_names[biome["id"]] = biome["name"]
	return _names
