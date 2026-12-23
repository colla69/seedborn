## The info box text of a tapped hex.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const RegionInfo := preload("res://src/game/region_info.gd")
const PredatorInfo := preload("res://src/game/predator_info.gd")
const ShrinkInfo := preload("res://src/game/shrink_info.gd")
const BiomeCatalog := preload("res://src/world/biome_catalog.gd")

const HOME := 0
const EMPTY := 1
const KIND := "reef_snapper"


## The map shows no predators, so their line stands high in the info, under the biome's
## line or the shrinking, and not under the conditions where it was easy to miss.
func test_the_predator_line_stands_above_what_grows_the_hex() -> void:
	var game := _game()
	for region_id: int in [HOME, EMPTY]:
		var lines := RegionInfo.text(game, _biomes(), region_id).split("\n")
		var predator := lines.find(PredatorInfo.text(game, region_id))
		assert_eq(predator, 2, "under the name and the biome's line: %s" % [lines])
		assert_true(predator < _grows_by(lines), "%d: above Grows by: %s" % [region_id, lines])


func test_the_predator_line_stands_under_the_shrinking() -> void:
	var game := _game()
	game.last_deaths = {HOME: {GameState.DEATH_PREDATORS: 500}}
	game.last_births = {HOME: 0}
	var shrink := ShrinkInfo.text(game, HOME)
	assert_true(not shrink.is_empty(), "the hex shrinks")
	var text := RegionInfo.text(game, _biomes(), HOME)
	var predator := text.find(PredatorInfo.text(game, HOME))
	assert_true(text.find(shrink) < predator, text)
	assert_true(predator < text.find("Grows by"), text)


func test_a_hex_without_predators_names_none() -> void:
	var game := _game()
	game.predators = {}
	var text := RegionInfo.text(game, _biomes(), HOME)
	assert_true(not text.contains("eat "), text)
	assert_true(text.contains("Grows by"), text)


func _game() -> GameState:
	var game := GameState.new_game(3, true)
	game.populations = {HOME: 6000}
	game.predators = {HOME: {"kind": KIND, "count": 5}, EMPTY: {"kind": KIND, "count": 2}}
	game.last_deaths = {}
	game.last_births = {}
	return game


func _grows_by(lines: PackedStringArray) -> int:
	for index: int in lines.size():
		if lines[index].begins_with("Grows by"):
			return index
	return -1


func _biomes() -> Dictionary:
	var biomes := {}
	for biome: Dictionary in BiomeCatalog.load_file(BiomeCatalog.DEFAULT_PATH).biomes:
		biomes[biome["id"]] = biome
	return biomes
