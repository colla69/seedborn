extends "res://tests/test_case.gd"

const SpreadPatch := preload("res://src/game/spread_patch.gd")
const PatchGame := preload("res://tests/game/patch_game.gd")


func test_a_spread_of_600_settles_three_hexes_200_each() -> void:
	var game := PatchGame.make()
	var target := PatchGame.target()
	assert_true(game.spread(PatchGame.source(), target), "spread")
	assert_eq(game.populations[PatchGame.source()], 600)
	assert_eq(game.populations[target], 200)
	for id: int in PatchGame.empty_ones():
		assert_eq(game.populations.get(id, 0), 200, "free neighbour %d" % id)


func test_a_spread_of_200_settles_only_the_tapped_hex() -> void:
	var game := PatchGame.make()
	game.populations[PatchGame.source()] = 400
	assert_true(game.spread(PatchGame.source(), PatchGame.target()), "spread")
	assert_eq(game.populations[PatchGame.target()], 200)
	for id: int in PatchGame.empty_ones():
		assert_true(not game.populations.has(id), "free neighbour %d stays empty" % id)


func test_a_spread_of_400_settles_two_hexes() -> void:
	var game := PatchGame.make()
	assert_eq(SpreadPatch.patch(game, PatchGame.target(), 400).size(), 2)
	assert_eq(SpreadPatch.patch(game, PatchGame.target(), 500).size(), 2)


func test_the_remainder_goes_to_the_tapped_hex() -> void:
	var game := PatchGame.make()
	var shares := SpreadPatch.shares_of(game, PatchGame.target(), 700)
	assert_eq(shares[PatchGame.target()], 300)
	for id: int in PatchGame.empty_ones():
		assert_eq(shares[id], 200)


func test_closed_rival_and_held_hexes_are_never_added() -> void:
	var game := PatchGame.make()
	var free := PatchGame.empty_ones()
	PatchGame.close(game, free[0])
	game.rivals[0]["populations"][free[1]] = 1000
	var patch := SpreadPatch.patch(game, PatchGame.target(), 600)
	assert_eq(patch, [PatchGame.target()] as Array[int])
	for id: int in PatchGame.held():
		assert_true(not patch.has(id), "held %d" % id)


func test_the_best_fitting_extras_come_first() -> void:
	var game := PatchGame.make()
	var target := PatchGame.target()
	var free := PatchGame.empty_ones()
	free.sort()
	game.region_map.regions[free[0]]["biome"] = "test_poor"
	game.opened_by["test_poor"] = ["trait_0"]
	game.land_weights["test_poor"] = {PatchGame.FitTraits.CARRIER: 0}
	assert_true(game.fit(free[0]) < game.fit(free[1]), "the lower id fits worse")
	var patch := SpreadPatch.patch(game, target, 600)
	assert_eq(patch, [target, free[1], free[0]] as Array[int])


func test_extras_that_fit_the_same_come_lowest_id_first() -> void:
	var game := PatchGame.make()
	var target := PatchGame.target()
	var three := PatchGame.empty_ones()
	three.append(PatchGame.held()[0])
	game.populations.erase(three[2])
	three.sort()
	var patch := SpreadPatch.patch(game, target, 600)
	assert_eq(patch, [target, three[0], three[1]] as Array[int])


func test_what_leaves_equals_what_arrives_and_dies_on_the_way() -> void:
	var game := PatchGame.make()
	var target := PatchGame.target()
	# Half fit: some of those who go die on the way.
	game.tree[0] = PatchGame.FitTraits.at(50).merged({"id": "trait_0", "tier": 1})
	game.populations[PatchGame.source()] = 2400
	var before: int = game.populations.values().reduce(func(a: int, b: int) -> int: return a + b)
	assert_true(game.spread(PatchGame.source(), target), "spread")
	var after: int = game.populations.values().reduce(func(a: int, b: int) -> int: return a + b)
	var died: int = game.travel_deaths.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
	assert_true(died > 0, "some die on the way")
	assert_eq(after + died, before)
	assert_eq(game.travel_deaths.keys().size() > 1, true, "deaths counted per hex of the patch")
