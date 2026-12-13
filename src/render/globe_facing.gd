## Which way the globe turns so a spot of the map faces the player, and which spot faces
## the player at a turn. Plain data, no nodes, so it runs headless.
##
## A spot is a point of the map in hex radii, as MapPlane gives it on sheet 0. A turn is
## Vector2(yaw, pitch) in radians: the globe first turns yaw around its axis, then tips
## pitch toward the player, north staying up. The camera looks down -Z at the globe, so
## the point facing the player is +Z.
##
##   var turn := GlobeFacing.turn_toward(MapPlane.hex_center(region_id))
##   globe.face(turn)
##   var spot := GlobeFacing.spot_facing(turn)
extends RefCounted

const MapPlane := preload("res://src/game/map_plane.gd")

## The farthest the globe tips, so a pole faces the player at most.
const PITCH_LIMIT := PI / 2.0


static func turn_toward(spot: Vector2) -> Vector2:
	# The shader's map: u = atan(x, z) / TAU + 0.5 around, v = acos(y) / PI down.
	var u := spot.x / MapPlane.map_width()
	var v := clampf((spot.y - MapPlane.POLE_Y) / MapPlane.sheet_height(), 0.0, 1.0)
	var around := (u - 0.5) * TAU
	var down := v * PI
	return Vector2(wrapf(-around, -PI, PI), PI / 2.0 - down)


## The spot facing the player, with x inside the map's width.
static func spot_facing(turn: Vector2) -> Vector2:
	var facing := basis(turn).transposed() * Vector3.BACK
	var u := fposmod(atan2(facing.x, facing.z) / TAU + 0.5, 1.0)
	var v := acos(clampf(facing.y, -1.0, 1.0)) / PI
	return Vector2(u * MapPlane.map_width(), MapPlane.POLE_Y + v * MapPlane.sheet_height())


## The globe's basis at turn.
static func basis(turn: Vector2) -> Basis:
	return Basis(Vector3.RIGHT, turn.y) * Basis(Vector3.UP, turn.x)


## turn after a drag of radians_x around the axis and radians_y toward the player, with the
## tip kept within PITCH_LIMIT.
static func dragged(turn: Vector2, radians_x: float, radians_y: float) -> Vector2:
	return Vector2(
		wrapf(turn.x + radians_x, -PI, PI), clampf(turn.y + radians_y, -PITCH_LIMIT, PITCH_LIMIT)
	)
