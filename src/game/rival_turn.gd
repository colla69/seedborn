## One turn of a rival in a GameState: its populations live by the species' rules, then it
## may spread and fight the species. It lives beside GameState and not in it, since
## GameState is at its limit of lines.
##
##   RivalTurn.play(game, 0)  # rival 0 grows, shrinks, and may take a region
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")


static func play(game: RefCounted, index: int) -> void:
	var held: Dictionary = game.rivals[index]["populations"]
	var traits: Array = game.rivals[index]["traits"]
	for region_id: int in held.keys():
		var region_fit: int = game.rival_fit(index, region_id)
		var next: int = game._next_size(region_id, held[region_id], region_fit, traits)["next"]
		if next <= 0:
			held.erase(region_id)
		else:
			held[region_id] = next
	_spread(game, index)


## The simple seeded rule of a rival's spread: on RIVAL_SPREAD_PERCENT of turns, half of
## its largest population, if it has SPREAD_MIN_POPULATION, goes to a neighbor that is open
## to it and no rival holds, picked at random. A neighbor the species holds means a fight.
static func _spread(game: RefCounted, index: int) -> void:
	var held: Dictionary = game.rivals[index]["populations"]
	var source: int = game.NO_REGION
	for region_id: int in held:
		if source == game.NO_REGION or held[region_id] > held[source]:
			source = region_id
		elif held[region_id] == held[source] and region_id < source:
			source = region_id
	if source == game.NO_REGION or held[source] < game.SPREAD_MIN_POPULATION:
		return
	var spread_seed := SeedRng.derive(game.world_seed, "rivals")
	var rng := SeedRng.new(SeedRng.derive(spread_seed, "spread:%d:%d" % [index, game.turn]))
	if rng.next_range(1, 100) > game.RIVAL_SPREAD_PERCENT:
		return
	var targets: Array[int] = []
	for neighbor: int in game.region_map.regions[source]["neighbors"]:
		if game.is_open_to_rival(index, neighbor) and game.rival_at(neighbor) == game.NO_RIVAL:
			targets.append(neighbor)
	if targets.is_empty():
		return
	var target: int = targets[rng.next_int(targets.size())]
	var moving: int = floori(held[source] / 2.0)
	held[source] -= moving
	if not game.populations.has(target):
		held[target] = moving
		return
	_fight(game, index, target, moving)


## The rival's attack with the moving population on the species' region.
static func _fight(game: RefCounted, index: int, target: int, moving: int) -> void:
	var rival_name: String = game.rivals[index]["name"]
	var where: String = game._region_names[target]
	if not game.attacker_wins(game.rival_fit(index, target), game.fit(target)):
		game._log(game.HISTORY_REGION, "Held %s against the %s" % [where, rival_name], target)
		return
	game._fight_deaths[target] = game._fight_deaths.get(target, 0) + game.populations[target]
	game.populations.erase(target)
	game.rivals[index]["populations"][target] = moving
	game._log(game.HISTORY_REGION, "Lost %s to the %s" % [where, rival_name], target)
