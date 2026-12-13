## When and where the planet events of data/events.json strike. Plain data, no nodes.
## Turns count from 1. Each entry is {"event_id", "start_turn", "end_turn", "regions"}:
## the event lasts from start_turn to end_turn, both included, and hits the region ids in
## regions, lowest first. An event that starts near the last turn may end after it.
##
##   var events := EventSchedule.schedule(world_seed, planet, map, 60)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")
const Planet := preload("res://src/world/planet.gd")
const Conditions := preload("res://src/evolution/conditions.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")

## No event starts before this turn, so the first announcement, 3 turns ahead, comes
## after the player's first turns.
const FIRST_START := 4
const REGIONAL_GAP_MIN := 4
const REGIONAL_GAP_MAX := 7
const GLOBAL_GAP_MIN := 20
const GLOBAL_GAP_MAX := 30
## The regions of the map that the sizes in data/events.json were tuned on, before the big
## map. An event's size grows with the map, so it hits about the same share of it.
const TUNED_MAP_REGIONS := 30

static var _catalog: RefCounted


## The draws go in turn order, a global event before a regional one on the same turn,
## so a longer schedule starts with the same events as a shorter one. The draw order is
## part of every shared seed: append new draws, never reorder.
static func schedule(world_seed: int, planet: Planet, map: RefCounted, turns: int) -> Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "events"))
	var dials := planet.to_dict()
	# Each regional event's regions and start regions, found once: the map has thousands
	# of regions.
	var candidates := {}
	var starts := {}
	for event: Dictionary in _shipped_catalog().events:
		if event["scope"] == EventCatalog.REGIONAL and Conditions.meets(dials, event["requires"]):
			candidates[event["id"]] = _as_set(_candidates(event, map))
			starts[event["id"]] = _starts(event, map, candidates[event["id"]])
	var regional := _possible(dials, starts, EventCatalog.REGIONAL)
	var global := _possible(dials, starts, EventCatalog.GLOBAL)
	var all_regions: Array[int] = []
	for region: Dictionary in map.regions:
		all_regions.append(region["id"])
	var next_regional := maxi(FIRST_START, rng.next_range(REGIONAL_GAP_MIN, REGIONAL_GAP_MAX))
	var next_global := maxi(FIRST_START, rng.next_range(GLOBAL_GAP_MIN, GLOBAL_GAP_MAX))
	var found: Array[Dictionary] = []
	while mini(next_regional, next_global) <= turns:
		if next_global <= next_regional:
			if not global.is_empty():
				var event: Dictionary = _pick_weighted(rng, global, dials)
				found.append(_entry(event, next_global, all_regions.duplicate()))
			next_global += rng.next_range(GLOBAL_GAP_MIN, GLOBAL_GAP_MAX)
		else:
			if not regional.is_empty():
				var event: Dictionary = _pick_weighted(rng, regional, dials)
				var patch := _place(rng, event, map, candidates[event["id"]], starts[event["id"]])
				found.append(_entry(event, next_regional, patch))
			next_regional += rng.next_range(REGIONAL_GAP_MIN, REGIONAL_GAP_MAX)
	return found


## The catalog events of scope whose requires the planet meets and, for a regional event,
## that have a place to start on the map, in starts. In catalog order.
static func _possible(dials: Dictionary, starts: Dictionary, scope: String) -> Array[Dictionary]:
	return _shipped_catalog().events.filter(
		func(event: Dictionary) -> bool:
			return (
				event["scope"] == scope
				and Conditions.meets(dials, event["requires"])
				and (scope == EventCatalog.GLOBAL or not starts.get(event["id"], []).is_empty())
			)
	)


## One draw: an event is picked with a chance in proportion to its weight.
static func _pick_weighted(
	rng: SeedRng, events: Array[Dictionary], dials: Dictionary
) -> Dictionary:
	var total := 0
	for event: Dictionary in events:
		total += weight(event, dials)
	var roll := rng.next_int(total)
	for event: Dictionary in events:
		roll -= weight(event, dials)
		if roll < 0:
			return event
	return events[-1]


## 2 ^ level of the event's weight_by dial, or 2 ^ (4 - level) when it weighs by a low
## level, so each level step doubles the chance. 1 for an event without weight_by.
static func weight(event: Dictionary, dials: Dictionary) -> int:
	if not event.has("weight_by"):
		return 1
	var weight_by: Variant = event["weight_by"]
	var low := false
	if weight_by is Dictionary:
		low = weight_by.get("low", false)
		weight_by = weight_by["dial"]
	var level := int(dials[weight_by])
	if low:
		level = Planet.LEVEL_MAX - level
	return 1 << level


