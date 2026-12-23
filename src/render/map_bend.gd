## The flat map board rolled up into the planet, as the zoom nears the globe: the sums of
## bend.gdshaderinc, which bends the drawn hexes, in plain GDScript, so a tap, a menu or a
## flying point finds a hex where it is drawn. Points are in px on the board.
##
## At amount 0 a point stays where it is. At 1 the map is a ball of radius scale.x around
## middle: the point at middle stays, and the rest wraps around the planet, half the map's
## width to each side, north up, tipped so the point at middle faces the player.
##
##   var bend := MapBend.new()
##   bend.amount = 0.5
##   bend.middle = board.size / 2.0
##   var drawn := bend.bent(flat_point)
##   var seen := bend.shows(flat_point)
extends RefCounted

## From 0, the flat map, to 1, the ball.
var amount := 0.0
## The point, in px on the board, that stays put: the ball's middle.
var middle := Vector2.ZERO
## Px on the flat board per radian around the planet (x) and down it (y). x is also the
## ball's radius.
var scale := Vector2.ONE
## The colatitude of the map point at middle, in radians from the north pole.
var theta := PI / 2.0


## Where the flat point is drawn.
func bent(flat: Vector2) -> Vector2:
	if amount <= 0.0:
		return flat
	var q := _on_ball(flat)
	return flat.lerp(middle + Vector2(q.x, -q.y) * scale.x, amount)


## How squarely the point faces the player: 1 at middle, 0 on the ball's rim, below 0 on
## the far side, and -2 more than half the map's width from middle, where the map would
## show a second time.
func facing(flat: Vector2) -> float:
	return _on_ball(flat).z


## Whether the point is drawn: on the near side of the ball, or on the part of the far side
## that a weak bend still shows. The shader hides the rest.
func shows(flat: Vector2) -> bool:
	if amount <= 0.0:
		return true
	return facing(flat) >= lerpf(-1.01, 0.0, smoothstep(0.0, 0.6, amount))


## The flat point on the ball of radius 1: x right, y up, z toward the player.
func _on_ball(flat: Vector2) -> Vector3:
	var a := (flat - middle) / scale
	var colatitude := theta + a.y
	var ring := sin(colatitude)
	var x := ring * sin(a.x)
	var y := cos(colatitude)
	var z := ring * cos(a.x)
	var up := y * sin(theta) - z * cos(theta)
	var toward := y * cos(theta) + z * sin(theta)
	if absf(a.x) > PI:
		toward = -2.0
	return Vector3(x, up, toward)
