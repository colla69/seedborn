## A land of the start region's biome, closed to them, is never told by the bare name of the
## land where life began (issue #224). Seed 42 woke in the Plains and its book read "Next to
## the Deep Caves lay the Plains, and it was closed to them.", as if they could not go home.
extends "res://tests/test_case.gd"

const GameState := preload("res://src/game/game_state.gd")
const Narration := preload("res://src/story/narration.gd")
const HomeLands := preload("res://src/story/home_lands.gd")
const PrintStories := preload("res://tools/print_stories.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")


func test_a_closed_home_biome_land_is_not_named_like_the_start_region() -> void:
	var checked := 0
	for world_seed: int in PrintStories.MILD_SEEDS:
		checked += _check(_played(world_seed, true))
	for world_seed: int in PrintStories.WILD_SEEDS:
		checked += _check(_played(world_seed, false))
	# Most printout seeds tell such a land; seed 42 in a want and in the traits that open it.
	assert_true(checked >= 2, "no want or unlock named another land of the home biome")


## The number of wants and unlocks of the game that name another region of the start
## region's biome.
func _check(game: RefCounted) -> int:
	var home: String = game._region_names[game.start_region]
	var checked := 0
	for entry: Dictionary in game.narration.record:
		var region := -1
		var name := ""
		if entry["kind"] == Narration.RECORD_BEAT and entry["thread"] == HomeLands.WANT:
			region = entry["subject"]
			name = entry["slots"]["region"]
		elif entry["kind"] == Narration.RECORD_CHOICE and entry.get("why", {}).has("opens"):
			region = entry["why"]["opens"]
			name = entry["why"]["opens_name"]
		if region < 0 or not _home_biome_elsewhere(game, region):
			continue
		checked += 1
		assert_true(
			name != home,
			"seed %d: region %d is told as the %s" % [game.world_seed, region, name]
		)
	return checked


static func _home_biome_elsewhere(game: RefCounted, region_id: int) -> bool:
	var regions: Array = game.region_map.regions
	return (
		region_id != game.start_region
		and regions[region_id]["biome"] == regions[game.start_region]["biome"]
	)


static func _played(world_seed: int, mild: bool) -> RefCounted:
	var game: RefCounted = GameState.new_game(world_seed, mild)
	for turn: int in PrintStories.BOOK_TURNS:
		if game.populations.is_empty():
			break
		ScriptedPlay.play_turn(game)
	return game