static func _entry(event: Dictionary, start_turn: int, regions: Array[int]) -> Dictionary:
	return {
		"event_id": event["id"],
		"start_turn": start_turn,
		"end_turn": start_turn + int(event["duration"]) - 1,
		"regions": regions,
	}


## The event's size bound, "min" or "max", scaled from TUNED_MAP_REGIONS to the map.
static func scaled_size(event: Dictionary, bound: String, map: RefCounted) -> int:
	var scale: float = map.regions.size() / float(TUNED_MAP_REGIONS)
	return maxi(1, roundi(int(event["size"][bound]) * scale))


## Starts on a random region from _starts and grows one neighbor of the event's biomes
## at a time, up to a drawn size scaled to the map. The patch stays smaller when its biomes
## run out, but never below the unscaled minimum in data/events.json.
static func _place(
	rng: SeedRng, event: Dictionary, map: RefCounted, is_candidate: Dictionary, starts: Array[int]
) -> Array[int]:
	var size := rng.next_range(scaled_size(event, "min", map), scaled_size(event, "max", map))
	var patch: Array[int] = [rng.pick(starts)]
	var in_patch := {patch[0]: true}
	# The edge is kept as the patch grows, not found again on each step: a patch on the full
	# map grows to hundreds of regions.
	var edge := {}
	_add_edge(patch[0], map, is_candidate, in_patch, edge)
	while patch.size() < size and not edge.is_empty():
		var sorted: Array[int] = []
		sorted.assign(edge.keys())
		sorted.sort()
		var next: int = rng.pick(sorted)
		patch.append(next)
		in_patch[next] = true
		edge.erase(next)
		_add_edge(next, map, is_candidate, in_patch, edge)
	patch.sort()
	return patch


static func _add_edge(
	id: int, map: RefCounted, is_candidate: Dictionary, in_patch: Dictionary, edge: Dictionary
) -> void:
	for other: int in map.regions[id]["neighbors"]:
		if is_candidate.has(other) and not in_patch.has(other):
			edge[other] = true


## The candidate regions whose connected group of candidates is at least the event's
## minimum size, lowest first. is_candidate holds the event's candidates as keys.
static func _starts(event: Dictionary, map: RefCounted, is_candidate: Dictionary) -> Array[int]:
	var candidates: Array[int] = []
	candidates.assign(is_candidate.keys())
	# The unscaled minimum: an event whose biomes lie in small groups still strikes, on a
	# patch as large as its group.
	var min_size := int(event["size"]["min"])
	# Each group is walked once, not once for each of its regions: a new game draws over 30
	# events, and the walk per region made a third of a second of every test that starts one.
	var group_size := {}
	for id: int in candidates:
		if not group_size.has(id):
			var group := _group(id, is_candidate, map)
			for member: int in group:
				group_size[member] = group.size()
	var found: Array[int] = []
	for id: int in candidates:
		if group_size[id] >= min_size:
			found.append(id)
	return found


## The candidates reachable from start through neighbors that are candidates too.
## is_candidate holds each candidate id as a key.
static func _group(start: int, is_candidate: Dictionary, map: RefCounted) -> Array[int]:
	var reached: Array[int] = [start]
	var seen := {start: true}
	var index := 0
	while index < reached.size():
		for other: int in map.regions[reached[index]]["neighbors"]:
			if is_candidate.has(other) and not seen.has(other):
				seen[other] = true
				reached.append(other)
		index += 1
	return reached


static func _as_set(ids: Array[int]) -> Dictionary:
	var found := {}
	for id: int in ids:
		found[id] = true
	return found


## The ids of the regions an event may hit, lowest first.
static func _candidates(event: Dictionary, map: RefCounted) -> Array[int]:
	var found: Array[int] = []
	for region: Dictionary in map.regions:
		if not event.has("biomes") or event["biomes"].has(region["biome"]):
			found.append(region["id"])
	return found


static func _shipped_catalog() -> RefCounted:
	if _catalog == null:
		_catalog = EventCatalog.load_file(EventCatalog.DEFAULT_PATH)
		assert(_catalog.errors.is_empty(), str(_catalog.errors))
	return _catalog
