## The planet's surface as a hex grid of regions, the board of chapter 1. Plain data, no nodes.
## Each region is {"id", "biome", "neighbors", "dials", "height", "warmth", "wetness"}:
## dials are the planet's dials with the biome's modifiers added, every level kept within
## the planet's scale; the three layers, each 0 to 1, are what the biome follows from.
##
##   var map := RegionMap.generate(world_seed, planet)
##   var home := RegionMap.start_region(world_seed, planet, map)
extends RefCounted

const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")
const ChemistryPicker := preload("res://src/evolution/chemistry_picker.gd")
const SkillTree := preload("res://src/evolution/skill_tree.gd")

const MapLayers := preload("res://src/world/map_layers.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

## The globe unrolled: the only place the map's size is set. Both stay even, so the hex
## across a pole is half the row away and odd rows line up when the map wraps.
const COLUMNS := 64
const ROWS := 40
## The size of the maps that the tests make, unless a test file sets FULL_MAP. A new game
## on the full map takes about 310 ms, and the suite starts hundreds of them. Both even,
## as on the full map.
const TEST_COLUMNS := 8
const TEST_ROWS := 6
const FIRST_UNLOCK_TIER := 1
const START_REGION_LABEL := "start_region"
const START_BIOME_LABEL := "start_biome"

## The biome rules' thresholds. A share is a share of all hexes, ranked by height.
const SEA_SHARE := 0.4
const OPEN_SEA_SHARE := 0.25
const ICE_WARMTH_BELOW := 0.15
const LAVA_WARMTH_ABOVE := 0.85
const HIGHLANDS_SHARE := 0.12
## The share of the highlands band, with the highest wetness noise, that is crystal spires.
const CRYSTAL_SHARE_OF_HIGHLANDS := 0.33
## A hex this much higher than the mean of its neighbours is a ridge.
const RIDGE_RISE := 0.04
const CAVES_SHARE := 0.08
const DESERT_WETNESS_BELOW := 0.25
const NO_LIQUID := "none"

## The size of the maps that generate() makes: always COLUMNS × ROWS in the game. Only the
## tests change it, through use_size().
static var columns := COLUMNS
static var rows := ROWS
static var _catalog: RefCounted
## Each hex's neighbors_of, worked out once: the grid changes only with use_size().
static var _neighbors: Array = []

## In id order: region i sits at column i % columns, row i / columns.
var regions: Array[Dictionary] = []
## biome_regions(), kept from its first call.
var _biome_regions := {}


## Each hex's biome follows from its height, warmth and wetness, which the seed makes.
static func generate(world_seed: int, planet: Planet) -> RefCounted:
	var neighbors := _grid_neighbors()
	var layers := _layers(world_seed, planet, neighbors)
	var biome_ids := _place_biomes(layers, neighbors, planet)
	var planet_dials := planet.to_dict()
	var dials_of := {}
	for entry: Dictionary in possible_biomes(planet):
		dials_of[entry["id"]] = _apply(planet_dials, entry["modifiers"])
	var map: RefCounted = load("res://src/world/region_map.gd").new()
	for id: int in columns * rows:
		var biome := biome_ids[id]
		(
			map
			. regions
			. append(
				{
					"id": id,
					"biome": biome,
					"neighbors": neighbors[id].duplicate(),
					"dials": dials_of[biome].duplicate(),
					"height": layers["height"][id],
					"warmth": layers["warmth"][id],
					"wetness": layers["wetness"][id],
				}
			)
		)
	return map


## A region where most tier 1 traits of the skill tree fit, the first traits the species
## can unlock. The seed of life fits everywhere, so it cannot choose. The best count often
## ties across several biomes, so the seed first picks one of them, each with the same
## chance: picking among all tied hexes would favour the largest biome. Within that biome
## it prefers an inner hex, one whose neighbours all share its biome, since ids run row by
## row from the north pole and the lowest one lies near it.
static func start_region(world_seed: int, planet: Planet, map: RefCounted) -> int:
	var chemistry_id: String = ChemistryPicker.chemistry(world_seed, planet)["id"]
	var tree := SkillTree.build(world_seed, planet, map)
	var starting := tree.filter(
		func(entry: Dictionary) -> bool: return int(entry["tier"]) == FIRST_UNLOCK_TIER
	)
	# A region's dials follow from its biome alone.
	var fits: Dictionary = map.by_biome(_fit_count.bind(map, starting, chemistry_id))
	var best: int = fits.values().max()
	var tied_biomes: Array[String] = []
	for region: Dictionary in map.regions:
		if fits[region["id"]] == best and not tied_biomes.has(region["biome"]):
			tied_biomes.append(region["biome"])
	tied_biomes.sort()
	var biome: String = SeedRng.new(SeedRng.derive(world_seed, START_BIOME_LABEL)).pick(tied_biomes)
	return start_region_in(world_seed, map, biome)


## The start region within the biome: an inner hex when the biome has one, drawn by the seed.
static func start_region_in(world_seed: int, map: RefCounted, biome: String) -> int:
	var candidates: Array[int] = []
	var inner: Array[int] = []
	for region: Dictionary in map.regions:
		if region["biome"] == biome:
			candidates.append(region["id"])
			if map.is_inner(region["id"]):
				inner.append(region["id"])
	if not inner.is_empty():
		candidates = inner
	return SeedRng.new(SeedRng.derive(world_seed, START_REGION_LABEL)).pick(candidates)


## Each biome on the map → the id of its first region. Worked out on the first call and
## kept: no code changes a region's biome after generate(). A test that does so later
## calls forget_biomes().
func biome_regions() -> Dictionary:
	if _biome_regions.is_empty():
		for region: Dictionary in regions:
			if not _biome_regions.has(region["biome"]):
				_biome_regions[region["biome"]] = region["id"]
	return _biome_regions


## Makes the next biome_regions() look at the regions again.
func forget_biomes() -> void:
	_biome_regions = {}


## True when every neighbour of the region has its biome.
func is_inner(region_id: int) -> bool:
	var biome: String = regions[region_id]["biome"]
	return regions[region_id]["neighbors"].all(
		func(other: int) -> bool: return regions[other]["biome"] == biome
	)


static func _fit_count(id: int, map: RefCounted, traits: Array, chemistry_id: String) -> int:
	var dials: Dictionary = map.regions[id]["dials"].duplicate()
	dials[Conditions.CHEMISTRY_DIAL] = chemistry_id
	var count := 0
	for entry: Dictionary in traits:
		if Conditions.meets(dials, entry["requires"]):
			count += 1
	return count


## Each region id with value_of(id), for a value that depends on the region only through
## its biome. The map has thousands of regions, so value_of runs once per biome.
func by_biome(value_of: Callable) -> Dictionary:
	var of_biome := {}
	var values := {}
	for region: Dictionary in regions:
		if not of_biome.has(region["biome"]):
			of_biome[region["biome"]] = value_of.call(region["id"])
		values[region["id"]] = of_biome[region["biome"]]
	return values


## The given regions and their neighbors, lowest id first.
func near(region_ids: Array) -> Array[int]:
	var found := {}
	for region_id: int in region_ids:
		found[region_id] = true
		for neighbor: int in regions[region_id]["neighbors"]:
			found[neighbor] = true
	var ids: Array[int] = []
	ids.assign(found.keys())
	ids.sort()
	return ids


## Every catalog biome whose requires the planet meets, in catalog order.
static func possible_biomes(planet: Planet) -> Array[Dictionary]:
	var dials := planet.to_dict()
	return _shipped_catalog().biomes.filter(
		func(entry: Dictionary) -> bool: return Conditions.meets(dials, entry["requires"])
	)


## The ids of the hexes next to id, lowest first. Odd rows sit half a hex to the right.
## The map is a globe unrolled: it wraps east to west, and a hex in the first or last row
## also neighbours the hex across the pole, half the row away. Rows do not wrap.
static func neighbors_of(id: int) -> Array[int]:
	var column := id % columns
	var row := floori(id / float(columns))
	var shift := row % 2
	var offsets: Array[Vector2i] = [
		Vector2i(-1, 0),
		Vector2i(1, 0),
		Vector2i(shift - 1, -1),
		Vector2i(shift, -1),
		Vector2i(shift - 1, 1),
		Vector2i(shift, 1),
	]
	var found: Array[int] = []
	for offset: Vector2i in offsets:
		var r := row + offset.y
		if r >= 0 and r < rows:
			found.append(r * columns + posmod(column + offset.x, columns))
	if row == 0 or row == rows - 1:
		found.append(row * columns + (column + floori(columns / 2.0)) % columns)
	found.sort()
	return found


## Makes the maps of generate() new_columns × new_rows. Only for the tests.
static func use_size(new_columns: int, new_rows: int) -> void:
	if new_columns == columns and new_rows == rows:
		return
	columns = new_columns
	rows = new_rows
	_neighbors.clear()


static func _grid_neighbors() -> Array:
	if _neighbors.is_empty():
		for id: int in columns * rows:
			_neighbors.append(neighbors_of(id))
	return _neighbors


static func _layers(world_seed: int, planet: Planet, neighbors: Array) -> Dictionary:
	var height := MapLayers.height(world_seed, columns, rows)
	var height_rank := _ranks(height)
	var has_liquid := planet.liquid != NO_LIQUID
	var is_sea := _sea(height_rank, has_liquid)
	var noise := MapLayers.wetness_noise(world_seed, columns, rows)
	return {
		"height": height,
		"warmth": MapLayers.warmth(world_seed, planet.temperature, columns, rows),
		"wetness_noise": noise,
		"wetness": MapLayers.wetness(noise, is_sea, neighbors, has_liquid),
		"is_sea": is_sea,
		"height_rank": height_rank,
	}


## With liquid, the lowest SEA_SHARE of hexes by height are sea.
static func _sea(height_rank: PackedFloat32Array, has_liquid: bool) -> Array[bool]:
	var found: Array[bool] = []
	for rank: float in height_rank:
		found.append(has_liquid and rank < SEA_SHARE)
	return found


## Each hex's place among all hexes by value, from 0.0 for the lowest to below 1.0. On a
## tie, the lower id ranks lower.
static func _ranks(values: PackedFloat32Array) -> PackedFloat32Array:
	var order: Array[int] = []
	for id: int in values.size():
		order.append(id)
	order.sort_custom(
		func(a: int, b: int) -> bool:
			return values[a] < values[b] or (values[a] == values[b] and a < b)
	)
	var found := PackedFloat32Array()
	found.resize(values.size())
	for place: int in order.size():
		found[order[place]] = place / float(order.size())
	return found


## The biome id of each hex: the first rule that names a biome the planet can have.
static func _place_biomes(layers: Dictionary, neighbors: Array, planet: Planet) -> Array[String]:
	var possible := {}
	for entry: Dictionary in possible_biomes(planet):
		possible[entry["id"]] = true
	var height: PackedFloat32Array = layers["height"]
	var is_sea: Array[bool] = layers["is_sea"]
	var ridge := _ridges(height, neighbors)
	var land_median := _land_median(height, is_sea)
	var crystal := _crystal_band(layers)
	var found: Array[String] = []
	for id: int in height.size():
		var rules: Array[String] = []
		if is_sea[id]:
			rules = _sea_rules(id, layers, ridge, neighbors)
		else:
			rules = _land_rules(id, layers, ridge, land_median, crystal)
		for biome: String in rules:
			if possible.has(biome):
				found.append(biome)
				break
	return found


static func _sea_rules(
	id: int, layers: Dictionary, ridge: Array[bool], neighbors: Array
) -> Array[String]:
	var rules: Array[String] = []
	if ridge[id] or neighbors[id].any(func(other: int) -> bool: return ridge[other]):
		rules.append("volcanic_vents")
	if layers["height_rank"][id] >= OPEN_SEA_SHARE:
		rules.append("shallows")
	rules.append("open_sea")
	return rules


static func _land_rules(
	id: int, layers: Dictionary, ridge: Array[bool], land_median: float, crystal: Dictionary
) -> Array[String]:
	var rank: float = layers["height_rank"][id]
	var warmth: float = layers["warmth"][id]
	var rules: Array[String] = []
	if warmth < ICE_WARMTH_BELOW:
		rules.append("ice_sheet")
	if warmth > LAVA_WARMTH_ABOVE and layers["height"][id] > land_median:
		rules.append("lava_field")
	if rank >= 1.0 - HIGHLANDS_SHARE:
		if crystal.has(id):
			rules.append("crystal_spires")
		rules.append("highlands")
	if ridge[id]:
		rules.append("volcanic_vents")
	if rank >= 1.0 - HIGHLANDS_SHARE - CAVES_SHARE:
		rules.append("deep_caves")
	if layers["wetness"][id] < DESERT_WETNESS_BELOW:
		rules.append("dust_desert")
	rules.append("plains")
	return rules


## Hexes more than RIDGE_RISE above the mean height of their neighbours.
static func _ridges(height: PackedFloat32Array, neighbors: Array) -> Array[bool]:
	var found: Array[bool] = []
	for id: int in height.size():
		var sum := 0.0
		for other: int in neighbors[id]:
			sum += height[other]
		found.append(height[id] - sum / neighbors[id].size() > RIDGE_RISE)
	return found


static func _land_median(height: PackedFloat32Array, is_sea: Array[bool]) -> float:
	var land: Array[float] = []
	for id: int in height.size():
		if not is_sea[id]:
			land.append(height[id])
	land.sort()
	return land[floori(land.size() / 2.0)]


## The ids of the highlands band with the highest wetness noise, as a set.
static func _crystal_band(layers: Dictionary) -> Dictionary:
	var band: Array[int] = []
	for id: int in layers["height_rank"].size():
		if layers["height_rank"][id] >= 1.0 - HIGHLANDS_SHARE:
			band.append(id)
	var noise: PackedFloat32Array = layers["wetness_noise"]
	band.sort_custom(func(a: int, b: int) -> bool: return noise[a] > noise[b])
	var found := {}
	for place: int in roundi(band.size() * CRYSTAL_SHARE_OF_HIGHLANDS):
		found[band[place]] = true
	return found


static func _apply(planet_dials: Dictionary, modifiers: Dictionary) -> Dictionary:
	var dials := planet_dials.duplicate(true)
	for dial: String in modifiers:
		dials[dial] = clampi(dials[dial] + int(modifiers[dial]), Planet.LEVEL_MIN, Planet.LEVEL_MAX)
	return dials


static func _shipped_catalog() -> RefCounted:
	if _catalog == null:
		_catalog = BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH)
		assert(_catalog.errors.is_empty(), str(_catalog.errors))
	return _catalog
