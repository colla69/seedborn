## A game whose species is in danger, for tests of Remedies and the hints built on it.
##
##   var game := DangerGame.make()  # Remedies.for_region(game, 0) names SHIELD, then SECOND
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")
const OpenMap := preload("res://tests/game/open_map.gd")
const BoxedIn := preload("res://tests/game/boxed_in.gd")

const LIFE := 5000
## The first steps of the trees of seed 3 that keep the most alive under the flare, the
## most first. Each costs 5 EP. Copper Blood helps too, less, so the cap of two cuts it.
const SHIELD := "ray_skin"
const SHIELD_NAME := "Ray Skin"
const SECOND := "quick_skin"
const SECOND_NAME := "Quick Skin"


## A game on seed 3 on the three trees, home everywhere, LIFE in region 0 alone, no rivals,
## 12 EP, under a solar flare on every region now.
static func make() -> RefCounted:
	var game := FitTraits.without_drift(OpenMap.home_everywhere(GameState.new_game(3, true)))
	return _in_danger(game, 0)


## The same danger in the start region of the first BoxedIn seed: home is closed in, and
## a step of a tree opens a neighbour.
static func boxed_in() -> RefCounted:
	var game := FitTraits.without_drift(GameState.new_game(BoxedIn.seeds(1)[0], true))
	return _in_danger(game, game.start_region)


static func _in_danger(game: RefCounted, region_id: int) -> RefCounted:
	game.starting_count = 1
	game.populations = {region_id: LIFE}
	game.evolution_points = 12
	game.rivals = [] as Array[Dictionary]
	game.pending_choice = GameState.NO_CHOICE
	var everywhere: Array = range(game.region_map.regions.size())
	game.events = [
		{
			"event_id": "solar_flare",
			"start_turn": game.turn,
			"end_turn": game.turn + 1,
			"regions": everywhere
		}
	]
	game.three._changed()
	return game
