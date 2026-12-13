## The three layers a map's biomes follow from: height, warmth and wetness, each a value
## from 0.0 to 1.0 per hex, in hex id order. Plain data, no nodes. The grid is the globe
## unrolled: it wraps east to west, so the noise does too.
##
##   var height := MapLayers.height(world_seed, columns, rows)
##   var warmth := MapLayers.warmth(world_seed, planet.temperature, columns, rows)
##   var noise := MapLayers.wetness_noise(world_seed, columns, rows)
##   var wetness := MapLayers.wetness(noise, is_sea, neighbors, true)
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")

## Height is three octaves of value noise: the cell size in hexes and the weight of each.
## Every cell size divides the column count, so the noise wraps east to west.
const HEIGHT_CELLS: Array[int] = [16, 8, 4, 2]
const HEIGHT_WEIGHTS: Array[float] = [0.5, 0.27, 0.13, 0.1]
## Warmth and wetness noise is one octave this coarse.
const CLIMATE_CELL := 8
## How far noise moves warmth up or down.
const WARMTH_NOISE := 0.12
## The shift of warmth for each temperature dial level, frozen (0) to hot (4). A frozen
## planet's ice reaches the equator in places; a hot planet has no ice.
const TEMPERATURE_SHIFTS: Array[float] = [-0.75, -0.15, 0.0, 0.1, 0.25]
## Wetness falls from 1.0 at the sea to 0.0 this many hexes inland.
const WET_REACH := 6.0
## The share of wetness that is noise, next to sea.
const WETNESS_NOISE := 0.35
## On a planet without liquid, wetness is noise only, at most this high.
const DRY_WETNESS_MAX := 0.5
## The finest step a noise value can take: values are whole draws divided by this.
const NOISE_STEPS := 65536


## Smooth value noise, scaled so the lowest hex is 0.0 and the highest 1.0.
static func height(world_seed: int, columns: int, rows: int) -> PackedFloat32Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "map_height"))
	var total := PackedFloat32Array()
	total.resize(columns * rows)
	for octave: int in HEIGHT_CELLS.size():
		var layer := _value_noise(rng, columns, rows, HEIGHT_CELLS[octave])
		for id: int in total.size():
			total[id] += layer[id] * HEIGHT_WEIGHTS[octave]
	return _stretched(total)


## 1.0 at the equator, 0.0 at the poles, moved a little by noise and shifted by the
## planet's temperature dial.
static func warmth(
	world_seed: int, temperature: int, columns: int, rows: int
) -> PackedFloat32Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "map_warmth"))
	var noise := _value_noise(rng, columns, rows, CLIMATE_CELL)
	var half := (rows - 1) / 2.0
	var found := PackedFloat32Array()
	found.resize(columns * rows)
	for id: int in found.size():
		var row := floori(id / float(columns))
		var latitude := 1.0 - absf(row - half) / half
		var value := (
			latitude + (noise[id] * 2.0 - 1.0) * WARMTH_NOISE + TEMPERATURE_SHIFTS[temperature]
		)
		found[id] = clampf(value, 0.0, 1.0)
	return found


## The noise part of wetness. Crystal spires grow where it is highest.
static func wetness_noise(world_seed: int, columns: int, rows: int) -> PackedFloat32Array:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "map_wetness"))
	return _value_noise(rng, columns, rows, CLIMATE_CELL)


## High next to the sea and falling with distance from it, plus the noise. Without
## liquid there is no sea, so wetness is the noise only, and low.
static func wetness(
	noise: PackedFloat32Array, is_sea: Array[bool], neighbors: Array, has_liquid: bool
) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	found.resize(noise.size())
	if not has_liquid:
		for id: int in noise.size():
			found[id] = noise[id] * DRY_WETNESS_MAX
		return found
	var distance := _distance_to_sea(is_sea, neighbors)
	for id: int in noise.size():
		var near := clampf(1.0 - distance[id] / WET_REACH, 0.0, 1.0)
		found[id] = near * (1.0 - WETNESS_NOISE) + noise[id] * WETNESS_NOISE
	return found


## Values on a coarse grid of points one cell apart, blended smoothly between them. The
## grid wraps east to west; rows do not wrap. Odd rows sit half a hex to the right. On a
## map narrower than a cell, such as the tests' small map, the cell is the map's width.
static func _value_noise(
	rng: SeedRng, columns: int, rows: int, wanted_cell: int
) -> PackedFloat32Array:
	var cell := mini(wanted_cell, columns)
	var grid_columns := floori(columns / float(cell))
	var grid_rows := ceili((rows - 1) / float(cell)) + 1
	var points := PackedFloat32Array()
	for point: int in grid_columns * grid_rows:
		points.append(rng.next_int(NOISE_STEPS) / float(NOISE_STEPS - 1))
	var found := PackedFloat32Array()
	found.resize(columns * rows)
	for id: int in found.size():
		var row := floori(id / float(columns))
		var x := (id % columns + (row % 2) * 0.5) / cell
		var y := row / float(cell)
		var left := floori(x)
		var top := floori(y)
		var right := (left + 1) % grid_columns
		var bottom := mini(top + 1, grid_rows - 1)
		var across := smoothstep(0.0, 1.0, x - left)
		var down := smoothstep(0.0, 1.0, y - top)
		var upper := lerpf(
			points[top * grid_columns + left], points[top * grid_columns + right], across
		)
		var lower := lerpf(
			points[bottom * grid_columns + left], points[bottom * grid_columns + right], across
		)
		found[id] = lerpf(upper, lower, down)
	return found


static func _stretched(values: PackedFloat32Array) -> PackedFloat32Array:
	var low := values[0]
	var high := values[0]
	for value: float in values:
		low = minf(low, value)
		high = maxf(high, value)
	var found := PackedFloat32Array()
	for value: float in values:
		found.append((value - low) / (high - low))
	return found


## Steps from each hex to the nearest sea hex, by a search outward from all sea hexes.
static func _distance_to_sea(is_sea: Array[bool], neighbors: Array) -> PackedFloat32Array:
	var distance := PackedFloat32Array()
	distance.resize(is_sea.size())
	distance.fill(INF)
	var frontier: Array[int] = []
	for id: int in is_sea.size():
		if is_sea[id]:
			distance[id] = 0.0
			frontier.append(id)
	var next_index := 0
	while next_index < frontier.size():
		var id: int = frontier[next_index]
		next_index += 1
		for other: int in neighbors[id]:
			if distance[other] == INF:
				distance[other] = distance[id] + 1.0
				frontier.append(other)
	return distance
