## The plane the map board pans over, in hex radii, with no nodes, so it runs headless.
##
## Past each pole the map goes on as on a globe: down the planet's far side, upside down,
## and from there over the other pole onto the near side again. The plane holds sheets in
## a column: sheet 0 is the map itself, sheet -1 the far side past the north pole, sheet 1
## past the south pole, and so on. A mirrored sheet is the map mirrored top to bottom and
## moved half way round the planet plus half a hex, so its hexes interlock with the map's,
## and across a pole row 0 meets row 0 at column + columns / 2. East and west the plane
## repeats every map width.
##
## Usage:
##     var copy := MapPlane.nearest_copy(MapPlane.hex_center(7), view_middle)
##     var id := MapPlane.hex_at(point)
extends RefCounted

const RegionMap := preload("res://src/world/region_map.gd")

const SQRT3 := 1.7320508075688772
## The hex across each side of a pointy-top hex, as offsets (column on an even row, row,
## column on an odd row). Side i runs from corner i to corner i + 1 of corners(). Odd rows
## sit half a hex to the right, so a diagonal neighbour's column depends on the row.
const SIDE_NEIGHBOURS: Array[Vector3i] = [
	Vector3i(0, -1, 1),
	Vector3i(1, 0, 1),
	Vector3i(0, 1, 1),
	Vector3i(-1, 1, 0),
	Vector3i(-1, 0, -1),
	Vector3i(-1, -1, 0),
]
## The side numbers of a hex mirrored top to bottom: north-east and south-east swap, and so
## do south-west and north-west.
const MIRRORED_SIDES: Array[int] = [2, 1, 0, 5, 4, 3]
## The north pole's height, between row 0's top corner and its upper sides, so the hexes
## mirrored over it interlock with row 0.
const POLE_Y := 0.25
## How far from a hex's center a point still finds the hex: just past the middle of a
## side, so a point between two hexes finds neither.
const HIT_DISTANCE := 0.9


## Where the map's own copy of the hex lies: odd rows half a hex right.
static func hex_center(region_id: int) -> Vector2:
	var row := floori(region_id / float(RegionMap.columns))
	return hex_point(region_id % RegionMap.columns, row)


## The center of the hex at column and row. column may lie past the map's sides.
static func hex_point(column: int, row: int) -> Vector2:
	return Vector2(SQRT3 * (column + 0.5 + (row % 2) * 0.5), 1.0 + row * 1.5)


## The copy of the map point nearest to middle, over the sheets and the repeats east and
## west.
static func nearest_copy(point: Vector2, middle: Vector2) -> Vector2:
	var width := map_width()
	var home := sheet_of(middle.y)
	var best := Vector2.INF
	for sheet: int in [home - 1, home, home + 1]:
		var copy := sheet_point(sheet, point)
		copy.x += roundf((middle.x - copy.x) / width) * width
		if copy.distance_to(middle) < best.distance_to(middle):
			best = copy
	return best


## The region whose hex holds spot, or -1 between the hexes.
static func hex_at(spot: Vector2) -> int:
	var home := sheet_of(spot.y)
	var best := -1
	var best_distance := HIT_DISTANCE
	for sheet: int in [home - 1, home, home + 1]:
		var real := from_sheet(sheet, spot)
		var near_row := roundi((real.y - 1.0) / 1.5)
		for row: int in range(maxi(0, near_row - 1), mini(RegionMap.rows, near_row + 2)):
			var near_column := roundi(real.x / SQRT3 - 0.5 - (row % 2) * 0.5)
			for column: int in range(near_column - 1, near_column + 2):
				var distance := spot.distance_to(sheet_point(sheet, hex_point(column, row)))
				if distance <= best_distance:
					best_distance = distance
					best = row * RegionMap.columns + posmod(column, RegionMap.columns)
	return best


