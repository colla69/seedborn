## How far a Move reaches, "The rules on the big map" in research/concept.md: the whole
## population of a hex can move up to MOVE_STEPS hexes over open land no competitor holds,
## so it can still leave an event that covers hundreds of hexes. On the three trees, wings
## also carry a move or a spread over water to the land beyond it, as "Getting there and
## living there" has it: one crossing counts as one step. Plain data, no nodes.
##
##   MoveRange.reachable(game, 12)  # [3, 4, 11, 13, 20]: the hexes a move from 12 can end on
##   MoveRange.crossings(game, 12)  # [40]: land a flight over the sea from 12 reaches
extends RefCounted

const Niche := preload("res://src/game/niche.gd")

const MOVE_STEPS := 8
const WATER: Array[String] = ["shallows", "open_sea"]
## Ability → how many hexes of water in a row it crosses. The best one held counts.
const WATER_HEXES := {"glide": 1, "fly_few": 3}
## fly_far crosses any number.
const ANY_WATER := "fly_far"


## The hexes a move from from_id can end on, in ascending id order. The way goes through
## open hexes no competitor holds, the species' own included, and over water where wings
## carry it; the move ends only where there is room. from_id itself is never in the list.
static func reachable(game: RefCounted, from_id: int) -> Array[int]:
	var seen: Dictionary = {from_id: true}
	var frontier: Array[int] = [from_id]
	var ends: Array[int] = []
	for _step: int in MOVE_STEPS:
		var next: Array[int] = []
		for id: int in frontier:
			var ways: Array = game.region_map.regions[id]["neighbors"] + crossings(game, id)
			for neighbor: int in ways:
				if seen.has(neighbor) or not _passable(game, neighbor):
					continue
				seen[neighbor] = true
				next.append(neighbor)
				if game.cap(neighbor) - game.populations.get(neighbor, 0) > 0:
					ends.append(neighbor)
		frontier = next
	ends.sort()
	return ends


## The hexes the map lights for from_id: every hex a move reaches and every hex a spread
## reaches, each once.
static func lit(game: RefCounted, from_id: int) -> Array[int]:
	var hexes := reachable(game, from_id)
	var near: Array = game.region_map.regions[from_id]["neighbors"] + crossings(game, from_id)
	for neighbor: int in near:
		if game.can_spread(from_id, neighbor) and not hexes.has(neighbor):
			hexes.append(neighbor)
	return hexes


## The land hexes the species may enter that wings carry it to from from_id over water it
## never stops on: up to 1 hex of it with glide, 3 with fly_few, any number with fly_far.
## Neighbours of from_id are not in it. Kept until the game next changes, at least once a
## turn; none without the three trees.
static func crossings(game: RefCounted, from_id: int) -> Array[int]:
	if game.three == null:
		return []
	if not game.three.crossings.has(from_id):
		game.three.crossings[from_id] = _crossed(game, from_id)
	return game.three.crossings[from_id]


static func _crossed(game: RefCounted, from_id: int) -> Array[int]:
	var regions: Array = game.region_map.regions
	var most := _water_hexes(game.three.growth.abilities(regions[from_id]["biome"]), regions.size())
	var found: Array[int] = []
	if most == 0:
		return found
	if most == regions.size():
		return _flown_far(game, from_id)
	var seen: Dictionary = {from_id: true}
	var frontier: Array[int] = [from_id]
	for _hex: int in most:
		if frontier.is_empty():
			break
		var next: Array[int] = []
		for id: int in frontier:
			for neighbor: int in regions[id]["neighbors"]:
				if seen.has(neighbor):
					continue
				seen[neighbor] = true
				if WATER.has(regions[neighbor]["biome"]):
					next.append(neighbor)
				elif id != from_id and game.is_open(neighbor):
					found.append(neighbor)
		frontier = next
	# Land next to the last water hexes is reached too.
	for id: int in frontier:
		for neighbor: int in regions[id]["neighbors"]:
			var is_land: bool = not WATER.has(regions[neighbor]["biome"])
			if not seen.has(neighbor) and is_land and game.is_open(neighbor):
				seen[neighbor] = true
				found.append(neighbor)
	found.sort()
	return found


## fly_far reaches the whole shore of every body of water next to from_id. Each body is
## walked once per change and its shore shared by all its hexes, so a frontier of coast
## hexes does not flood the same sea again for each of them.
static func _flown_far(game: RefCounted, from_id: int) -> Array[int]:
	var regions: Array = game.region_map.regions
	var near: Array = regions[from_id]["neighbors"]
	var picked: Dictionary = {}
	for neighbor: int in near:
		if WATER.has(regions[neighbor]["biome"]):
			for id: int in _shore_of(game, neighbor):
				picked[id] = true
	var found: Array[int] = []
	for id: int in picked:
		if id != from_id and not near.has(id):
			found.append(id)
	found.sort()
	return found


static func _shore_of(game: RefCounted, water_id: int) -> Array[int]:
	if game.three.shores.has(water_id):
		return game.three.shores[water_id]
	var regions: Array = game.region_map.regions
	var shore: Array[int] = []
	var seen: Dictionary = {water_id: true}
	var body: Array[int] = [water_id]
	var at := 0
	while at < body.size():
		for neighbor: int in regions[body[at]]["neighbors"]:
			if seen.has(neighbor):
				continue
			seen[neighbor] = true
			if WATER.has(regions[neighbor]["biome"]):
				body.append(neighbor)
			elif game.is_open(neighbor):
				shore.append(neighbor)
		at += 1
	for id: int in body:
		game.three.shores[id] = shore
	return shore


static func _water_hexes(abilities: Array[String], any: int) -> int:
	if abilities.has(ANY_WATER):
		return any
	var most := 0
	for ability: String in WATER_HEXES:
		if abilities.has(ability):
			most = maxi(most, WATER_HEXES[ability])
	return most


static func _passable(game: RefCounted, region_id: int) -> bool:
	return game.is_open(region_id) and not Niche.competitor_at(game, region_id)
