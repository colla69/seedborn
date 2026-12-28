## What the species really lost, and to what, so the end panel can explain a fall.
## Old age takes everyone within a lifespan, and births normally replace them, so old age
## is never a cause of its own: the old whom no birth replaced count for the planet events
## that cut the births, or as TOO_FEW_BIRTHS when no event hit the region.
## Only counts: it changes no number of the game and makes no random draw.
extends RefCounted

const Remedies := preload("res://src/game/remedies.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")

const TOO_FEW_BIRTHS := "births"
const EVENT_PREFIX := "event:"
## The keys of game_state.gd's DEATH_ causes that this file reads. Fights and travel come
## from last_deaths at the end of a skip, as counted there.
const SKIP_CAUSES: Array[String] = ["rivals", "travel"]
const AGE := "age"
const EVENTS := "events"
## The most traits missed() names.
const MAX_MISSED := 2

## Region id → {key: count} for the current skip. A key is a DEATH_ cause of game_state.gd,
## TOO_FEW_BIRTHS or EVENT_PREFIX + an event type id. A region without losses has no entry.
var last_losses: Dictionary = {}
## One record for each skip, oldest first: {"population": int, "regions": int} at its
## start, {"end": int} the population at its end, {"losses": {key: count}} of all regions.
var skips: Array[Dictionary] = []
## Skips finished → Remedies.for_species() at that moment, for the skip that came next.
## Kept only when it found a trait.
var remedies: Dictionary = {}
var _start_population: int = 0
var _start_regions: int = 0


func start_skip(population: int, regions: int) -> void:
	last_losses = {}
	_start_population = population
	_start_regions = regions


## The event type ids of the active events that hit each region, region id → Array[String],
## from the events active now, looked up once for a step.
func hits(active: Array) -> Dictionary:
	var found: Dictionary = {}
	for event: Dictionary in active:
		for region_id: int in event["regions"]:
			var ids: Array[String] = found.get(region_id, [] as Array[String])
			ids.append(event["event_id"])
			found[region_id] = ids
	return found


## Counts one region's change of one inner step, as _next_size() returns it, under the
## event type ids that hit the region in this step.
func count_step(region_id: int, change: Dictionary, event_ids: Array[String]) -> void:
	var deaths: Dictionary = change["deaths"]
	var shortfall := maxi(int(deaths[AGE]) - int(change["births"]), 0)
	var losses: Dictionary = {}
	for cause: String in deaths:
		if cause != AGE and cause != EVENTS:
			losses[cause] = int(deaths[cause])
	if event_ids.is_empty():
		losses[TOO_FEW_BIRTHS] = shortfall
	else:
		var lost: int = shortfall + int(deaths[EVENTS])
		var share := floori(lost / float(event_ids.size()))
		for index: int in event_ids.size():
			var key: String = EVENT_PREFIX + event_ids[index]
			var part := share + (lost % event_ids.size() if index == 0 else 0)
			losses[key] = losses.get(key, 0) + part
	_add(region_id, losses)


## Adds the fights and travel of last_deaths, then keeps the skip's record.
func finish_skip(last_deaths: Dictionary, population: int) -> void:
	for region_id: int in last_deaths:
		var losses: Dictionary = {}
		for cause: String in SKIP_CAUSES:
			losses[cause] = int(last_deaths[region_id].get(cause, 0))
		_add(region_id, losses)
	var summed: Dictionary = {}
	for region_id: int in last_losses:
		_sum_into(summed, last_losses[region_id])
	(
		skips
		. append(
			{
				"population": _start_population,
				"regions": _start_regions,
				"end": population,
				"losses": summed,
			}
		)
	)


## The fall, {"skips", "population", "regions", "causes"}, empty without skips. It begins
## with the last skip that started with at least half of the highest starting population
## and runs to the last skip. causes holds {"key", "count", "percent"}, biggest first,
## equal counts in order of key; percent is the rounded share of all losses of the fall.
func fall() -> Dictionary:
	if skips.is_empty():
		return {}
	var first := _fall_start()
	var summed: Dictionary = {}
	for index: int in range(first, skips.size()):
		_sum_into(summed, skips[index]["losses"])
	var total := 0
	for key: String in summed:
		total += summed[key]
	var causes: Array[Dictionary] = []
	for key: String in summed:
		var percent := roundi(summed[key] * 100.0 / total) if total > 0 else 0
		causes.append({"key": key, "count": summed[key], "percent": percent})
	causes.sort_custom(_bigger)
	return {
		"skips": skips.size() - first,
		"population": skips[first]["population"],
		"regions": skips[first]["regions"],
		"causes": causes,
	}


