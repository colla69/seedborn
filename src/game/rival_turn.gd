## One turn of a rival in a GameState: its populations live by the species' rules, then it
## may spread and fight the species. The species' attacks on rivals are here too. It lives
## beside GameState and not in it, since GameState is at its limit of lines.
##
##   RivalTurn.play(game, 0)  # rival 0 grows, shrinks, and may take a region
extends RefCounted

const FightRule := preload("res://src/game/fight_rule.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitEffects := preload("res://src/evolution/trait_effects.gd")
const Niche := preload("res://src/game/niche.gd")
const Bond := preload("res://src/game/bond.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")


static func play(game: RefCounted, index: int) -> void:
	_fight_shared(game, index)
	var held: Dictionary = game.rivals[index]["populations"]
	var traits: Array = game.rivals[index]["traits"]
	var stats := Bond.rival_stats(game, index)
	for step: int in game.SKIP_STEPS:
		for region_id: int in held.keys():
			var region_fit: int = game.rival_fit(index, region_id)
			# Beside the species it has less room, as the species has beside it.
			var most: int = (
				game.SHARED_MAX_POPULATION
				if game.populations.has(region_id)
				else game.MAX_POPULATION
			)
			var change: Dictionary = game._next_size(
				region_id, held[region_id], region_fit, traits, stats, step, most
			)
			var next: int = change["next"]
			if next <= 0:
				held.erase(region_id)
			else:
				held[region_id] = next
	_spread(game, index)


## A rival that shares regions with the species but has become its competitor, see
## niche.gd, attacks in each of them, in id order, with all it has there: the loser's
## population there dies and the winner keeps the region alone.
static func _fight_shared(game: RefCounted, index: int) -> void:
	if Niche.is_neighbour(game, index):
		return
	var held: Dictionary = game.rivals[index]["populations"]
	var shared: Array = held.keys().filter(func(id: int) -> bool: return game.populations.has(id))
	shared.sort()
	for region_id: int in shared:
		var attackers: int = held[region_id]
		held.erase(region_id)
		_fight(game, index, region_id, attackers)


## The simple seeded rule of a rival's spread: on RIVAL_SPREAD_PERCENT of turns, half of
## its largest population, if it has SPREAD_MIN_POPULATION, goes to a neighbor that is open
## to it and no rival holds, picked at random. A neighbor the species holds means a fight
## for a competitor; a neighbour, see niche.gd, settles there beside the species.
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
		if is_open(game, index, neighbor) and game.rival_at(neighbor) == game.NO_RIVAL:
			targets.append(neighbor)
	if targets.is_empty():
		return
	var target: int = targets[rng.next_int(targets.size())]
	var moving: int = PopulationScale.round_down(held[source] / 2.0)
	held[source] -= moving
	if not game.populations.has(target) or Niche.is_neighbour(game, index):
		held[target] = moving
		return
	_fight(game, index, target, moving)


## The species' spread from from_id into a rival's region to_id, for no evolution
## points: see attack().
static func species_attack(game: RefCounted, from_id: int, to_id: int) -> void:
	# Noted before the attack changes game.populations, as note_choice() asks.
	if FightRule.species_wins(game, to_id):
		game.narration.note_choice(
			game, "spread", {"region": game._region_names[to_id]}, {"to": to_id}
		)
	attack(game, from_id, to_id)


## Half of from_id's population, rounded down, attacks the rival's region to_id: the
## attackers win it and the rival there dies, or they die. Returns whether they won.
static func attack(game: RefCounted, from_id: int, to_id: int) -> bool:
	var index: int = game.rival_at(to_id)
	var rival_name: String = game.rivals[index]["name"]
	var moving: int = PopulationScale.round_down(game.populations[from_id] / 2.0)
	game.populations[from_id] -= moving
	var where: String = game._region_names[to_id]
	var won := FightRule.species_wins(game, to_id)
	var outcome := {"rival": index, "region": to_id, "won": won, "by_species": true}
	outcome["count"] = moving
	outcome["stats"] = FightRule.species_attack_text(game, to_id)
	game.contact.note_fight(game, outcome)
	if won:
		game.rivals[index]["populations"].erase(to_id)
		# In a shared land the species was there already, and those who came join them.
		var there: int = game.populations.get(to_id, 0)
		if there == 0:
			game._log_arrival(to_id)
		game.populations[to_id] = mini(there + moving, game.cap(to_id))
		var text := "Won %s from the %s: %s went" % [where, rival_name, game.grouped(moving)]
		game._log(game.HISTORY_ACTION, text, to_id)
		return true
	game.memory.note_loss(index)
	game.contact.fight_deaths[to_id] = game.contact.fight_deaths.get(to_id, 0) + moving
	game.story.count_deaths(to_id, game.DEATH_RIVALS, moving)
	# Not an action entry: the book tells each action as a step they took, and none did.
	var lost := "Lost a fight for %s to the %s: %s died" % [where, rival_name, game.grouped(moving)]
	game._log(game.HISTORY_REGION, lost, to_id)
	return false


## Puts the species' deaths in fights since the last turn into game.last_deaths, also for
## a region it lost or never won.
static func count_fight_deaths(game: RefCounted) -> void:
	var fight_deaths: Dictionary = game.contact.fight_deaths
	for region_id: int in fight_deaths:
		if not game.last_deaths.has(region_id):
			game.last_deaths[region_id] = {
				game.DEATH_AGE: 0,
				game.DEATH_HUNGER: 0,
				game.DEATH_EVENTS: 0,
				game.DEATH_PREDATORS: 0
			}
	for region_id: int in game.last_deaths:
		game.last_deaths[region_id][game.DEATH_RIVALS] = fight_deaths.get(region_id, 0)
	game.contact.fight_deaths = {}


## A rival may enter the regions of its home biome and of the biomes its traits open, as
## is_open() lets the species.
static func is_open(game: RefCounted, index: int, region_id: int) -> bool:
	var rival: Dictionary = game.rivals[index]
	var biome: String = game.region_map.regions[region_id]["biome"]
	if biome == game.region_map.regions[rival["home"]]["biome"]:
		return true
	var openers := TraitEffects.openers(game.tree, game.opened_by, biome)
	return openers.any(func(id: String) -> bool: return rival["traits"].has(id))


## The rival's attack with the moving population on the species' region, by FightRule.
static func _fight(game: RefCounted, index: int, target: int, moving: int) -> void:
	var rival_name: String = game.rivals[index]["name"]
	var where: String = game._region_names[target]
	var lost := FightRule.rival_wins(game, index, target)
	var outcome := {"rival": index, "region": target, "won": not lost, "by_species": false}
	outcome["count"] = game.populations[target] if lost else 0
	outcome["stats"] = FightRule.rival_attack_text(game, index, target)
	game.contact.note_fight(game, outcome)
	if not lost:
		game._log(game.HISTORY_REGION, "Held %s against the %s" % [where, rival_name], target)
		return
	game.memory.note_loss(index)
	var fight_deaths: Dictionary = game.contact.fight_deaths
	fight_deaths[target] = fight_deaths.get(target, 0) + game.populations[target]
	game.story.count_deaths(target, game.DEATH_RIVALS, game.populations[target])
	game.populations.erase(target)
	game.rivals[index]["populations"][target] = moving
	game._log(game.HISTORY_REGION, "Lost %s to the %s" % [where, rival_name], target)
