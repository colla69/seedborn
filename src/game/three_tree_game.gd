## A game of chapter 1 on the three trees of "Evolution: three trees" in
## research/concept.md, behind the Debug switch "Three trees". GameState holds one, or
## null for a game of the old tree, and asks it where the old code asks the old tree: what
## the species can evolve and shed, what it costs, its stats, and what each danger does to
## each group. It lives beside GameState and not in it, since GameState is at its limit of
## lines. Plain data, no nodes; every draw goes through SeedRng.
##
##   var game := GameState.new_game(42, true, true)
##   for offer: Dictionary in game.three.open_now(game):
##       game.unlock(offer["id"], offer["biome"])
##   game.end_turn()
extends RefCounted

const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const TreeGrowth := preload("res://src/evolution/tree_growth.gd")
const GroupAnswers := preload("res://src/evolution/group_answers.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const RegionMap := preload("res://src/world/region_map.gd")
const Niche := preload("res://src/game/niche.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")
const ThreeTreeStory := preload("res://src/story/three_tree_story.gd")
const UnlockReasons := preload("res://src/story/unlock_reasons.gd")

const PATHS_LABEL := "three_trees_paths"
const START_BIOME_LABEL := "three_trees_start_biome"
const HUNTERS := "hunters"
const ROOT_ID := "seed_of_life"
const START_POINTS := 5
## Hunters come when predators ate from a group this many skips in a row.
const HUNTERS_AFTER := 3
const FULL_HARM := 100
const DEATH_PREDATORS := "predators"
## Where the species cannot live, this share of a region dies each inner step, and nobody
## is born there.
const UNLIVABLE_DEATH_PERCENT := 3
## The biome of open_now() for what is not an answer of one group.
const NO_BIOME := ""
## The owner of the player's species' trees; a rival's trees are owned by its index.
const SPECIES := -1

const DIED_OUT := "Your species has died out."
const NOT_HERE := "This trait is not on this world's trees."
const NOT_NEXT := "%s is not a next step of its tree."
const NO_GROUP := "Nobody of the species lives in %s."
const NOT_OFFERED := "No danger calls for %s here."
const POINTS_TEXT := "Costs %d evolution points (you have %d)"
const NOT_HELD := "They do not have it."
const HAS_SPARK := "The Spark of Mind is already unlocked."
const NOT_TOP := "Only the top step of a tree can be shed."

var growth: TreeGrowth
var groups: GroupAnswers
## Whose trees these are: SPECIES, or the index of a rival in game.rivals.
var owner: int = SPECIES
## For a rival: biome → true for each biome where predators ate from it in this skip, as
## RivalTurn notes them. The species' come from game.last_deaths.
var eaten: Dictionary = {}
## Region id → the land hexes a move or a spread from it reaches over water, as
## MoveRange.crossings() works them out. Emptied with every change, so at least once a turn.
var crossings: Dictionary = {}
## Water hex id → the open land on the shore of its body of water, one shared list per body,
## as MoveRange.crossings() works them out for fly_far. Emptied with every change.
var shores: Dictionary = {}
## What the groups' answers did in the last skip, as GroupAnswers.end_stretch() returns it:
## each of "sprouted", "withered", "fading" and "faded" holds {"biome", "danger", "trait"}.
var last_stretch: Dictionary = {}
## The story lines of the last skip or action, for the player's species only.
var lines: ThreeTreeStory = ThreeTreeStory.new()
## Biome → true for each group whose first answer the book has noted.
var _answered: Dictionary = {}
## Biome → the dangers present in that group at the end of the last skip.
var _present: Dictionary = {}
## Biome → the skips in a row in which predators ate from that group.
var _eaten_streak: Dictionary = {}
## Worked out once until the next change: the trees' stats, their niche, and biome → the
## stats of that group.
var _species_stats: Dictionary = {}
var _niche: Array[String] = []
var _group_stats: Dictionary = {}
## Biome → whether the species can get there, and whether it can live there.
var _reach: Dictionary = {}
var _lives: Dictionary = {}


## Makes the new game run on the three trees: the species starts with the seed of life
## only and START_POINTS, in start_region(), with its first group settled there.
static func begin(game: RefCounted) -> void:
	game.three = create(game.world_seed, game.planet.to_dict())
	game.unlocked.clear()
	game.unlocked.append(ROOT_ID)
	game.starting_count = game.unlocked.size()
	game.evolution_points = START_POINTS
	game.start_region = start_region(game.world_seed, game.region_map)
	var home: String = game.region_map.regions[game.start_region]["biome"]
	game.three.groups.settle(home)
	game.three._eaten_streak[home] = 0


## The trees of a new species, its paths dealt with the label paths_label.
static func create(world_seed: int, dials: Dictionary, paths_label := PATHS_LABEL) -> RefCounted:
	var three: RefCounted = load("res://src/game/three_tree_game.gd").new()
	var paths := ThreeTrees.deal(SeedRng.derive(world_seed, paths_label), dials)
	three.growth = TreeGrowth.new(paths, dials)
	three.groups = GroupAnswers.new()
	return three


## The region where life begins: a biome of the map with at least one inner hex, each
## with the same chance, then the region within it as RegionMap.start_region() picks it.
static func start_region(world_seed: int, map: RefCounted) -> int:
	var biomes: Array[String] = []
	for region: Dictionary in map.regions:
		if map.is_inner(region["id"]) and not biomes.has(region["biome"]):
			biomes.append(region["biome"])
	# A map whose every hex borders another biome still needs a home: then every biome
	# counts, as RegionMap.start_region_in() falls back to every hex of the biome.
	if biomes.is_empty():
		for region: Dictionary in map.regions:
			if not biomes.has(region["biome"]):
				biomes.append(region["biome"])
	biomes.sort()
	var biome: String = SeedRng.new(SeedRng.derive(world_seed, START_BIOME_LABEL)).pick(biomes)
	return RegionMap.start_region_in(world_seed, map, biome)


## "" when the species can evolve the trait now, for the group in biome when it is an
## answer, or else the first reason it cannot.
func can_unlock(game: RefCounted, trait_id: String, biome: String) -> String:
	if game.populations.is_empty():
		return DIED_OUT
	if trait_id == TraitCatalog.SPARK_ID:
		return _spark_missing(game)
	var found := ThreeTrees.trait_by_id(trait_id)
	var offer := _offer_of(trait_id, biome) if found.has("level") else _choice_of(trait_id)
	if offer.is_empty():
		return _missing(found, biome)
	if not offer["open"]:
		return offer["reason"]
	var price := cost(trait_id)
	if game.evolution_points < price:
		return POINTS_TEXT % [price, game.evolution_points]
	return ""


## Whether the trait is one of the three trees, an answer or the Spark of Mind. The old
## tree screen still asks about the traits of the old tree.
static func owns(trait_id: String) -> bool:
	return trait_id == TraitCatalog.SPARK_ID or not ThreeTrees.trait_by_id(trait_id).is_empty()


func cost(trait_id: String) -> int:
	if trait_id == TraitCatalog.SPARK_ID:
		return TreeGrowth.SPARK_POINTS
	var found := ThreeTrees.trait_by_id(trait_id)
	if found.has("level"):
		return GroupAnswers.LEVEL_COST[found["level"]]
	return growth.cost(trait_id)


## Pays cost() and evolves the trait, or returns false when can_unlock() gives a reason.
## A rival has no points: it takes an open step or answer, which RivalTrees picks, for
## free and logs nothing.
func unlock(game: RefCounted, trait_id: String, biome: String) -> bool:
	if owner != SPECIES:
		_grow(trait_id, biome, 0)
		return true
	if can_unlock(game, trait_id, biome) != "":
		return false
	var price := cost(trait_id)
	var is_answer := ThreeTrees.trait_by_id(trait_id).has("level")
	var first_answer := is_answer and not _answered.has(biome)
	# The book names the steps and the Spark, and the first answer of each group, each with
	# the land it opened, found before it is taken.
	var told := not is_answer or first_answer
	var why: Dictionary = UnlockReasons.of(game, trait_id, biome) if told else {}
	if is_answer:
		_answered[biome] = true
	if trait_id == TraitCatalog.SPARK_ID:
		game.unlocked.append(trait_id)
	else:
		_grow(trait_id, biome, price)
	game.evolution_points -= price
	game._log(game.HISTORY_EVOLVE, "Unlocked %s for %d EP" % [name_of(trait_id), price])
	if told:
		var slots := {"trait": name_of(trait_id), "lands": ""}
		game.narration.note_choice(game, "unlock", slots, {"why": why, "id": trait_id})
	if is_answer:
		lines.after_action(game, ThreeTreeStory.ANSWER_TAKEN, trait_id, biome)
	game.story.after_action(game)
	_changed()
	return true


## Takes an open step of a tree, or an open answer for the group in biome, and logs
## nothing. paid is what was paid for a step: 0 for a rival, which takes it for free.
func _grow(trait_id: String, biome: String, paid: int) -> void:
	var found := ThreeTrees.trait_by_id(trait_id)
	if found.has("level"):
		groups.take(biome, found["danger"], found["tree"])
	else:
		growth.take(trait_id, paid)
		groups.set_places(places())
	_changed()


## "" when the species can shed the trait, for the group in biome when it is an answer:
## the top step of a tree, or an answer the group holds.
func why_not_shed(trait_id: String, biome: String) -> String:
	var found := ThreeTrees.trait_by_id(trait_id)
	if found.has("level"):
		var held := groups.held_level(biome, found["danger"], found["tree"])
		return "" if held == int(found["level"]) else NOT_HELD
	if found.is_empty() or not growth.held().has(trait_id):
		return NOT_HELD
	if growth.height(found["tree"]) != int(found["step"]):
		return NOT_TOP
	return groups.can_shed_step(found["tree"], places())["reason"]


## Sheds the trait and gives back half of what was paid, or returns false when
## why_not_shed() gives a reason.
func shed(game: RefCounted, trait_id: String, biome: String) -> bool:
	if why_not_shed(trait_id, biome) != "":
		return false
	var found := ThreeTrees.trait_by_id(trait_id)
	var back := 0
	if found.has("level"):
		back = groups.shed(biome, found["danger"], found["tree"])
	else:
		back = growth.shed(found["tree"])
		groups.set_places(places())
		# Only the strip tells it: a note for the book would tell it again in the next
		# passage.
		lines.after_action(game, ThreeTreeStory.STEP_SHED, trait_id, NO_BIOME)
	game.evolution_points += back
	game._log(game.HISTORY_EVOLVE, "Shed %s for %d EP" % [name_of(trait_id), back])
	_changed()
	return true


## Everything the species can evolve now, each as {"id", "biome", "name", "cost"}, biome
## NO_BIOME for a step of a tree and for the Spark of Mind: the steps of the trees in
## their order, then each group's answers, its biomes in id order, then the Spark.
func open_now(game: RefCounted) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for tree: Dictionary in ThreeTrees.trees():
		for choice: Dictionary in growth.choices(tree["id"]):
			_add_if_open(game, found, choice["id"], NO_BIOME)
	for biome: String in held_biomes(game):
		for offer: Dictionary in groups.offers(biome):
			_add_if_open(game, found, offer["trait"], biome)
	_add_if_open(game, found, TraitCatalog.SPARK_ID, NO_BIOME)
	return found


## Whether three holds the step of a tree, or its group in biome the answer, at least at
## its level. Static, as the script is at its limit of public methods.
static func holds(three: RefCounted, trait_id: String, biome: String) -> bool:
	var found := ThreeTrees.trait_by_id(trait_id)
	if not found.has("level"):
		return three.growth.held().has(trait_id)
	return three.groups.held_level(biome, found["danger"], found["tree"]) >= int(found["level"])


## measure's result with the trait taken in three for the group in biome, for the one
## call, without paying for it; then everything is as before. The trait must be an open
## step of a tree or an open offer of the group.
static func try_with(
	three: RefCounted, trait_id: String, biome: String, measure: Callable
) -> Variant:
	var found := ThreeTrees.trait_by_id(trait_id)
	var kept: RefCounted = three.groups
	if found.has("level"):
		three.groups = kept.copy()
		three.groups.take(biome, found["danger"], found["tree"])
	else:
		three.growth.take(trait_id, 0)
	three._changed()
	var result: Variant = measure.call()
	if found.has("level"):
		three.groups = kept
	else:
		three.growth.shed(found["tree"])
	three._changed()
	return result


## The first region next to one the species holds, closed to it now, that it could get
## into and live in with the trait taken for the group in biome; UnlockReasons.NONE when
## the trait opens none. The Spark opens no land.
func land_opened_by(game: RefCounted, trait_id: String, biome: String) -> int:
	if trait_id == TraitCatalog.SPARK_ID:
		return UnlockReasons.NONE
	var closed: Array[int] = []
	for region_id: int in game.populations:
		for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
			var shut: bool = not game.is_open(neighbor) or not game.lives_in(neighbor)
			if shut and not closed.has(neighbor):
				closed.append(neighbor)
	if closed.is_empty():
		return UnlockReasons.NONE
	var first_opened := func() -> int:
		for neighbor: int in closed:
			if game.is_open(neighbor) and game.lives_in(neighbor):
				return neighbor
		return UnlockReasons.NONE
	return try_with(self, trait_id, biome, first_opened)


## Tree id → the number of steps it has taken.
func places() -> Dictionary:
	var counted := {}
	for tree: Dictionary in ThreeTrees.trees():
		counted[tree["id"]] = growth.height(tree["id"])
	return counted


## The biomes the owner lives in, each once, sorted.
func held_biomes(game: RefCounted) -> Array[String]:
	var biomes: Array[String] = []
	for region_id: int in _populations_of(game):
		var biome: String = game.region_map.regions[region_id]["biome"]
		if not biomes.has(biome):
			biomes.append(biome)
	biomes.sort()
	return biomes


## Whether the species can get into the biome: its home, or a land one of the
## abilities of its trees reaches.
func reaches(game: RefCounted, biome: String) -> bool:
	if not _reach.has(biome):
		var ways: Array = ThreeTrees.land(biome).get("reach", [])
		_reach[biome] = _is_home(game, biome) or growth.abilities(biome).any(ways.has)
	return _reach[biome]


## Whether the species can live in the biome: its home, a land that asks for nothing, or
## one where its trees or the answers of the group there give what the land asks.
func lives_in(game: RefCounted, biome: String) -> bool:
	if not _lives.has(biome):
		var needs := _needs(game, biome)
		_lives[biome] = (
			needs.is_empty()
			or growth.abilities(biome).any(needs.has)
			or groups.abilities(biome).any(needs.has)
		)
	return _lives[biome]


## Where the species cannot live, change, one inner step of the region as
## GameState._next_size() gives it, has no renewal: nobody is born, so nobody dies of age
## in place of a newborn either. UNLIVABLE_DEATH_PERCENT of size dies more, as the cause
## DEATH_LAND, so the group dwindles over some turns and does not vanish in one.
func harsh_land(game: RefCounted, region_id: int, size: int, change: Dictionary) -> void:
	if lives_in(game, game.region_map.regions[region_id]["biome"]):
		return
	var deaths: Dictionary = change["deaths"]
	deaths[game.DEATH_AGE] = 0
	deaths[game.DEATH_LAND] = ceili(size * UNLIVABLE_DEATH_PERCENT / 100.0)
	var left := size
	# Each cause takes from those still alive, as in _next_size().
	for cause: String in deaths:
		deaths[cause] = mini(int(deaths[cause]), left)
		left -= deaths[cause]
	change["births"] = 0
	change["next"] = left


## The stats of the whole species: those of its held traits of the old tree, such as the
## seed of life, and of its trees, without answers or bonds. Read-only.
func species_stats(game: RefCounted) -> Dictionary:
	if _species_stats.is_empty():
		_species_stats = _summed(
			game.sheets.of(game, _base_ids(game)).stats, growth.stats(NO_BIOME)
		)
		_species_stats.make_read_only()
	return _species_stats


## The niche of species_stats(), as Niche.of() gives it. Read-only.
func niche(game: RefCounted) -> Array[String]:
	if _niche.is_empty():
		_niche = Niche.of(species_stats(game))
		_niche.make_read_only()
	return _niche


## The stats of the group in the biome: the trees' stats in that biome and the group's
## answers, without bonds. Read-only.
func group_stats(game: RefCounted, biome: String) -> Dictionary:
	if not _group_stats.has(biome):
		var stats := _summed(game.sheets.of(game, _base_ids(game)).stats, growth.stats(biome))
		for found: Dictionary in ThreeTrees.answers():
			var level := groups.held_level(biome, found["danger"], found["tree"])
			if int(found["level"]) <= level:
				stats = _summed(stats, ThreeTrees.stats(found["id"]))
		stats.make_read_only()
		_group_stats[biome] = stats
	return _group_stats[biome]


## How much of the danger's harm reaches the owner in the region, in percent.
func harm(game: RefCounted, region_id: int, danger: String) -> int:
	if danger == ThreeTrees.NO_DANGER:
		return FULL_HARM
	return groups.harm_percent(game.region_map.regions[region_id]["biome"], danger)


## Runs once per skip, before the turn moves on: settles the groups where the species now
## lives, works out which dangers are present in each group and which came, and lets
## the groups' answers sprout, wither and fade.
func end_stretch(game: RefCounted) -> void:
	sync_groups(game)
	var now := _dangers_now(game)
	var present := {}
	var came := {}
	for biome: String in now:
		for danger: String in now[biome]:
			var was_here: bool = _present.get(biome, []).has(danger)
			_add(present if was_here else came, biome, danger)
	_present = now
	var needed := {}
	var given := {}
	for biome: String in held_biomes(game):
		needed[biome] = _needs(game, biome)
		given[biome] = growth.abilities(biome)
	last_stretch = groups.end_stretch(present, came, places(), needed, given)
	if owner == SPECIES:
		lines.after_stretch(game, came, last_stretch)
	_changed()


## A group for each biome the species lives in, and none for one it left. A group in an
## empty biome brings the answers of a neighbouring group it came from.
func sync_groups(game: RefCounted) -> void:
	var biomes := held_biomes(game)
	for biome: String in _present.keys():
		if not biomes.has(biome):
			_present.erase(biome)
	for region_id: int in _populations_of(game):
		var biome: String = game.region_map.regions[region_id]["biome"]
		if not groups.has_group(biome):
			groups.join(_neighbour_group(game, region_id, biome), biome)
	for biome: String in _eaten_streak.keys():
		if not biomes.has(biome):
			_eaten_streak.erase(biome)
			groups.leave(biome)
	for biome: String in biomes:
		_eaten_streak[biome] = _eaten_streak.get(biome, 0)
	_changed()


## The group in a mutation: the biomes of the groups that a mutation can give a free
## level 1 answer, sorted.
func mutable_biomes(game: RefCounted) -> Array[String]:
	var found: Array[String] = []
	for biome: String in held_biomes(game):
		if not groups.free_answers(biome).is_empty():
			found.append(biome)
	return found


## A mutation the player keeps gives the group the answer for free.
func give(biome: String, answer_id: String) -> void:
	groups.give(biome, answer_id)
	_changed()


## Biome → the dangers present in that group now: those of the events that hit one of
## its regions, and Hunters once predators ate from it HUNTERS_AFTER skips in a row.
func _dangers_now(game: RefCounted) -> Dictionary:
	var now := {}
	for event: Dictionary in game.active_at(game.turn):
		var danger := ThreeTrees.danger_of_event(event["event_id"])
		if danger == ThreeTrees.NO_DANGER:
			continue
		for region_id: int in event["regions"]:
			if _populations_of(game).has(region_id):
				_add(now, game.region_map.regions[region_id]["biome"], danger)
	var ate := _eaten_from(game)
	for biome: String in _eaten_streak:
		_eaten_streak[biome] = _eaten_streak[biome] + 1 if ate.has(biome) else 0
		if _eaten_streak[biome] >= HUNTERS_AFTER:
			_add(now, biome, HUNTERS)
	# The land's hardship stays present while only the group's answers let it live there.
	for biome: String in held_biomes(game):
		var needs := _needs(game, biome)
		if not needs.is_empty() and not growth.abilities(biome).any(needs.has):
			_add(now, biome, ThreeTrees.land(biome)["danger"])
	return now


## The abilities of which the species needs one to live in the biome: none at home.
func _needs(game: RefCounted, biome: String) -> Array:
	return [] if _is_home(game, biome) else ThreeTrees.land(biome).get("live", [])


func _is_home(game: RefCounted, biome: String) -> bool:
	return biome == game.region_map.regions[_home_region(game)]["biome"]


## Region id → size, for each population of the owner.
func _populations_of(game: RefCounted) -> Dictionary:
	return game.populations if owner == SPECIES else game.rivals[owner]["populations"]


## The region where the owner's life began.
func _home_region(game: RefCounted) -> int:
	return game.start_region if owner == SPECIES else game.rivals[owner]["home"]


## The owner's traits of the old tree, such as the seed of life.
func _base_ids(game: RefCounted) -> Array:
	return game.unlocked if owner == SPECIES else game.rivals[owner]["traits"]


## Biome → true for each biome where predators ate from the owner in the last skip. A
## rival's are taken out of eaten, so its next skip starts empty.
func _eaten_from(game: RefCounted) -> Dictionary:
	if owner != SPECIES:
		var noted := eaten
		eaten = {}
		return noted
	var ate := {}
	for region_id: int in game.last_deaths:
		if game.last_deaths[region_id].get(DEATH_PREDATORS, 0) > 0:
			ate[game.region_map.regions[region_id]["biome"]] = true
	return ate


## The biome of a group next to the region that the new group came from, or the biome
## itself when there is none.
func _neighbour_group(game: RefCounted, region_id: int, biome: String) -> String:
	for neighbor: int in game.region_map.regions[region_id]["neighbors"]:
		var other: String = game.region_map.regions[neighbor]["biome"]
		if other != biome and _populations_of(game).has(neighbor) and groups.has_group(other):
			return other
	return biome


func _add_if_open(game: RefCounted, found: Array[Dictionary], id: String, biome: String) -> void:
	if can_unlock(game, id, biome) == "":
		found.append({"id": id, "biome": biome, "name": name_of(id), "cost": cost(id)})


func _choice_of(trait_id: String) -> Dictionary:
	var found := ThreeTrees.trait_by_id(trait_id)
	if found.is_empty():
		return {}
	for choice: Dictionary in growth.choices(found["tree"]):
		if choice["id"] == trait_id:
			return choice
	return {}


func _offer_of(trait_id: String, biome: String) -> Dictionary:
	for offer: Dictionary in groups.offers(biome):
		if offer["trait"] == trait_id:
			return offer
	return {}


func _missing(found: Dictionary, biome: String) -> String:
	if found.is_empty():
		return NOT_HERE
	if not found.has("level"):
		return NOT_NEXT % found["name"]
	if not groups.has_group(biome):
		return NO_GROUP % biome
	return NOT_OFFERED % found["name"]


## The first need of the Spark of Mind that is not met, or "". Once held, it stays held.
func _spark_missing(game: RefCounted) -> String:
	if game.unlocked.has(TraitCatalog.SPARK_ID):
		return HAS_SPARK
	for need: Dictionary in growth.spark_needs(game.evolution_points):
		if not need["met"]:
			return need["text"]
	return ""


func _changed() -> void:
	_species_stats = {}
	_niche = []
	_group_stats = {}
	_reach = {}
	_lives = {}
	crossings = {}
	shores = {}


func name_of(trait_id: String) -> String:
	if trait_id == TraitCatalog.SPARK_ID:
		return "the Spark of Mind"
	return ThreeTrees.trait_by_id(trait_id)["name"]


static func _summed(a: Dictionary, b: Dictionary) -> Dictionary:
	var sums := a.duplicate()
	for stat: String in b:
		sums[stat] = sums.get(stat, 0) + b[stat]
	return sums


static func _add(dangers: Dictionary, biome: String, danger: String) -> void:
	if not dangers.has(biome):
		dangers[biome] = []
	if not dangers[biome].has(danger):
		dangers[biome].append(danger)
