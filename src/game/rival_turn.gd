## One turn of a rival in a GameState: its populations live by the species' rules, and a
## competitor fights the species where they share land. Its spread is its instinct, see
## rival_instinct.gd. The species' attacks on rivals are here too. It lives beside
## GameState and not in it, since GameState is at its limit of lines.
##
##   RivalTurn.play(game, 0)  # rival 0 grows and shrinks
extends RefCounted

const FightRule := preload("res://src/game/fight_rule.gd")
const Niche := preload("res://src/game/niche.gd")
const Bond := preload("res://src/game/bond.gd")
const PopulationScale := preload("res://src/core/population_scale.gd")
const InstinctMemory := preload("res://src/game/instinct_memory.gd")
const Forms := preload("res://src/game/forms.gd")


static func play(game: RefCounted, index: int) -> void:
	_fight_shared(game, index)
	var held: Dictionary = game.rivals[index]["populations"]
	# Only the active traits act, as for the species: see forms.gd.
	var traits := Forms.active_ids(game, game.rivals[index]["traits"])
	var stats := Bond.rival_stats(game, index)
	# On the three trees each group lives by its own stats, as the species' groups do.
	var trees: RefCounted = Niche.rival_trees(game, index)
	if trees != null:
		trees.sync_groups(game)
	# Its stats and the land stay as they are through the turn, and so do the fits.
	var fits := {}
	var groups := {}
	for region_id: int in held:
		fits[region_id] = game.rival_fit(index, region_id)
		groups[region_id] = {} if trees == null else Bond.rival_region_stats(game, index, region_id)
	for step: int in game.SKIP_STEPS:
		for region_id: int in held.keys():
			# Beside the species it has less room, as the species has beside it.
			var most: int = (
				game.SHARED_MAX_POPULATION
				if game.populations.has(region_id)
				else game.MAX_POPULATION
			)
			var change: Dictionary = game._next_size(
				region_id,
				held[region_id],
				fits[region_id],
				traits,
				stats,
				step,
				most,
				groups[region_id],
				trees
			)
			if trees != null:
				_live_on_trees(game, trees, region_id, held[region_id], change)
			var next: int = change["next"]
			if next <= 0:
				held.erase(region_id)
			else:
				held[region_id] = next


## Where the rival cannot live, its group dwindles as the species' does, and the trees
## learn which biomes the predators ate from, for the answers to that danger.
static func _live_on_trees(
	game: RefCounted, trees: RefCounted, region_id: int, size: int, change: Dictionary
) -> void:
	trees.harsh_land(game, region_id, size, change)
	if int(change["deaths"].get(game.DEATH_PREDATORS, 0)) > 0:
		trees.eaten[game.region_map.regions[region_id]["biome"]] = true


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
		fight(game, index, region_id, attackers)


## The rival's memory, an InstinctMemory kept in game.rivals[index]["memory"].
static func memory_of(game: RefCounted, index: int) -> RefCounted:
	var memory := InstinctMemory.new()
	memory.owner = index
	memory.keep_in(game.rivals[index].get_or_add("memory", {}))
	return memory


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
		memory_of(game, index).note_loss(InstinctMemory.SPECIES)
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
## is_open() lets the species. On the three trees it goes only where its trees get it and
## let it live.
static func is_open(game: RefCounted, index: int, region_id: int) -> bool:
	var rival: Dictionary = game.rivals[index]
	var biome: String = game.region_map.regions[region_id]["biome"]
	var trees: RefCounted = Niche.rival_trees(game, index)
	if trees != null:
		return trees.reaches(game, biome) and trees.lives_in(game, biome)
	if biome == game.region_map.regions[rival["home"]]["biome"]:
		return true
	return game.sheets.opens(game, rival["traits"], biome)


## The rival's attack with the moving population on the species' region, by FightRule.
static func fight(game: RefCounted, index: int, target: int, moving: int) -> void:
	var rival_name: String = game.rivals[index]["name"]
	var where: String = game._region_names[target]
	var lost := FightRule.rival_wins(game, index, target)
	var outcome := {"rival": index, "region": target, "won": not lost, "by_species": false}
	outcome["count"] = game.populations[target] if lost else 0
	outcome["stats"] = FightRule.rival_attack_text(game, index, target)
	game.contact.note_fight(game, outcome)
	if not lost:
		memory_of(game, index).note_loss(InstinctMemory.SPECIES)
		game._log(game.HISTORY_REGION, "Held %s against the %s" % [where, rival_name], target)
		return
	game.memory.note_loss(index)
	var fight_deaths: Dictionary = game.contact.fight_deaths
	fight_deaths[target] = fight_deaths.get(target, 0) + game.populations[target]
	game.story.count_deaths(target, game.DEATH_RIVALS, game.populations[target])
	game.populations.erase(target)
	game.rivals[index]["populations"][target] = moving
	game._log(game.HISTORY_REGION, "Lost %s to the %s" % [where, rival_name], target)
