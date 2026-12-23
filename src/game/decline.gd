## What the species really lost, and to what, so the end panel can explain a fall.
## Old age takes everyone within a lifespan, and births normally replace them, so old age
## is never a cause of its own: the old whom no birth replaced count for the planet events
## that cut the births, or as TOO_FEW_BIRTHS when no event hit the region.
## Only counts: it changes no number of the game and makes no random draw.
extends RefCounted

const TOO_FEW_BIRTHS := "births"
const EVENT_PREFIX := "event:"
## The keys of game_state.gd's DEATH_ causes that this file reads. Fights and travel come
## from last_deaths at the end of a skip, as counted there.
const SKIP_CAUSES: Array[String] = ["rivals", "travel"]
const AGE := "age"
const EVENTS := "events"

## Region id → {key: count} for the current skip. A key is a DEATH_ cause of game_state.gd,
## TOO_FEW_BIRTHS or EVENT_PREFIX + an event type id. A region without losses has no entry.
var last_losses: Dictionary = {}
## One record for each skip, oldest first: {"population": int, "regions": int} at its
## start, {"end": int} the population at its end, {"losses": {key: count}} of all regions.
var skips: Array[Dictionary] = []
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
	var highest := 0
	for record: Dictionary in skips:
		highest = maxi(highest, record["population"])
	var first := 0
	for index: int in skips.size():
		if int(skips[index]["population"]) * 2 >= highest:
			first = index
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
