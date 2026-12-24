## A game whose species is in danger, for tests of Remedies and the hints built on it.
##
##   var game := DangerGame.make()  # Remedies.for_region(game, 0) names "shield"
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")
const FitTraits := preload("res://tests/game/fit_traits.gd")

const LIFE := 5000
const SHIELD := "shield"


## A game on seed 3 on level lands, LIFE in region 0 alone, no rivals, under an event on
## every region now. The species fits 30%; the tree holds a shield of full fit it can buy
## with its 12 EP, a parent that helps nothing, a trait closed by the fixture and one
## whose parent is missing, both of full fit.
static func make() -> RefCounted:
	# Old tree: goes with its code
	var plain := GameState.new_game(3, true, false)
	var game := FitTraits.without_drift(FitTraits.level_lands(plain))
	game.tree = [
		_entry(FitTraits.at(30), "fixture", {}),
		_entry(FitTraits.full(), SHIELD, {}),
		_entry(FitTraits.none(), "parent", {}),
		_entry(FitTraits.full(), "closed", {"excludes": ["fixture"]}),
		_entry(FitTraits.full(), "orphan", {"after": ["parent"]}),
	]
	game.unlocked = ["fixture"] as Array[String]
	game.starting_count = 1
	game.populations = {0: LIFE}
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
	return game


## A tier 1 trait of FitTraits with the id, its name the id with a capital.
static func add_trait(game: RefCounted, fixture: Dictionary, id: String) -> void:
	game.tree.append(_entry(fixture, id, {}))


static func _entry(fixture: Dictionary, id: String, more: Dictionary) -> Dictionary:
	var entry := fixture.duplicate()
	entry.merge({"id": id, "name": id.capitalize(), "tier": 1, "kind": "body"})
	entry.merge({"description": "A test trait.", "material": "", "part": ""})
	entry.merge(more)
	return entry
