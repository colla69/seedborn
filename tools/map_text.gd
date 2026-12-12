## Prints the region map of each seed as text, one letter per biome, and how many of
## seeds 1–50 give each possible biome at least 2% of the map.
##
##   ./scripts/godot.sh --headless --path . --script res://tools/map_text.gd -- 1 42 7
extends SceneTree

const RegionMap := preload("res://src/world/region_map.gd")
const PlanetGenerator := preload("res://src/world/planet_generator.gd")

const LETTERS := {
	"plains": ".",
	"highlands": "H",
	"deep_caves": "C",
	"open_sea": "~",
	"shallows": "s",
	"ice_sheet": "I",
	"volcanic_vents": "V",
	"lava_field": "L",
	"crystal_spires": "X",
	"dust_desert": "d",
}
const MIN_SHARE := 0.02
const SEEDS := 50


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		_print_map(int(arg))
	for mild: bool in [true, false]:
		_print_coverage(mild)
	quit()


func _print_map(world_seed: int) -> void:
	var planet := PlanetGenerator.generate(world_seed, true)
	var map := RegionMap.generate(world_seed, planet)
	print("seed %d (mild): %s" % [world_seed, planet.to_dict()])
	for row: int in RegionMap.ROWS:
		var line := " " if row % 2 == 1 else ""
		for column: int in RegionMap.COLUMNS:
			line += LETTERS[map.regions[row * RegionMap.COLUMNS + column]["biome"]]
		print(line)
	print("")


func _print_coverage(mild: bool) -> void:
	var seeds_with := {}
	var seeds_possible := {}
	var shortfalls: Array[String] = []
	for world_seed: int in range(1, SEEDS + 1):
		var planet := PlanetGenerator.generate(world_seed, mild)
		var map := RegionMap.generate(world_seed, planet)
		var counts := {}
		for region: Dictionary in map.regions:
			counts[region["biome"]] = counts.get(region["biome"], 0) + 1
		for entry: Dictionary in RegionMap.possible_biomes(planet):
			var biome: String = entry["id"]
			seeds_possible[biome] = seeds_possible.get(biome, 0) + 1
			var share: float = counts.get(biome, 0) / float(map.regions.size())
			if share >= MIN_SHARE:
				seeds_with[biome] = seeds_with.get(biome, 0) + 1
			else:
				shortfalls.append("%d:%s %.3f" % [world_seed, biome, share])
	print("mild %s: seeds with >= 2%% of each possible biome" % mild)
	for biome: String in LETTERS:
		print(
			(
				"  %s %s: %d of %d"
				% [LETTERS[biome], biome, seeds_with.get(biome, 0), seeds_possible.get(biome, 0)]
			)
		)
	print("  short: %s" % ", ".join(shortfalls))