## Each hex whose center lies in area: {"id": region id, "center": its center on the
## plane}. A region shows once for each of its copies there.
static func hexes_in(area: Rect2) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for sheet: int in range(sheet_of(area.position.y), sheet_of(area.end.y) + 1):
		var low := from_sheet(sheet, area.position)
		var high := from_sheet(sheet, area.end)
		var first_row := maxi(0, floori((minf(low.y, high.y) - 1.0) / 1.5))
		var last_row := mini(RegionMap.rows - 1, ceili((maxf(low.y, high.y) - 1.0) / 1.5))
		for row: int in range(first_row, last_row + 1):
			var first := floori(low.x / SQRT3) - 1
			var center := sheet_point(sheet, hex_point(first, row))
			var start := center.x
			for column: int in range(first, ceili(high.x / SQRT3) + 1):
				center.x = start + (column - first) * SQRT3
				if area.has_point(center):
					var id := row * RegionMap.columns + posmod(column, RegionMap.columns)
					found.append({"id": id, "center": center})
	return found


## Where point, on the map, lies in sheet. Each sheet joins its neighbours without a seam;
## a sheet is its neighbour's mirror over the pole between them.
static func sheet_point(sheet: int, point: Vector2) -> Vector2:
	var pair := floori(sheet / 2.0)
	var climb := pair * 2.0 * sheet_height()
	if sheet % 2 == 0:
		return Vector2(point.x, point.y + climb)
	# Sheets past the south side mirror over a south pole, those past the north over a
	# north pole. Their sideways moves cancel over two poles, so every second sheet is the
	# map itself, moved straight up or down.
	if pair >= 0:
		return Vector2(point.x - half_round(), 2.0 * south_pole() - point.y + climb)
	return Vector2(point.x + half_round(), 2.0 * POLE_Y - point.y + climb + 2.0 * sheet_height())


## The point on the map that lies at point in sheet: sheet_point turned around.
static func from_sheet(sheet: int, point: Vector2) -> Vector2:
	var pair := floori(sheet / 2.0)
	var climb := pair * 2.0 * sheet_height()
	if sheet % 2 == 0:
		return Vector2(point.x, point.y - climb)
	if pair >= 0:
		return Vector2(point.x + half_round(), 2.0 * south_pole() - point.y + climb)
	return Vector2(point.x - half_round(), 2.0 * POLE_Y - point.y + climb + 2.0 * sheet_height())


## The point of the map itself that point of the plane shows, with x inside the map's
## width: on a mirrored sheet, the point its copy there stands for.
static func map_spot(point: Vector2) -> Vector2:
	var spot := from_sheet(sheet_of(point.y), point)
	return Vector2(fposmod(spot.x, map_width()), spot.y)


## Odd sheets show the planet's far side upside down.
static func sheet_of(plane_y: float) -> int:
	return floori((plane_y - POLE_Y) / sheet_height())


static func map_width() -> float:
	return RegionMap.columns * SQRT3


## How far a mirrored sheet moves east: half way round the planet and half a hex.
static func half_round() -> float:
	return (floori(RegionMap.columns / 2.0) + 0.5) * SQRT3


static func south_pole() -> float:
	return POLE_Y + sheet_height()


static func sheet_height() -> float:
	return RegionMap.rows * 1.5


## The id of the hex across a side of the hex, or -1 at the map's rim.
static func neighbour_across(region_id: int, side: int) -> int:
	var row := floori(region_id / float(RegionMap.columns))
	var offset := SIDE_NEIGHBOURS[side]
	var shift := offset.z if row % 2 == 1 else offset.x
	var column := posmod(region_id % RegionMap.columns + shift, RegionMap.columns)
	var across_row := row + offset.y
	if across_row < 0 or across_row >= RegionMap.rows:
		return -1
	return across_row * RegionMap.columns + column


## Pointy-top corners, closed back to the first one for an outline.
static func corners(center: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for corner: int in 7:
		var angle := deg_to_rad(60.0 * corner - 90.0)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