## The losses of one region in the current skip, as {"key", "count"}, biggest first, equal
## counts in order of key. Empty for a region without losses.
func region_causes(region_id: int) -> Array[Dictionary]:
	var losses: Dictionary = last_losses.get(region_id, {})
	var causes: Array[Dictionary] = []
	for key: String in losses:
		causes.append({"key": key, "count": losses[key]})
	causes.sort_custom(_bigger)
	return causes


## Keeps Remedies.for_species() for the skip that comes next, if it found a trait. Called
## after a skip, once the turn has moved on.
func keep_remedies(game: RefCounted) -> void:
	var found := Remedies.for_species(game)
	if not found.is_empty():
		remedies[skips.size()] = found


## The traits the species could buy in its fall and did not hold at the end, oldest first,
## each once with the numbers of its first appearance, at most MAX_MISSED: Remedies'
## {"entry", "left", "without", "short"} with the "region_id" they were found for. On the
## three trees, the answers that could have helped the last group come first.
func missed(game: RefCounted) -> Array[Dictionary]:
	var named: Array[Dictionary] = []
	if skips.is_empty():
		return named
	var last := _last_biomes(game)
	_add_missed(game, named, func(entry: Dictionary) -> bool: return last.has(entry["biome"]))
	_add_missed(game, named, func(_entry: Dictionary) -> bool: return true)
	return named


## Adds to named the remedies of the fall that pass the test, as missed() takes them,
## until it holds MAX_MISSED.
func _add_missed(game: RefCounted, named: Array[Dictionary], test: Callable) -> void:
	for done: int in range(_fall_start(), skips.size() + 1):
		var found: Dictionary = remedies.get(done, {})
		for remedy: Dictionary in found.get("remedies", []):
			if named.size() == MAX_MISSED:
				return
			var entry: Dictionary = remedy["entry"]
			# A way takes more than one skip, so it has no count of who would have lived.
			var is_way := remedy.has("way")
			if is_way or remedy["short"] != 0 or _holds(game, entry) or not test.call(entry):
				continue
			if named.any(
				func(other: Dictionary) -> bool: return other["entry"]["id"] == entry["id"]
			):
				continue
			named.append(remedy.merged({"region_id": found["region_id"]}))


## The biomes of the regions the species held in the last skip: its last groups.
static func _last_biomes(game: RefCounted) -> Array[String]:
	var biomes: Array[String] = []
	for region_id: int in game.last_deaths:
		var biome: String = game.region_map.regions[region_id]["biome"]
		if not biomes.has(biome):
			biomes.append(biome)
	return biomes


## An answer is held by the group it was found for.
static func _holds(game: RefCounted, entry: Dictionary) -> bool:
	return ThreeTreeGame.holds(game.three, entry["id"], entry["biome"])


## The index of the fall's first skip in skips, as fall() describes it. skips is not empty.
func _fall_start() -> int:
	var highest := 0
	for record: Dictionary in skips:
		highest = maxi(highest, record["population"])
	var first := 0
	for index: int in skips.size():
		if int(skips[index]["population"]) * 2 >= highest:
			first = index
	return first


static func _bigger(a: Dictionary, b: Dictionary) -> bool:
	if a["count"] != b["count"]:
		return a["count"] > b["count"]
	return a["key"] < b["key"]


func _add(region_id: int, losses: Dictionary) -> void:
	var counted: Dictionary = last_losses.get(region_id, {})
	for key: String in losses:
		if losses[key] > 0:
			counted[key] = counted.get(key, 0) + losses[key]
	if not counted.is_empty():
		last_losses[region_id] = counted


static func _sum_into(summed: Dictionary, losses: Dictionary) -> void:
	for key: String in losses:
		summed[key] = summed.get(key, 0) + losses[key]
